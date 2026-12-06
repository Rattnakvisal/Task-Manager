<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    public function up(): void
    {
        Schema::table('user_profiles', function (Blueprint $table) {
            $table->string('preferred_language', 10)->default('en');
            $table->string('preferred_theme', 15)->default('system');
            $table->unsignedSmallInteger('daily_focus_target')->default(4);
        });
    }

    public function down(): void
    {
        Schema::table('user_profiles', function (Blueprint $table) {
            $table->dropColumn([
                'preferred_language',
                'preferred_theme',
                'daily_focus_target',
            ]);
        });
    }
};
