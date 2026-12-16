<?php

namespace Tests\Feature;

use App\Models\DisasterCategory;
use App\Models\Report;
use App\Models\Role;
use App\Models\User;
use Database\Seeders\RoleSeeder;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Illuminate\Support\Facades\Hash;
use Tests\TestCase;

class AdminUserManagementTest extends TestCase
{
    use RefreshDatabase;

    protected function setUp(): void
    {
        parent::setUp();
        $this->seed(RoleSeeder::class);
    }

    public function test_admin_can_list_users_with_pagination_and_without_secrets(): void
    {
        $admin = $this->makeUser('admin_petugas');
        $this->makeUser('masyarakat', ['name' => 'First resident']);
        $newest = $this->makeUser('masyarakat', ['name' => 'Second resident']);

        $response = $this->actingAs($admin, 'sanctum')
            ->getJson('/api/admin/users?per_page=1');

        $response->assertOk()
            ->assertJsonPath('success', true)
            ->assertJsonPath('data.users.total', 3)
            ->assertJsonPath('data.users.per_page', 1)
            ->assertJsonPath('data.users.data.0.id', $newest->id)
            ->assertJsonMissingPath('data.users.data.0.password')
            ->assertJsonMissingPath('data.users.data.0.remember_token')
            ->assertJsonMissingPath('data.users.data.0.tokens');
    }

    public function test_masyarakat_and_guests_cannot_access_admin_user_endpoints(): void
    {
        $resident = $this->makeUser('masyarakat');

        $this->actingAs($resident, 'sanctum')
            ->getJson('/api/admin/users')
            ->assertForbidden();

        $this->app['auth']->forgetGuards();
        $this->getJson('/api/admin/users')->assertUnauthorized();
    }

    public function test_admin_can_search_and_filter_users(): void
    {
        $admin = $this->makeUser('admin_petugas');
        $match = $this->makeUser('masyarakat', [
            'name' => 'Searchable Resident',
            'email' => 'resident-search@example.com',
            'phone' => '081234560001',
            'is_active' => false,
        ]);
        $this->makeUser('admin_petugas', ['name' => 'Other Admin']);

        $this->actingAs($admin, 'sanctum')
            ->getJson('/api/admin/users?search=Searchable&role_id='.$match->role_id.'&is_active=0')
            ->assertOk()
            ->assertJsonPath('data.users.total', 1)
            ->assertJsonPath('data.users.data.0.id', $match->id)
            ->assertJsonPath('data.users.data.0.is_active', false)
            ->assertJsonPath('data.users.data.0.role.slug', 'masyarakat');
    }

    public function test_admin_can_view_detail_of_an_inactive_user_without_secrets(): void
    {
        $admin = $this->makeUser('admin_petugas');
        $target = $this->makeUser('masyarakat', ['is_active' => false]);

        $this->actingAs($admin, 'sanctum')
            ->getJson('/api/admin/users/'.$target->id)
            ->assertOk()
            ->assertJsonPath('data.user.id', $target->id)
            ->assertJsonPath('data.user.role.slug', 'masyarakat')
            ->assertJsonPath('data.user.is_active', false)
            ->assertJsonMissingPath('data.user.password')
            ->assertJsonMissingPath('data.user.remember_token')
            ->assertJsonMissingPath('data.user.tokens');
    }

    public function test_admin_can_update_user_profile_fields(): void
    {
        $admin = $this->makeUser('admin_petugas');
        $target = $this->makeUser('masyarakat');

        $this->actingAs($admin, 'sanctum')
            ->putJson('/api/admin/users/'.$target->id, [
                'name' => 'Updated Resident',
                'email' => 'updated-resident@example.com',
                'phone' => '081234560002',
                'date_of_birth' => '1990-04-15',
                'address' => 'Jalan Aman 10',
            ])
            ->assertOk()
            ->assertJsonPath('data.user.name', 'Updated Resident')
            ->assertJsonPath('data.user.date_of_birth', '1990-04-15')
            ->assertJsonPath('data.user.address', 'Jalan Aman 10')
            ->assertJsonMissingPath('data.user.password')
            ->assertJsonMissingPath('data.user.remember_token');

        $this->assertDatabaseHas('users', [
            'id' => $target->id,
            'email' => 'updated-resident@example.com',
            'phone' => '081234560002',
        ]);
    }

