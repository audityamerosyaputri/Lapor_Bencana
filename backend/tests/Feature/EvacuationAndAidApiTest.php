<?php

namespace Tests\Feature;

use App\Models\AidNeed;
use App\Models\DisasterCategory;
use App\Models\EvacuationPoint;
use App\Models\Report;
use App\Models\Role;
use App\Models\User;
use Database\Seeders\RoleSeeder;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Illuminate\Support\Facades\DB;
use Tests\TestCase;

class EvacuationAndAidApiTest extends TestCase
{
    use RefreshDatabase;

    protected function setUp(): void
    {
        parent::setUp();
        $this->seed(RoleSeeder::class);
        DisasterCategory::create(['name' => 'Banjir', 'slug' => 'banjir', 'is_active' => true]);

        $pdo = DB::connection()->getPdo();
        $pdo->sqliteCreateFunction('radians', 'deg2rad', 1);
        $pdo->sqliteCreateFunction('sin', 'sin', 1);
        $pdo->sqliteCreateFunction('cos', 'cos', 1);
        $pdo->sqliteCreateFunction('asin', 'asin', 1);
        $pdo->sqliteCreateFunction('sqrt', 'sqrt', 1);
        $pdo->sqliteCreateFunction('power', fn (float $base, float $exponent): float => $base ** $exponent, 2);
    }

    private function user(string $role): User
    {
        return User::factory()->create(['role_id' => Role::where('slug', $role)->value('id')]);
    }

    private function report(User $owner): Report
    {
        return Report::create(['user_id' => $owner->id, 'category_id' => DisasterCategory::first()->id, 'report_number' => 'TEST-'.uniqid(), 'title' => 'Laporan', 'description' => 'Deskripsi', 'location_address' => 'Alamat', 'latitude' => -6.2, 'longitude' => 106.8, 'status' => 'menunggu']);
    }

    public function test_public_evacuation_list_search_radius_and_active_detail(): void
    {
        $near = EvacuationPoint::create(['name' => 'Pos Utama', 'address' => 'Jalan Merdeka', 'latitude' => -6.2, 'longitude' => 106.8, 'is_active' => true]);
        $far = EvacuationPoint::create(['name' => 'Pos Jauh', 'address' => 'Jalan Selatan', 'latitude' => -7.0, 'longitude' => 107.0, 'is_active' => true]);
        $inactive = EvacuationPoint::create(['name' => 'Pos Tutup', 'address' => 'Jalan Lama', 'latitude' => -6.2, 'longitude' => 106.8, 'is_active' => false]);
        $this->getJson('/api/evacuation-points?search=Merdeka')->assertOk()->assertJsonPath('data.evacuation_points.data.0.id', $near->id);
        $this->getJson('/api/evacuation-points?latitude=-6.2&longitude=106.8&radius=5')->assertOk()->assertJsonCount(1, 'data.evacuation_points.data')->assertJsonPath('data.evacuation_points.data.0.id', $near->id);
        $this->getJson('/api/evacuation-points?is_active=0')->assertOk()
            ->assertJsonCount(2, 'data.evacuation_points.data')
            ->assertJsonMissing(['id' => $inactive->id]);
        $this->getJson("/api/evacuation-points/{$near->id}")->assertOk();
        $this->getJson('/api/evacuation-points/'.$far->id)->assertOk();
        $this->getJson('/api/evacuation-points/'.$inactive->id)->assertNotFound();
        $this->assertTrue($near->is_active);
    }

    public function test_public_evacuation_pagination_uses_name_order_and_hides_contact_phone(): void
    {
        foreach (['Shelter Charlie', 'Shelter Alpha', 'Shelter Bravo'] as $name) {
            EvacuationPoint::create([
                'name' => $name,
                'address' => 'Alamat ' . $name,
                'latitude' => -6.2,
                'longitude' => 106.8,
                'contact_person' => 'Petugas',
                'contact_phone' => '08123456789',
                'is_active' => true,
            ]);
        }

        $firstPage = $this->getJson('/api/evacuation-points?per_page=2')->assertOk();
        $firstPage->assertJsonCount(2, 'data.evacuation_points.data')
            ->assertJsonPath('data.evacuation_points.total', 3)
            ->assertJsonPath('data.evacuation_points.last_page', 2)
            ->assertJsonPath('data.evacuation_points.data.0.name', 'Shelter Alpha')
            ->assertJsonMissingPath('data.evacuation_points.data.0.contact_phone');

        $secondPage = $this->getJson('/api/evacuation-points?per_page=2&page=2')->assertOk();
        $secondPage->assertJsonCount(1, 'data.evacuation_points.data')
            ->assertJsonPath('data.evacuation_points.data.0.name', 'Shelter Charlie');
    }

