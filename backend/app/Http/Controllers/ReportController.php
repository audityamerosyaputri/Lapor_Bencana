<?php

namespace App\Http\Controllers;

use App\Enums\ReportStatus as ReportStatusValue;
use App\Enums\ReportPriority;
use App\Models\DisasterCategory;
use App\Models\Report;
use App\Notifications\AdminSystemNotification;
use App\Services\AdminNotificationService;
use App\Services\AuditLogService;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Storage;
use Illuminate\Support\Str;
use Illuminate\Validation\ValidationException;
use Symfony\Component\HttpKernel\Exception\HttpExceptionInterface;
use Throwable;

class ReportController extends Controller
{
    private const SOS_TITLE = 'SOS - Butuh bantuan segera';
    private const SOS_DESCRIPTION = 'SOS satu ketukan. Pengirim membutuhkan bantuan segera. Rincian belum diisi.';

    public function photo(string $filename)
    {
        if (!preg_match('/\A[A-Za-z0-9][A-Za-z0-9._-]*\z/', $filename)) {
            abort(404);
        }

        $path = 'report-photos/' . $filename;
        $disk = Storage::disk('public');
        if (!$disk->exists($path)) {
            abort(404);
        }

        return response()->file($disk->path($path), [
            'Content-Type' => $disk->mimeType($path) ?? 'application/octet-stream',
        ]);
    }

    public function categories(): JsonResponse
    {
        $categories = DisasterCategory::query()
            ->where('is_active', true)
            ->orderBy('name')
            ->get(['id', 'name', 'slug', 'description', 'is_active']);

        return response()->json(['success' => true, 'data' => ['categories' => $categories]]);
    }

    public function store(Request $request, AdminNotificationService $adminNotifications): JsonResponse
    {
        return $this->createReport($request, $adminNotifications, false);
    }

    public function storeSos(Request $request, AdminNotificationService $adminNotifications): JsonResponse
    {
        return $this->createReport($request, $adminNotifications, true);
    }

