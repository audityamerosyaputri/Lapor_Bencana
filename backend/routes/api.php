<?php

use Illuminate\Http\Request;
use Illuminate\Support\Facades\Route;
use App\Http\Controllers\AuthController;
use App\Http\Controllers\ReportController;
use App\Http\Controllers\ReportCommentController;
use App\Http\Controllers\EvacuationPointController;
use App\Http\Controllers\EvacuationPointCandidateController;
use App\Http\Controllers\AidNeedController;
use App\Http\Controllers\AdminUserController;
use App\Http\Controllers\AdminNotificationController;
use App\Http\Controllers\AdminAuditLogController;

Route::get('/health', function () {
    return response()->json([
        'success' => true,
        'message' => 'Lapor Bencana API is running',
    ]);
});

Route::post('/register', [AuthController::class, 'register']);
Route::post('/login', [AuthController::class, 'login'])->middleware('throttle:login');
Route::get('/disaster-categories', [ReportController::class, 'categories']);
Route::get('/report-photos/{filename}', [ReportController::class, 'photo'])
    ->where('filename', '[A-Za-z0-9][A-Za-z0-9._-]*');
Route::get('/evacuation-points', [EvacuationPointController::class, 'index']);
Route::get('/evacuation-points/{evacuationPoint}', [EvacuationPointController::class, 'show']);
Route::get('/evacuation-point-candidates', [EvacuationPointCandidateController::class, 'index']);
Route::get('/evacuation-point-candidates/{candidate}', [EvacuationPointCandidateController::class, 'show']);
Route::get('/public-reports', [ReportController::class, 'publicIndex']);

Route::middleware('auth:sanctum')->group(function () {
    Route::post('/logout', [AuthController::class, 'logout']);
    Route::get('/user', [AuthController::class, 'user']);
    Route::put('/profile', [AuthController::class, 'updateProfile']);
    Route::put('/profile/password', [AuthController::class, 'updatePassword']);
    Route::get('/admin/ping', fn () => response()->json(['success' => true]))->middleware('role:admin_petugas');
    Route::middleware('role:masyarakat')->group(function () {
        Route::prefix('notifications')->controller(\App\Http\Controllers\ReporterInboxController::class)->group(function () {
            Route::get('/', 'index');
            Route::get('/unread-count', 'unread');
            Route::patch('/read-all', 'readAll');
            Route::patch('/{id}/read', 'read')->whereUuid('id');
        });
        Route::post('/reports/sos', [ReportController::class, 'storeSos']);
        Route::post('/reports', [ReportController::class, 'store']);
        Route::get('/reports', [ReportController::class, 'index']);
        Route::get('/reports/{report}', [ReportController::class, 'show']);
        Route::post('/reports/{report}/sos-details', [ReportController::class, 'completeSos']);
    });
    Route::middleware('role:admin_petugas')->group(function () {
        Route::get('/admin/audit-logs', [AdminAuditLogController::class, 'index']);
        Route::prefix('/admin/users')->group(function () {
            Route::get('/', [AdminUserController::class, 'index']);
            Route::get('/{user}', [AdminUserController::class, 'show']);
            Route::put('/{user}', [AdminUserController::class, 'update']);
            Route::patch('/{user}/status', [AdminUserController::class, 'updateStatus']);
            Route::put('/{user}/password', [AdminUserController::class, 'resetPassword']);
        });
        Route::prefix('/admin/notifications')->controller(AdminNotificationController::class)->group(function () {
            Route::get('/', 'index');
            Route::get('/unread-count', 'unreadCount');
            Route::patch('/read-all', 'markAllRead');
            Route::patch('/{notification}/read', 'markRead');
        });
        Route::get('/admin/reports', [ReportController::class, 'adminIndex']);
        Route::get('/admin/reports/{report}', [ReportController::class, 'adminShow']);
        Route::patch('/admin/reports/{report}/priority', [ReportController::class, 'updatePriority']);
        Route::put('/admin/reports/{report}/status', [ReportController::class, 'updateStatus']);
        Route::get('/admin/reports/{report}/statuses', [ReportController::class, 'statuses']);
    });
    Route::get('/reports/{report}/statuses', [ReportController::class, 'statuses'])->middleware('role:masyarakat');
    Route::get('/reports/{report}/comments', [ReportCommentController::class, 'index']);
    Route::post('/reports/{report}/comments', [ReportCommentController::class, 'store']);
    Route::put('/reports/{report}/comments/{comment}', [ReportCommentController::class, 'update']);
    Route::delete('/reports/{report}/comments/{comment}', [ReportCommentController::class, 'destroy']);
    Route::get('/reports/{report}/aid-needs', [AidNeedController::class, 'index']);
    Route::middleware('role:admin_petugas')->group(function () {
        Route::get('/admin/evacuation-points', [EvacuationPointController::class, 'adminIndex']);
        Route::post('/admin/evacuation-points', [EvacuationPointController::class, 'store']);
        Route::get('/admin/evacuation-points/{evacuationPoint}', [EvacuationPointController::class, 'adminShow']);
        Route::put('/admin/evacuation-points/{evacuationPoint}', [EvacuationPointController::class, 'update']);
        Route::patch('/admin/evacuation-points/{evacuationPoint}/status', [EvacuationPointController::class, 'updateStatus']);
        Route::get('/admin/reports/{report}/aid-needs', [AidNeedController::class, 'adminIndex']);
        Route::post('/admin/reports/{report}/aid-needs', [AidNeedController::class, 'store']);
        Route::put('/admin/reports/{report}/aid-needs/{aidNeed}', [AidNeedController::class, 'update']);
        Route::patch('/admin/reports/{report}/aid-needs/{aidNeed}/status', [AidNeedController::class, 'updateStatus']);
        Route::delete('/admin/reports/{report}/aid-needs/{aidNeed}', [AidNeedController::class, 'destroy']);
    });
});

