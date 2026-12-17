<?php

namespace App\Notifications;

use App\Models\Report;
use Illuminate\Notifications\Notification;

final class ReporterUpdate extends Notification
{
    public function __construct(private readonly Report $report) {}

    // Called after the report transaction. An inbox failure must not cause a duplicate submission.
    public static function deliver(Report $report): void
    {
        try {
            $report->user()->firstOrFail()->notify(new self($report));
        } catch (\Throwable $e) {
            report($e);
        }
    }

    public function via(object $notifiable): array
    {
        return ['database'];
    }

    public function toDatabase(object $notifiable): array
    {
        return [
            'report_id' => $this->report->id,
            'report_number' => $this->report->report_number,
            'status' => $this->report->status,
            'title' => match ($this->report->status) {
                'menunggu' => 'Laporan masuk, menunggu verifikasi',
                'diverifikasi' => 'Laporan sudah diverifikasi',
                'diproses' => 'Laporan sedang diproses',
                'selesai' => 'Laporan selesai',
                'ditolak' => 'Laporan ditolak',
                default => 'Status laporan berubah',
            },
        ];
    }
}
