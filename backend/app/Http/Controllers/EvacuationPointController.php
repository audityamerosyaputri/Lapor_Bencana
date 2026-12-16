<?php

namespace App\Http\Controllers;

use App\Models\EvacuationPoint;
use App\Services\AuditLogService;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\DB;

class EvacuationPointController extends Controller
{
    public function index(Request $request, bool $includeContactPhone = false): JsonResponse
    {
        $validated = $request->validate([
            'search' => ['nullable', 'string', 'max:255'],
            'is_active' => ['nullable', 'boolean'],
            'latitude' => ['nullable', 'numeric', 'between:-90,90'],
            'longitude' => ['nullable', 'numeric', 'between:-180,180'],
            'radius' => ['nullable', 'numeric', 'gt:0', 'max:20000'],
            'per_page' => ['nullable', 'integer', 'min:1', 'max:100'],
        ]);
        if (isset($validated['radius']) && (!isset($validated['latitude']) || !isset($validated['longitude']))) {
            abort(422, 'Latitude dan longitude wajib diisi jika radius digunakan.');
        }

        $query = EvacuationPoint::query();
        $isAdmin = $request->user()?->role?->slug === 'admin_petugas';
        $includeInactive = $request->boolean('include_inactive');
        if (!$isAdmin || !$includeInactive && !array_key_exists('is_active', $validated)) {
            $query->where('is_active', true);
        } elseif (array_key_exists('is_active', $validated)) {
            $query->where('is_active', $validated['is_active']);
        }
        if (!empty($validated['search'])) {
            $search = $validated['search'];
            $query->where(fn ($builder) => $builder->where('name', 'like', "%{$search}%")->orWhere('address', 'like', "%{$search}%"));
        }

        if (isset($validated['radius'])) {
            $latitude = (float) $validated['latitude'];
            $longitude = (float) $validated['longitude'];
            $radius = (float) $validated['radius'];
            $haversine = '(POWER(SIN(RADIANS(latitude - ?) / 2), 2) + COS(RADIANS(?)) * COS(RADIANS(latitude)) * POWER(SIN(RADIANS(longitude - ?) / 2), 2))';
            $query->whereRaw(
                "{$haversine} <= POWER(SIN(? / (2 * 6371)), 2)",
                [$latitude, $latitude, $longitude, $radius],
            );
        }
        $perPage = (int) ($validated['per_page'] ?? 15);
        $paginator = $query->orderBy('name')->paginate($perPage);

        return response()->json(['success' => true, 'data' => ['evacuation_points' => $paginator->through(fn (EvacuationPoint $point) => $this->pointData($point, $includeContactPhone))]]);
    }

    public function show(Request $request, EvacuationPoint $evacuationPoint): JsonResponse
    {
        if (!$evacuationPoint->is_active && $request->user()?->role?->slug !== 'admin_petugas') {
            abort(404, 'Titik evakuasi tidak ditemukan.');
        }
        return response()->json(['success' => true, 'data' => ['evacuation_point' => $this->pointData($evacuationPoint)]]);
    }

    public function store(Request $request, AuditLogService $auditLogs): JsonResponse
    {
        $validated = $this->validatedPoint($request);
        $point = DB::transaction(function () use ($request, $validated, $auditLogs): EvacuationPoint {
            $point = EvacuationPoint::create($validated);
            $auditLogs->record($request->user(), 'evacuation_point.created', $point, 'Admin menambahkan titik evakuasi.', null, $point->only([
                'name', 'description', 'address', 'latitude', 'longitude', 'capacity', 'current_occupancy',
                'contact_person', 'contact_phone', 'is_active',
            ]));
            return $point;
        });
        return response()->json(['success' => true, 'message' => 'Titik evakuasi berhasil dibuat.', 'data' => ['evacuation_point' => $this->pointData($point, true)]], 201);
    }

    public function adminIndex(Request $request): JsonResponse
    {
        $request->merge(['include_inactive' => true]);
        return $this->index($request, true);
    }

    public function adminShow(EvacuationPoint $evacuationPoint): JsonResponse
    {
        return response()->json(['success' => true, 'data' => ['evacuation_point' => $this->pointData($evacuationPoint, true)]]);
    }

