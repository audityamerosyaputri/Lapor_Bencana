<?php

namespace Tests\Feature;

use App\Models\DisasterCategory;
use App\Models\Report;
use App\Models\ReportPhoto;
use App\Models\Role;
use App\Models\User;
use Database\Seeders\RoleSeeder;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Illuminate\Http\UploadedFile;
use Illuminate\Support\Facades\Storage;
use Tests\TestCase;

class SosReportCompletionApiTest extends TestCase
{
    use RefreshDatabase;

    protected function setUp(): void
    {
        parent::setUp();
        $this->seed(RoleSeeder::class);
        DisasterCategory::create(['name' => 'Bencana Lainnya', 'slug' => 'bencana-lainnya', 'is_active' => true]);
        DisasterCategory::create(['name' => 'Banjir', 'slug' => 'banjir', 'is_active' => true]);
        DisasterCategory::create(['name' => 'Nonaktif', 'slug' => 'nonaktif', 'is_active' => false]);
    }

    private function user(string $role = 'masyarakat'): User
    {
        return User::factory()->create(['role_id' => Role::where('slug', $role)->value('id')]);
    }

    private function sosReport(User $owner): Report
    {
        return Report::create([
            'user_id' => $owner->id,
            'category_id' => DisasterCategory::where('slug', 'bencana-lainnya')->value('id'),
            'report_number' => 'SOS-' . uniqid(),
            'title' => 'SOS - Butuh bantuan segera',
            'description' => 'SOS satu ketukan. Pengirim membutuhkan bantuan segera. Rincian belum diisi.',
            'victim_count' => 0,
            'location_address' => 'Koordinat: -0.95, 100.35',
            'latitude' => -0.95,
            'longitude' => 100.35,
            'status' => 'menunggu',
            'priority' => 'kritis',
            'is_sos' => true,
        ]);
    }

    private function completionPayload(): array
    {
        return [
            'category_id' => DisasterCategory::where('slug', 'banjir')->value('id'),
            'victim_condition' => 'Mengalami luka ringan',
            'has_victims' => true,
            'victim_count' => 2,
            'victim_conditions' => ['luka_ringan' => 2],
            'additional_notes' => 'Butuh bantuan medis.',
            'needs' => ['Air minum', ' Obat ', 'Air minum'],
        ];
    }

    public function test_owner_completes_existing_sos_adds_photos_and_admin_can_see_details(): void
    {
        Storage::fake('public');
        $owner = $this->user();
        $admin = $this->user('admin_petugas');
        $report = $this->sosReport($owner);
        Storage::disk('public')->put('report-photos/old.jpg', 'old photo');
        $report->photos()->create(['photo_path' => 'report-photos/old.jpg', 'original_name' => 'old.jpg']);
        $originalStatus = $report->status;
        $originalPriority = $report->priority->value;

        $response = $this->actingAs($owner, 'sanctum')->post(
            "/api/reports/{$report->id}/sos-details",
            $this->completionPayload() + [
                'photos' => [UploadedFile::fake()->image('new.jpg')],
            ],
        );

        $response->assertOk()
            ->assertJsonPath('data.report.id', $report->id)
            ->assertJsonPath('data.report.category.id', DisasterCategory::where('slug', 'banjir')->value('id'))
            ->assertJsonPath('data.report.victim_count', 2)
            ->assertJsonPath('data.report.victim_condition', 'Mengalami luka ringan')
            ->assertJsonPath('data.report.additional_notes', 'Butuh bantuan medis.')
            ->assertJsonCount(1, 'data.report.victim_conditions')
            ->assertJsonCount(2, 'data.report.needs')
            ->assertJsonCount(2, 'data.report.photos');

        $this->assertDatabaseCount('reports', 1);
        $this->assertDatabaseCount('aid_needs', 2);
        $this->assertDatabaseCount('report_photos', 2);
        $report->refresh();
        $this->assertSame($originalStatus, $report->status);
        $this->assertSame($originalPriority, $report->priority->value);
        Storage::disk('public')->assertExists('report-photos/old.jpg');
        $this->assertCount(2, $report->photos()->get());

        $this->actingAs($admin, 'sanctum')->getJson("/api/admin/reports/{$report->id}")
            ->assertOk()
            ->assertJsonPath('data.report.id', $report->id)
            ->assertJsonPath('data.report.priority', 'kritis')
            ->assertJsonPath('data.report.additional_notes', 'Butuh bantuan medis.')
            ->assertJsonPath('data.report.needs.0.item_name', 'Air minum');
    }

    public function test_guest_and_non_owner_cannot_complete_sos(): void
    {
        $owner = $this->user();
        $other = $this->user();
        $report = $this->sosReport($owner);
        $url = "/api/reports/{$report->id}/sos-details";

        $this->postJson($url, $this->completionPayload())->assertUnauthorized();
        $this->actingAs($other, 'sanctum')->postJson($url, $this->completionPayload())->assertNotFound();
        $this->actingAs($this->user('admin_petugas'), 'sanctum')
            ->postJson($url, $this->completionPayload())->assertForbidden();
        $this->assertDatabaseCount('reports', 1);
    }

