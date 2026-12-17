<?php

namespace Tests\Feature;

use App\Models\DisasterCategory;
use App\Models\Report;
use App\Models\Role;
use App\Models\User;
use App\Notifications\AdminSystemNotification;
use Database\Seeders\RoleSeeder;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Illuminate\Support\Facades\Notification;
use Illuminate\Support\Str;
use Tests\TestCase;

class AdminNotificationTest extends TestCase
{
    use RefreshDatabase;

    protected function setUp(): void
    {
        parent::setUp();
        $this->seed(RoleSeeder::class);
        DisasterCategory::create([
            'name' => 'Banjir',
            'slug' => 'banjir',
            'is_active' => true,
        ]);
    }

    private function user(string $role = 'masyarakat'): User
    {
        return User::factory()->create([
            'role_id' => Role::where('slug', $role)->value('id'),
        ]);
    }

    private function report(User $owner): Report
    {
        return Report::create([
            'user_id' => $owner->id,
            'category_id' => DisasterCategory::where('slug', 'banjir')->value('id'),
            'report_number' => 'TEST-' . uniqid(),
            'title' => 'Laporan uji',
            'description' => 'Deskripsi uji',
            'location_address' => 'Lokasi uji',
            'latitude' => -6.2,
            'longitude' => 106.8,
            'status' => 'menunggu',
        ]);
    }

    private function notify(User $user, string $eventType = 'new_report'): void
    {
        $user->notify(new AdminSystemNotification(
            eventType: $eventType,
            title: 'Laporan Baru',
            message: 'Ada laporan baru.',
            reportId: 42,
            reportNumber: 'LBR-TEST-42',
        ));
    }

    private function reportPayload(): array
    {
        return [
            'category_id' => DisasterCategory::where('slug', 'banjir')->value('id'),
            'title' => 'Banjir di jalan utama',
            'description' => 'Air mulai masuk ke rumah warga.',
            'location_address' => 'Jalan Utama 1',
            'latitude' => -6.2,
            'longitude' => 106.8,
        ];
    }

    public function test_successful_community_report_notifies_every_admin_with_safe_payload(): void
    {
        $firstAdmin = $this->user('admin_petugas');
        $secondAdmin = $this->user('admin_petugas');
        $this->user('masyarakat');

        $response = $this->actingAs($this->user(), 'sanctum')
            ->postJson('/api/reports', $this->reportPayload())
            ->assertCreated();

        $reportId = $response->json('data.report.id');
        $reportNumber = $response->json('data.report.report_number');
        foreach ([$firstAdmin, $secondAdmin] as $admin) {
            $this->assertDatabaseHas('notifications', [
                'notifiable_type' => User::class,
                'notifiable_id' => $admin->id,
                'type' => AdminSystemNotification::class,
            ]);
            $notification = $admin->notifications()->firstOrFail();
            $this->assertSame('new_report', $notification->data['type']);
            $this->assertSame($reportId, $notification->data['report_id']);
            $this->assertSame($reportNumber, $notification->data['report_number']);
            $this->assertSame(
                ['title', 'message', 'type', 'report_id', 'report_number'],
                array_keys($notification->data),
            );
            $this->assertArrayNotHasKey('password', $notification->data);
            $this->assertArrayNotHasKey('token', $notification->data);
        }
        $this->assertDatabaseCount('notifications', 3);
        $this->assertSame(2, \Illuminate\Support\Facades\DB::table('notifications')->where('type', AdminSystemNotification::class)->count());
        $this->assertDatabaseHas('notifications', [
            'notifiable_id' => \App\Models\Report::findOrFail($reportId)->user_id,
            'type' => \App\Notifications\ReporterUpdate::class,
        ]);
    }

    public function test_failed_report_does_not_create_admin_notification(): void
    {
        Notification::fake();
        $this->user('admin_petugas');
        $payload = $this->reportPayload();
        $payload['title'] = '';

        $this->actingAs($this->user(), 'sanctum')
            ->postJson('/api/reports', $payload)
            ->assertUnprocessable();

        Notification::assertNothingSent();
        $this->assertDatabaseCount('notifications', 0);
    }

    public function test_new_community_comment_notifies_admins_but_admin_comment_does_not(): void
    {
        $admin = $this->user('admin_petugas');
        $owner = $this->user();
        $report = $this->report($owner);

        $this->actingAs($owner, 'sanctum')
            ->postJson("/api/reports/{$report->id}/comments", ['comment' => 'Ada perkembangan.'])
            ->assertCreated();

        $this->assertDatabaseHas('notifications', [
            'notifiable_type' => User::class,
            'notifiable_id' => $admin->id,
            'type' => AdminSystemNotification::class,
        ]);
        $this->assertSame('new_comment', $admin->notifications()->firstOrFail()->data['type']);
        $this->assertDatabaseCount('notifications', 1);

        $this->actingAs($admin, 'sanctum')
            ->postJson("/api/reports/{$report->id}/comments", ['comment' => 'Catatan Admin.'])
            ->assertCreated();

        $this->assertDatabaseCount('notifications', 1);
    }

