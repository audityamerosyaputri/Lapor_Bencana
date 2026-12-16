<?php

namespace App\Models;

// use Illuminate\Contracts\Auth\MustVerifyEmail;
use Database\Factories\UserFactory;
use Illuminate\Database\Eloquent\Attributes\Fillable;
use Illuminate\Database\Eloquent\Attributes\Hidden;
use Illuminate\Database\Eloquent\Factories\HasFactory;
use Illuminate\Foundation\Auth\User as Authenticatable;
use Illuminate\Notifications\Notifiable;
use Laravel\Sanctum\HasApiTokens;

#[Fillable(['role_id', 'name', 'email', 'phone', 'profile_photo', 'date_of_birth', 'address', 'password', 'is_active'])]
#[Hidden(['password', 'remember_token', 'is_active'])]
class User extends Authenticatable
{
    /** @use HasFactory<UserFactory> */
    use HasApiTokens, HasFactory, Notifiable;

    public function role() { return $this->belongsTo(Role::class); }
    public function reports() { return $this->hasMany(Report::class); }
    public function verifiedReports() { return $this->hasMany(Report::class, 'verified_by'); }
    public function reportStatuses() { return $this->hasMany(ReportStatus::class, 'changed_by'); }
    public function reportComments() { return $this->hasMany(ReportComment::class); }

    /**
     * Get the attributes that should be cast.
     *
     * @return array<string, string>
     */
    protected function casts(): array
    {
        return [
            'email_verified_at' => 'datetime',
            'password' => 'hashed',
            'date_of_birth' => 'date:Y-m-d',
            'is_active' => 'boolean',
        ];
    }
}
