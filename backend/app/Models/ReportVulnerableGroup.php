<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Model;

class ReportVulnerableGroup extends Model
{
    protected $fillable = ['report_id', 'group', 'count'];

    protected function casts(): array
    {
        return ['count' => 'integer'];
    }

    public function report()
    {
        return $this->belongsTo(Report::class);
    }
}
