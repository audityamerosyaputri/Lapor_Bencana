<?php
use Illuminate\Database\Migrations\Migration; use Illuminate\Database\Schema\Blueprint; use Illuminate\Support\Facades\Schema;
return new class extends Migration { public function up(): void { Schema::create('evacuation_points', function (Blueprint $table) {
    $table->id(); $table->string('name'); $table->text('description')->nullable(); $table->text('address'); $table->decimal('latitude', 10, 7); $table->decimal('longitude', 10, 7); $table->unsignedInteger('capacity')->nullable(); $table->unsignedInteger('current_occupancy')->default(0); $table->string('contact_person')->nullable(); $table->string('contact_phone', 30)->nullable(); $table->boolean('is_active')->default(true)->index(); $table->timestamps(); $table->index(['latitude', 'longitude']);
}); } public function down(): void { Schema::dropIfExists('evacuation_points'); } };
