<?php

namespace Tests\Feature;

use App\Models\Role;
use App\Models\User;
use Database\Seeders\RoleSeeder;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Illuminate\Support\Facades\Hash;
use Tests\TestCase;

class AuthenticationTest extends TestCase
{
    use RefreshDatabase;

    protected function setUp(): void
    {
        parent::setUp();
        $this->seed(RoleSeeder::class);
    }

    public function test_public_registration_creates_masyarakat(): void
    {
        $response = $this->postJson('/api/register', ['name'=>'Warga','email'=>'warga@example.com','phone'=>'08123456789','password'=>'password123','password_confirmation'=>'password123','role_id'=>999]);
        $response->assertCreated()->assertJsonPath('data.user.role.slug', 'masyarakat');
        $this->assertDatabaseHas('users', ['email'=>'warga@example.com']);
    }

    public function test_duplicate_email_is_rejected(): void
    {
        User::factory()->create(['email'=>'same@example.com']);
        $this->postJson('/api/register', ['name'=>'Warga','email'=>'same@example.com','phone'=>'08123456789','password'=>'password123','password_confirmation'=>'password123'])->assertUnprocessable();
    }

    public function test_login_and_authenticated_user_endpoint(): void
    {
        $user = User::factory()->create(['email'=>'login@example.com','password'=>'password123','role_id'=>Role::where('slug','masyarakat')->value('id')]);
        $login = $this->postJson('/api/login', ['email'=>$user->email,'password'=>'password123'])->assertOk();
        $token = $login->json('data.token');
        $this->withToken($token)->getJson('/api/user')->assertOk()->assertJsonMissingPath('data.user.password');
    }

    public function test_invalid_login_returns_unauthorized(): void
    {
        $this->postJson('/api/login', ['email'=>'missing@example.com','password'=>'wrongpass'])->assertUnauthorized();
    }

    public function test_logout_revokes_current_token(): void
    {
        $user = User::factory()->create(['role_id'=>Role::where('slug','masyarakat')->value('id')]);
        $token = $user->createToken('test')->plainTextToken;
        $this->withToken($token)->postJson('/api/logout')->assertOk();
        $this->assertDatabaseCount('personal_access_tokens', 0);
    }

    public function test_masyarakat_cannot_access_admin_route(): void
    {
        $user = User::factory()->create(['role_id'=>Role::where('slug','masyarakat')->value('id')]);
        $this->actingAs($user, 'sanctum')->getJson('/api/admin/ping')->assertForbidden();
    }

    public function test_admin_can_access_admin_route(): void
    {
        $user = User::factory()->create(['role_id'=>Role::where('slug','admin_petugas')->value('id')]);
        $this->actingAs($user, 'sanctum')->getJson('/api/admin/ping')->assertOk();
    }

    public function test_admin_route_rejects_guest_and_invalid_token(): void
    {
        $this->getJson('/api/admin/ping')->assertUnauthorized();
        $this->withToken('invalid-token')->getJson('/api/admin/ping')->assertUnauthorized();
    }

    public function test_user_without_role_is_rejected_safely(): void
    {
        $user = User::factory()->create(['role_id'=>null]);
        $this->actingAs($user, 'sanctum')->getJson('/api/admin/ping')->assertForbidden();
    }

    public function test_profile_update_is_authenticated_and_cannot_change_role(): void
    {
        $user = User::factory()->create(['role_id'=>Role::where('slug','masyarakat')->value('id')]);
        $response = $this->actingAs($user, 'sanctum')->putJson('/api/profile', [
            'name'=>'Updated', 'email'=>'updated@example.com', 'phone'=>'081299999999',
            'role_id'=>Role::where('slug','admin_petugas')->value('id'),
        ]);
        $response->assertOk()->assertJsonMissingPath('data.user.password')->assertJsonMissingPath('data.user.remember_token');
        $this->assertDatabaseHas('users', ['id'=>$user->id, 'name'=>'Updated', 'role_id'=>$user->role_id]);
        $this->app['auth']->forgetGuards();
        $this->putJson('/api/profile', [
            'name'=>'Guest',
            'email'=>'guest@example.com',
            'phone'=>'081200000001',
        ])->assertUnauthorized();
    }

