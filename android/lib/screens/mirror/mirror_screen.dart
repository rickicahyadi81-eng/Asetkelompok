import 'package:flutter/material.dart';
import 'package:mobile_scanner/mobile_scanner.dart';

import '../../core/constants/colors.dart';
import '../../core/services/mirror_siaran.dart';

/// Layar "Mirror ke TV": pindai QR di halaman /mirror lalu siarkan layar HP ke TV.
/// Setelah tersambung, pengguna boleh kembali memakai aplikasi; siaran tetap berjalan.
class MirrorScreen extends StatefulWidget {
  /// Isi QR yang sudah dipindai dari layar Scan biasa (opsional).
  final String? kodeAwal;

  const MirrorScreen({super.key, this.kodeAwal});

  @override
  State<MirrorScreen> createState() => _MirrorScreenState();
}

class _MirrorScreenState extends State<MirrorScreen> {
  final MirrorSiaran _siaran = MirrorSiaran.instance;
  MobileScannerController? _scanner;
  bool _sudahPindai = false;

  @override
  void initState() {
    super.initState();
    if (widget.kodeAwal != null) {
      _sudahPindai = true;
      WidgetsBinding.instance.addPostFrameCallback((_) => _mulai(widget.kodeAwal!));
    }
  }

  @override
  void dispose() {
    _scanner?.dispose();
    super.dispose();
  }

