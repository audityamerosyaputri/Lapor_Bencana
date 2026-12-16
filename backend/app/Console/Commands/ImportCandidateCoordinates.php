<?php

namespace App\Console\Commands;

use App\Models\EvacuationPointCandidate;
use App\Support\CandidateCoordinates;
use Illuminate\Console\Command;
use Illuminate\Support\Facades\DB;
use RuntimeException;

class ImportCandidateCoordinates extends Command
{
    protected $signature = 'candidates:import-coordinates {file.csv} {--dry-run} {--apply} {--allow-near-duplicates}';

    protected $description = 'Import candidate coordinates from CSV (dry-run by default; use --apply to write)';

    private const REQUIRED_HEADERS = [
        'source_code',
        'latitude',
        'longitude',
        'coordinate_source',
    ];

    public function handle(): int
    {
        if ($this->option('dry-run') && $this->option('apply')) {
            $this->error('Gunakan --dry-run atau --apply, bukan keduanya.');

            return self::FAILURE;
        }

        $path = (string) $this->argument('file.csv');
        if (! is_file($path) || ! is_readable($path)) {
            $this->error("File CSV tidak ditemukan atau tidak dapat dibaca: {$path}");

            return self::FAILURE;
        }

        $rows = $this->readCsv($path);
        if ($rows === null) {
            return self::FAILURE;
        }

        $sourceCodes = array_values(array_unique(array_column($rows, 'source_code')));
        $matchesByCode = EvacuationPointCandidate::query()
            ->whereIn('source_code', $sourceCodes)
            ->get()
            ->groupBy('source_code');
        $storedCoordinates = EvacuationPointCandidate::query()
            ->whereNotNull('latitude')
            ->whereNotNull('longitude')
            ->get(['id', 'name', 'latitude', 'longitude']);

        $inputCodeCounts = array_count_values(array_column($rows, 'source_code'));
        $accepted = [];
        $rejected = [];
        $warnings = [];
        $heldForReview = [];
        $stagedCoordinates = [];

        foreach ($rows as $row) {
            $reasons = [];
            $sourceCode = $row['source_code'];

            if ($sourceCode === '') {
                $reasons[] = 'source_code kosong';
            } elseif (($inputCodeCounts[$sourceCode] ?? 0) > 1) {
                $reasons[] = 'source_code muncul lebih dari sekali di CSV';
            }

            $matches = $matchesByCode->get($sourceCode, collect());
            if ($sourceCode !== '' && $matches->isEmpty()) {
                $reasons[] = 'source_code tidak ditemukan';
            } elseif ($matches->count() > 1) {
                $reasons[] = 'source_code ambigu pada database (kode ganda)';
            }

            $candidate = $matches->count() === 1 ? $matches->first() : null;
            if ($candidate !== null) {
                if ($candidate->latitude !== null || $candidate->longitude !== null) {
                    $reasons[] = 'koordinat kandidat sudah terisi';
                }
                if ($candidate->coordinate_verification_status !== 'belum_diverifikasi') {
                    $reasons[] = 'status koordinat bukan belum_diverifikasi';
                }
            }

            $latitudeText = trim($row['latitude']);
            $longitudeText = trim($row['longitude']);
            $coordinateSource = trim($row['coordinate_source']);
            $kelurahan = trim($row['kelurahan']);
            $latitude = $this->parseCoordinate($latitudeText);
            $longitude = $this->parseCoordinate($longitudeText);

            if ($latitude === null || ! preg_match('/^-?\d+\.\d{5,}$/', $latitudeText)) {
                $reasons[] = 'latitude harus numerik dengan minimal 5 digit desimal';
            }
            if ($longitude === null || ! preg_match('/^-?\d+\.\d{5,}$/', $longitudeText)) {
                $reasons[] = 'longitude harus numerik dengan minimal 5 digit desimal';
            }
            if ($coordinateSource === '') {
                $reasons[] = 'coordinate_source wajib diisi';
            } elseif (mb_strlen($coordinateSource) > 32) {
                $reasons[] = 'coordinate_source melebihi 32 karakter';
            }
            if ($kelurahan !== '' && mb_strlen($kelurahan) > 100) {
                $reasons[] = 'kelurahan melebihi 100 karakter';
            }

            if ($latitude !== null && $longitude !== null) {
                if ($latitude >= CandidateCoordinates::MIN_LONGITUDE
                    && $latitude <= CandidateCoordinates::MAX_LONGITUDE
                    && $longitude >= CandidateCoordinates::MIN_LATITUDE
                    && $longitude <= CandidateCoordinates::MAX_LATITUDE) {
                    $reasons[] = 'latitude dan longitude tampak tertukar';
                } elseif (! CandidateCoordinates::isInPadangBounds($latitude, $longitude)) {
                    $reasons[] = 'koordinat di luar kisaran Kota Padang';
                }
            }

            if ($candidate !== null && $latitude !== null && $longitude !== null) {
                foreach ($storedCoordinates as $other) {
                    if ((int) $other->id === (int) $candidate->id) {
                        continue;
                    }

                    $distance = CandidateCoordinates::distanceMeters(
                        $latitude,
                        $longitude,
                        (float) $other->latitude,
                        (float) $other->longitude,
                    );
                    if ($distance < CandidateCoordinates::MIN_SEPARATION_METERS) {
                        $sameCoordinates = $latitude === (float) $other->latitude
                            && $longitude === (float) $other->longitude;
                        if ($sameCoordinates && $this->namesAreSubstantiallyDifferent($candidate->name, $other->name)) {
                            $reasons[] = "koordinat identik dengan kandidat ID {$other->id} yang namanya berbeda jauh";
                        } else {
                            $warnings[] = ['row' => $row['row'], 'source_code' => $sourceCode,
                                'message' => sprintf('kurang dari 10 m dari kandidat ID %d (%.2f m)', $other->id, $distance)];
                        }
                    }
                }

                foreach ($stagedCoordinates as $staged) {
                    $distance = CandidateCoordinates::distanceMeters(
                        $latitude,
                        $longitude,
                        $staged['latitude'],
                        $staged['longitude'],
                    );
                    if ($distance < CandidateCoordinates::MIN_SEPARATION_METERS) {
                        $sameCoordinates = $latitude === $staged['latitude'] && $longitude === $staged['longitude'];
                        if ($sameCoordinates && $this->namesAreSubstantiallyDifferent($candidate->name, $staged['name'])) {
                            $reasons[] = "koordinat identik dengan baris CSV {$staged['row']} yang namanya berbeda jauh";
                        } else {
                            $warnings[] = ['row' => $row['row'], 'source_code' => $sourceCode,
                                'message' => sprintf('kurang dari 10 m dari baris CSV %d (%.2f m)', $staged['row'], $distance)];
                        }
                    }
                }
            }

            if ($reasons !== []) {
                $rejected[] = ['row' => $row['row'], 'source_code' => $sourceCode, 'reasons' => array_values(array_unique($reasons))];

                continue;
            }

            $accepted[] = [
                'row' => $row['row'],
                'candidate_id' => $candidate->id,
                'name' => $candidate->name,
                'source_code' => $sourceCode,
                'latitude' => $latitude,
                'longitude' => $longitude,
                'coordinate_source' => $coordinateSource,
                'kelurahan' => $kelurahan === '' ? null : $kelurahan,
                'needs_review' => collect($warnings)->contains(fn (array $warning): bool => $warning['row'] === $row['row']),
            ];
            $stagedCoordinates[] = [
                'row' => $row['row'],
                'latitude' => $latitude,
                'longitude' => $longitude,
                'name' => $candidate->name,
            ];
        }

        $dryRun = ! $this->option('apply');
        $this->info($dryRun ? 'Mode dry-run: tidak ada perubahan database.' : 'Mode apply: menyimpan baris valid.');
        $this->line('Diterima: '.count($accepted));
        $this->line('Ditolak: '.count($rejected));
        $this->line('Peringatan perlu tinjauan: '.count($warnings));

        foreach ($rejected as $item) {
            $this->warn(sprintf(
                'Baris %d (source_code=%s): %s',
                $item['row'],
                $item['source_code'] === '' ? '(kosong)' : $item['source_code'],
                implode('; ', $item['reasons']),
            ));
        }

        foreach ($warnings as $item) {
            $this->warn(sprintf('PERINGATAN perlu tinjauan — baris %d (source_code=%s): %s',
                $item['row'], $item['source_code'], $item['message']));
        }

        if ($dryRun || $accepted === []) {
            return self::SUCCESS;
        }

        if (! $this->option('allow-near-duplicates')) {
            $heldForReview = array_values(array_filter($accepted, static fn (array $item): bool => $item['needs_review']));
            $accepted = array_values(array_filter($accepted, static fn (array $item): bool => ! $item['needs_review']));
            $this->line('Ditahan untuk tinjauan (bukan ditolak): '.count($heldForReview));
            if ($heldForReview !== []) {
                $this->warn('Tinjau peringatan, lalu jalankan ulang dengan --allow-near-duplicates untuk menyimpan baris tersebut.');
            }
        }

        if ($accepted === []) {
            return self::SUCCESS;
        }

        try {
            DB::transaction(function () use ($accepted): void {
                foreach ($accepted as $item) {
                    $updated = EvacuationPointCandidate::query()
                        ->whereKey($item['candidate_id'])
                        ->whereNull('latitude')
                        ->whereNull('longitude')
                        ->where('coordinate_verification_status', 'belum_diverifikasi')
                        ->update([
                            'latitude' => $item['latitude'],
                            'longitude' => $item['longitude'],
                            'coordinate_source' => $item['coordinate_source'],
                            ...($item['kelurahan'] === null ? [] : ['kelurahan' => $item['kelurahan']]),
                        ]);

                    if ($updated !== 1) {
                        throw new RuntimeException("Kandidat ID {$item['candidate_id']} berubah setelah validasi; seluruh import dibatalkan.");
                    }
                }
            });
        } catch (RuntimeException $exception) {
            $this->error($exception->getMessage());

            return self::FAILURE;
        }

        $this->info('Koordinat tersimpan. coordinate_verification_status tidak diubah.');

        return self::SUCCESS;
    }

