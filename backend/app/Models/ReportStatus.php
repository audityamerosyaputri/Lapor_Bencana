<?php
namespace App\Models;
use Illuminate\Database\Eloquent\Model;
class ReportStatus extends Model { protected $fillable=['report_id','changed_by','status','note']; public function report(){return $this->belongsTo(Report::class);} public function changedBy(){return $this->belongsTo(User::class,'changed_by');} }
