<?php

namespace App\Console\Commands;

use App\Models\EvacuationPointCandidate;
use App\Support\CandidateCoordinates;
use Illuminate\Console\Command;

class VerifyCandidateCoordinates extends Command
{
    protected $signature = 'candidates:verify {source_code} {--by=}';

    protected $description = 'Mark a uniquely identified candidate coordinate as verified';

    public function handle(): int
    {
        $sourceCode = trim((string) $this->argument('source_code'));
        $verifiedBy = trim((string) $this->option('by'));
        if ($verifiedBy === '' || mb_strlen($verifiedBy) > 100) {
            $this->error('Opsi --by wajib diisi dan maksimal 100 karakter.');

            return self::FAILURE;
        }

        $candidates = EvacuationPointCandidate::query()->where('source_code', $sourceCode)->get();
        if ($candidates->isEmpty()) {
            $this->error("Kandidat dengan source_code {$sourceCode} tidak ditemukan.");

            return self::FAILURE;
        }
        if ($candidates->count() !== 1) {
            $this->error("source_code {$sourceCode} tidak unik; ditemukan {$candidates->count()} kandidat. Tidak ada yang diubah.");

            return self::FAILURE;
        }

        $candidate = $candidates->first();
        if ($candidate->latitude === null || $candidate->longitude === null) {
            $this->error('Verifikasi ditolak: latitude dan longitude harus terisi.');

            return self::FAILURE;
        }
        if (! CandidateCoordinates::isInPadangBounds((float) $candidate->latitude, (float) $candidate->longitude)) {
            $this->error('Verifikasi ditolak: koordinat berada di luar kisaran Kota Padang.');

            return self::FAILURE;
        }

        $candidate->forceFill([
            'coordinate_verification_status' => 'terverifikasi',
            'coordinate_verified_at' => now(),
            'coordinate_verified_by' => $verifiedBy,
        ])->save();

        $this->info("Koordinat kandidat {$sourceCode} terverifikasi oleh {$verifiedBy}.");

        return self::SUCCESS;
    }
}