    private function createReport(
        Request $request,
        AdminNotificationService $adminNotifications,
        bool $isSos,
    ): JsonResponse
    {
        $validated = $request->validate([
            'category_id' => ['required', 'integer', 'exists:disaster_categories,id'],
            'title' => ['required', 'string', 'max:255'],
            'description' => ['required', 'string', 'max:10000'],
            'additional_notes' => ['nullable', 'string'],
            'victim_count' => ['nullable', 'integer', 'min:0'],
            'victim_condition' => ['nullable', 'string', 'max:255'],
            'victim_conditions' => ['nullable', 'array:baik,luka_ringan,luka_sedang,luka_berat,meninggal,belum_diketahui'],
            'victim_conditions.*' => ['integer', 'min:0'],
            'vulnerable_groups' => ['nullable', 'array:anak_anak,bayi_balita,lansia,disabilitas,ibu_hamil'],
            'vulnerable_groups.*' => ['integer', 'min:0'],
            'needs' => ['nullable', 'array', 'max:20'],
            'needs.*' => ['string', 'max:255'],
            'location_address' => ['required', 'string', 'max:1000'],
            'latitude' => ['required', 'numeric', 'between:-90,90'],
            'longitude' => ['required', 'numeric', 'between:-180,180'],
            'incident_date' => ['nullable', 'date'],
            'photos' => ['nullable', 'array', 'max:10'],
            'photos.*' => ['file', 'image', 'mimes:jpg,jpeg,png,webp', 'max:5120'],
        ]);

        if (array_key_exists('victim_conditions', $validated)) {
            $victimCount = $validated['victim_count'] ?? null;
            $conditionTotal = array_sum($validated['victim_conditions']);
            if ($victimCount === null || $conditionTotal !== (int) $victimCount) {
                throw ValidationException::withMessages([
                    'victim_conditions' => ['Jumlah rincian kondisi korban harus sama dengan victim_count.'],
                ]);
            }
        }

        if (!$isSos
            && $validated['title'] === self::SOS_TITLE
            && $validated['description'] === self::SOS_DESCRIPTION) {
            throw ValidationException::withMessages([
                'title' => ['Gunakan mekanisme pengiriman SOS untuk laporan darurat.'],
            ]);
        }

        abort_unless(DisasterCategory::whereKey($validated['category_id'])->where('is_active', true)->exists(), 422, 'Kategori bencana tidak aktif.');

        $storedPaths = [];
        try {
            $report = DB::transaction(function () use ($request, $validated, $isSos, &$storedPaths): Report {
                $report = Report::create([
                    'user_id' => $request->user()->id,
                    'category_id' => $validated['category_id'],
                    'report_number' => 'LBR-' . now()->format('YmdHis') . '-' . Str::upper(Str::random(6)),
                    'title' => $validated['title'],
                    'description' => $validated['description'],
                    'additional_notes' => $validated['additional_notes'] ?? null,
                    'victim_count' => $validated['victim_count'] ?? null,
                    'victim_condition' => $validated['victim_condition'] ?? null,
                    'location_address' => $validated['location_address'],
                    'latitude' => $validated['latitude'],
                    'longitude' => $validated['longitude'],
                    'incident_date' => $validated['incident_date'] ?? null,
                    'status' => 'menunggu',
                    'priority' => $isSos ? ReportPriority::Kritis : ReportPriority::Sedang,
                    'is_sos' => $isSos,
                ]);

                foreach (array_unique($validated['needs'] ?? []) as $need) {
                    if (trim($need) === '') {
                        continue;
                    }
                    $report->aidNeeds()->create(['item_name' => trim($need)]);
                }

                foreach ($validated['victim_conditions'] ?? [] as $condition => $count) {
                    $report->victimConditions()->create([
                        'condition' => $condition,
                        'count' => $count,
                    ]);
                }

                foreach ($validated['vulnerable_groups'] ?? [] as $group => $count) {
                    $report->vulnerableGroups()->create([
                        'group' => $group,
                        'count' => $count,
                    ]);
                }

                foreach ($request->file('photos', []) as $photo) {
                    $path = $photo->store('report-photos', 'public');
                    $storedPaths[] = $path;
                    $report->photos()->create([
                        'photo_path' => $path,
                        'original_name' => $photo->getClientOriginalName(),
                    ]);
                }

                $report->statuses()->create([
                    'status' => 'menunggu',
                    'note' => 'Laporan dibuat.',
                ]);

                return $report;
            });
        } catch (Throwable $exception) {
            foreach ($storedPaths as $path) {
                Storage::disk('public')->delete($path);
            }
            report($exception);
            return response()->json(['success' => false, 'message' => 'Laporan gagal disimpan.'], 500);
        }

        \App\Notifications\ReporterUpdate::deliver($report);
        // The transaction above has committed before any Admin notification is stored.
        $adminNotifications->sendToAdmins(new AdminSystemNotification(
            eventType: 'new_report',
            title: 'Laporan Baru',
            message: 'Ada laporan bencana baru yang perlu ditinjau.',
            reportId: $report->id,
            reportNumber: $report->report_number,
        ));

        return response()->json([
            'success' => true,
            'message' => 'Laporan berhasil dibuat.',
            'data' => ['report' => $this->reportData($report->load(['category', 'photos', 'statuses', 'aidNeeds', 'victimConditions', 'vulnerableGroups']))],
        ], 201);
    }

    public function index(Request $request): JsonResponse
    {
        $reports = Report::with(['category', 'photos', 'aidNeeds', 'victimConditions', 'vulnerableGroups', 'statuses' => fn ($query) => $query->latest()])
            ->where('user_id', $request->user()->id)
            ->latest()
            ->paginate(15);

        return response()->json(['success' => true, 'data' => ['reports' => $reports->through(fn (Report $report) => $this->reportData($report))]]);
    }

    public function publicIndex(): JsonResponse
    {
        $reports = Report::with([
            'category:id,name',
            'photos' => fn ($query) => $query->select(['report_id', 'photo_path']),
            'aidNeeds' => fn ($query) => $query
                ->whereIn('status', ['dibutuhkan', 'diproses'])
                ->select(['report_id', 'item_name', 'status', 'quantity', 'unit']),
        ])
            ->whereIn('status', ['menunggu', 'diverifikasi', 'diproses', 'selesai'])
            ->latest()
            ->paginate(15);

        return response()->json([
            'success' => true,
            'data' => [
                'reports' => $reports->through(fn (Report $report) => $this->publicReportData($report)),
            ],
        ]);
    }

    public function show(Request $request, Report $report): JsonResponse
    {
        abort_unless($report->user_id === $request->user()->id, 404, 'Laporan tidak ditemukan.');
        $report->load(['category', 'photos', 'aidNeeds', 'victimConditions', 'vulnerableGroups', 'statuses' => fn ($query) => $query->latest()]);
        return response()->json(['success' => true, 'data' => ['report' => $this->reportData($report, true)]]);
    }

