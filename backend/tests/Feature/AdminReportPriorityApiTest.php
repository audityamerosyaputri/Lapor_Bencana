<?php

namespace Tests\Feature;

use App\Models\DisasterCategory;
use App\Models\Report;
use App\Models\Role;
use App\Models\User;
use Database\Seeders\RoleSeeder;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Tests\TestCase;

class AdminReportPriorityApiTest extends TestCase
{
    use RefreshDatabase;

    protected function setUp(): void
    {
        parent::setUp();
        $this->seed(RoleSeeder::class);
        DisasterCategory::create(['name' => 'Banjir', 'slug' => 'banjir', 'is_active' => true]);
        DisasterCategory::create(['name' => 'Bencana Lainnya', 'slug' => 'bencana-lainnya', 'is_active' => true]);
    }

    private function user(string $role = 'masyarakat'): User
    {
        return User::factory()->create(['role_id' => Role::where('slug', $role)->value('id')]);
    }

    private function report(User $owner): Report
    {
        return Report::create([
            'user_id' => $owner->id,
            'category_id' => DisasterCategory::firstOrFail()->id,
            'report_number' => 'TEST-' . uniqid(),
            'title' => 'Laporan uji',
            'description' => 'Deskripsi uji',
            'location_address' => 'Lokasi uji',
            'latitude' => -6.2,
            'longitude' => 106.8,
            'status' => 'menunggu',
        ]);
    }

    public function test_new_community_report_uses_default_priority_and_ignores_submitted_priority(): void
    {
        $response = $this->actingAs($this->user(), 'sanctum')->postJson('/api/reports', [
            'category_id' => DisasterCategory::firstOrFail()->id,
            'title' => 'Laporan baru',
            'description' => 'Deskripsi laporan baru',
            'location_address' => 'Lokasi laporan',
            'latitude' => -6.2,
            'longitude' => 106.8,
            'priority' => 'kritis',
        ]);

        $response->assertCreated();
        $this->assertSame('sedang', Report::query()->firstOrFail()->priority->value);
        $this->assertFalse((bool) Report::query()->firstOrFail()->is_sos);
    }

    public function test_sos_route_sets_critical_priority_and_admin_api_returns_it(): void
    {
        $owner = $this->user();
        $admin = $this->user('admin_petugas');
        $existingReport = $this->report($owner);

        $response = $this->actingAs($owner, 'sanctum')->postJson('/api/reports/sos', [
            'category_id' => DisasterCategory::firstOrFail()->id,
            'title' => 'SOS - Butuh bantuan segera',
            'description' => 'SOS satu ketukan. Pengirim membutuhkan bantuan segera. Rincian belum diisi.',
            'location_address' => 'Lokasi uji',
            'latitude' => -0.95,
            'longitude' => 100.35,
            'priority' => 'rendah',
            'is_sos' => false,
        ]);

        $response->assertCreated()
            ->assertJsonPath('data.report.priority', 'kritis');
        $report = Report::findOrFail($response->json('data.report.id'));
        $this->assertSame('kritis', $report->priority->value);
        $this->assertTrue($report->is_sos);
        $this->assertSame('menunggu', $report->status);
        $this->assertDatabaseCount('reports', 2);
        $this->assertSame('sedang', $existingReport->fresh()->priority->value);
        $this->assertSame('menunggu', $existingReport->fresh()->status);

        $this->actingAs($admin, 'sanctum')->getJson('/api/admin/reports')
            ->assertOk()
            ->assertJsonFragment(['id' => $report->id, 'priority' => 'kritis']);
        $this->actingAs($admin, 'sanctum')->getJson("/api/admin/reports/{$report->id}")
            ->assertOk()
            ->assertJsonPath('data.report.priority', 'kritis');
    }

    public function test_bencana_lainnya_category_does_not_make_an_ordinary_report_critical(): void
    {
        $this->actingAs($this->user(), 'sanctum')->postJson('/api/reports', [
            'category_id' => DisasterCategory::where('slug', 'bencana-lainnya')->value('id'),
            'title' => 'Laporan biasa',
            'description' => 'Laporan kategori lainnya, bukan SOS.',
            'location_address' => 'Lokasi uji',
            'latitude' => -0.95,
            'longitude' => 100.35,
        ])->assertCreated()->assertJsonPath('data.report.priority', 'sedang');

        $report = Report::query()->firstOrFail();
        $this->assertSame('sedang', $report->priority->value);
        $this->assertFalse($report->is_sos);
    }

    public function test_regular_route_rejects_reserved_sos_signature(): void
    {
        $this->actingAs($this->user(), 'sanctum')->postJson('/api/reports', [
            'category_id' => DisasterCategory::where('slug', 'bencana-lainnya')->value('id'),
            'title' => 'SOS - Butuh bantuan segera',
            'description' => 'SOS satu ketukan. Pengirim membutuhkan bantuan segera. Rincian belum diisi.',
            'location_address' => 'Lokasi uji',
            'latitude' => -0.95,
            'longitude' => 100.35,
        ])->assertUnprocessable()->assertJsonValidationErrors('title');

        $this->assertDatabaseCount('reports', 0);
    }

    public function test_admin_can_read_priority_in_report_list_and_detail(): void
    {
        $report = $this->report($this->user());
        $admin = $this->user('admin_petugas');

        $this->actingAs($admin, 'sanctum')->getJson('/api/admin/reports')
            ->assertOk()
            ->assertJsonPath('data.reports.data.0.priority', 'sedang');

        $this->actingAs($admin, 'sanctum')->getJson("/api/admin/reports/{$report->id}")
            ->assertOk()
            ->assertJsonPath('data.report.priority', 'sedang');
    }

    public function test_admin_can_update_priority_without_changing_report_status(): void
    {
        $report = $this->report($this->user());

        $this->actingAs($this->user('admin_petugas'), 'sanctum')
            ->patchJson("/api/admin/reports/{$report->id}/priority", ['priority' => 'kritis'])
            ->assertOk()
            ->assertJsonPath('data.priority', 'kritis');

        $this->assertSame('kritis', $report->fresh()->priority->value);
        $this->assertSame('menunggu', $report->fresh()->status);
    }

    public function test_priority_rejects_values_outside_the_enum(): void
    {
        $report = $this->report($this->user());

        $this->actingAs($this->user('admin_petugas'), 'sanctum')
            ->patchJson("/api/admin/reports/{$report->id}/priority", ['priority' => 'urgent'])
            ->assertUnprocessable()
            ->assertJsonValidationErrors('priority');

        $this->assertSame('sedang', $report->fresh()->priority->value);
    }

    public function test_community_user_cannot_change_report_priority(): void
    {
        $report = $this->report($this->user());

        $this->actingAs($this->user(), 'sanctum')
            ->patchJson("/api/admin/reports/{$report->id}/priority", ['priority' => 'tinggi'])
            ->assertForbidden();
    }

    public function test_guest_cannot_change_report_priority(): void
    {
        $report = $this->report($this->user());

        $this->patchJson("/api/admin/reports/{$report->id}/priority", ['priority' => 'tinggi'])
            ->assertUnauthorized();
    }
}
