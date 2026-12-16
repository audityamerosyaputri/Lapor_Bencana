<?php
use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;
return new class extends Migration {
    public function up(): void { Schema::create('reports', function (Blueprint $table) {
        $table->id(); $table->foreignId('user_id')->constrained()->restrictOnDelete();
        $table->foreignId('category_id')->constrained('disaster_categories')->restrictOnDelete();
        $table->string('report_number')->unique(); $table->string('title'); $table->text('description');
        $table->text('location_address'); $table->decimal('latitude', 10, 7); $table->decimal('longitude', 10, 7);
        $table->timestamp('incident_date')->nullable(); $table->string('status')->default('menunggu')->index();
        $table->foreignId('verified_by')->nullable()->constrained('users')->nullOnDelete(); $table->timestamp('verified_at')->nullable();
        $table->timestamps(); $table->index(['category_id', 'status']); $table->index(['latitude', 'longitude']);
    }); }
    public function down(): void { Schema::dropIfExists('reports'); }
};
