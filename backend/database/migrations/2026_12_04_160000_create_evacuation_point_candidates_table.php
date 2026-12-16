<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    public function up(): void
    {
        // MySQL keeps CREATE TABLE when a later index operation fails. Complete
        // the two remaining indexes if resuming this migration after that case.
        if (Schema::hasTable('evacuation_point_candidates')) {
            Schema::table('evacuation_point_candidates', function (Blueprint $table) {
                if (! Schema::hasIndex('evacuation_point_candidates', 'ep_candidates_verification_status_idx')) {
                    $table->index(
                        ['coordinate_verification_status', 'data_verification_status'],
                        'ep_candidates_verification_status_idx',
                    );
                }

                if (! Schema::hasIndex('evacuation_point_candidates', 'ep_candidates_operational_status_idx')) {
                    $table->index('operational_status', 'ep_candidates_operational_status_idx');
                }
            });

            return;
        }

        Schema::create('evacuation_point_candidates', function (Blueprint $table) {
            $table->id();
            $table->string('source_code', 32)->nullable();
            $table->string('name');
            $table->string('location_type', 3);
            $table->string('sector', 8)->nullable();
            $table->string('zone', 32)->nullable();
            $table->string('source_status', 100)->nullable();
            $table->text('address')->nullable();
            $table->decimal('latitude', 10, 7)->nullable();
            $table->decimal('longitude', 10, 7)->nullable();
            $table->unsignedInteger('recommended_capacity')->nullable();
            $table->unsignedInteger('actual_capacity')->nullable();
            $table->string('coordinate_verification_status', 32)->default('belum_diverifikasi');
            $table->string('data_verification_status', 32)->default('belum_diverifikasi');
            $table->string('operational_status', 32)->default('belum_dikonfirmasi');
            $table->string('source_document')->nullable();
            $table->string('source_page', 50)->nullable();
            $table->text('notes')->nullable();
            $table->timestamps();

            $table->index('location_type');
            $table->index('source_code');
            $table->index(
                ['coordinate_verification_status', 'data_verification_status'],
                'ep_candidates_verification_status_idx',
            );
            $table->index('operational_status', 'ep_candidates_operational_status_idx');
        });
    }

    public function down(): void
    {
        Schema::dropIfExists('evacuation_point_candidates');
    }
};