    public function completeSos(
        Request $request,
        Report $report,
        AdminNotificationService $adminNotifications,
    ): JsonResponse
    {
        abort_unless($report->user_id === $request->user()->id, 404, 'Laporan tidak ditemukan.');
        abort_unless($this->isSosReport($report), 404, 'Laporan SOS tidak ditemukan.');

        $validated = $request->validate([
            'category_id' => ['required', 'integer', 'exists:disaster_categories,id'],
            'victim_condition' => ['required', 'string', 'max:255'],
            'has_victims' => ['required', 'boolean'],
            'victim_count' => ['nullable', 'integer', 'min:0'],
            'victim_conditions' => ['sometimes', 'array:baik,luka_ringan,luka_sedang,luka_berat,meninggal,belum_diketahui'],
            'victim_conditions.*' => ['required', 'integer', 'min:0'],
            'additional_notes' => ['nullable', 'string', 'max:10000'],
            'needs' => ['sometimes', 'array', 'max:20'],
            'needs.*' => ['required', 'string', 'max:255'],
            'photos' => ['sometimes', 'array', 'max:10'],
            'photos.*' => ['file', 'image', 'mimes:jpg,jpeg,png,webp', 'max:5120'],
        ]);

        $hasVictims = filter_var($validated['has_victims'], FILTER_VALIDATE_BOOLEAN);
        $victimCount = $validated['victim_count'] ?? null;
        if ($hasVictims && ($victimCount === null || (int) $victimCount < 1)) {
            throw ValidationException::withMessages([
                'victim_count' => ['Jumlah korban wajib diisi dan minimal satu jika korban ada.'],
            ]);
        }
        if (!$hasVictims && $victimCount !== null && (int) $victimCount !== 0) {
            throw ValidationException::withMessages([
                'victim_count' => ['Jumlah korban harus nol jika tidak ada korban.'],
            ]);
        }

        $storedPaths = [];
        try {
            $updated = DB::transaction(function () use (
                $request,
                $report,
                $validated,
                $hasVictims,
                $victimCount,
                &$storedPaths,
            ): Report {
                $lockedReport = Report::query()->whereKey($report->id)->lockForUpdate()->firstOrFail();
                if ($lockedReport->user_id !== $request->user()->id || !$this->isSosReport($lockedReport)) {
                    throw new \Symfony\Component\HttpKernel\Exception\HttpException(404, 'Laporan SOS tidak ditemukan.');
                }

                if (!DisasterCategory::whereKey($validated['category_id'])->where('is_active', true)->exists()) {
                    throw ValidationException::withMessages([
                        'category_id' => ['Kategori bencana tidak aktif.'],
                    ]);
                }

                $conditionCounts = $validated['victim_conditions'] ?? null;
                if ($conditionCounts !== null) {
                    $conditionTotal = array_sum($conditionCounts);
                    $expectedTotal = $hasVictims ? (int) $victimCount : 0;
                    if ($conditionTotal !== $expectedTotal) {
                        throw ValidationException::withMessages([
                            'victim_conditions' => ['Jumlah kondisi korban harus sama dengan jumlah korban.'],
                        ]);
                    }
                }

                $newPhotos = $request->file('photos', []);
                if ($lockedReport->photos()->count() + count($newPhotos) > 10) {
                    throw ValidationException::withMessages([
                        'photos' => ['Jumlah foto laporan tidak boleh melebihi 10 foto.'],
                    ]);
                }

                $lockedReport->category_id = $validated['category_id'];
                $lockedReport->victim_condition = trim($validated['victim_condition']);
                $lockedReport->victim_count = $hasVictims ? (int) $victimCount : 0;
                if (array_key_exists('additional_notes', $validated)) {
                    $lockedReport->additional_notes = $validated['additional_notes'];
                }
                $lockedReport->save();

                if (!$hasVictims) {
                    $lockedReport->victimConditions()->delete();
                } elseif ($conditionCounts !== null) {
                    $conditionRelation = $lockedReport->victimConditions();
                    if ($conditionCounts === []) {
                        $conditionRelation->delete();
                    } else {
                        $conditionRelation->whereNotIn('condition', array_keys($conditionCounts))->delete();
                        foreach ($conditionCounts as $condition => $count) {
                            $conditionRelation->updateOrCreate(
                                ['condition' => $condition],
                                ['count' => $count],
                            );
                        }
                    }
                }

                foreach (array_unique($validated['needs'] ?? []) as $need) {
                    $itemName = trim($need);
                    if ($itemName === '') continue;
                    $alreadyPresent = $lockedReport->aidNeeds()
                        ->whereRaw('LOWER(item_name) = ?', [mb_strtolower($itemName)])
                        ->exists();
                    if (!$alreadyPresent) {
                        $lockedReport->aidNeeds()->create(['item_name' => $itemName]);
                    }
                }

                foreach ($newPhotos as $photo) {
                    $path = $photo->store('report-photos', 'public');
                    if ($path === false) {
                        throw new \RuntimeException('Foto laporan gagal disimpan.');
                    }
                    $storedPaths[] = $path;
                    $lockedReport->photos()->create([
                        'photo_path' => $path,
                        'original_name' => $photo->getClientOriginalName(),
                    ]);
                }

                return $lockedReport->fresh();
            });
        } catch (Throwable $exception) {
            foreach ($storedPaths as $path) {
                Storage::disk('public')->delete($path);
            }
            if ($exception instanceof ValidationException || $exception instanceof HttpExceptionInterface) {
                throw $exception;
            }
            report($exception);
            return response()->json(['success' => false, 'message' => 'Informasi SOS gagal disimpan.'], 500);
        }

        $adminNotifications->sendToAdmins(new AdminSystemNotification(
            eventType: 'sos_details_completed',
            title: 'Informasi SOS Dilengkapi',
            message: 'Pengguna telah melengkapi informasi pada laporan SOS.',
            reportId: $updated->id,
            reportNumber: $updated->report_number,
        ));

        $updated->load(['category', 'photos', 'aidNeeds', 'victimConditions', 'vulnerableGroups', 'statuses' => fn ($query) => $query->latest()]);
        return response()->json([
            'success' => true,
            'message' => 'Informasi SOS berhasil dilengkapi.',
            'data' => ['report' => $this->reportData($updated, true)],
        ]);
    }

