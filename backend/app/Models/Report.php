<?php

namespace App\Models;

use App\Enums\ReportPriority;
use Illuminate\Database\Eloquent\Model;

class Report extends Model
{
    protected $fillable = [
        'user_id', 'category_id', 'report_number', 'title', 'description',
        'additional_notes', 'victim_count', 'victim_condition', 'location_address',
        'latitude', 'longitude', 'incident_date', 'status', 'priority',
        'verified_by', 'verified_at', 'is_sos',
    ];

    protected function casts(): array
    {
        return [
            'victim_count' => 'integer',
            'latitude' => 'decimal:7',
            'longitude' => 'decimal:7',
            'incident_date' => 'datetime',
            'priority' => ReportPriority::class,
            'is_sos' => 'boolean',
            'verified_at' => 'datetime',
        ];
    }

    public function user() { return $this->belongsTo(User::class); }
    public function category() { return $this->belongsTo(DisasterCategory::class, 'category_id'); }
    public function verifier() { return $this->belongsTo(User::class, 'verified_by'); }
    public function photos() { return $this->hasMany(ReportPhoto::class); }
    public function statuses() { return $this->hasMany(ReportStatus::class); }
    public function comments() { return $this->hasMany(ReportComment::class); }
    public function aidNeeds() { return $this->hasMany(AidNeed::class); }
    public function victimConditions() { return $this->hasMany(ReportVictimCondition::class); }
    public function vulnerableGroups() { return $this->hasMany(ReportVulnerableGroup::class); }
}
