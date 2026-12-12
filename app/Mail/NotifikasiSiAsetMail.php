<?php

namespace App\Mail;

use App\Models\Notifikasi;
use Illuminate\Bus\Queueable;
use Illuminate\Mail\Mailable;
use Illuminate\Mail\Mailables\Content;
use Illuminate\Mail\Mailables\Envelope;
use Illuminate\Queue\SerializesModels;

class NotifikasiSiAsetMail extends Mailable
{
    use Queueable, SerializesModels;

    public function __construct(public Notifikasi $notifikasi)
    {
    }

    public function envelope(): Envelope
    {
        return new Envelope(subject: '[SI-ASET] ' . $this->notifikasi->judul);
    }

    public function content(): Content
    {
        return new Content(view: 'emails.notifikasi', with: [
            'nama' => $this->notifikasi->pengguna?->nama ?? 'Pengguna',
            'judul' => $this->notifikasi->judul,
            'pesan' => $this->notifikasi->pesan,
            'waktu' => $this->notifikasi->created_at?->timezone('Asia/Jakarta')->isoFormat('D MMMM Y, HH:mm') . ' WIB',
        ]);
    }
}
