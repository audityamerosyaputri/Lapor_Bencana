<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    public function up(): void
    {
        Schema::table('evacuation_point_candidates', function (Blueprint $table): void {
            $table->string('kelurahan', 100)->nullable();
            $table->string('coordinate_source', 32)->nullable();
            $table->timestamp('coordinate_verified_at')->nullable();
            $table->string('coordinate_verified_by', 100)->nullable();
        });
    }

    public function down(): void
    {
        Schema::table('evacuation_point_candidates', function (Blueprint $table): void {
            $table->dropColumn([
                'kelurahan',
                'coordinate_source',
                'coordinate_verified_at',
                'coordinate_verified_by',
            ]);
        });
    }
};
