<?php

namespace App\Http\Controllers;

use App\Models\Report;
use App\Models\ReportComment;
use App\Notifications\AdminSystemNotification;
use App\Services\AdminNotificationService;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;

class ReportCommentController extends Controller
{
    public function index(Request $request, Report $report): JsonResponse
    {
        $this->authorizeReport($request, $report);
        $comments = $report->comments()
            ->with('user.role')
            ->oldest('created_at')
            ->paginate(20);

        return response()->json([
            'success' => true,
            'data' => ['comments' => $comments->through(fn (ReportComment $comment) => $this->commentData($comment))],
        ]);
    }

    public function store(
        Request $request,
        Report $report,
        AdminNotificationService $adminNotifications,
    ): JsonResponse
    {
        $this->authorizeReport($request, $report);
        $validated = $this->validatedComment($request);
        $comment = $report->comments()->create([
            'user_id' => $request->user()->id,
            'comment' => trim($validated['comment']),
        ]);

        if ($request->user()->role?->slug === 'masyarakat') {
            $adminNotifications->sendToAdmins(new AdminSystemNotification(
                eventType: 'new_comment',
                title: 'Komentar Baru',
                message: 'Ada komentar baru pada laporan yang perlu ditinjau.',
                reportId: $report->id,
                reportNumber: $report->report_number,
            ));
        }

        return response()->json([
            'success' => true,
            'message' => 'Komentar berhasil ditambahkan.',
            'data' => ['comment' => $this->commentData($comment->load('user.role'))],
        ], 201);
    }

    public function update(Request $request, Report $report, ReportComment $comment): JsonResponse
    {
        $this->ensureCommentBelongsToReport($report, $comment);
        $this->authorizeComment($request, $comment);
        $validated = $this->validatedComment($request);
        $comment->update(['comment' => trim($validated['comment'])]);

        return response()->json([
            'success' => true,
            'message' => 'Komentar berhasil diperbarui.',
            'data' => ['comment' => $this->commentData($comment->fresh()->load('user.role'))],
        ]);
    }

    public function destroy(Request $request, Report $report, ReportComment $comment): JsonResponse
    {
        $this->ensureCommentBelongsToReport($report, $comment);
        $this->authorizeComment($request, $comment);
        $comment->delete();

        return response()->json(['success' => true, 'message' => 'Komentar berhasil dihapus secara permanen.']);
    }

    private function validatedComment(Request $request): array
    {
        return $request->validate([
            'comment' => ['required', 'string', 'max:5000', 'not_regex:/^\s*$/u'],
        ]);
    }

    private function authorizeReport(Request $request, Report $report): void
    {
        if ($request->user()->role?->slug === 'admin_petugas') {
            return;
        }
        abort_unless($request->user()->role?->slug === 'masyarakat', 403, 'Role tidak memiliki akses komentar.');
        abort_unless($report->user_id === $request->user()->id, 403, 'Anda tidak memiliki akses ke komentar laporan ini.');
    }

    private function authorizeComment(Request $request, ReportComment $comment): void
    {
        if ($request->user()->role?->slug === 'admin_petugas') {
            return;
        }
        abort_unless($comment->user_id === $request->user()->id, 403, 'Anda bukan penulis komentar ini.');
    }

    private function ensureCommentBelongsToReport(Report $report, ReportComment $comment): void
    {
        abort_unless($comment->report_id === $report->id, 404, 'Komentar tidak ditemukan pada laporan ini.');
    }

    private function commentData(ReportComment $comment): array
    {
        return [
            'id' => $comment->id,
            'report_id' => $comment->report_id,
            'comment' => $comment->comment,
            'created_at' => $comment->created_at,
            'updated_at' => $comment->updated_at,
            'user' => [
                'id' => $comment->user->id,
                'name' => $comment->user->name,
                'role' => ['slug' => $comment->user->role?->slug],
            ],
        ];
    }
}
