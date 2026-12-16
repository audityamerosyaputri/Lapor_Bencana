<?php
use Illuminate\Database\Migrations\Migration; use Illuminate\Database\Schema\Blueprint; use Illuminate\Support\Facades\Schema;
return new class extends Migration { public function up(): void { Schema::create('aid_needs', function (Blueprint $table) {
    $table->id(); $table->foreignId('report_id')->constrained()->cascadeOnDelete(); $table->string('item_name'); $table->text('description')->nullable(); $table->unsignedInteger('quantity')->nullable(); $table->string('unit')->nullable(); $table->string('status')->default('dibutuhkan')->index(); $table->timestamps();
}); } public function down(): void { Schema::dropIfExists('aid_needs'); } };
