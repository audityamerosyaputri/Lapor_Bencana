<?php

namespace App\Console\Commands;

use App\Models\Role;
use App\Models\User;
use Illuminate\Console\Command;
use Illuminate\Support\Facades\Hash;

class CreateAdmin extends Command
{
    protected $signature = 'app:create-admin';
    protected $description = 'Create an admin/petugas account interactively';

    public function handle(): int
    {
        $name = $this->ask('Nama');
        $email = $this->ask('Email');
        $phone = $this->ask('Nomor telepon');
        $password = $this->secret('Password');
        $confirmation = $this->secret('Konfirmasi password');
        if ($password !== $confirmation || strlen((string) $password) < 8) {
            $this->error('Password minimal 8 karakter dan harus sama.');
            return self::FAILURE;
        }
        if (User::where('email', $email)->exists()) {
            $this->error('Email sudah digunakan.');
            return self::FAILURE;
        }
        $role = Role::where('slug', 'admin_petugas')->firstOrFail();
        User::create(['role_id' => $role->id, 'name' => $name, 'email' => $email, 'phone' => $phone, 'password' => Hash::make($password)]);
        $this->info('Akun admin/petugas berhasil dibuat.');
        return self::SUCCESS;
    }
}