    public function test_profile_update_rejects_duplicate_email(): void
    {
        $user = User::factory()->create(['role_id'=>Role::where('slug','masyarakat')->value('id')]);
        User::factory()->create(['email'=>'taken@example.com']);
        $this->actingAs($user, 'sanctum')->putJson('/api/profile', ['name'=>'A','email'=>'taken@example.com','phone'=>'081200000000'])->assertUnprocessable();
    }

    public function test_profile_update_persists_date_of_birth_and_address(): void
    {
        $user = User::factory()->create(['role_id'=>Role::where('slug','masyarakat')->value('id')]);
        $response = $this->actingAs($user, 'sanctum')->putJson('/api/profile', [
            'name'=>'Warga',
            'email'=>$user->email,
            'phone'=>'081200000000',
            'date_of_birth'=>'1995-06-17',
            'address'=>'Jalan Merdeka 1',
        ]);

        $response->assertOk()
            ->assertJsonPath('data.user.date_of_birth', '1995-06-17')
            ->assertJsonPath('data.user.address', 'Jalan Merdeka 1');
        $this->assertDatabaseHas('users', [
            'id'=>$user->id,
            'date_of_birth'=>'1995-06-17',
            'address'=>'Jalan Merdeka 1',
        ]);
    }

    public function test_profile_update_validates_date_of_birth(): void
    {
        $user = User::factory()->create(['role_id'=>Role::where('slug','masyarakat')->value('id')]);
        $this->actingAs($user, 'sanctum')->putJson('/api/profile', [
            'name'=>'Warga',
            'email'=>$user->email,
            'phone'=>'081200000000',
            'date_of_birth'=>'not-a-date',
        ])->assertUnprocessable();
    }

    public function test_password_update_requires_old_password_and_revokes_all_tokens(): void
    {
        $user = User::factory()->create(['password'=>'old-password','role_id'=>Role::where('slug','masyarakat')->value('id')]);
        $firstToken = $user->createToken('password-test-first')->plainTextToken;
        $secondToken = $user->createToken('password-test-second')->plainTextToken;

        $this->withToken($firstToken)->getJson('/api/user')->assertOk();
        $this->withToken($secondToken)->getJson('/api/user')->assertOk();

        $this->withToken($firstToken)
            ->putJson('/api/profile/password', ['current_password'=>'wrong-password','password'=>'new-password','password_confirmation'=>'new-password'])
            ->assertUnprocessable();
        $this->assertDatabaseCount('personal_access_tokens', 2);

        $this->withToken($firstToken)
            ->putJson('/api/profile/password', ['current_password'=>'old-password','password'=>'new-password','password_confirmation'=>'new-password'])
            ->assertOk();
        $this->assertDatabaseCount('personal_access_tokens', 0);
        $this->assertTrue(Hash::check('new-password', $user->fresh()->password));
        $this->app['auth']->forgetGuards();
        $this->withToken($firstToken)->getJson('/api/user')->assertUnauthorized();
        $this->app['auth']->forgetGuards();
        $this->withToken($secondToken)->getJson('/api/user')->assertUnauthorized();
        $this->postJson('/api/login', ['email'=>$user->email,'password'=>'new-password'])->assertOk();
    }

    public function test_password_update_rejects_bad_confirmation_and_guest(): void
    {
        $user = User::factory()->create(['password'=>'old-password','role_id'=>Role::where('slug','masyarakat')->value('id')]);
        $this->actingAs($user, 'sanctum')->putJson('/api/profile/password', ['current_password'=>'old-password','password'=>'new-password','password_confirmation'=>'different'])->assertUnprocessable();
        $this->app['auth']->forgetGuards();
        $this->putJson('/api/profile/password', [
            'current_password'=>'old-password',
            'password'=>'new-password',
            'password_confirmation'=>'new-password',
        ])->assertUnauthorized();
    }

    public function test_create_admin_command_uses_admin_role_and_hashes_password(): void
    {
        $this->artisan('app:create-admin')
            ->expectsQuestion('Nama', 'Officer')
            ->expectsQuestion('Email', 'officer@example.com')
            ->expectsQuestion('Nomor telepon', '081211111111')
            ->expectsQuestion('Password', 'secret-password')
            ->expectsQuestion('Konfirmasi password', 'secret-password')
            ->assertExitCode(0);
        $admin = User::where('email','officer@example.com')->firstOrFail();
        $this->assertSame('admin_petugas', $admin->role->slug);
        $this->assertTrue(Hash::check('secret-password', $admin->password));
    }
}
