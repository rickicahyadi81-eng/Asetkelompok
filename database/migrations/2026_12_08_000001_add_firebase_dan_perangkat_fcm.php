<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    public function up(): void
    {
        Schema::table('pengguna', function (Blueprint $table) {
            $table->string('firebase_uid', 128)->nullable()->unique()->after('email');
        });

        Schema::create('perangkat_fcm', function (Blueprint $table) {
            $table->id();
            $table->foreignId('pengguna_id')->constrained('pengguna')->cascadeOnDelete();
            $table->string('token', 512);
            $table->string('platform', 20)->default('android');
            $table->timestamp('terakhir_dipakai')->nullable();
            $table->timestamps();
            $table->unique(['token'], 'perangkat_fcm_token_unique');
        });
    }

    public function down(): void
    {
        Schema::dropIfExists('perangkat_fcm');
        Schema::table('pengguna', function (Blueprint $table) {
            $table->dropUnique(['firebase_uid']);
            $table->dropColumn('firebase_uid');
        });
    }
};