    public function test_public_hides_inactive_and_rejects_invalid_coordinates(): void
    {
        $inactive = EvacuationPoint::create(['name' => 'Tutup', 'address' => 'Alamat', 'latitude' => -6.2, 'longitude' => 106.8, 'contact_phone' => '08123456789', 'is_active' => false]);
        $this->getJson('/api/evacuation-points')->assertOk()->assertJsonMissing(['id' => $inactive->id]);
        $this->getJson('/api/evacuation-points?is_active=0')->assertOk()->assertJsonMissing(['id' => $inactive->id]);
        $this->getJson('/api/evacuation-points/'.$inactive->id)->assertNotFound();
        $this->getJson('/api/evacuation-points?latitude=100&longitude=200')->assertUnprocessable();
    }

    public function test_admin_can_manage_evacuation_points_and_capacity_is_validated(): void
    {
        $admin = $this->user('admin_petugas');
        $user = $this->user('masyarakat');
        $payload = ['name' => 'Shelter', 'address' => 'Alamat', 'latitude' => -6.2, 'longitude' => 106.8, 'capacity' => 10, 'current_occupancy' => 2, 'contact_phone' => '021123456'];
        $created = $this->actingAs($admin, 'sanctum')->postJson('/api/admin/evacuation-points', $payload)->assertCreated()
            ->assertJsonPath('data.evacuation_point.contact_phone', '021123456');
        $id = $created->json('data.evacuation_point.id');
        $this->actingAs($admin, 'sanctum')->putJson("/api/admin/evacuation-points/$id", ['current_occupancy' => 11])->assertUnprocessable();
        $this->actingAs($admin, 'sanctum')->putJson("/api/admin/evacuation-points/$id", ['name' => 'Shelter Baru', 'capacity' => 20, 'current_occupancy' => 11])->assertOk();
        $this->actingAs($admin, 'sanctum')->patchJson("/api/admin/evacuation-points/$id/status", ['is_active' => false])->assertOk();
        $this->actingAs($admin, 'sanctum')->getJson('/api/admin/evacuation-points?is_active=0')->assertOk()
            ->assertJsonCount(1, 'data.evacuation_points.data')
            ->assertJsonPath('data.evacuation_points.data.0.contact_phone', '021123456');
        $this->actingAs($admin, 'sanctum')->getJson("/api/admin/evacuation-points/$id")->assertOk()
            ->assertJsonPath('data.evacuation_point.contact_phone', '021123456');
        $this->actingAs($user, 'sanctum')->postJson('/api/admin/evacuation-points', $payload)->assertForbidden();
    }

    public function test_aid_need_owner_and_admin_access_crud_and_status_transitions(): void
    {
        $owner = $this->user('masyarakat');
        $admin = $this->user('admin_petugas');
        $other = $this->user('masyarakat');
        $report = $this->report($owner);
        $foreign = $this->report($other);
        $base = "/api/admin/reports/{$report->id}/aid-needs";
        $this->actingAs($owner, 'sanctum')->getJson("/api/reports/{$report->id}/aid-needs")->assertOk();
        $created = $this->actingAs($admin, 'sanctum')->postJson($base, ['item_name' => 'Air mineral', 'quantity' => 10, 'unit' => 'dus'])->assertCreated();
        $id = $created->json('data.aid_need.id');
        $this->actingAs($other, 'sanctum')->getJson("/api/reports/{$report->id}/aid-needs")->assertForbidden();
        $this->actingAs($owner, 'sanctum')->postJson($base, ['item_name' => 'Tidak boleh'])->assertForbidden();
        $this->actingAs($admin, 'sanctum')->putJson("$base/$id", ['item_name' => 'Air mineral besar'])->assertOk();
        $this->actingAs($admin, 'sanctum')->patchJson("$base/$id/status", ['status' => 'diproses'])->assertOk();
        $this->actingAs($admin, 'sanctum')->patchJson("$base/$id/status", ['status' => 'terpenuhi'])->assertOk();
        $this->actingAs($admin, 'sanctum')->patchJson("$base/$id/status", ['status' => 'dibatalkan'])->assertUnprocessable();
        $foreignNeed = $foreign->aidNeeds()->create(['item_name' => 'Beras']);
        $this->actingAs($admin, 'sanctum')->deleteJson("$base/{$foreignNeed->id}")->assertNotFound();
        $this->actingAs($admin, 'sanctum')->deleteJson("$base/$id")->assertOk();
        $this->assertDatabaseMissing('aid_needs', ['id' => $id]);
    }

    public function test_aid_need_validation_and_guests_are_rejected(): void
    {
        $report = $this->report($this->user('masyarakat'));
        $base = "/api/admin/reports/{$report->id}/aid-needs";
        $this->postJson($base, ['item_name' => 'Air'])->assertUnauthorized();
        $this->actingAs($this->user('admin_petugas'), 'sanctum')->postJson($base, ['item_name' => '', 'quantity' => -1])->assertUnprocessable();
        $this->actingAs($this->user('admin_petugas'), 'sanctum')->postJson($base, ['item_name' => 'Air', 'report_id' => 999])->assertCreated();
        $this->assertDatabaseHas('aid_needs', ['report_id' => $report->id]);
    }
}
