<?php
namespace App\Models;
use Illuminate\Database\Eloquent\Model;
class EvacuationPoint extends Model { protected $fillable=['name','description','address','latitude','longitude','capacity','current_occupancy','contact_person','contact_phone','is_active']; protected function casts():array{return ['latitude'=>'decimal:7','longitude'=>'decimal:7','is_active'=>'boolean'];} }
