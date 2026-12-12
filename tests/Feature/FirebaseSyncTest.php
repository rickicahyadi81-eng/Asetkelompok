<?php

namespace Tests\Feature;

use App\Models\Pengguna;
use App\Services\FirebaseService;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Mockery;
use PHPUnit\Framework\Attributes\PreserveGlobalState;
use PHPUnit\Framework\Attributes\RunTestsInSeparateProcesses;
use Tests\TestCase;

// Mock alias mengganti class statis, jadi tiap tes butuh proses sendiri.
#[RunTestsInSeparateProcesses]
#[PreserveGlobalState(false)]
class FirebaseSyncTest extends TestCase
{
    use RefreshDatabase;

    private function sync(string $email, bool $terverifikasi, array $extra = [])
    {
        $mock = Mockery::mock('alias:' . FirebaseService::class);
        $mock->shouldReceive('verifikasiIdToken')->andReturn([
            'sub' => 'uid-uji',
            'email' => $email,
            'email_verified' => $terverifikasi,
        ]);
        $mock->shouldReceive('kirimKePengguna')->andReturn(0);

        return $this->postJson('/api/v1/auth/firebase-sync', ['id_token' => 'x'] + $extra);
    }

    public function test_email_belum_diverifikasi_tidak_mendapat_token_akun_yang_sudah_ada(): void
    {
        $this->seed();

        $this->sync('admin@siaset.com', false)->assertStatus(403);

        $this->assertDatabaseCount('personal_access_tokens', 0);
        $this->assertNull(Pengguna::where('email', 'admin@siaset.com')->value('firebase_uid'));
    }

    public function test_email_terverifikasi_mendapat_token(): void
    {
        $this->seed();

        $this->sync('admin@siaset.com', true)->assertOk()->assertJsonStructure(['data' => ['token']]);

        $this->assertDatabaseHas('pengguna', ['email' => 'admin@siaset.com', 'firebase_uid' => 'uid-uji']);
    }

    public function test_daftar_akun_baru_tetap_bisa_sebelum_verifikasi(): void
    {
        $this->seed();

        $this->sync('baru@contoh.test', false, ['daftar' => true, 'nama' => 'Akun Baru'])
            ->assertStatus(202);

        $this->assertDatabaseHas('pengguna', ['email' => 'baru@contoh.test', 'status_aktif' => false, 'firebase_uid' => 'uid-uji']);
    }
}
