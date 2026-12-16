<?php

namespace App\Enums;

enum ReportPriority: string
{
    case Rendah = 'rendah';
    case Sedang = 'sedang';
    case Tinggi = 'tinggi';
    case Kritis = 'kritis';

    public static function values(): array
    {
        return array_map(static fn (self $priority) => $priority->value, self::cases());
    }
}
