<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    public function up(): void
    {
        Schema::create('report_vulnerable_groups', function (Blueprint $table): void {
            $table->id();
            $table->foreignId('report_id')->constrained()->cascadeOnDelete();
            $table->string('group');
            $table->unsignedInteger('count');
            $table->timestamps();
            $table->unique(['report_id', 'group']);
        });
    }

    public function down(): void
    {
        Schema::dropIfExists('report_vulnerable_groups');
    }
};