    public function test_admin_can_change_user_role_but_cannot_set_an_empty_role(): void
    {
        $admin = $this->makeUser('admin_petugas');
        $target = $this->makeUser('masyarakat');
        $adminRoleId = Role::where('slug', 'admin_petugas')->value('id');

        $this->actingAs($admin, 'sanctum')
            ->putJson('/api/admin/users/'.$target->id, ['role_id' => $adminRoleId])
            ->assertOk()
            ->assertJsonPath('data.user.role.slug', 'admin_petugas');

        $this->putJson('/api/admin/users/'.$target->id, ['role_id' => null])
            ->assertUnprocessable();
        $this->assertDatabaseHas('users', ['id' => $target->id, 'role_id' => $adminRoleId]);
    }

    public function test_admin_can_deactivate_another_user_and_revokes_all_tokens(): void
    {
        $admin = $this->makeUser('admin_petugas');
        $target = $this->makeUser('masyarakat', [
            'password' => 'target-password',
        ]);
        $firstToken = $target->createToken('first')->plainTextToken;
        $secondToken = $target->createToken('second')->plainTextToken;

        $this->actingAs($admin, 'sanctum')
            ->patchJson('/api/admin/users/'.$target->id.'/status', ['is_active' => false])
            ->assertOk()
            ->assertJsonPath('data.user.is_active', false)
            ->assertJsonMissingPath('data.user.password')
            ->assertJsonMissingPath('data.user.remember_token');

        $this->assertDatabaseCount('personal_access_tokens', 0);
        $this->app['auth']->forgetGuards();
        $this->withToken($firstToken)->getJson('/api/user')->assertUnauthorized();
        $this->app['auth']->forgetGuards();
        $this->withToken($secondToken)->getJson('/api/user')->assertUnauthorized();
        $this->postJson('/api/login', [
            'email' => $target->email,
            'password' => 'target-password',
        ])->assertUnauthorized();
    }

    public function test_admin_cannot_deactivate_themselves_through_status_or_update(): void
    {
        $admin = $this->makeUser('admin_petugas');

        $this->actingAs($admin, 'sanctum')
            ->patchJson('/api/admin/users/'.$admin->id.'/status', ['is_active' => false])
            ->assertUnprocessable();

        $this->putJson('/api/admin/users/'.$admin->id, ['is_active' => false])
            ->assertUnprocessable();
        $this->assertDatabaseHas('users', ['id' => $admin->id, 'is_active' => true]);
    }

    public function test_admin_can_reactivate_user_and_read_inactive_user_detail(): void
    {
        $admin = $this->makeUser('admin_petugas');
        $target = $this->makeUser('masyarakat', ['is_active' => false]);

        $this->actingAs($admin, 'sanctum')
            ->getJson('/api/admin/users/'.$target->id)
            ->assertOk()
            ->assertJsonPath('data.user.is_active', false);

        $this->patchJson('/api/admin/users/'.$target->id.'/status', ['is_active' => true])
            ->assertOk()
            ->assertJsonPath('data.user.is_active', true);
        $this->assertDatabaseHas('users', ['id' => $target->id, 'is_active' => true]);
    }