    private function isSosReport(Report $report): bool
    {
        return $report->is_sos === true
            || ($report->title === self::SOS_TITLE && $report->description === self::SOS_DESCRIPTION);
    }

    public function adminIndex(): JsonResponse
    {
        $reports = Report::with(['category', 'user:id,name,email,phone', 'photos', 'aidNeeds', 'victimConditions', 'vulnerableGroups', 'statuses' => fn ($query) => $query->latest()])
            ->latest()->paginate(15);
        return response()->json(['success' => true, 'data' => ['reports' => $reports->through(fn (Report $report) => $this->reportData($report, false, true, true))]]);
    }

    public function adminShow(Report $report): JsonResponse
    {
        $report->load(['category', 'user:id,name,email,phone', 'photos', 'aidNeeds', 'victimConditions', 'vulnerableGroups', 'statuses' => fn ($query) => $query->latest()]);
        return response()->json(['success' => true, 'data' => ['report' => $this->reportData($report, true, true, true)]]);
    }

    public function updatePriority(Request $request, Report $report, AuditLogService $auditLogs): JsonResponse
    {
        $validated = $request->validate([
            'priority' => ['required', 'string', 'in:' . implode(',', ReportPriority::values())],
        ]);

        $oldPriority = $report->priority?->value;
        $newPriority = ReportPriority::from($validated['priority']);
        DB::transaction(function () use ($request, $report, $auditLogs, $oldPriority, $newPriority): void {
            $report->priority = $newPriority;
            $report->save();
            if ($oldPriority !== $newPriority->value) {
                $auditLogs->record(
                    $request->user(),
                    'report.priority_changed',
                    $report,
                    'Admin mengubah prioritas laporan.',
                    ['priority' => $oldPriority],
                    ['priority' => $newPriority->value],
                );
            }
        });

        return response()->json([
            'success' => true,
            'message' => 'Prioritas laporan berhasil diperbarui.',
            'data' => [
                'report_id' => $report->id,
                'priority' => $report->priority->value,
            ],
        ]);
    }

    public function updateStatus(Request $request, Report $report, AuditLogService $auditLogs): JsonResponse
    {
        $validated = $request->validate([
            'status' => ['required', 'string', 'in:' . implode(',', ReportStatusValue::values())],
            'note' => ['nullable', 'string', 'max:2000', 'required_if:status,ditolak'],
        ]);

        $nextStatus = ReportStatusValue::from($validated['status']);
        $change = DB::transaction(function () use ($request, $report, $nextStatus, $validated, $auditLogs): array {
            $lockedReport = Report::query()->whereKey($report->id)->lockForUpdate()->firstOrFail();
            $currentStatus = ReportStatusValue::tryFrom($lockedReport->status);
            if ($currentStatus === null || !$currentStatus->canTransitionTo($nextStatus)) {
                abort(422, "Transisi status {$lockedReport->status} ke {$nextStatus->value} tidak diizinkan.");
            }

            $previousStatus = $lockedReport->status;
            $lockedReport->status = $nextStatus->value;
            if ($nextStatus === ReportStatusValue::Diverifikasi && $lockedReport->verified_by === null) {
                $lockedReport->verified_by = $request->user()->id;
                $lockedReport->verified_at = now();
            }
            $lockedReport->save();
            $history = $lockedReport->statuses()->create([
                'status' => $nextStatus->value,
                'changed_by' => $request->user()->id,
                'note' => $validated['note'] ?? null,
            ]);
            $auditLogs->record(
                $request->user(),
                'report.status_changed',
                $lockedReport,
                'Admin mengubah status laporan.',
                ['status' => $previousStatus],
                ['status' => $nextStatus->value, 'note' => $validated['note'] ?? null],
            );

            return [$lockedReport->fresh(), $history->load('changedBy:id,name') , $previousStatus];
        });

        \App\Notifications\ReporterUpdate::deliver($change[0]);
        return response()->json([
            'success' => true,
            'message' => 'Status laporan berhasil diperbarui.',
            'data' => [
                'report_id' => $change[0]->id,
                'previous_status' => $change[2],
                'status' => $change[0]->status,
                'changed_at' => $change[1]->created_at,
                'changed_by' => $change[1]->changedBy,
            ],
        ]);
    }

