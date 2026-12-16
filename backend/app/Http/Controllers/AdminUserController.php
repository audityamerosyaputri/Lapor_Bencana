<?php

namespace App\Http\Controllers;

use App\Models\User;
use App\Services\AuditLogService;
use Illuminate\Database\Eloquent\Builder;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Hash;
use Illuminate\Validation\Rule;
use Illuminate\Validation\ValidationException;

class AdminUserController extends Controller
{
    public function index(Request $request): JsonResponse
    {
        $filters = $request->validate([
            'search' => ['sometimes', 'nullable', 'string', 'max:255'],
            'role_id' => ['sometimes', 'nullable', 'integer', 'exists:roles,id'],
            'is_active' => ['sometimes', 'nullable', 'boolean'],
            'per_page' => ['sometimes', 'integer', 'min:1', 'max:100'],
        ]);

        $query = User::query()->with('role');
        if (($search = trim((string) ($filters['search'] ?? ''))) !== '') {
            $query->where(function (Builder $builder) use ($search): void {
                $builder->where('name', 'like', "%{$search}%")
                    ->orWhere('email', 'like', "%{$search}%")
                    ->orWhere('phone', 'like', "%{$search}%");
            });
        }
        if (array_key_exists('role_id', $filters) && $filters['role_id'] !== null) {
            $query->where('role_id', $filters['role_id']);
        }
        if (array_key_exists('is_active', $filters) && $filters['is_active'] !== null) {
            $query->where('is_active', $filters['is_active']);
        }

        $users = $query
            ->orderByDesc('created_at')
            ->orderByDesc('id')
            ->paginate($filters['per_page'] ?? 15);
        $users->through(fn (User $user): array => $this->adminUserData($user));

        return response()->json([
            'success' => true,
            'data' => ['users' => $users],
        ]);
    }

    public function show(User $user): JsonResponse
    {
        return response()->json([
            'success' => true,
            'data' => ['user' => $this->adminUserData($user->load('role'))],
        ]);
    }

    public function update(Request $request, User $user, AuditLogService $auditLogs): JsonResponse
    {
        $validated = $request->validate([
            'name' => ['sometimes', 'required', 'string', 'max:255'],
            'email' => [
                'sometimes', 'required', 'email', 'max:255',
                Rule::unique('users', 'email')->ignore($user->id),
            ],
            'phone' => [
                'sometimes', 'required', 'string', 'max:30',
                Rule::unique('users', 'phone')->ignore($user->id),
            ],
            'date_of_birth' => ['sometimes', 'nullable', 'date'],
            'address' => ['sometimes', 'nullable', 'string'],
            'role_id' => ['sometimes', 'required', 'integer', 'exists:roles,id'],
            'is_active' => ['sometimes', 'required', 'boolean'],
        ]);

        $this->preventSelfDeactivation($request, $user, $validated['is_active'] ?? null);
        $oldValues = $this->auditValues($user, array_keys($validated));

        DB::transaction(function () use ($request, $user, $validated, $oldValues, $auditLogs): void {
            $user->update($validated);
            if (array_key_exists('is_active', $validated) && !$validated['is_active']) {
                $user->tokens()->delete();
            }
            $user->refresh();
            $newValues = $this->auditValues($user, array_keys($validated));
            $profileFields = array_values(array_diff(array_keys($validated), ['is_active']));
            if ($profileFields !== []) {
                $oldProfile = array_intersect_key($oldValues, array_flip($profileFields));
                $newProfile = array_intersect_key($newValues, array_flip($profileFields));
                if ($oldProfile !== $newProfile) {
                    $auditLogs->record(
                        $request->user(),
                        'user.updated',
                        $user,
                        'Admin memperbarui data pengguna.',
                        $oldProfile,
                        $newProfile,
                    );
                }
            }
            if (array_key_exists('is_active', $validated)
                && $oldValues['is_active'] !== $newValues['is_active']) {
                $isActive = (bool) $newValues['is_active'];
                $auditLogs->record(
                    $request->user(),
                    $isActive ? 'user.activated' : 'user.deactivated',
                    $user,
                    $isActive ? 'Admin mengaktifkan akun pengguna.' : 'Admin menonaktifkan akun pengguna.',
                    ['is_active' => $oldValues['is_active']],
                    ['is_active' => $newValues['is_active']],
                );
            }
        });

        return response()->json([
            'success' => true,
            'message' => 'Data pengguna berhasil diperbarui.',
            'data' => ['user' => $this->adminUserData($user->fresh()->load('role'))],
        ]);
    }

    public function updateStatus(Request $request, User $user, AuditLogService $auditLogs): JsonResponse
    {
        $validated = $request->validate([
            'is_active' => ['required', 'boolean'],
        ]);
        $this->preventSelfDeactivation($request, $user, $validated['is_active']);

        $oldIsActive = (bool) $user->is_active;
        DB::transaction(function () use ($request, $user, $validated, $oldIsActive, $auditLogs): void {
            $user->update(['is_active' => $validated['is_active']]);
            if (!$validated['is_active']) {
                $user->tokens()->delete();
            }
            if ($oldIsActive !== (bool) $validated['is_active']) {
                $isActive = (bool) $validated['is_active'];
                $auditLogs->record(
                    $request->user(),
                    $isActive ? 'user.activated' : 'user.deactivated',
                    $user,
                    $isActive ? 'Admin mengaktifkan akun pengguna.' : 'Admin menonaktifkan akun pengguna.',
                    ['is_active' => $oldIsActive],
                    ['is_active' => $isActive],
                );
            }
        });

        return response()->json([
            'success' => true,
            'message' => $validated['is_active']
                ? 'Pengguna berhasil diaktifkan.'
                : 'Pengguna berhasil dinonaktifkan.',
            'data' => ['user' => $this->adminUserData($user->fresh()->load('role'))],
        ]);
    }

    public function resetPassword(Request $request, User $user, AuditLogService $auditLogs): JsonResponse
    {
        $validated = $request->validate([
            'password' => ['required', 'string', 'min:8', 'confirmed'],
        ]);

        DB::transaction(function () use ($request, $user, $validated, $auditLogs): void {
            $user->update(['password' => Hash::make($validated['password'])]);
            $user->tokens()->delete();
            $auditLogs->record(
                $request->user(),
                'user.password_reset',
                $user,
                'Admin mereset password pengguna dan mencabut semua tokennya.',
            );
        });

        return response()->json([
            'success' => true,
            'message' => 'Password pengguna berhasil direset. Semua sesi pengguna telah dicabut.',
        ]);
    }

    private function preventSelfDeactivation(Request $request, User $target, mixed $isActive): void
    {
        if ($isActive === false || $isActive === 0 || $isActive === '0') {
            if ((int) $request->user()->getKey() === (int) $target->getKey()) {
                throw ValidationException::withMessages([
                    'is_active' => ['Admin tidak dapat menonaktifkan akunnya sendiri.'],
                ]);
            }
        }
    }

    private function adminUserData(User $user): array
    {
        return $user->makeVisible('is_active')->toArray();
    }

    /** @param array<int, string> $fields
     *  @return array<string, mixed>
     */
    private function auditValues(User $user, array $fields): array
    {
        $values = [];
        foreach ($fields as $field) {
            $value = $user->getAttribute($field);
            $values[$field] = $value instanceof \DateTimeInterface
                ? $value->format(DATE_ATOM)
                : $value;
        }

        return $values;
    }
}
