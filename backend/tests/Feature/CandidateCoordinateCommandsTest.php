<?php

namespace Tests\Feature;

use App\Models\EvacuationPoint;
use App\Models\EvacuationPointCandidate;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Illuminate\Support\Facades\Artisan;
use Tests\TestCase;

class CandidateCoordinateCommandsTest extends TestCase
{
    use RefreshDatabase;

    public function test_coordinate_import_defaults_to_dry_run_and_leaves_verification_unchanged(): void
    {
        $candidate = $this->candidate('1');
        $csv = $this->csvFile("source_code,latitude,longitude,coordinate_source,kelurahan\n1,-0.90000,100.35000,official,Padang Barat\n");

        try {
            $exitCode = Artisan::call('candidates:import-coordinates', ['file.csv' => $csv]);
            $candidate->refresh();

            $this->assertSame(0, $exitCode);
            $this->assertStringContainsString('Mode dry-run', Artisan::output());
            $this->assertNull($candidate->latitude);
            $this->assertNull($candidate->longitude);
            $this->assertSame('belum_diverifikasi', $candidate->coordinate_verification_status);
        } finally {
            @unlink($csv);
        }
    }

    public function test_coordinate_import_accepts_valid_coordinates_and_rejects_invalid_or_nearby_rows(): void
    {
        $valid = $this->candidate('1');
        $this->candidate('2');
        $this->candidate('3');
        $this->candidate('4');
        $this->candidate('5');
        $csv = $this->csvFile(implode("\n", [
            'source_code,latitude,longitude,coordinate_source,kelurahan',
            '1,-0.90000,100.35000,official,Padang Barat',
            '2,-1.20000,100.35000,official,Padang Barat',
            '3,-0.9000,100.35000,official,Padang Barat',
            '4,100.35000,-0.90000,official,Padang Barat',
            '5,-0.90001,100.35000,official,Padang Barat',
            '',
        ]));

        try {
            $exitCode = Artisan::call('candidates:import-coordinates', ['file.csv' => $csv]);
            $output = Artisan::output();

            $this->assertSame(0, $exitCode);
            $this->assertStringContainsString('Diterima: 2', $output);
            $this->assertStringContainsString('Ditolak: 3', $output);
            $this->assertStringContainsString('di luar kisaran Kota Padang', $output);
            $this->assertStringContainsString('minimal 5 digit desimal', $output);
            $this->assertStringContainsString('tampak tertukar', $output);
            $this->assertStringContainsString('PERINGATAN perlu tinjauan', $output);
            $this->assertNull($valid->fresh()->latitude);
        } finally {
            @unlink($csv);
        }
    }

    public function test_apply_import_writes_coordinates_without_verifying_them(): void
    {
        $candidate = $this->candidate('1');
        $csv = $this->csvFile("source_code,latitude,longitude,coordinate_source,kelurahan\n1,-0.90000,100.35000,official,Padang Barat\n");

        try {
            $exitCode = Artisan::call('candidates:import-coordinates', [
                'file.csv' => $csv,
                '--apply' => true,
            ]);
            $candidate->refresh();

            $this->assertSame(0, $exitCode);
            $this->assertSame('100.3500000', $candidate->longitude);
            $this->assertSame('-0.9000000', $candidate->latitude);
            $this->assertSame('official', $candidate->coordinate_source);
            $this->assertSame('Padang Barat', $candidate->kelurahan);
            $this->assertSame('belum_diverifikasi', $candidate->coordinate_verification_status);
            $this->assertNull($candidate->coordinate_verified_at);
            $this->assertNull($candidate->coordinate_verified_by);
        } finally {
            @unlink($csv);
        }
    }

    public function test_verify_command_requires_coordinates_and_a_unique_source_code(): void
    {
        $withoutCoordinates = $this->candidate('10');
        $this->assertSame(1, Artisan::call('candidates:verify', ['source_code' => '10', '--by' => 'Petugas']));
        $this->assertSame('belum_diverifikasi', $withoutCoordinates->fresh()->coordinate_verification_status);

        $duplicateA = $this->candidate('154');
        $duplicateB = $this->candidate('154', ['name' => 'Nama kedua']);
        $duplicateA->forceFill(['latitude' => '-0.9000000', 'longitude' => '100.3500000'])->save();
        $duplicateB->forceFill(['latitude' => '-0.9010000', 'longitude' => '100.3510000'])->save();
        $this->assertSame(1, Artisan::call('candidates:verify', ['source_code' => '154', '--by' => 'Petugas']));
        $this->assertSame('belum_diverifikasi', $duplicateA->fresh()->coordinate_verification_status);
        $this->assertSame('belum_diverifikasi', $duplicateB->fresh()->coordinate_verification_status);
    }