    public function test_admin_password_reset_revokes_all_target_tokens_and_hides_secrets(): void
    {
        $admin = $this->makeUser('admin_petugas');
        $target = $this->makeUser('masyarakat', ['password' => 'old-password']);
        $firstToken = $target->createToken('reset-first')->plainTextToken;
        $secondToken = $target->createToken('reset-second')->plainTextToken;

        $this->actingAs($admin, 'sanctum')
            ->putJson('/api/admin/users/'.$target->id.'/password', [
                'password' => 'new-password',
                'password_confirmation' => 'new-password',
            ])
            ->assertOk()
            ->assertJsonPath('success', true)
            ->assertJsonMissingPath('data.user.password')
            ->assertJsonMissingPath('data.user.token')
            ->assertJsonMissingPath('data.token');

        $this->assertTrue(Hash::check('new-password', $target->fresh()->password));
        $this->assertDatabaseCount('personal_access_tokens', 0);
        $this->app['auth']->forgetGuards();
        $this->withToken($firstToken)->getJson('/api/user')->assertUnauthorized();
        $this->app['auth']->forgetGuards();
        $this->withToken($secondToken)->getJson('/api/user')->assertUnauthorized();
        $this->postJson('/api/login', [
            'email' => $target->email,
            'password' => 'new-password',
        ])->assertOk();
    }

    public function test_admin_user_update_keeps_email_and_phone_unique(): void
    {
        $admin = $this->makeUser('admin_petugas');
        $target = $this->makeUser('masyarakat', ['phone' => '081234560010']);
        $other = $this->makeUser('masyarakat', [
            'email' => 'other-resident@example.com',
            'phone' => '081234560011',
        ]);

        $this->actingAs($admin, 'sanctum')
            ->putJson('/api/admin/users/'.$target->id, [
                'email' => $other->email,
            ])
            ->assertUnprocessable();

        $this->putJson('/api/admin/users/'.$target->id, [
            'phone' => $other->phone,
        ])->assertUnprocessable();
    }

    public function test_admin_cannot_assign_missing_role_and_status_must_be_boolean(): void
    {
        $admin = $this->makeUser('admin_petugas');
        $target = $this->makeUser('masyarakat');

        $this->actingAs($admin, 'sanctum')
            ->putJson('/api/admin/users/'.$target->id, ['role_id' => 999999])
            ->assertUnprocessable();

        $this->patchJson('/api/admin/users/'.$target->id.'/status', ['is_active' => 'not-bool'])
            ->assertUnprocessable();
    }

    public function test_deactivation_does_not_delete_users_existing_reports(): void
    {
        $admin = $this->makeUser('admin_petugas');
        $target = $this->makeUser('masyarakat');
        $category = DisasterCategory::create([
            'name' => 'Banjir',
            'slug' => 'banjir-test',
            'is_active' => true,
        ]);
        $report = Report::create([
            'user_id' => $target->id,
            'category_id' => $category->id,
            'report_number' => 'LBR-USER-MGMT-1',
            'title' => 'Laporan warga',
            'description' => 'Keterangan laporan',
            'location_address' => 'Jalan Aman',
            'latitude' => -6.2,
            'longitude' => 106.8,
        ]);

        $this->actingAs($admin, 'sanctum')
            ->patchJson('/api/admin/users/'.$target->id.'/status', ['is_active' => false])
            ->assertOk();

        $this->assertDatabaseHas('reports', [
            'id' => $report->id,
            'user_id' => $target->id,
        ]);
        $this->assertDatabaseHas('users', ['id' => $target->id, 'is_active' => false]);
    }

    public function test_new_users_default_to_active_and_inactive_users_cannot_login(): void
    {
        $user = User::factory()->create([
            'role_id' => Role::where('slug', 'masyarakat')->value('id'),
            'password' => 'valid-password',
        ]);
        $this->assertTrue($user->fresh()->is_active);

        $user->update(['is_active' => false]);
        $this->postJson('/api/login', [
            'email' => $user->email,
            'password' => 'valid-password',
        ])->assertUnauthorized()->assertJsonPath('message', 'Email atau password salah');
    }

    private function makeUser(string $role, array $attributes = []): User
    {
        return User::factory()->create(array_merge([
            'role_id' => Role::where('slug', $role)->value('id'),
            'is_active' => true,
        ], $attributes));
    }
}
