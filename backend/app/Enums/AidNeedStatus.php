<?php

namespace App\Enums;

enum AidNeedStatus: string
{
    case Dibutuhkan = 'dibutuhkan';
    case Diproses = 'diproses';
    case Terpenuhi = 'terpenuhi';
    case Dibatalkan = 'dibatalkan';

    public function canTransitionTo(self $next): bool
    {
        return match ($this) {
            self::Dibutuhkan => in_array($next, [self::Diproses, self::Dibatalkan], true),
            self::Diproses => in_array($next, [self::Terpenuhi, self::Dibatalkan], true),
            self::Terpenuhi, self::Dibatalkan => false,
        };
    }

    public static function values(): array
    {
        return array_map(static fn (self $status) => $status->value, self::cases());
    }
}
