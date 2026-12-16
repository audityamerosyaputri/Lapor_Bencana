<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Model;

class EvacuationPointCandidate extends Model
{
    protected $table = 'evacuation_point_candidates';

    protected $fillable = [
        'source_code',
        'name',
        'location_type',
        'sector',
        'zone',
        'kelurahan',
        'source_status',
        'address',
        'latitude',
        'longitude',
        'coordinate_source',
        'coordinate_verified_at',
        'coordinate_verified_by',
        'recommended_capacity',
        'actual_capacity',
        'coordinate_verification_status',
        'data_verification_status',
        'operational_status',
        'operational_confirmed_at',
        'operational_confirmed_by',
        'operational_source',
        'source_document',
        'source_page',
        'notes',
    ];

    protected function casts(): array
    {
        return [
            'latitude' => 'decimal:7',
            'longitude' => 'decimal:7',
            'coordinate_verified_at' => 'datetime',
            'operational_confirmed_at' => 'datetime',
            'recommended_capacity' => 'integer',
            'actual_capacity' => 'integer',
        ];
    }
}
