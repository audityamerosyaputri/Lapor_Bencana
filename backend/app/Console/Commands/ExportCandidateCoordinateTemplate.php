<?php

namespace App\Console\Commands;

use App\Models\EvacuationPointCandidate;
use Illuminate\Console\Command;
use SplFileObject;

class ExportCandidateCoordinateTemplate extends Command
{
    protected $signature = 'candidates:export-template {--output=storage/app/kandidat_koordinat.csv}';

    protected $description = 'Export candidate coordinate CSV template';

    public function handle(): int
    {
        $path = (string) $this->option('output');
        $absolutePath = str_starts_with($path, DIRECTORY_SEPARATOR)
            || preg_match('/^[A-Za-z]:[\\\\\/]/', $path)
            ? $path
            : base_path($path);
        $directory = dirname($absolutePath);

        if (! is_dir($directory) && ! mkdir($directory, 0775, true) && ! is_dir($directory)) {
            $this->error("Direktori output tidak dapat dibuat: {$directory}");

            return self::FAILURE;
        }

        $file = new SplFileObject($absolutePath, 'w');
        $file->fputcsv(['source_code', 'name', 'address', 'latitude', 'longitude', 'coordinate_source', 'kelurahan']);

        EvacuationPointCandidate::query()
            ->orderBy('sector')
            ->orderBy('source_code')
            ->get(['source_code', 'name', 'address', 'coordinate_source', 'kelurahan'])
            ->each(static function (EvacuationPointCandidate $candidate) use ($file): void {
                $file->fputcsv([
                    $candidate->source_code,
                    $candidate->name,
                    $candidate->address,
                    '',
                    '',
                    $candidate->coordinate_source,
                    $candidate->kelurahan,
                ]);
            });

        $this->info("Templat CSV dibuat: {$absolutePath}");

        return self::SUCCESS;
    }
}
