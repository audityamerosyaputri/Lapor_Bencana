<?php
namespace Database\Seeders;
use App\Models\DisasterCategory;
use Illuminate\Database\Seeder;
use Illuminate\Support\Str;
class DisasterCategorySeeder extends Seeder { public function run(): void { foreach (['Banjir','Gempa Bumi','Tanah Longsor','Kebakaran','Tsunami','Angin Puting Beliung','Erupsi Gunung Api','Bencana Lainnya'] as $name) { DisasterCategory::updateOrCreate(['slug'=>Str::slug($name)],['name'=>$name,'slug'=>Str::slug($name),'is_active'=>true]); } } }
