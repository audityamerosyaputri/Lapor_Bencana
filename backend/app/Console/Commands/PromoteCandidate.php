<?php

namespace App\Console\Commands;

use App\Models\EvacuationPoint;
use App\Models\EvacuationPointCandidate;
use App\Support\CandidateCoordinates;
use Illuminate\Console\Command;
use Illuminate\Support\Facades\DB;

class PromoteCandidate extends Command
{
    protected $signature = 'candidates:promote {source_code}';

    protected $description = 'Promote a verified and operationally confirmed candidate to evacuation_points';

    public function handle(): int
    {
        $sourceCode = trim((string) $this->argument('source_code'));
        $candidates = EvacuationPointCandidate::query()->where('source_code', $sourceCode)->get();
        if ($candidates->isEmpty()) {
            $this->error("Kandidat dengan source_code {$sourceCode} tidak ditemukan.");

            return self::FAILURE;
        }
        if ($candidates->count() !== 1) {
            $this->error("source_code {$sourceCode} tidak unik; ditemukan {$candidates->count()} kandidat. Promosi dibatalkan.");

            return self::FAILURE;
        }

        $candidate = $candidates->first();
        if ($candidate->coordinate_verification_status !== 'terverifikasi') {
            $this->error('Promosi ditolak: coordinate_verification_status harus terverifikasi.');

            return self::FAILURE;
        }
        if ($candidate->operational_status !== 'dikonfirmasi') {
            $this->error('Promosi ditolak: operational_status harus dikonfirmasi.');

            return self::FAILURE;
        }
        if ($candidate->latitude === null || $candidate->longitude === null) {
            $this->error('Promosi ditolak: latitude dan longitude harus terisi.');

            return self::FAILURE;
        }
        if (! CandidateCoordinates::isInPadangBounds((float) $candidate->latitude, (float) $candidate->longitude)) {
            $this->error('Promosi ditolak: koordinat berada di luar kisaran Kota Padang.');

            return self::FAILURE;
        }
        if (trim((string) $candidate->address) === '') {
            $this->error('Promosi ditolak: address wajib tersedia untuk evacuation_points.');

            return self::FAILURE;
        }

        $alreadyPromoted = EvacuationPoint::query()
            ->where('name', $candidate->name)
            ->where('address', $candidate->address)
            ->where('latitude', $candidate->latitude)
            ->where('longitude', $candidate->longitude)
            ->exists();
        if ($alreadyPromoted) {
            $this->error('Promosi ditolak: titik dengan nama, alamat, dan koordinat yang sama sudah ada.');

            return self::FAILURE;
        }

        $descriptionParts = array_filter([
            $candidate->source_status,
            'Kandidat '.$candidate->location_type.' kode '.$candidate->source_code,
            $candidate->sector === null ? null : 'Sektor '.$candidate->sector,
            $candidate->zone === null ? null : 'Zona '.$candidate->zone,
            $candidate->source_document === null ? null : 'Sumber '.$candidate->source_document,
            $candidate->source_page,
        ]);

        DB::transaction(function () use ($candidate, $descriptionParts): void {
            EvacuationPoint::query()->create([
                'name' => $candidate->name,
                'description' => implode('; ', $descriptionParts),
                'address' => $candidate->address,
                'latitude' => $candidate->latitude,
                'longitude' => $candidate->longitude,
                'capacity' => $candidate->actual_capacity,
                'is_active' => true,
            ]);
        });

        $this->info("Kandidat {$sourceCode} dipromosikan sebagai titik evakuasi aktif.");

        return self::SUCCESS;
    }
}