    public function test_regular_report_is_not_accepted_by_sos_completion_endpoint(): void
    {
        $owner = $this->user();
        $report = $this->sosReport($owner);
        $report->update(['title' => 'Laporan biasa', 'is_sos' => false]);

        $this->actingAs($owner, 'sanctum')
            ->postJson("/api/reports/{$report->id}/sos-details", $this->completionPayload())
            ->assertNotFound();
        $this->assertDatabaseCount('reports', 1);
    }

    public function test_invalid_category_victim_data_and_photo_are_rejected_without_changes(): void
    {
        Storage::fake('public');
        $owner = $this->user();
        $report = $this->sosReport($owner);
        $payload = $this->completionPayload();
        $payload['category_id'] = DisasterCategory::where('slug', 'nonaktif')->value('id');
        $payload['victim_conditions'] = ['luka_ringan' => 1];
        $payload['photos'] = [UploadedFile::fake()->create('malware.pdf', 100, 'application/pdf')];

        $this->actingAs($owner, 'sanctum')
            ->post("/api/reports/{$report->id}/sos-details", $payload)
            ->assertUnprocessable();

        $this->assertDatabaseCount('reports', 1);
        $this->assertDatabaseCount('aid_needs', 0);
        $this->assertDatabaseCount('report_photos', 0);
        $this->assertSame(0, $report->fresh()->victim_count);
        $this->assertSame(DisasterCategory::where('slug', 'bencana-lainnya')->value('id'), $report->fresh()->category_id);
    }

    public function test_no_victims_are_stored_as_zero_and_status_and_priority_are_unchanged(): void
    {
        $owner = $this->user();
        $report = $this->sosReport($owner);
        $payload = $this->completionPayload();
        $payload['has_victims'] = false;
        $payload['victim_count'] = 0;
        $payload['status'] = 'selesai';
        $payload['priority'] = 'rendah';
        $payload['user_id'] = $this->user('admin_petugas')->id;
        unset($payload['victim_conditions']);

        $this->actingAs($owner, 'sanctum')
            ->postJson("/api/reports/{$report->id}/sos-details", $payload)
            ->assertOk()
            ->assertJsonPath('data.report.victim_count', 0);

        $this->assertSame('menunggu', $report->fresh()->status);
        $this->assertSame('kritis', $report->fresh()->priority->value);
    }

    public function test_storage_or_database_failure_rolls_back_details_and_removes_new_files(): void
    {
        Storage::fake('public');
        $owner = $this->user();
        $report = $this->sosReport($owner);
        Storage::disk('public')->put('report-photos/old.jpg', 'old photo');
        $report->photos()->create(['photo_path' => 'report-photos/old.jpg', 'original_name' => 'old.jpg']);

        ReportPhoto::creating(static function (): void {
            throw new \RuntimeException('Simulated report photo insert failure.');
        });

        try {
            $this->actingAs($owner, 'sanctum')->post(
                "/api/reports/{$report->id}/sos-details",
                $this->completionPayload() + ['photos' => [UploadedFile::fake()->image('new.jpg')]],
            )->assertInternalServerError();
        } finally {
            ReportPhoto::flushEventListeners();
        }

        $this->assertDatabaseCount('reports', 1);
        $this->assertDatabaseCount('aid_needs', 0);
        $this->assertDatabaseCount('report_photos', 1);
        $this->assertSame(0, $report->fresh()->victim_count);
        Storage::disk('public')->assertExists('report-photos/old.jpg');
        $this->assertCount(1, Storage::disk('public')->allFiles('report-photos'));
    }

    public function test_additional_photos_cannot_exceed_existing_ten_photo_limit(): void
    {
        Storage::fake('public');
        $owner = $this->user();
        $report = $this->sosReport($owner);
        for ($index = 0; $index < 10; $index++) {
            $path = "report-photos/old-{$index}.jpg";
            Storage::disk('public')->put($path, 'old photo');
            $report->photos()->create(['photo_path' => $path, 'original_name' => "old-{$index}.jpg"]);
        }

        $this->actingAs($owner, 'sanctum')->post(
            "/api/reports/{$report->id}/sos-details",
            $this->completionPayload() + ['photos' => [UploadedFile::fake()->image('eleventh.jpg')]],
        )->assertUnprocessable()->assertJsonValidationErrors('photos');

        $this->assertDatabaseCount('reports', 1);
        $this->assertDatabaseCount('report_photos', 10);
        $this->assertDatabaseCount('aid_needs', 0);
        $this->assertSame(0, $report->fresh()->victim_count);
    }
}
