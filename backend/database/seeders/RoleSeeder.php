<?php
namespace Database\Seeders;
use App\Models\Role;
use Illuminate\Database\Seeder;
class RoleSeeder extends Seeder { public function run(): void { foreach ([['name'=>'Masyarakat','slug'=>'masyarakat'],['name'=>'Admin/Petugas','slug'=>'admin_petugas']] as $role) { Role::updateOrCreate(['slug'=>$role['slug']],$role); } } }