    public function test_verify_command_sets_verifier_metadata_after_coordinates_exist(): void
    {
        $candidate = $this->candidate('12', [
            'latitude' => '-0.9000000',
            'longitude' => '100.3500000',
        ]);

        $this->assertSame(0, Artisan::call('candidates:verify', [
            'source_code' => '12',
            '--by' => 'Petugas Lapangan',
        ]));

        $candidate->refresh();
        $this->assertSame('terverifikasi', $candidate->coordinate_verification_status);
        $this->assertSame('Petugas Lapangan', $candidate->coordinate_verified_by);
        $this->assertNotNull($candidate->coordinate_verified_at);
    }

    public function test_promote_command_requires_verified_coordinates_and_confirmed_operations(): void
    {
        $candidate = $this->candidate('20', [
            'latitude' => '-0.9000000',
            'longitude' => '100.3500000',
            'address' => 'Jalan Uji, Padang',
            'coordinate_verification_status' => 'belum_diverifikasi',
            'operational_status' => 'dikonfirmasi',
        ]);

        $this->assertSame(1, Artisan::call('candidates:promote', ['source_code' => '20']));
        $this->assertSame(0, EvacuationPoint::count());

        $candidate->forceFill(['coordinate_verification_status' => 'terverifikasi', 'operational_status' => 'belum_dikonfirmasi'])->save();
        $this->assertSame(1, Artisan::call('candidates:promote', ['source_code' => '20']));
        $this->assertSame(0, EvacuationPoint::count());
    }

    public function test_promote_command_creates_active_operational_point_after_both_checks_pass(): void
    {
        $candidate = $this->candidate('21', [
            'latitude' => '-0.9000000',
            'longitude' => '100.3500000',
            'address' => 'Jalan Uji, Padang',
            'actual_capacity' => 250,
            'coordinate_verification_status' => 'terverifikasi',
            'operational_status' => 'dikonfirmasi',
        ]);

        $this->assertSame(0, Artisan::call('candidates:promote', ['source_code' => '21']));

        $this->assertDatabaseHas('evacuation_points', [
            'name' => $candidate->name,
            'address' => $candidate->address,
            'latitude' => '-0.9000000',
            'longitude' => '100.3500000',
            'capacity' => 250,
            'is_active' => 1,
        ]);
        $this->assertSame('terverifikasi', $candidate->fresh()->coordinate_verification_status);
    }

    public function test_near_duplicates_are_held_for_review_and_can_be_allowed_after_review(): void
    {
        $this->candidate('1');
        $near = $this->candidate('2');
        $csv = $this->csvFile("source_code,latitude,longitude,coordinate_source\n1,-0.90000,100.35000,official\n2,-0.90001,100.35000,official\n");

        try {
            $this->assertSame(0, Artisan::call('candidates:import-coordinates', [
                'file.csv' => $csv,
                '--apply' => true,
            ]));
            $this->assertStringContainsString('Ditahan untuk tinjauan (bukan ditolak): 1', Artisan::output());
            $this->assertNull($near->fresh()->latitude);

            $this->assertSame(0, Artisan::call('candidates:import-coordinates', [
                'file.csv' => $csv,
                '--apply' => true,
                '--allow-near-duplicates' => true,
            ]));
            $this->assertNotNull($near->fresh()->latitude);
        } finally {
            @unlink($csv);
        }
    }

    public function test_identical_coordinates_with_substantially_different_names_are_rejected(): void
    {
        $this->candidate('1', ['name' => 'SDN 20 Tunggul Hitam', 'latitude' => '-0.9000000', 'longitude' => '100.3500000']);
        $other = $this->candidate('2', ['name' => 'Masjid Raya Padang']);
        $csv = $this->csvFile("source_code,latitude,longitude,coordinate_source\n2,-0.90000,100.35000,official\n");

        try {
            $this->assertSame(0, Artisan::call('candidates:import-coordinates', ['file.csv' => $csv]));
            $this->assertStringContainsString('koordinat identik', Artisan::output());
            $this->assertNull($other->fresh()->latitude);
        } finally {
            @unlink($csv);
        }
    }

