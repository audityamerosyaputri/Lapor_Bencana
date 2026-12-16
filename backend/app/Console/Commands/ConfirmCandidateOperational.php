<?php

namespace App\Console\Commands;

use App\Models\EvacuationPointCandidate;
use Illuminate\Console\Command;

class ConfirmCandidateOperational extends Command
{
    protected $signature = 'candidates:confirm-operational {source_code} {--by=} {--source=} {--capacity=}';

    protected $description = 'Confirm a candidate evacuation location operationally';

    public function handle(): int
    {
        $sourceCode = (string) $this->argument('source_code');
        $by = trim((string) $this->option('by'));
        $source = trim((string) $this->option('source'));
        $capacityText = trim((string) $this->option('capacity'));

        if ($by === '' || mb_strlen($by) > 100 || $source === '' || mb_strlen($source) > 255
            || ! preg_match('/^[1-9]\d*$/', $capacityText)) {
            $this->error('--by dan --source wajib diisi; --capacity harus bilangan bulat lebih dari 0.');

            return self::FAILURE;
        }

        $matches = EvacuationPointCandidate::query()->where('source_code', $sourceCode)->get();
        if ($matches->count() !== 1) {
            $this->error($matches->isEmpty()
                ? "Kandidat dengan source_code {$sourceCode} tidak ditemukan."
                : "source_code {$sourceCode} tidak unik; konfirmasi dibatalkan.");

            return self::FAILURE;
        }

        $candidate = $matches->first();
        if ($candidate->latitude === null || $candidate->longitude === null
            || $candidate->coordinate_verification_status !== 'terverifikasi') {
            $this->error('Koordinat harus terisi dan berstatus terverifikasi sebelum konfirmasi operasional.');

            return self::FAILURE;
        }

        $candidate->forceFill([
            'operational_status' => 'dikonfirmasi',
            'actual_capacity' => (int) $capacityText,
            'operational_confirmed_at' => now(),
            'operational_confirmed_by' => $by,
            'operational_source' => $source,
        ])->save();

        $this->info("Kandidat {$sourceCode} dikonfirmasi operasional.");

        return self::SUCCESS;
    }
}
