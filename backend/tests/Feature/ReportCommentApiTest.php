<?php

namespace Tests\Feature;

use App\Models\DisasterCategory;
use App\Models\Report;
use App\Models\ReportComment;
use App\Models\Role;
use App\Models\User;
use Database\Seeders\RoleSeeder;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Tests\TestCase;

class ReportCommentApiTest extends TestCase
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

    private function report(User $owner): Report
    {
        return Report::create([
            'user_id' => $owner->id, 'category_id' => DisasterCategory::first()->id,
            'report_number' => 'TEST-' . uniqid(), 'title' => 'Laporan', 'description' => 'Deskripsi',
            'location_address' => 'Lokasi', 'latitude' => -6.2, 'longitude' => 106.8, 'status' => 'menunggu',
        ]);
    }

    private function comment(Report $report, User $user, string $text = 'Komentar'): ReportComment
    {
        return $report->comments()->create(['user_id' => $user->id, 'comment' => $text]);
    }

    public function test_guest_cannot_read_or_write_comments(): void
    {
        $report = $this->report($this->user('masyarakat'));
        $this->getJson("/api/reports/{$report->id}/comments")->assertUnauthorized();
        $this->postJson("/api/reports/{$report->id}/comments", ['comment' => 'Test'])->assertUnauthorized();
    }

    public function test_owner_can_list_and_create_comment_without_spoofing_identity(): void
    {
        $owner = $this->user('masyarakat');
        $admin = $this->user('admin_petugas');
        $report = $this->report($owner);
        $response = $this->actingAs($owner, 'sanctum')->postJson("/api/reports/{$report->id}/comments", [
            'comment' => 'Komentar warga', 'user_id' => $admin->id, 'role' => 'admin_petugas', 'report_id' => 999,
        ]);
        $response->assertCreated()->assertJsonPath('data.comment.user.id', $owner->id)->assertJsonPath('data.comment.user.role.slug', 'masyarakat');
        $this->assertDatabaseHas('report_comments', ['report_id' => $report->id, 'user_id' => $owner->id, 'comment' => 'Komentar warga']);
        $this->actingAs($owner, 'sanctum')->getJson("/api/reports/{$report->id}/comments")
            ->assertOk()->assertJsonPath('data.comments.data.0.comment', 'Komentar warga')
            ->assertJsonMissingPath('data.comments.data.0.user.password');
    }

    public function test_community_cannot_access_or_comment_on_foreign_report(): void
    {
        $owner = $this->user('masyarakat');
        $other = $this->user('masyarakat');
        $report = $this->report($owner);
        $comment = $this->comment($report, $owner);
        $this->actingAs($other, 'sanctum')->getJson("/api/reports/{$report->id}/comments")->assertForbidden();
        $this->actingAs($other, 'sanctum')->postJson("/api/reports/{$report->id}/comments", ['comment' => 'Tidak boleh'])->assertForbidden();
        $this->actingAs($other, 'sanctum')->putJson("/api/reports/{$report->id}/comments/{$comment->id}", ['comment' => 'Tidak boleh'])->assertForbidden();
        $this->actingAs($other, 'sanctum')->deleteJson("/api/reports/{$report->id}/comments/{$comment->id}")->assertForbidden();
    }

    public function test_admin_can_read_write_edit_and_delete_any_comment(): void
    {
        $owner = $this->user('masyarakat');
        $admin = $this->user('admin_petugas');
        $report = $this->report($owner);
        $comment = $this->comment($report, $owner);
        $base = "/api/reports/{$report->id}/comments";
        $this->actingAs($admin, 'sanctum')->getJson($base)->assertOk()->assertJsonPath('data.comments.data.0.user.role.slug', 'masyarakat');
        $created = $this->actingAs($admin, 'sanctum')->postJson($base, ['comment' => 'Catatan admin'])->assertCreated();
        $adminCommentId = $created->json('data.comment.id');
        $this->actingAs($admin, 'sanctum')->putJson("$base/{$comment->id}", ['comment' => 'Diedit admin'])->assertOk();
        $this->actingAs($admin, 'sanctum')->deleteJson("$base/{$adminCommentId}")->assertOk();
        $this->assertDatabaseMissing('report_comments', ['id' => $adminCommentId]);
    }

    public function test_writer_can_edit_and_delete_own_comment_but_comment_route_must_match(): void
    {
        $owner = $this->user('masyarakat');
        $otherReport = $this->report($this->user('masyarakat'));
        $report = $this->report($owner);
        $comment = $this->comment($report, $owner);
        $base = "/api/reports/{$report->id}/comments/{$comment->id}";
        $this->actingAs($owner, 'sanctum')->putJson($base, ['comment' => 'Diperbarui'])->assertOk();
        $this->actingAs($owner, 'sanctum')->putJson("/api/reports/{$otherReport->id}/comments/{$comment->id}", ['comment' => 'Salah laporan'])->assertNotFound();
        $this->actingAs($owner, 'sanctum')->deleteJson($base)->assertOk();
        $this->assertDatabaseMissing('report_comments', ['id' => $comment->id]);
    }

    public function test_comment_validation_rejects_blank_whitespace_and_overlong_content(): void
    {
        $owner = $this->user('masyarakat');
        $report = $this->report($owner);
        $url = "/api/reports/{$report->id}/comments";
        foreach (['', '   ', str_repeat('a', 5001)] as $comment) {
            $this->actingAs($owner, 'sanctum')->postJson($url, ['comment' => $comment])->assertUnprocessable();
        }
    }

    public function test_comments_are_chronological_and_do_not_expose_sensitive_user_fields(): void
    {
        $owner = $this->user('masyarakat');
        $report = $this->report($owner);
        $first = $this->comment($report, $owner, 'Pertama');
        $second = $this->comment($report, $owner, 'Kedua');
        $first->update(['created_at' => now()->subMinute()]);
        $second->update(['created_at' => now()]);
        $this->actingAs($owner, 'sanctum')->getJson("/api/reports/{$report->id}/comments")
            ->assertJsonPath('data.comments.data.0.comment', 'Pertama')
            ->assertJsonPath('data.comments.data.1.comment', 'Kedua')
            ->assertJsonMissingPath('data.comments.data.0.user.password')
            ->assertJsonMissingPath('data.comments.data.0.user.remember_token');
    }
}
