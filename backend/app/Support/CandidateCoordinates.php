<?php

namespace App\Support;

final class CandidateCoordinates
{
    public const MIN_LATITUDE = -1.15;

    public const MAX_LATITUDE = -0.78;

    public const MIN_LONGITUDE = 100.27;

    public const MAX_LONGITUDE = 100.57;

    public const MIN_SEPARATION_METERS = 10.0;

    public static function isInPadangBounds(float $latitude, float $longitude): bool
    {
        return $latitude >= self::MIN_LATITUDE
            && $latitude <= self::MAX_LATITUDE
            && $longitude >= self::MIN_LONGITUDE
            && $longitude <= self::MAX_LONGITUDE;
    }

    public static function distanceMeters(
        float $latitudeA,
        float $longitudeA,
        float $latitudeB,
        float $longitudeB,
    ): float {
        $latitudeDelta = deg2rad($latitudeB - $latitudeA);
        $longitudeDelta = deg2rad($longitudeB - $longitudeA);
        $latitudeA = deg2rad($latitudeA);
        $latitudeB = deg2rad($latitudeB);

        $haversine = sin($latitudeDelta / 2) ** 2
            + cos($latitudeA) * cos($latitudeB) * sin($longitudeDelta / 2) ** 2;

        return 2 * 6371000 * asin(sqrt(min(1, max(0, $haversine))));
    }
}
