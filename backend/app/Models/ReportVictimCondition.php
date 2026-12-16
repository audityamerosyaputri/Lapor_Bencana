<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Model;

class ReportVictimCondition extends Model
{
    protected $fillable = ['report_id', 'condition', 'count'];

    protected function casts(): array
    {
        return ['count' => 'integer'];
    }

    public function report()
    {
        return $this->belongsTo(Report::class);
    }
}
