<?php

namespace App\Http\Controllers;

use App\Models\EvacuationPointCandidate;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;

class EvacuationPointCandidateController extends Controller
{
    public function index(Request $request): JsonResponse
    {
        $filters = $request->validate([
            'type' => ['sometimes', 'string', 'in:TES,TEA'],
            'sector' => ['sometimes', 'string', 'in:A,B,C,D,E,F,G,H,I'],
            'zone' => ['sometimes', 'string', 'max:32'],
            'coordinate_status' => ['sometimes', 'string', 'max:32'],
            'data_status' => ['sometimes', 'string', 'max:32'],
            'operational_status' => ['sometimes', 'string', 'max:32'],
            'per_page' => ['sometimes', 'integer', 'min:1', 'max:100'],
        ]);

        $query = EvacuationPointCandidate::query();

        foreach ([
            'type' => 'location_type',
            'sector' => 'sector',
            'zone' => 'zone',
            'coordinate_status' => 'coordinate_verification_status',
            'data_status' => 'data_verification_status',
            'operational_status' => 'operational_status',
        ] as $filter => $column) {
            if (array_key_exists($filter, $filters)) {
                $query->where($column, $filters[$filter]);
            }
        }

        $candidates = $query
            ->orderBy('location_type')
            ->orderBy('sector')
            ->orderBy('source_code')
            ->orderBy('id')
            ->paginate($filters['per_page'] ?? 15)
            ->through(fn (EvacuationPointCandidate $candidate): array => $this->candidateData($candidate));

        return response()->json([
            'success' => true,
            'data' => ['candidates' => $candidates],
        ]);
    }

    public function show(int $candidate): JsonResponse
    {
        $record = EvacuationPointCandidate::query()->findOrFail($candidate);

        return response()->json([
            'success' => true,
            'data' => ['candidate' => $this->candidateData($record)],
        ]);
    }

    /** @return array<string, mixed> */
    private function candidateData(EvacuationPointCandidate $candidate): array
    {
        return [
            'id' => $candidate->id,
            'source_code' => $candidate->source_code,
            'name' => $candidate->name,
            'location_type' => $candidate->location_type,
            'sector' => $candidate->sector,
            'zone' => $candidate->zone,
            'source_status' => $candidate->source_status,
            'address' => $candidate->address,
            'latitude' => $candidate->latitude,
            'longitude' => $candidate->longitude,
            'recommended_capacity' => $candidate->recommended_capacity,
            'actual_capacity' => $candidate->actual_capacity,
            'coordinate_verification_status' => $candidate->coordinate_verification_status,
            'data_verification_status' => $candidate->data_verification_status,
            'operational_status' => $candidate->operational_status,
            'source_document' => $candidate->source_document,
            'source_page' => $candidate->source_page,
            'notes' => $candidate->notes,
        ];
    }
}
