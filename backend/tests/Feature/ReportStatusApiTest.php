<?php

namespace Tests\Feature;

use App\Models\DisasterCategory;
use App\Models\Report;
use App\Models\Role;
use App\Models\User;
use Database\Seeders\RoleSeeder;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Tests\TestCase;

class ReportStatusApiTest extends TestCase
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

    public function test_admin_can_follow_full_valid_transition_path_and_records_verifier(): void
    {
        $admin = $this->user('admin_petugas');
        $report = $this->report($this->user('masyarakat'));

        $this->actingAs($admin, 'sanctum')->putJson("/api/admin/reports/{$report->id}/status", ['status' => 'diverifikasi'])->assertOk();
        $this->actingAs($admin, 'sanctum')->putJson("/api/admin/reports/{$report->id}/status", ['status' => 'diproses'])->assertOk();
        $this->actingAs($admin, 'sanctum')->putJson("/api/admin/reports/{$report->id}/status", ['status' => 'selesai'])->assertOk();

        $report->refresh();
        $this->assertSame('selesai', $report->status);
        $this->assertSame($admin->id, $report->verified_by);
        $this->assertNotNull($report->verified_at);
        $this->assertDatabaseCount('report_statuses', 3);
        $this->assertDatabaseHas('report_statuses', ['report_id' => $report->id, 'changed_by' => $admin->id, 'status' => 'diproses']);
    }

    public function test_admin_can_reject_only_with_reason(): void
    {
        $admin = $this->user('admin_petugas');
        $report = $this->report($this->user('masyarakat'));
        $url = "/api/admin/reports/{$report->id}/status";
        $this->actingAs($admin, 'sanctum')->putJson($url, ['status' => 'ditolak'])->assertUnprocessable();
        $this->actingAs($admin, 'sanctum')->putJson($url, ['status' => 'ditolak', 'note' => 'Data laporan tidak cukup'])->assertOk();
        $this->assertDatabaseHas('report_statuses', ['report_id' => $report->id, 'status' => 'ditolak', 'note' => 'Data laporan tidak cukup']);
    }

    public function test_invalid_roles_tokens_and_transition_are_rejected(): void
    {
        $report = $this->report($this->user('masyarakat'));
        $url = "/api/admin/reports/{$report->id}/status";
        $this->putJson($url, ['status' => 'diverifikasi'])->assertUnauthorized();
        $this->withToken('invalid-token')->putJson($url, ['status' => 'diverifikasi'])->assertUnauthorized();
        $this->actingAs($this->user('masyarakat'), 'sanctum')->putJson($url, ['status' => 'diverifikasi'])->assertForbidden();
        $this->actingAs($this->user('admin_petugas'), 'sanctum')->putJson($url, ['status' => 'selesai'])->assertUnprocessable();
    }

    public function test_final_status_and_duplicate_status_do_not_create_history(): void
    {
        $admin = $this->user('admin_petugas');
        $report = $this->report($this->user('masyarakat'), 'selesai');
        $report->statuses()->create(['status' => 'selesai', 'changed_by' => $admin->id]);
        $url = "/api/admin/reports/{$report->id}/status";
        $this->actingAs($admin, 'sanctum')->putJson($url, ['status' => 'selesai'])->assertUnprocessable();
        $this->assertDatabaseCount('report_statuses', 1);
    }

    public function test_first_verification_data_is_not_overwritten(): void
    {
        $first = $this->user('admin_petugas');
        $second = $this->user('admin_petugas');
        $report = $this->report($this->user('masyarakat'));
        $this->actingAs($first, 'sanctum')->putJson("/api/admin/reports/{$report->id}/status", ['status' => 'diverifikasi'])->assertOk();
        $verifiedAt = $report->fresh()->verified_at;
        $this->actingAs($first, 'sanctum')->putJson("/api/admin/reports/{$report->id}/status", ['status' => 'diproses'])->assertOk();
        $this->actingAs($second, 'sanctum')->putJson("/api/admin/reports/{$report->id}/status", ['status' => 'selesai'])->assertOk();
        $this->assertSame($first->id, $report->fresh()->verified_by);
        $this->assertEquals($verifiedAt, $report->fresh()->verified_at);
    }

    public function test_status_history_is_scoped_and_ordered_for_owner_and_admin(): void
    {
        $owner = $this->user('masyarakat');
        $other = $this->user('masyarakat');
        $admin = $this->user('admin_petugas');
        $report = $this->report($owner);
        $report->statuses()->create(['status' => 'menunggu', 'note' => 'Dibuat']);
        $report->statuses()->create(['status' => 'diverifikasi', 'changed_by' => $admin->id, 'note' => 'Valid']);
        $foreign = $this->report($other);

        $this->actingAs($owner, 'sanctum')->getJson("/api/reports/{$report->id}/statuses")
            ->assertOk()->assertJsonPath('data.statuses.0.status', 'menunggu')->assertJsonPath('data.statuses.1.changed_by.id', $admin->id);
        $this->actingAs($owner, 'sanctum')->getJson("/api/reports/{$foreign->id}/statuses")->assertNotFound();
        $this->actingAs($admin, 'sanctum')->getJson("/api/admin/reports/{$report->id}/statuses")
            ->assertOk()->assertJsonPath('data.statuses.1.changed_by.name', $admin->name);
    }
}
