<?php

namespace Tests\Feature;

use App\Models\AidNeed;
use App\Models\AuditLog;
use App\Models\DisasterCategory;
use App\Models\EvacuationPoint;
use App\Models\Report;
use App\Models\Role;
use App\Models\User;
use Database\Seeders\RoleSeeder;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Tests\TestCase;

class AdminAuditLogTest extends TestCase
{
    use RefreshDatabase;

    protected function setUp(): void
    {
        parent::setUp();
        $this->seed(RoleSeeder::class);
        DisasterCategory::create(['name' => 'Banjir', 'slug' => 'banjir-audit', 'is_active' => true]);
    }

    public function test_admin_can_read_paginated_and_filtered_audit_logs(): void
    {
        $admin = $this->user('admin_petugas');
        $report = $this->report($this->user());
        AuditLog::query()->create([
            'user_id' => $admin->id,
            'action' => 'report.priority_changed',
            'auditable_type' => Report::class,
            'auditable_id' => $report->id,
            'description' => 'Prioritas laporan diubah.',
            'old_values' => ['priority' => 'sedang'],
            'new_values' => ['priority' => 'tinggi'],
        ]);

        $this->actingAs($admin, 'sanctum')
            ->getJson('/api/admin/audit-logs?action=report.priority_changed&user_id='.$admin->id.'&auditable_type='.urlencode(Report::class))
            ->assertOk()
            ->assertJsonPath('success', true)
            ->assertJsonPath('data.audit_logs.total', 1)
            ->assertJsonPath('data.audit_logs.data.0.user_id', $admin->id)
            ->assertJsonPath('data.audit_logs.data.0.auditable_type', Report::class)
            ->assertJsonPath('data.audit_logs.data.0.old_values.priority', 'sedang')
            ->assertJsonPath('data.audit_logs.data.0.new_values.priority', 'tinggi');
    }

    public function test_non_admin_cannot_read_audit_logs(): void
    {
        $this->getJson('/api/admin/audit-logs')->assertUnauthorized();
        $this->actingAs($this->user(), 'sanctum')
            ->getJson('/api/admin/audit-logs')
            ->assertForbidden();
    }

    public function test_report_status_change_creates_audit_log(): void
    {
        $admin = $this->user('admin_petugas');
        $report = $this->report($this->user());

        $this->actingAs($admin, 'sanctum')
            ->putJson('/api/admin/reports/'.$report->id.'/status', [
                'status' => 'diverifikasi',
                'note' => 'Data diperiksa.',
            ])
            ->assertOk();

        $this->assertDatabaseHas('audit_logs', [
            'user_id' => $admin->id,
            'action' => 'report.status_changed',
            'auditable_type' => Report::class,
            'auditable_id' => $report->id,
        ]);
        $log = AuditLog::query()->where('action', 'report.status_changed')->firstOrFail();
        $this->assertSame(['status' => 'menunggu'], $log->old_values);
        $this->assertSame(['status' => 'diverifikasi', 'note' => 'Data diperiksa.'], $log->new_values);
    }

    public function test_report_priority_change_creates_audit_log(): void
    {
        $admin = $this->user('admin_petugas');
        $report = $this->report($this->user());

        $this->actingAs($admin, 'sanctum')
            ->patchJson('/api/admin/reports/'.$report->id.'/priority', ['priority' => 'kritis'])
            ->assertOk();

        $this->assertDatabaseHas('audit_logs', [
            'user_id' => $admin->id,
            'action' => 'report.priority_changed',
            'auditable_id' => $report->id,
        ]);
    }

    public function test_user_activation_and_password_reset_are_audited_without_secrets(): void
    {
        $admin = $this->user('admin_petugas');
        $target = $this->user();

        $this->actingAs($admin, 'sanctum')
            ->patchJson('/api/admin/users/'.$target->id.'/status', ['is_active' => false])
            ->assertOk();
        $this->assertDatabaseHas('audit_logs', [
            'user_id' => $admin->id,
            'action' => 'user.deactivated',
            'auditable_type' => User::class,
            'auditable_id' => $target->id,
        ]);

        $this->putJson('/api/admin/users/'.$target->id.'/password', [
            'password' => 'new-secure-password',
            'password_confirmation' => 'new-secure-password',
        ])->assertOk();
        $this->assertDatabaseHas('audit_logs', [
            'user_id' => $admin->id,
            'action' => 'user.password_reset',
            'auditable_type' => User::class,
            'auditable_id' => $target->id,
        ]);

        foreach (AuditLog::query()->get() as $log) {
            $this->assertStringNotContainsString('password', json_encode([$log->old_values, $log->new_values], JSON_THROW_ON_ERROR));
            $this->assertStringNotContainsString('token', json_encode([$log->old_values, $log->new_values], JSON_THROW_ON_ERROR));
        }
        $this->getJson('/api/admin/audit-logs')
            ->assertOk()
            ->assertJsonMissingPath('data.audit_logs.data.0.password')
            ->assertJsonMissingPath('data.audit_logs.data.0.token');
    }

    public function test_aid_need_and_evacuation_point_changes_are_audited(): void
    {
        $admin = $this->user('admin_petugas');
        $report = $this->report($this->user());

        $createdNeed = $this->actingAs($admin, 'sanctum')
            ->postJson('/api/admin/reports/'.$report->id.'/aid-needs', [
                'item_name' => 'Air bersih',
                'quantity' => 10,
                'unit' => 'galon',
            ])
            ->assertCreated()
            ->json('data.aid_need.id');

        $this->patchJson('/api/admin/reports/'.$report->id.'/aid-needs/'.$createdNeed.'/status', ['status' => 'diproses'])
            ->assertOk();

        $createdPoint = $this->postJson('/api/admin/evacuation-points', [
            'name' => 'Posko Utama',
            'address' => 'Jalan Merdeka',
            'latitude' => -6.2,
            'longitude' => 106.8,
            'capacity' => 100,
            'current_occupancy' => 20,
        ])->assertCreated()->json('data.evacuation_point.id');

        $this->patchJson('/api/admin/evacuation-points/'.$createdPoint.'/status', ['is_active' => false])
            ->assertOk();

        $this->assertDatabaseHas('audit_logs', ['action' => 'aid_need.created', 'auditable_type' => AidNeed::class]);
        $this->assertDatabaseHas('audit_logs', ['action' => 'aid_need.status_changed', 'auditable_type' => AidNeed::class]);
        $this->assertDatabaseHas('audit_logs', ['action' => 'evacuation_point.created', 'auditable_type' => EvacuationPoint::class]);
        $this->assertDatabaseHas('audit_logs', ['action' => 'evacuation_point.deactivated', 'auditable_type' => EvacuationPoint::class]);
    }

    private function user(string $role = 'masyarakat'): User
    {
        return User::factory()->create([
            'role_id' => Role::where('slug', $role)->value('id'),
            'is_active' => true,
        ]);
    }

    private function report(User $owner): Report
    {
        return Report::create([
            'user_id' => $owner->id,
            'category_id' => DisasterCategory::where('slug', 'banjir-audit')->value('id'),
            'report_number' => 'AUDIT-'.uniqid(),
            'title' => 'Laporan uji audit',
            'description' => 'Deskripsi uji audit.',
            'location_address' => 'Lokasi uji audit',
            'latitude' => -6.2,
            'longitude' => 106.8,
            'status' => 'menunggu',
        ]);
    }
}