    public function test_admin_notification_routes_require_admin_role(): void
    {
        $this->getJson('/api/admin/notifications')->assertUnauthorized();
        $this->getJson('/api/admin/notifications/unread-count')->assertUnauthorized();

        $community = $this->user();
        $this->actingAs($community, 'sanctum')->getJson('/api/admin/notifications')->assertForbidden();
        $this->actingAs($community, 'sanctum')->getJson('/api/admin/notifications/unread-count')->assertForbidden();
        $this->actingAs($community, 'sanctum')->patchJson('/api/admin/notifications/read-all')->assertForbidden();
    }

    public function test_admin_can_list_only_own_notifications_and_response_is_paginated(): void
    {
        $admin = $this->user('admin_petugas');
        $otherAdmin = $this->user('admin_petugas');
        for ($index = 0; $index < 23; $index++) {
            $this->notify($admin);
        }
        $this->notify($otherAdmin);

        $this->actingAs($admin, 'sanctum')
            ->getJson('/api/admin/notifications?per_page=10')
            ->assertOk()
            ->assertJsonPath('success', true)
            ->assertJsonPath('data.notifications.total', 23)
            ->assertJsonPath('data.notifications.current_page', 1)
            ->assertJsonCount(10, 'data.notifications.data')
            ->assertJsonPath('data.notifications.data.0.title', 'Laporan Baru')
            ->assertJsonMissing(['id' => $otherAdmin->notifications()->firstOrFail()->id]);

        $this->actingAs($admin, 'sanctum')
            ->getJson('/api/admin/notifications?page=3&per_page=10')
            ->assertOk()
            ->assertJsonPath('data.notifications.current_page', 3)
            ->assertJsonCount(3, 'data.notifications.data');
    }

    public function test_unread_count_and_mark_one_read_are_scoped_to_current_admin(): void
    {
        $admin = $this->user('admin_petugas');
        $otherAdmin = $this->user('admin_petugas');
        $this->notify($admin);
        $second = $admin->notifications()->create([
            'id' => (string) Str::uuid(),
            'type' => AdminSystemNotification::class,
            'data' => ['title' => 'Komentar Baru', 'message' => 'Komentar masuk.', 'type' => 'new_comment'],
        ]);
        $other = $otherAdmin->notifications()->create([
            'id' => (string) Str::uuid(),
            'type' => AdminSystemNotification::class,
            'data' => ['title' => 'Laporan Baru', 'message' => 'Laporan masuk.', 'type' => 'new_report'],
        ]);

        $this->actingAs($admin, 'sanctum')
            ->getJson('/api/admin/notifications/unread-count')
            ->assertOk()
            ->assertJsonPath('data.count', 2);

        $this->actingAs($admin, 'sanctum')
            ->patchJson("/api/admin/notifications/{$second->id}/read")
            ->assertOk()
            ->assertJsonPath('data.notification.id', $second->id)
            ->assertJsonPath('data.notification.read_at', fn ($value) => $value !== null);

        $this->actingAs($admin, 'sanctum')
            ->patchJson("/api/admin/notifications/{$other->id}/read")
            ->assertNotFound();

        $this->actingAs($admin, 'sanctum')
            ->getJson('/api/admin/notifications/unread-count')
            ->assertOk()
            ->assertJsonPath('data.count', 1);
    }

    public function test_mark_all_read_only_updates_current_admin_and_read_items_are_not_unread(): void
    {
        $admin = $this->user('admin_petugas');
        $otherAdmin = $this->user('admin_petugas');
        $this->notify($admin);
        $alreadyRead = $admin->notifications()->create([
            'id' => (string) Str::uuid(),
            'type' => AdminSystemNotification::class,
            'data' => ['title' => 'Sudah dibaca', 'message' => 'Selesai.', 'type' => 'new_report'],
            'read_at' => now(),
        ]);
        $otherNotification = $otherAdmin->notifications()->create([
            'id' => (string) Str::uuid(),
            'type' => AdminSystemNotification::class,
            'data' => ['title' => 'Laporan Baru', 'message' => 'Laporan masuk.', 'type' => 'new_report'],
        ]);

        $this->actingAs($admin, 'sanctum')
            ->patchJson('/api/admin/notifications/read-all')
            ->assertOk()
            ->assertJsonPath('data.updated', 1);

        $this->assertNotNull($admin->notifications()->firstOrFail()->fresh()->read_at);
        $this->assertNotNull($alreadyRead->fresh()->read_at);
        $this->assertNull($otherNotification->fresh()->read_at);
        $this->actingAs($admin, 'sanctum')
            ->getJson('/api/admin/notifications/unread-count')
            ->assertOk()
            ->assertJsonPath('data.count', 0);
    }
}
