<?php

namespace App\Http\Controllers;

use App\Models\Role;
use App\Models\User;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\Hash;
use Illuminate\Validation\ValidationException;

class AuthController extends Controller
{
    public function register(Request $request): JsonResponse
    {
        $validated = $request->validate([
            'name' => ['required', 'string', 'max:255'],
            'email' => ['required', 'email', 'max:255', 'unique:users,email'],
            'phone' => ['required', 'string', 'max:30', 'unique:users,phone'],
            'password' => ['required', 'string', 'min:8', 'confirmed'],
        ]);

        $role = Role::where('slug', 'masyarakat')->firstOrFail();
        $user = User::create([
            'role_id' => $role->id,
            'name' => $validated['name'],
            'email' => $validated['email'],
            'phone' => $validated['phone'],
            'password' => Hash::make($validated['password']),
        ]);

        return response()->json([
            'success' => true,
            'message' => 'Registrasi berhasil',
            'data' => ['user' => $user->load('role'), 'token' => $user->createToken('api')->plainTextToken],
        ], 201);
    }

    public function login(Request $request): JsonResponse
    {
        $validated = $request->validate([
            'email' => ['required', 'email'],
            'password' => ['required', 'string'],
        ]);

        $user = User::with('role')->where('email', $validated['email'])->first();
        if (!$user || !$user->is_active || !Hash::check($validated['password'], $user->password)) {
            return response()->json(['success' => false, 'message' => 'Email atau password salah', 'errors' => []], 401);
        }

        return response()->json([
            'success' => true,
            'message' => 'Login berhasil',
            'data' => ['user' => $user, 'token' => $user->createToken('api')->plainTextToken],
        ]);
    }

    public function logout(Request $request): JsonResponse
    {
        $request->user()->currentAccessToken()?->delete();
        return response()->json(['success' => true, 'message' => 'Logout berhasil']);
    }

    public function user(Request $request): JsonResponse
    {
        return response()->json(['success' => true, 'data' => ['user' => $request->user()->load('role')]]);
    }

    public function updateProfile(Request $request): JsonResponse
    {
        $validated = $request->validate([
            'name' => ['required', 'string', 'max:255'],
            'email' => ['required', 'email', 'max:255', 'unique:users,email,' . $request->user()->id],
            'phone' => ['required', 'string', 'max:30', 'unique:users,phone,' . $request->user()->id],
            'date_of_birth' => ['nullable', 'date'],
            'address' => ['nullable', 'string'],
        ]);
        $request->user()->update($validated);
        return response()->json(['success' => true, 'message' => 'Profil berhasil diperbarui', 'data' => ['user' => $request->user()->fresh()->load('role')]]);
    }

    public function updatePassword(Request $request): JsonResponse
    {
        $validated = $request->validate([
            'current_password' => ['required', 'string'],
            'password' => ['required', 'string', 'min:8', 'confirmed'],
        ]);
        if (!Hash::check($validated['current_password'], $request->user()->password)) {
            throw ValidationException::withMessages(['current_password' => ['Password lama salah']]);
        }
        $user = $request->user();
        $user->update(['password' => Hash::make($validated['password'])]);
        $user->tokens()->delete();
        return response()->json(['success' => true, 'message' => 'Password berhasil diperbarui, silakan login kembali']);
    }
}