    public function statuses(Request $request, Report $report): JsonResponse
    {
        if ($request->user()->role?->slug !== 'admin_petugas') {
            abort_unless($report->user_id === $request->user()->id, 404, 'Laporan tidak ditemukan.');
        }
        $statuses = $report->statuses()->with('changedBy:id,name')->oldest()->get();
        return response()->json(['success' => true, 'data' => ['statuses' => $statuses]]);
    }

    private function reportData(
        Report $report,
        bool $history = false,
        bool $includeOwner = false,
        bool $includePriority = false,
    ): array
    {
        $data = [
            'id' => $report->id,
            'report_number' => $report->report_number,
            'title' => $report->title,
            'description' => $report->description,
            'additional_notes' => $report->additional_notes,
            'victim_count' => $report->victim_count,
            'victim_condition' => $report->victim_condition,
            'victim_conditions' => $report->victimConditions
                ->sortBy(fn ($item) => array_search($item->condition, [
                    'baik', 'luka_ringan', 'luka_sedang', 'luka_berat', 'meninggal', 'belum_diketahui',
                ], true))
                ->values()
                ->map(fn ($item) => [
                    'id' => $item->id,
                    'condition' => $item->condition,
                    'count' => $item->count,
                ]),
            'vulnerable_groups' => $report->vulnerableGroups
                ->sortBy(fn ($item) => array_search($item->group, [
                    'anak_anak', 'bayi_balita', 'lansia', 'disabilitas', 'ibu_hamil',
                ], true))
                ->values()
                ->map(fn ($item) => [
                    'id' => $item->id,
                    'group' => $item->group,
                    'count' => $item->count,
                ]),
            'location_address' => $report->location_address,
            'latitude' => $report->latitude,
            'longitude' => $report->longitude,
            'incident_date' => $report->incident_date,
            'created_at' => $report->created_at,
            'status' => $report->status,
            'priority' => $report->priority?->value,
            'category' => $report->category,
            'photos' => $report->photos->map(fn ($photo) => [
                'id' => $photo->id,
                'original_name' => $photo->original_name,
                'path' => $photo->photo_path,
                'url' => url('/api/report-photos/' . rawurlencode(basename($photo->photo_path))),
            ])->values(),
            'latest_status' => $report->statuses->first(),
            'needs' => $report->aidNeeds->map(fn ($need) => [
                'id' => $need->id,
                'item_name' => $need->item_name,
                'description' => $need->description,
                'quantity' => $need->quantity,
                'unit' => $need->unit,
                'status' => $need->status,
            ])->values(),
        ];
        if ($history) {
            $data['status_history'] = $report->statuses;
        }
        if ($includeOwner) {
            $data['owner'] = $report->user;
        }
        return $data;
    }

    private function publicReportData(Report $report): array
    {
        return [
            'id' => $report->id,
            'victim_count' => $report->victim_count,
            'location_address' => $report->location_address,
            'latitude' => $report->latitude,
            'longitude' => $report->longitude,
            'created_at' => $report->created_at,
            'status' => $report->status,
            'category' => ['name' => $report->category?->name],
            'photos' => $report->photos->map(fn ($photo) => [
                'url' => url('/api/report-photos/' . rawurlencode(basename($photo->photo_path))),
            ])->values(),
            'needs' => $report->aidNeeds->map(fn ($need) => [
                'item_name' => $need->item_name,
                'status' => $need->status,
                'quantity' => $need->quantity,
                'unit' => $need->unit,
            ])->values(),
        ];
    }
}
