<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    public function up(): void
    {
        Schema::create('report_victim_conditions', function (Blueprint $table): void {
            $table->id();
            $table->foreignId('report_id')->constrained()->cascadeOnDelete();
            $table->string('condition');
            $table->unsignedInteger('count');
            $table->timestamps();
            $table->unique(['report_id', 'condition']);
        });
    }

    public function down(): void
    {
        Schema::dropIfExists('report_victim_conditions');
    }
};
