<?php

namespace App\Services;

use App\Models\User;
use Illuminate\Notifications\Notification;
use Illuminate\Support\Facades\Notification as NotificationFacade;
use Throwable;

class AdminNotificationService
{
    public function sendToAdmins(Notification $notification): void
    {
        try {
            $admins = User::query()
                ->whereHas('role', fn ($query) => $query->where('slug', 'admin_petugas'))
                ->get();

            NotificationFacade::send($admins, $notification);
        } catch (Throwable $exception) {
            report($exception);
        }
    }
}
