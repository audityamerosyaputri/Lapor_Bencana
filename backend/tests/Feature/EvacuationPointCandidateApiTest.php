<?php

namespace Tests\Feature;

use App\Models\EvacuationPointCandidate;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Tests\TestCase;

class EvacuationPointCandidateApiTest extends TestCase
{
    use RefreshDatabase;

    public function test_candidate_list_is_public_and_paginated(): void
    {
        foreach (range(1, 17) as $number) {
            $this->candidate(['source_code' => (string) $number]);
        }

        $this->getJson('/api/evacuation-point-candidates')
            ->assertOk()
            ->assertJsonPath('success', true)
            ->assertJsonPath('data.candidates.current_page', 1)
            ->assertJsonPath('data.candidates.per_page', 15)
            ->assertJsonPath('data.candidates.total', 17)
            ->assertJsonCount(15, 'data.candidates.data');

        $this->getJson('/api/evacuation-point-candidates?per_page=10&page=2')
            ->assertOk()
            ->assertJsonPath('data.candidates.current_page', 2)
            ->assertJsonPath('data.candidates.last_page', 2)
            ->assertJsonCount(7, 'data.candidates.data');
    }

    public function test_candidate_detail_returns_nullable_fields_as_null(): void
    {
        $candidate = $this->candidate([
            'source_code' => 'A1',
            'location_type' => 'TEA',
            'sector' => 'A',
            'zone' => '1',
            'recommended_capacity' => 123,
            'latitude' => null,
            'longitude' => null,
            'actual_capacity' => null,
            'source_status' => null,
            'address' => null,
        ]);

        $this->getJson('/api/evacuation-point-candidates/'.$candidate->id)
            ->assertOk()
            ->assertJsonPath('success', true)
            ->assertJsonPath('data.candidate.id', $candidate->id)
            ->assertJsonPath('data.candidate.location_type', 'TEA')
            ->assertJsonPath('data.candidate.recommended_capacity', 123)
            ->assertJsonPath('data.candidate.latitude', null)
            ->assertJsonPath('data.candidate.longitude', null)
            ->assertJsonPath('data.candidate.actual_capacity', null)
            ->assertJsonPath('data.candidate.source_status', null)
            ->assertJsonPath('data.candidate.address', null);
    }

    public function test_candidate_type_filters_support_tes_and_tea(): void
    {
        $tes = $this->candidate(['location_type' => 'TES']);
        $this->candidate(['location_type' => 'TEA', 'source_code' => 'A1']);

        $this->getJson('/api/evacuation-point-candidates?type=TES')
            ->assertOk()
            ->assertJsonPath('data.candidates.total', 1)
            ->assertJsonPath('data.candidates.data.0.id', $tes->id);

        $this->getJson('/api/evacuation-point-candidates?type=TEA')
            ->assertOk()
            ->assertJsonPath('data.candidates.total', 1)
            ->assertJsonPath('data.candidates.data.0.location_type', 'TEA');
    }

    public function test_sector_zone_and_status_filters_can_be_combined(): void
    {
        $matching = $this->candidate([
            'sector' => 'E',
            'zone' => '59',
            'coordinate_verification_status' => 'belum_diverifikasi',
            'data_verification_status' => 'belum_diverifikasi',
            'operational_status' => 'belum_dikonfirmasi',
        ]);
        $this->candidate(['sector' => 'A', 'zone' => '1', 'source_code' => 'other']);

        $this->getJson('/api/evacuation-point-candidates?sector=E&zone=59&coordinate_status=belum_diverifikasi&data_status=belum_diverifikasi&operational_status=belum_dikonfirmasi')
            ->assertOk()
            ->assertJsonPath('data.candidates.total', 1)
            ->assertJsonPath('data.candidates.data.0.id', $matching->id);
    }

    public function test_candidate_id_that_does_not_exist_returns_404(): void
    {
        $this->getJson('/api/evacuation-point-candidates/999999')->assertNotFound();
    }

    public function test_invalid_type_and_sector_filters_are_rejected(): void
    {
        $this->getJson('/api/evacuation-point-candidates?type=OTHER')->assertUnprocessable();
        $this->getJson('/api/evacuation-point-candidates?sector=Z')->assertUnprocessable();
    }

    /** @param array<string, mixed> $overrides */
    private function candidate(array $overrides = []): EvacuationPointCandidate
    {
        return EvacuationPointCandidate::create(array_merge([
            'source_code' => '1',
            'name' => 'Lokasi Kandidat',
            'location_type' => 'TES',
            'sector' => 'A',
            'zone' => '1',
            'coordinate_verification_status' => 'belum_diverifikasi',
            'data_verification_status' => 'belum_diverifikasi',
            'operational_status' => 'belum_dikonfirmasi',
        ], $overrides));
    }
}
