<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    public function up(): void
    {
        Schema::create('focus_sessions', function (Blueprint $table) {
            $table->id();
            $table->foreignId('user_id')->constrained()->cascadeOnDelete();
            $table->foreignId('task_id')->nullable()->constrained()->nullOnDelete();
            $table->string('mode', 20)->default('work');
            $table->unsignedInteger('duration_seconds');
            $table->timestamp('completed_at');
            $table->json('notes')->nullable();
            $table->string('source', 20)->default('web');
            $table->string('client_session_id', 100)->nullable();
            $table->timestamps();

            $table->unique(['user_id', 'client_session_id']);
            $table->index(['user_id', 'completed_at']);
        });
    }

    public function down(): void
    {
        Schema::dropIfExists('focus_sessions');
    }
};
