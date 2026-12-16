<?php
namespace App\Models;
use Illuminate\Database\Eloquent\Model;
class AidNeed extends Model { protected $fillable=['report_id','item_name','description','quantity','unit','status']; public function report(){return $this->belongsTo(Report::class);} }
