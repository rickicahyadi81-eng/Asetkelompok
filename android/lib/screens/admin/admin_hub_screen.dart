import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/constants/colors.dart';
import '../../core/providers/auth_provider.dart';
import '../../core/services/api_service.dart';
import '../../core/widgets/glass_card.dart';
import '../aset/aset_list_screen.dart';
import '../bast/bast_list_screen.dart';
import '../laporan/laporan_screen.dart';
import '../pengadaan/pengadaan_list_screen.dart';
import '../pengguna/pengguna_list_screen.dart';
import '../penugasan/penugasan_list_screen.dart';
import 'master_config.dart';
import 'master_list_screen.dart';

/// Modul Admin: satu pintu untuk mengelola Data Master dan Data Transaksi
/// dari aplikasi, sehingga data referensi tidak lagi ditulis langsung di kode/backend.
class AdminHubScreen extends StatefulWidget {
  const AdminHubScreen({super.key});

  @override
  State<AdminHubScreen> createState() => _AdminHubScreenState();
}

class _AdminHubScreenState extends State<AdminHubScreen> {
  final ApiService _api = ApiService();
  final Map<String, int> _jumlah = {};

  @override
  void initState() {
    super.initState();
    _muatJumlah();
  }

  Future<void> _muatJumlah() async {
    await Future.wait(daftarMaster.map((c) async {
      try {
        final res = await _api.get(c.endpoint());
        _jumlah[c.kode] = ambilDaftar(res, c.kunciDaftar).where(MasterConfig.aktif).length;
      } catch (_) {
        _jumlah.remove(c.kode);
      }
    }));
    if (mounted) setState(() {});
  }

  void _buka(Widget layar) async {
    await Navigator.push(context, MaterialPageRoute(builder: (_) => layar));
    _muatJumlah();
  }

  @override
  Widget build(BuildContext context) {
    final pengguna = context.watch<AuthProvider>().pengguna;
    final peran = pengguna?.peran?.kode;
    final isAdmin = peran == 'admin';

    return Scaffold(
      appBar: AppBar(title: const Text('Modul Admin')),
      body: RefreshIndicator(
        onRefresh: _muatJumlah,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 32),
          children: [
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(gradient: AppColors.navyGradient, borderRadius: BorderRadius.circular(18)),
              child: Row(children: [
                const Icon(Icons.admin_panel_settings_rounded, color: Colors.white, size: 36),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    const Text('Pusat Pengelolaan Data', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 15)),
                    const SizedBox(height: 4),
                    Text(
                      'Masuk sebagai ${pengguna?.peran?.nama ?? '-'}. Semua perubahan langsung tersimpan ke server dan tercatat di log audit.',
                      style: TextStyle(color: Colors.white.withValues(alpha: 0.8), fontSize: 11.5),
                    ),
                  ]),
                ),
              ]),
            ),
            const SizedBox(height: 20),
            _judul('DATA MASTER'),
            GridView.count(
              crossAxisCount: 2,
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              mainAxisSpacing: 12,
              crossAxisSpacing: 12,
              childAspectRatio: 1.6,
              children: [
                for (final c in daftarMaster) _kartuMaster(c, peran),
                if (isAdmin)
                  _kartu(
                    ikon: Icons.manage_accounts_rounded,
                    warna: const Color(0xFF6A4C93),
                    judul: 'Pengguna & Peran',
                    sub: 'Akun, peran & hak akses',
                    onTap: () => _buka(const PenggunaListScreen()),
                  ),
              ],
            ),
            const SizedBox(height: 22),
            _judul('DATA TRANSAKSI'),
            _baris(Icons.inventory_rounded, 'Registrasi & Data Aset', 'Tambah, ubah, foto & label QR aset', () => _buka(const AsetListScreen())),
            _baris(Icons.assignment_ind_rounded, 'Penugasan Staf', 'SPK, pelaksanaan & validasi tugas', () => _buka(const PenugasanListScreen())),
            _baris(Icons.shopping_cart_checkout_rounded, 'Pengadaan', 'Pengajuan & persetujuan pengadaan', () => _buka(const PengadaanListScreen())),
            _baris(Icons.handshake_rounded, 'Berita Acara (BAST)', 'Serah terima & tanda tangan digital', () => _buka(const BastListScreen())),
            _baris(Icons.bar_chart_rounded, 'Laporan', 'Ringkasan & ekspor PDF aset', () => _buka(const LaporanScreen())),
          ],
        ),
      ),
    );
  }

  Widget _judul(String t) => Padding(
        padding: const EdgeInsets.only(bottom: 10, left: 2),
        child: Text(t, style: const TextStyle(fontSize: 11, fontWeight: FontWeight.bold, letterSpacing: 0.8, color: Colors.grey)),
      );

  Widget _kartuMaster(MasterConfig c, String? peran) {
    final n = _jumlah[c.kode];
    return _kartu(
      ikon: c.ikon,
      warna: c.warna,
      judul: c.judul,
      sub: n == null ? c.deskripsi : '$n data aktif',
      badge: c.bolehTambah(peran) ? null : 'Lihat saja',
      onTap: () => _buka(MasterListScreen(config: c)),
    );
  }

  Widget _kartu({
    required IconData ikon,
    required Color warna,
    required String judul,
    required String sub,
    String? badge,
    required VoidCallback onTap,
  }) {
    return GlassCard(
      padding: const EdgeInsets.all(14),
      onTap: onTap,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(children: [
            Container(
              padding: const EdgeInsets.all(9),
              decoration: BoxDecoration(color: warna.withValues(alpha: 0.12), borderRadius: BorderRadius.circular(12)),
              child: Icon(ikon, color: warna, size: 22),
            ),
            const Spacer(),
            if (badge != null)
              Text(badge, style: const TextStyle(fontSize: 9.5, color: Colors.grey)),
          ]),
          const Spacer(),
          Text(judul, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13.5)),
          const SizedBox(height: 2),
          Text(sub, style: const TextStyle(fontSize: 11, color: Colors.grey), maxLines: 2, overflow: TextOverflow.ellipsis),
        ],
      ),
    );
  }

  Widget _baris(IconData ikon, String judul, String sub, VoidCallback onTap) {
    return GlassCard(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      onTap: onTap,
      child: Row(children: [
        Icon(ikon, color: AppColors.orangePrimary, size: 24),
        const SizedBox(width: 14),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(judul, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
            const SizedBox(height: 2),
            Text(sub, style: const TextStyle(fontSize: 11, color: Colors.grey)),
          ]),
        ),
        const Icon(Icons.arrow_forward_ios_rounded, size: 14, color: AppColors.navyPrimary),
      ]),
    );
  }
}