    public function update(Request $request, EvacuationPoint $evacuationPoint, AuditLogService $auditLogs): JsonResponse
    {
        $validated = $this->validatedPoint($request, true);
        $updated = DB::transaction(function () use ($request, $evacuationPoint, $validated, $auditLogs): EvacuationPoint {
            $oldValues = $evacuationPoint->only(array_keys($validated));
            $evacuationPoint->update($validated);
            $evacuationPoint->refresh();
            $newValues = $evacuationPoint->only(array_keys($validated));
            if ($oldValues !== $newValues) {
                $auditLogs->record($request->user(), 'evacuation_point.updated', $evacuationPoint, 'Admin memperbarui titik evakuasi.', $oldValues, $newValues);
            }
            return $evacuationPoint;
        });
        return response()->json(['success' => true, 'message' => 'Titik evakuasi berhasil diperbarui.', 'data' => ['evacuation_point' => $this->pointData($updated, true)]]);
    }

    public function updateStatus(Request $request, EvacuationPoint $evacuationPoint, AuditLogService $auditLogs): JsonResponse
    {
        $validated = $request->validate(['is_active' => ['required', 'boolean']]);
        $updated = DB::transaction(function () use ($request, $evacuationPoint, $validated, $auditLogs): EvacuationPoint {
            $previous = (bool) $evacuationPoint->is_active;
            $evacuationPoint->update(['is_active' => $validated['is_active']]);
            $evacuationPoint->refresh();
            $current = (bool) $evacuationPoint->is_active;
            if ($previous !== $current) {
                $auditLogs->record($request->user(), $current ? 'evacuation_point.activated' : 'evacuation_point.deactivated', $evacuationPoint, $current ? 'Admin mengaktifkan titik evakuasi.' : 'Admin menonaktifkan titik evakuasi.', ['is_active' => $previous], ['is_active' => $current]);
            }
            return $evacuationPoint;
        });
        return response()->json(['success' => true, 'message' => 'Status titik evakuasi berhasil diperbarui.', 'data' => ['evacuation_point' => $this->pointData($updated, true)]]);
    }

    private function validatedPoint(Request $request, bool $partial = false): array
    {
        $rules = [
            'name' => [$partial ? 'sometimes' : 'required', 'string', 'max:255'],
            'description' => ['nullable', 'string'], 'address' => [$partial ? 'sometimes' : 'required', 'string'],
            'latitude' => [$partial ? 'sometimes' : 'required', 'numeric', 'between:-90,90'],
            'longitude' => [$partial ? 'sometimes' : 'required', 'numeric', 'between:-180,180'],
            'capacity' => ['nullable', 'integer', 'min:0'], 'current_occupancy' => [$partial ? 'sometimes' : 'nullable', 'integer', 'min:0'],
            'contact_person' => ['nullable', 'string', 'max:255'], 'contact_phone' => ['nullable', 'string', 'max:30'],
            'is_active' => ['sometimes', 'boolean'],
        ];
        $validated = $request->validate($rules);
        $capacity = $validated['capacity'] ?? null;
        $occupancy = $validated['current_occupancy'] ?? null;
        if ($partial && $request->route('evacuationPoint')) {
            $existing = $request->route('evacuationPoint');
            $capacity ??= $existing->capacity;
            $occupancy ??= $existing->current_occupancy;
        }
        if ($occupancy !== null && $capacity !== null && $occupancy > $capacity) {
            abort(422, 'Current occupancy tidak boleh melebihi kapasitas.');
        }
        return $validated;
    }

    private function pointData(EvacuationPoint $point, bool $includeContactPhone = false): array
    {
        $data = ['id' => $point->id, 'name' => $point->name, 'description' => $point->description, 'address' => $point->address, 'latitude' => $point->latitude, 'longitude' => $point->longitude, 'capacity' => $point->capacity, 'current_occupancy' => $point->current_occupancy, 'contact_person' => $point->contact_person, 'is_active' => $point->is_active];
        if ($includeContactPhone) {
            $data['contact_phone'] = $point->contact_phone;
        }
        return $data;
    }
}
