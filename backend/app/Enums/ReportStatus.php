<?php

namespace App\Enums;

enum ReportStatus: string
{
    case Menunggu = 'menunggu';
    case Diverifikasi = 'diverifikasi';
    case Diproses = 'diproses';
    case Selesai = 'selesai';
    case Ditolak = 'ditolak';

    public function canTransitionTo(self $next): bool
    {
        return match ($this) {
            self::Menunggu => in_array($next, [self::Diverifikasi, self::Ditolak], true),
            self::Diverifikasi => in_array($next, [self::Diproses, self::Ditolak], true),
            self::Diproses => $next === self::Selesai,
            self::Selesai, self::Ditolak => false,
        };
    }

    public static function values(): array
    {
        return array_map(static fn (self $status) => $status->value, self::cases());
    }
}
