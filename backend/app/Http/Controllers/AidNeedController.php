<?php

namespace App\Http\Controllers;

use App\Enums\AidNeedStatus;
use App\Models\AidNeed;
use App\Models\Report;
use App\Services\AuditLogService;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\DB;

class AidNeedController extends Controller
{
    public function index(Request $request, Report $report): JsonResponse
    {
        $this->authorizeReport($request, $report);
        $needs = $report->aidNeeds()->oldest()->paginate(20);
        return response()->json(['success' => true, 'data' => ['aid_needs' => $needs]]);
    }

    public function adminIndex(Report $report): JsonResponse
    {
        return response()->json(['success' => true, 'data' => ['aid_needs' => $report->aidNeeds()->oldest()->paginate(20)]]);
    }

    public function store(Request $request, Report $report, AuditLogService $auditLogs): JsonResponse
    {
        $validated = $this->validatedNeed($request);
        $need = DB::transaction(function () use ($request, $report, $validated, $auditLogs): AidNeed {
            $need = $report->aidNeeds()->create($validated);
            $auditLogs->record($request->user(), 'aid_need.created', $need, 'Admin menambahkan kebutuhan bantuan.', null, $need->only([
                'report_id', 'item_name', 'description', 'quantity', 'unit', 'status',
            ]));
            return $need;
        });
        return response()->json(['success' => true, 'message' => 'Kebutuhan bantuan berhasil dibuat.', 'data' => ['aid_need' => $need]], 201);
    }

    public function update(Request $request, Report $report, AidNeed $aidNeed, AuditLogService $auditLogs): JsonResponse
    {
        $this->ensureBelongsToReport($report, $aidNeed);
        $validated = $this->validatedNeed($request, true);
        $updated = DB::transaction(function () use ($request, $aidNeed, $validated, $auditLogs): AidNeed {
            $fields = array_keys($validated);
            $oldValues = $aidNeed->only($fields);
            $aidNeed->update($validated);
            $aidNeed->refresh();
            $newValues = $aidNeed->only($fields);
            if ($oldValues !== $newValues) {
                $auditLogs->record($request->user(), 'aid_need.updated', $aidNeed, 'Admin memperbarui kebutuhan bantuan.', $oldValues, $newValues);
            }
            return $aidNeed;
        });
        return response()->json(['success' => true, 'message' => 'Kebutuhan bantuan berhasil diperbarui.', 'data' => ['aid_need' => $updated]]);
    }

    public function updateStatus(Request $request, Report $report, AidNeed $aidNeed, AuditLogService $auditLogs): JsonResponse
    {
        $this->ensureBelongsToReport($report, $aidNeed);
        $validated = $request->validate(['status' => ['required', 'string', 'in:' . implode(',', AidNeedStatus::values())]]);
        $current = AidNeedStatus::tryFrom($aidNeed->status);
        $next = AidNeedStatus::from($validated['status']);
        abort_if($current === null || !$current->canTransitionTo($next), 422, "Transisi status {$aidNeed->status} ke {$next->value} tidak diizinkan.");
        $updated = DB::transaction(function () use ($request, $aidNeed, $next, $auditLogs): AidNeed {
            $previous = $aidNeed->status;
            $aidNeed->update(['status' => $next->value]);
            $aidNeed->refresh();
            if ($previous !== $aidNeed->status) {
                $auditLogs->record($request->user(), 'aid_need.status_changed', $aidNeed, 'Admin mengubah status kebutuhan bantuan.', ['status' => $previous], ['status' => $aidNeed->status]);
            }
            return $aidNeed;
        });
        return response()->json(['success' => true, 'message' => 'Status kebutuhan bantuan berhasil diperbarui.', 'data' => ['aid_need' => $updated]]);
    }

    public function destroy(Request $request, Report $report, AidNeed $aidNeed, AuditLogService $auditLogs): JsonResponse
    {
        $this->ensureBelongsToReport($report, $aidNeed);
        DB::transaction(function () use ($request, $report, $aidNeed, $auditLogs): void {
            $oldValues = $aidNeed->only(['report_id', 'item_name', 'description', 'quantity', 'unit', 'status']);
            $aidNeed->delete();
            $auditLogs->record($request->user(), 'aid_need.deleted', $aidNeed, 'Admin menghapus kebutuhan bantuan dari laporan ' . $report->report_number . '.', $oldValues);
        });
        return response()->json(['success' => true, 'message' => 'Kebutuhan bantuan berhasil dihapus.']);
    }

    private function validatedNeed(Request $request, bool $partial = false): array
    {
        return $request->validate([
            'item_name' => [$partial ? 'sometimes' : 'required', 'string', 'max:255'],
            'description' => ['nullable', 'string'],
            'quantity' => ['nullable', 'integer', 'min:0'],
            'unit' => ['nullable', 'string', 'max:255'],
        ]);
    }

    private function authorizeReport(Request $request, Report $report): void
    {
        if ($request->user()->role?->slug === 'admin_petugas') return;
        abort_unless($request->user()->role?->slug === 'masyarakat', 403);
        abort_unless($request->user()->id === $report->user_id, 403, 'Anda tidak memiliki akses ke laporan ini.');
    }

    private function ensureBelongsToReport(Report $report, AidNeed $aidNeed): void
    {
        abort_unless($aidNeed->report_id === $report->id, 404, 'Kebutuhan bantuan tidak ditemukan pada laporan ini.');
    }
}
