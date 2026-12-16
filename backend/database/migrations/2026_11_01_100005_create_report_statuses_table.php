<?php
use Illuminate\Database\Migrations\Migration; use Illuminate\Database\Schema\Blueprint; use Illuminate\Support\Facades\Schema;
return new class extends Migration { public function up(): void { Schema::create('report_statuses', function (Blueprint $table) {
    $table->id(); $table->foreignId('report_id')->constrained()->cascadeOnDelete(); $table->foreignId('changed_by')->nullable()->constrained('users')->nullOnDelete(); $table->string('status')->index(); $table->text('note')->nullable(); $table->timestamps();
}); } public function down(): void { Schema::dropIfExists('report_statuses'); } };