  Future<void> _mulai(String kode) async {
    await _scanner?.stop();
    await _siaran.mulai(kode);
    if (mounted && _siaran.status == StatusMirror.tersambung) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
        content: Text('Layar HP tampil di TV. Silakan kembali dan gunakan aplikasi seperti biasa.'),
      ));
    }
  }

  void _pindaiLagi() {
    setState(() => _sudahPindai = false);
    _scanner?.start();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Mirror ke TV')),
      body: AnimatedBuilder(
        animation: _siaran,
        builder: (context, _) {
          if (_siaran.aktif) return _buildSiaran(context);
          if (_sudahPindai && _siaran.status == StatusMirror.galat) return _buildGalat(context);
          return _buildPindai(context);
        },
      ),
    );
  }

  Widget _buildPindai(BuildContext context) {
    _scanner ??= MobileScannerController(detectionSpeed: DetectionSpeed.noDuplicates, facing: CameraFacing.back);
    return ListView(
      padding: const EdgeInsets.all(20),
      children: [
        const Text('Pindai QR di layar TV',
            style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800)),
        const SizedBox(height: 6),
        Text('Buka halaman Mirror ke TV di laptop/TV, lalu arahkan kamera ke salah satu QR slot yang kosong.',
            style: TextStyle(fontSize: 13, color: Colors.grey.shade600, height: 1.5)),
        const SizedBox(height: 16),
        ClipRRect(
          borderRadius: BorderRadius.circular(20),
          child: AspectRatio(
            aspectRatio: 1,
            child: Stack(
              fit: StackFit.expand,
              children: [
                MobileScanner(
                  controller: _scanner!,
                  onDetect: (capture) {
                    if (_sudahPindai) return;
                    for (final b in capture.barcodes) {
                      final v = b.rawValue;
                      if (v != null && MirrorSiaran.qrMirror(v)) {
                        setState(() => _sudahPindai = true);
                        _mulai(v);
                        return;
                      }
                    }
                  },
                ),
                IgnorePointer(
                  child: Center(
                    child: Container(
                      width: 210,
                      height: 210,
                      decoration: BoxDecoration(
                        border: Border.all(color: AppColors.orangePrimary, width: 3),
                        borderRadius: BorderRadius.circular(18),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 20),
        _tips(Icons.do_not_disturb_on_outlined, 'Nyalakan Mode Jangan Ganggu',
            'Notifikasi pribadi (WhatsApp, dll.) ikut tampil di TV bila tidak dimatikan.'),
        _tips(Icons.screen_share_outlined, 'Izinkan rekam layar',
            'Android akan meminta izin. Pilih "Seluruh layar" lalu "Mulai".'),
        _tips(Icons.signal_cellular_alt, 'Paket data cukup',
            'Gambar layar dikirim tiap 1-3 detik (±100-150 MB per jam). Kualitas turun otomatis bila sinyal lambat.'),
      ],
    );
  }

  Widget _buildSiaran(BuildContext context) {
    final tersambung = _siaran.status == StatusMirror.tersambung;
    final warna = tersambung ? const Color(0xFF16A34A) : AppColors.orangePrimary;
    return ListView(
      padding: const EdgeInsets.all(24),
      children: [
        const SizedBox(height: 20),
        Center(
          child: Container(
            width: 120,
            height: 120,
            decoration: BoxDecoration(color: warna.withValues(alpha: 0.12), shape: BoxShape.circle),
            child: tersambung
                ? Icon(Icons.cast_connected_rounded, size: 58, color: warna)
                : Padding(padding: const EdgeInsets.all(36), child: CircularProgressIndicator(color: warna, strokeWidth: 5)),
          ),
        ),
        const SizedBox(height: 22),
        Text(tersambung ? 'Sedang tampil di TV' : 'Menyambungkan…',
            textAlign: TextAlign.center, style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w800)),
        const SizedBox(height: 8),
        Text(_siaran.pesan ?? '',
            textAlign: TextAlign.center, style: TextStyle(fontSize: 14, color: Colors.grey.shade600, height: 1.5)),
        const SizedBox(height: 18),
        if (_siaran.nomorSlot != null)
          Center(
            child: Chip(
              avatar: Icon(Icons.tv_rounded, size: 18, color: warna),
              label: Text('Slot ${_siaran.nomorSlot} · ${_siaran.hostLayar ?? ''}'),
            ),
          ),
        if (tersambung && _siaran.mode == 'gambar') ...[
          const SizedBox(height: 14),
          _infoKualitas(),
        ],
        const SizedBox(height: 28),
        if (tersambung)
          FilledButton.icon(
            onPressed: () => Navigator.of(context).maybePop(),
            icon: const Icon(Icons.arrow_back_rounded),
            label: const Text('Kembali ke aplikasi'),
            style: FilledButton.styleFrom(
              backgroundColor: AppColors.navyPrimary,
              minimumSize: const Size.fromHeight(52),
            ),
          ),
        const SizedBox(height: 12),
        OutlinedButton.icon(
          onPressed: () => _siaran.hentikan(alasan: 'Siaran dihentikan.'),
          icon: const Icon(Icons.stop_circle_outlined, color: Colors.red),
          label: const Text('Hentikan siaran', style: TextStyle(color: Colors.red, fontWeight: FontWeight.w700)),
          style: OutlinedButton.styleFrom(
            side: const BorderSide(color: Colors.red),
            minimumSize: const Size.fromHeight(52),
          ),
        ),
      ],
    );
  }

  Widget _buildGalat(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const Icon(Icons.error_outline_rounded, size: 72, color: Colors.red),
          const SizedBox(height: 16),
          const Text('Siaran gagal', style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800)),
          const SizedBox(height: 8),
          Text(_siaran.pesan ?? '', textAlign: TextAlign.center, style: TextStyle(color: Colors.grey.shade700, height: 1.5)),
          const SizedBox(height: 24),
          FilledButton.icon(
            onPressed: _pindaiLagi,
            icon: const Icon(Icons.qr_code_scanner),
            label: const Text('Pindai QR lagi'),
            style: FilledButton.styleFrom(backgroundColor: AppColors.orangePrimary, minimumSize: const Size.fromHeight(50)),
          ),
        ],
      ),
    );
  }

  /// Tingkat kualitas mode gambar yang sedang dipakai, beserta lama respons server terakhir.
  Widget _infoKualitas() {
    final t = _siaran.tingkat;
    final tk = MirrorSiaran.tingkatan[t]!;
    final warna = t <= 2 ? const Color(0xFF16A34A) : (t == 3 ? const Color(0xFFD97706) : Colors.red);
    final ms = _siaran.responMs;
    final respon = ms == null ? 'mengukur…' : '${(ms / 1000).toStringAsFixed(1).replaceAll('.', ',')} detik';
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: warna.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: warna.withValues(alpha: 0.35)),
      ),
      child: Row(
        children: [
          Icon(Icons.network_check_rounded, color: warna),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Kualitas: ${tk.nama} · respon $respon',
                    style: TextStyle(fontWeight: FontWeight.w700, color: warna)),
                const SizedBox(height: 2),
                Text('${tk.lebar} px · tiap ${(tk.jeda.inMilliseconds / 1000).toStringAsFixed(1).replaceAll('.', ',')} detik · '
                    '${_siaran.gambarTerkirim} gambar terkirim. Otomatis turun bila sinyal lambat.',
                    style: TextStyle(fontSize: 12, color: Colors.grey.shade600, height: 1.4)),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _tips(IconData ikon, String judul, String isi) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(ikon, color: AppColors.orangePrimary),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(judul, style: const TextStyle(fontWeight: FontWeight.w700)),
                const SizedBox(height: 2),
                Text(isi, style: TextStyle(fontSize: 12.5, color: Colors.grey.shade600, height: 1.4)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