    public function test_export_template_keeps_coordinates_blank_and_orders_by_sector_then_code(): void
    {
        $this->candidate('10', ['sector' => 'B', 'name' => 'Nama B', 'address' => 'Alamat B', 'latitude' => '-0.9', 'longitude' => '100.3']);
        $this->candidate('2', ['sector' => 'A', 'name' => 'Nama A', 'address' => 'Alamat A']);
        $output = tempnam(sys_get_temp_dir(), 'candidate-template-');

        try {
            $this->assertSame(0, Artisan::call('candidates:export-template', ['--output' => $output]));
            $lines = array_map('str_getcsv', file($output, FILE_IGNORE_NEW_LINES));
            $this->assertSame(['source_code', 'name', 'address', 'latitude', 'longitude', 'coordinate_source', 'kelurahan'], $lines[0]);
            $this->assertSame('2', $lines[1][0]);
            $this->assertSame('', $lines[1][3]);
            $this->assertSame('', $lines[1][4]);
            $this->assertSame('10', $lines[2][0]);
            $this->assertSame('', $lines[2][3]);
            $this->assertSame('', $lines[2][4]);
        } finally {
            @unlink($output);
        }
    }

    public function test_confirm_operational_requires_unique_code_and_verified_coordinates(): void
    {
        $candidate = $this->candidate('30', [
            'latitude' => '-0.9000000', 'longitude' => '100.3500000',
            'coordinate_verification_status' => 'belum_diverifikasi',
        ]);
        $args = ['source_code' => '30', '--by' => 'Petugas', '--source' => 'Surat BPBD', '--capacity' => '25'];
        $this->assertSame(1, Artisan::call('candidates:confirm-operational', $args));
        $this->assertSame('belum_dikonfirmasi', $candidate->fresh()->operational_status);

        $candidate->forceFill(['coordinate_verification_status' => 'terverifikasi'])->save();
        $this->assertSame(0, Artisan::call('candidates:confirm-operational', $args));
        $candidate->refresh();
        $this->assertSame('dikonfirmasi', $candidate->operational_status);
        $this->assertSame(25, $candidate->actual_capacity);
        $this->assertSame('Petugas', $candidate->operational_confirmed_by);
        $this->assertSame('Surat BPBD', $candidate->operational_source);
        $this->assertNotNull($candidate->operational_confirmed_at);
    }

    public function test_confirm_operational_rejects_ambiguous_source_code_and_nonpositive_capacity(): void
    {
        $first = $this->candidate('154', ['coordinate_verification_status' => 'terverifikasi', 'latitude' => '-0.9000000', 'longitude' => '100.3500000']);
        $this->candidate('154', ['name' => 'Kandidat lain', 'coordinate_verification_status' => 'terverifikasi', 'latitude' => '-0.9010000', 'longitude' => '100.3510000']);
        $this->assertSame(1, Artisan::call('candidates:confirm-operational', [
            'source_code' => '154', '--by' => 'Petugas', '--source' => 'Surat', '--capacity' => '10',
        ]));
        $this->assertSame('belum_dikonfirmasi', $first->fresh()->operational_status);

        $single = $this->candidate('31', ['coordinate_verification_status' => 'terverifikasi', 'latitude' => '-0.9000000', 'longitude' => '100.3500000']);
        $this->assertSame(1, Artisan::call('candidates:confirm-operational', [
            'source_code' => '31', '--by' => 'Petugas', '--source' => 'Surat', '--capacity' => '0',
        ]));
        $this->assertSame('belum_dikonfirmasi', $single->fresh()->operational_status);
    }

    /** @param array<string, mixed> $overrides */
    private function candidate(string $sourceCode, array $overrides = []): EvacuationPointCandidate
    {
        return EvacuationPointCandidate::query()->create(array_merge([
            'source_code' => $sourceCode,
            'name' => 'Kandidat '.$sourceCode,
            'location_type' => ctype_alpha($sourceCode) ? 'TEA' : 'TES',
            'sector' => 'A',
            'coordinate_verification_status' => 'belum_diverifikasi',
            'data_verification_status' => 'belum_diverifikasi',
            'operational_status' => 'belum_dikonfirmasi',
        ], $overrides));
    }

    private function csvFile(string $contents): string
    {
        $path = tempnam(sys_get_temp_dir(), 'candidate-coords-');
        file_put_contents($path, $contents);

        return $path;
    }
}
