<?php
namespace App\Models;
use Illuminate\Database\Eloquent\Model;
class DisasterCategory extends Model { protected $fillable=['name','slug','description','is_active']; protected function casts():array{return ['is_active'=>'boolean'];} public function reports(){return $this->hasMany(Report::class,'category_id');} }
