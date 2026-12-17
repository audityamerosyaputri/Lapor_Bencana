<?php

namespace Tests\Feature;

use App\Models\DisasterCategory;
use App\Models\Report;
use App\Models\Role;
use App\Models\User;
use Database\Seeders\RoleSeeder;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Tests\TestCase;

class ReporterInboxTest extends TestCase
{
    use RefreshDatabase;

    protected function setUp(): void
    {
        parent::setUp();
        $this->seed(RoleSeeder::class);
        DisasterCategory::create(['name' => 'Banjir', 'slug' => 'banjir', 'is_active' => true]);
    }

    private function user(string $role): User
    {
        return User::factory()->create(['role_id' => Role::where('slug', $role)->value('id')]);
    }

    private function report(User $owner, string $status = 'menunggu'): Report
    {
        return Report::create([
            'user_id' => $owner->id,
            'category_id' => DisasterCategory::first()->id,
            'report_number' => 'TEST-' . uniqid(),
            'title' => 'Laporan uji', 'description' => 'Deskripsi uji',
            'location_address' => 'Lokasi uji', 'latitude' => -6.2, 'longitude' => 106.8,
            'status' => $status,
        ]);
    }

    public function test_private_inbox_and_read_state(): void
    {
        $owner = $this->user('masyarakat');
        $other = $this->user('masyarakat');
        $admin = $this->user('admin_petugas');
        $report = $this->report($owner);
        $url = '/api/notifications';
        $this->getJson($url)->assertUnauthorized();
        $this->actingAs($admin, 'sanctum')->getJson($url)->assertForbidden();
        foreach (['diverifikasi', 'diproses', 'selesai'] as $status) {
            $this->actingAs($admin, 'sanctum')->putJson("/api/admin/reports/{$report->id}/status", ['status' => $status])->assertOk();
        }
        $this->putJson("/api/admin/reports/{$report->id}/status", ['status' => 'selesai'])->assertUnprocessable();
        $id = $this->actingAs($owner, 'sanctum')->getJson($url)->assertOk()
            ->assertJsonPath('data.total', 3)->assertJsonPath('data.data.0.report_id', $report->id)->json('data.data.0.id');
        $this->actingAs($other, 'sanctum')->getJson($url)->assertJsonPath('data.total', 0);
        $this->patchJson("$url/$id/read")->assertNotFound();
        $this->patchJson("$url/read-all")->assertOk();
        $this->actingAs($owner, 'sanctum')->getJson("$url/unread-count")->assertJsonPath('count', 3);
        $this->patchJson("$url/$id/read")->assertOk();
        $this->patchJson("$url/$id/read")->assertOk();
        $this->getJson("$url/unread-count")->assertJsonPath('count', 2);
        $this->patchJson("$url/read-all")->assertOk();
        $this->getJson("$url/unread-count")->assertJsonPath('count', 0);
    }
}
