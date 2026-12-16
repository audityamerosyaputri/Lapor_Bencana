<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    public function up(): void
    {
        Schema::table('evacuation_point_candidates', function (Blueprint $table): void {
            $table->timestamp('operational_confirmed_at')->nullable();
            $table->string('operational_confirmed_by', 100)->nullable();
            $table->string('operational_source', 255)->nullable();
        });
    }

    public function down(): void
    {
        Schema::table('evacuation_point_candidates', function (Blueprint $table): void {
            $table->dropColumn([
                'operational_confirmed_at',
                'operational_confirmed_by',
                'operational_source',
            ]);
        });
    }
};