    /** @return list<array{row:int,source_code:string,latitude:string,longitude:string,coordinate_source:string,kelurahan:string}>|null */
    private function readCsv(string $path): ?array
    {
        $handle = fopen($path, 'rb');
        if ($handle === false) {
            $this->error('File CSV gagal dibuka.');

            return null;
        }

        try {
            $headers = fgetcsv($handle, null, ',', '"', '');
            if ($headers === false) {
                $this->error('CSV kosong atau header tidak terbaca.');

                return null;
            }

            $headers[0] = preg_replace('/^\xEF\xBB\xBF/', '', (string) $headers[0]);
            $headers = array_map(static fn ($header): string => trim((string) $header), $headers);
            $missing = array_diff(self::REQUIRED_HEADERS, $headers);
            if ($missing !== []) {
                $this->error('Kolom CSV wajib tidak ditemukan: '.implode(', ', $missing));

                return null;
            }

            $index = array_flip($headers);
            $rows = [];
            $line = 1;
            while (($values = fgetcsv($handle, null, ',', '"', '')) !== false) {
                $line++;
                if ($values === [null] || count(array_filter($values, static fn ($value): bool => trim((string) $value) !== '')) === 0) {
                    continue;
                }

                $valueAt = static fn (string $key): string => isset($index[$key])
                    ? trim((string) ($values[$index[$key]] ?? ''))
                    : '';

                $rows[] = [
                    'row' => $line,
                    'source_code' => $valueAt('source_code'),
                    'latitude' => $valueAt('latitude'),
                    'longitude' => $valueAt('longitude'),
                    'coordinate_source' => $valueAt('coordinate_source'),
                    'kelurahan' => $valueAt('kelurahan'),
                ];
            }

            return $rows;
        } finally {
            fclose($handle);
        }
    }

    private function parseCoordinate(string $value): ?float
    {
        return is_numeric($value) ? (float) $value : null;
    }

    private function namesAreSubstantiallyDifferent(string $first, string $second): bool
    {
        $normalize = static function (string $name): string {
            $name = mb_strtoupper($name);
            $name = preg_replace('/[^\pL\pN]+/u', ' ', $name) ?? $name;

            return trim(preg_replace('/\s+/', ' ', $name) ?? $name);
        };
        $first = $normalize($first);
        $second = $normalize($second);
        if ($first === $second) {
            return false;
        }
        similar_text($first, $second, $similarity);

        return $similarity < 55.0;
    }
}
