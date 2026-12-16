<?php

namespace Tests\Feature;

use App\Models\DisasterCategory;
use App\Models\Report;
use App\Models\Role;
use App\Models\User;
use Database\Seeders\RoleSeeder;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Illuminate\Http\UploadedFile;
use Illuminate\Support\Facades\Storage;
use Tests\TestCase;

class ReportApiTest extends TestCase
{
    use RefreshDatabase;

    protected function setUp(): void
    {
        parent::setUp();
        $this->seed(RoleSeeder::class);
        DisasterCategory::create(['name' => 'Banjir', 'slug' => 'banjir', 'is_active' => true]);
        DisasterCategory::create(['name' => 'Nonaktif', 'slug' => 'nonaktif', 'is_active' => false]);
    }

    private function user(string $role = 'masyarakat'): User
    {
        return User::factory()->create(['role_id' => Role::where('slug', $role)->value('id')]);
    }

    private function payload(): array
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

    private function reportFor(User $user): Report
    {
        return Report::create([
            'user_id' => $user->id,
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

    public function test_categories_return_only_active_categories(): void
    {
        $this->getJson('/api/disaster-categories')
            ->assertOk()->assertJsonPath('data.categories.0.slug', 'banjir')
            ->assertJsonMissing(['slug' => 'nonaktif']);
    }

    public function test_guest_and_admin_cannot_create_report(): void
    {
        $this->postJson('/api/reports', $this->payload())->assertUnauthorized();
        $this->actingAs($this->user('admin_petugas'), 'sanctum')
            ->postJson('/api/reports', $this->payload())->assertForbidden();
    }

    public function test_masyarakat_creates_report_with_multiple_photos_and_own_identity(): void
    {
        Storage::fake('public');
        $user = $this->user();
        $payload = $this->payload() + [
            'user_id' => $this->user('admin_petugas')->id,
            'photos' => [UploadedFile::fake()->image('first.jpg'), UploadedFile::fake()->image('second.png')],
        ];

        $response = $this->actingAs($user, 'sanctum')->post('/api/reports', $payload);

        $response->assertCreated()->assertJsonPath('data.report.title', $payload['title']);
        $report = Report::firstOrFail();
        $this->assertSame($user->id, $report->user_id);
        $this->assertCount(2, $report->photos);
        $this->assertDatabaseHas('report_statuses', ['report_id' => $report->id, 'status' => 'menunggu']);
        foreach ($report->photos as $photo) Storage::disk('public')->assertExists($photo->photo_path);
    }

    public function test_report_validation_rejects_invalid_category_coordinates_and_file(): void
    {
        $this->actingAs($this->user(), 'sanctum')->withHeaders(['Accept' => 'application/json'])->post('/api/reports', [
            'category_id' => DisasterCategory::where('slug', 'nonaktif')->value('id'),
            'title' => '', 'description' => '', 'location_address' => '',
            'latitude' => 100, 'longitude' => 200,
            'photos' => [UploadedFile::fake()->create('bad.pdf', 100, 'application/pdf')],
        ])->assertUnprocessable();
        $this->assertDatabaseCount('reports', 0);
    }

    public function test_masyarakat_sees_only_own_paginated_reports_and_cannot_see_other_detail(): void
    {
        $user = $this->user();
        $other = $this->user();
        for ($index = 0; $index < 16; $index++) $this->reportFor($user);
        $foreign = $this->reportFor($other);

        $this->actingAs($user, 'sanctum')->getJson('/api/reports')
            ->assertOk()->assertJsonCount(15, 'data.reports.data');
        $this->actingAs($user, 'sanctum')->getJson('/api/reports/'.$foreign->id)->assertNotFound();
    }

    public function test_admin_can_list_and_view_all_reports_but_masyarakat_cannot(): void
    {
        $report = $this->reportFor($this->user());
        $this->actingAs($this->user(), 'sanctum')->getJson('/api/admin/reports')->assertForbidden();
        $this->actingAs($this->user('admin_petugas'), 'sanctum')->getJson('/api/admin/reports')
            ->assertOk()->assertJsonPath('data.reports.data.0.id', $report->id);
        $this->actingAs($this->user('admin_petugas'), 'sanctum')->getJson('/api/admin/reports/'.$report->id)
            ->assertOk()->assertJsonPath('data.report.id', $report->id);
    }

    public function test_public_reports_are_anonymous_and_limited_to_visible_statuses(): void
    {
        $owner = $this->user();
        $other = $this->user();
        $visible = $this->reportFor($owner);
        $visible->update(['status' => 'diverifikasi']);
        $visible->photos()->create([
            'photo_path' => 'report-photos/map.jpg',
            'original_name' => 'private-original-name.jpg',
        ]);
        $visible->aidNeeds()->create(['item_name' => 'Air', 'status' => 'dibutuhkan', 'quantity' => 12, 'unit' => 'paket']);
        $visible->aidNeeds()->create(['item_name' => 'Obat', 'status' => 'diproses', 'quantity' => 2, 'unit' => 'box']);
        $visible->aidNeeds()->create(['item_name' => 'Selimut', 'status' => 'terpenuhi', 'quantity' => 5, 'unit' => 'buah']);
        $visible->aidNeeds()->create(['item_name' => 'Pakaian', 'status' => 'dibatalkan', 'quantity' => 3, 'unit' => 'paket']);
        $otherVisible = $this->reportFor($other);
        $otherVisible->update(['status' => 'selesai']);
        $waiting = $this->reportFor($owner);
        $rejected = $this->reportFor($other);
        $rejected->update(['status' => 'ditolak']);

        $this->getJson('/api/reports')->assertUnauthorized();
        $response = $this->getJson('/api/public-reports');
        $response->assertOk()->assertJsonCount(3, 'data.reports.data');
        $visibleIds = collect($response->json('data.reports.data'))->pluck('id')->all();
        $this->assertContains($otherVisible->id, $visibleIds);
        $this->assertContains($visible->id, $visibleIds);
        $this->assertContains($waiting->id, $visibleIds);
        $this->assertNotContains($rejected->id, $visibleIds);
        $response->assertJsonMissingPath('data.reports.data.0.owner');

        $visibleJson = collect($response->json('data.reports.data'))
            ->firstWhere('id', $visible->id);
        $this->assertSame([
            'id', 'victim_count', 'location_address', 'latitude', 'longitude',
            'created_at', 'status', 'category', 'photos', 'needs',
        ], array_keys($visibleJson));
        $this->assertSame(['name'], array_keys($visibleJson['category']));
        $this->assertSame(['url'], array_keys($visibleJson['photos'][0]));
        $this->assertSame(['dibutuhkan', 'diproses'], array_column($visibleJson['needs'], 'status'));
        $this->assertSame(
            ['item_name', 'status', 'quantity', 'unit'],
            array_keys($visibleJson['needs'][0]),
        );
    }

    public function test_public_reports_are_paginated_and_keep_existing_report_scope(): void
    {
        $owner = $this->user();
        for ($index = 0; $index < 16; $index++) {
            $report = $this->reportFor($owner);
            $report->update(['status' => 'diproses']);
        }

        $this->getJson('/api/public-reports')
            ->assertOk()
            ->assertJsonCount(15, 'data.reports.data')
            ->assertJsonPath('data.reports.current_page', 1);

        $this->actingAs($owner, 'sanctum')->getJson('/api/reports')
            ->assertOk()
            ->assertJsonCount(15, 'data.reports.data');
    }

    public function test_report_stores_structured_victim_conditions_and_overlapping_groups(): void
    {
        $payload = $this->payload() + [
            'victim_count' => 5,
            'victim_conditions' => [
                'baik' => 2,
                'luka_ringan' => 1,
                'luka_sedang' => 1,
                'luka_berat' => 0,
                'meninggal' => 0,
                'belum_diketahui' => 1,
            ],
            'vulnerable_groups' => [
                'anak_anak' => 2,
                'lansia' => 1,
                'disabilitas' => 1,
            ],
        ];

        $response = $this->actingAs($this->user(), 'sanctum')
            ->postJson('/api/reports', $payload);

        $response->assertCreated()
            ->assertJsonCount(6, 'data.report.victim_conditions')
            ->assertJsonPath('data.report.victim_conditions.0.condition', 'baik')
            ->assertJsonCount(3, 'data.report.vulnerable_groups');
        $this->assertDatabaseCount('report_victim_conditions', 6);
        $this->assertDatabaseCount('report_vulnerable_groups', 3);
    }

    public function test_structured_victim_conditions_must_match_victim_count(): void
    {
        $response = $this->actingAs($this->user(), 'sanctum')->postJson(
            '/api/reports',
            $this->payload() + [
                'victim_count' => 5,
                'victim_conditions' => ['baik' => 4],
            ],
        );

        $response->assertUnprocessable()
            ->assertJsonValidationErrors('victim_conditions');
        $this->assertDatabaseCount('reports', 0);
    }

    public function test_old_report_returns_empty_structured_victim_data(): void
    {
        $report = $this->reportFor($this->user());

        $this->actingAs(User::findOrFail($report->user_id), 'sanctum')
            ->getJson('/api/reports/' . $report->id)
            ->assertOk()
            ->assertJsonPath('data.report.victim_count', null)
            ->assertJsonPath('data.report.victim_condition', null)
            ->assertJsonCount(0, 'data.report.victim_conditions')
            ->assertJsonCount(0, 'data.report.vulnerable_groups');
    }

    public function test_structured_victim_data_is_returned_in_report_detail(): void
    {
        $report = $this->reportFor($this->user());
        $report->victimConditions()->createMany([
            ['condition' => 'baik', 'count' => 2],
            ['condition' => 'luka_ringan', 'count' => 1],
        ]);
        $report->vulnerableGroups()->create(['group' => 'anak_anak', 'count' => 2]);

        $this->actingAs(User::findOrFail($report->user_id), 'sanctum')
            ->getJson('/api/reports/' . $report->id)
            ->assertOk()
            ->assertJsonPath('data.report.victim_conditions.0.condition', 'baik')
            ->assertJsonPath('data.report.vulnerable_groups.0.group', 'anak_anak');
    }

    public function test_structured_victim_data_cascades_when_report_is_deleted(): void
    {
        $report = $this->reportFor($this->user());
        $condition = $report->victimConditions()->create(['condition' => 'baik', 'count' => 1]);
        $group = $report->vulnerableGroups()->create(['group' => 'lansia', 'count' => 1]);

        $report->delete();

        $this->assertDatabaseMissing('report_victim_conditions', ['id' => $condition->id]);
        $this->assertDatabaseMissing('report_vulnerable_groups', ['id' => $group->id]);
    }
}
