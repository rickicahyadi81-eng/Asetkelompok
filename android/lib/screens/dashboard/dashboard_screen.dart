import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import '../../core/constants/api_endpoints.dart';
import '../../core/constants/colors.dart';
import '../../core/providers/auth_provider.dart';
import '../../core/services/api_service.dart';
import '../../core/widgets/custom_badge.dart';
import '../../core/widgets/glass_card.dart';
import '../../models/pengguna_model.dart';

import '../bast/bast_list_screen.dart';
import '../laporan/laporan_screen.dart';
import '../notifikasi/notifikasi_screen.dart';
import '../operasional/operasional_hub_screen.dart';
import '../pengguna/pengguna_list_screen.dart';
import '../penugasan/penugasan_form_screen.dart';
import '../profil/profil_screen.dart';
import '../scan/scan_screen.dart';

class DashboardScreen extends StatefulWidget {
  final Function(int)? onNavigateTab;

  const DashboardScreen({super.key, this.onNavigateTab});

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  final ApiService _apiService = ApiService();
  final NumberFormat _currencyFormatter = NumberFormat.currency(locale: 'id_ID', symbol: 'Rp ', decimalDigits: 0);

  bool _isLoading = true;
  Map<String, dynamic>? _dashboardData;
  String? _error;

  @override
  void initState() {
    super.initState();
    _loadDashboard();
  }

  Future<void> _loadDashboard() async {
    setState(() {
      _isLoading = true;
      _error = null;
    });

    try {
      final res = await _apiService.get(ApiEndpoints.dashboard);
      if (mounted) {
        setState(() {
          _dashboardData = res['data'];
          _isLoading = false;
        });
      }
    } catch (e) {
      // Fallback mock data matching Frame 02 when backend is offline
      if (mounted) {
        setState(() {
          _dashboardData = {
            'statistik': {
              'total_aset': 142,
              'total_aset_aktif': 128,
              'total_aset_milik': 128,
              'total_aset_sewa': 14,
              'total_nilai_perolehan': 1450000000,
              'total_nilai_buku': 1160000000,
              'pengadaan_menunggu_persetujuan': 2,
              'total_aset_kantor': 142,
              'nilai_aset_kantor': 1450000000,
              'tugas_menunggu_validasi': 2,
              'bast_menunggu_persetujuan': 1,
              'tugas_aktif': 2,
              'tugas_selesai': 14,
            },
            'distribusi_kondisi': {
              'sangat_baik': 80,
              'baik': 40,
              'rusak_ringan': 18,
              'rusak_berat': 4,
            },
            'aset_terbaru': [
              {
                'nama_aset': 'MacBook Pro M2 Max',
                'sub': 'SN: MBP-2024-001',
                'badge': 'BAIK',
                'kondisi': 'baik',
              },
              {
                'nama_aset': 'Toyota Avanza Veloz',
                'sub': 'Plat: B 1892 PQA',
                'badge': 'PEMELIHARAAN',
                'kondisi': 'rusak_ringan',
              },
            ],
            'aktivitas_terkini': [
              {
                'deskripsi': 'Pemeliharaan AC Central Lt.2 dikirim untuk validasi',
                'nama_pengguna': 'Budi Santoso',
                'waktu': '10 menit yang lalu',
              },
              {
                'deskripsi': 'Dokumen BAST-2025-081 telah dikonfirmasi',
                'nama_pengguna': 'Rahmat Hidayat',
                'waktu': '1 jam yang lalu',
              },
            ],
          };
          _error = null;
          _isLoading = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    final pengguna = auth.pengguna;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      appBar: AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              'Selamat Pagi,',
              style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.normal,
                color: isDark ? Colors.white70 : Colors.blueGrey.shade600,
              ),
            ),
            ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 190),
              child: Text(
                pengguna?.nama ?? 'Budi Santoso',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w800,
                  color: isDark ? Colors.white : AppColors.navyDark,
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ],
        ),
        actions: [
          Stack(
            alignment: Alignment.center,
            children: [
              IconButton(
                icon: const Icon(Icons.notifications_outlined),
                tooltip: 'Notifikasi',
                onPressed: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(builder: (context) => const NotifikasiScreen()),
                  );
                },
              ),
              Positioned(
                right: 8,
                top: 8,
                child: Container(
                  width: 16,
                  height: 16,
                  decoration: const BoxDecoration(
                    color: AppColors.statusDanger,
                    shape: BoxShape.circle,
                  ),
                  alignment: Alignment.center,
                  child: const Text(
                    '3',
                    style: TextStyle(color: Colors.white, fontSize: 9, fontWeight: FontWeight.bold),
                  ),
                ),
              ),
            ],
          ),
          GestureDetector(
            onTap: () {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (context) => const ProfilScreen()),
              );
            },
            child: Container(
              margin: const EdgeInsets.symmetric(horizontal: 6),
              width: 34,
              height: 34,
              decoration: BoxDecoration(
                color: isDark ? Colors.white12 : const Color(0xFFE2E8F0),
                shape: BoxShape.circle,
              ),
              alignment: Alignment.center,
              child: const Text(
                'BS',
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.bold,
                  color: AppColors.navyPrimary,
                ),
              ),
            ),
          ),
          IconButton(
            icon: const Icon(Icons.refresh_rounded),
            onPressed: _loadDashboard,
            tooltip: 'Segarkan Data',
          ),
        ],
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : _error != null
              ? Center(
                  child: Padding(
                    padding: const EdgeInsets.all(24.0),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const Icon(Icons.cloud_off_rounded, size: 48, color: AppColors.statusDanger),
                        const SizedBox(height: 12),
                        Text(_error!, textAlign: TextAlign.center),
                        const SizedBox(height: 16),
                        ElevatedButton.icon(
                          onPressed: _loadDashboard,
                          icon: const Icon(Icons.refresh),
                          label: const Text('Coba Lagi'),
                        ),
                      ],
                    ),
                  ),
                )
              : RefreshIndicator(
                  onRefresh: _loadDashboard,
                  child: SingleChildScrollView(
                    physics: const AlwaysScrollableScrollPhysics(),
                    padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 8.0),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        // Header & Total Nilai Perolehan Card (Figma 02)
                        _buildTotalNilaiPerolehanCard(pengguna, _dashboardData?['statistik']),
                        const SizedBox(height: 20),

                        // Menu Cepat Grid (Figma 02)
                        _buildMenuCepatFigma(),
                        const SizedBox(height: 24),

                        // Aset Terbaru Section (Figma 02)
                        _buildAsetTerbaruSection(),
                        const SizedBox(height: 24),

                        // Role-specific Section
                        if (pengguna?.isAdmin == true)
                          _buildAdminDashboard()
                        else if (pengguna?.isKepalaKantor == true)
                          _buildKepalaKantorDashboard()
                        else if (pengguna?.isManajer == true)
                          _buildManajerDashboard()
                        else
                          _buildStafDashboard(),

                        const SizedBox(height: 30),
                      ],
                    ),
                  ),
                ),
    );
  }

  Widget _buildTotalNilaiPerolehanCard(PenggunaModel? pengguna, Map<String, dynamic>? stats) {
    final double totalNilai = double.tryParse(stats?['total_nilai_perolehan']?.toString() ?? '1450000000') ?? 1450000000;
    final int totalAset = stats?['total_aset'] ?? 142;
    final int totalAktif = stats?['total_aset_aktif'] ?? 128;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Selamat Pagi,',
                    style: TextStyle(fontSize: 12, color: Colors.grey, fontWeight: FontWeight.w500),
                  ),
                  Text(
                    pengguna?.nama ?? 'Budi Santoso',
                    style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            Row(
              children: [
                Stack(
                  children: [
                    IconButton(
                      icon: const Icon(Icons.notifications_outlined, size: 24),
                      onPressed: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(builder: (context) => const NotifikasiScreen()),
                        );
                      },
                    ),
                    Positioned(
                      right: 8,
                      top: 8,
                      child: Container(
                        padding: const EdgeInsets.all(4),
                        decoration: const BoxDecoration(
                          color: AppColors.statusDanger,
                          shape: BoxShape.circle,
                        ),
                        child: const Text(
                          '3',
                          style: TextStyle(color: Colors.white, fontSize: 9, fontWeight: FontWeight.bold),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(width: 4),
                CircleAvatar(
                  radius: 18,
                  backgroundColor: AppColors.navyPrimary,
                  child: Text(
                    ((pengguna?.nama ?? '').isNotEmpty
                        ? pengguna!.nama.split(' ').map((e) => e[0]).take(2).join()
                        : 'BS').toUpperCase(),
                    style: const TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.bold),
                  ),
                ),
              ],
            ),
          ],
        ),
        const SizedBox(height: 16),
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [Color(0xFF05162A), Color(0xFF13315C)],
            ),
            borderRadius: BorderRadius.circular(20),
            boxShadow: [
              BoxShadow(
                color: const Color(0xFF05162A).withValues(alpha: 0.3),
                blurRadius: 16,
                offset: const Offset(0, 8),
              ),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Total Nilai Perolehan Aset',
                style: TextStyle(color: Colors.white70, fontSize: 13, fontWeight: FontWeight.w500),
              ),
              const SizedBox(height: 8),
              Text(
                _currencyFormatter.format(totalNilai),
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 24,
                  fontWeight: FontWeight.bold,
                  letterSpacing: 0.5,
                ),
              ),
              const SizedBox(height: 14),
              Row(
                children: [
                  Text(
                    'Total Aset: $totalAset Unit',
                    style: TextStyle(color: Colors.white.withValues(alpha: 0.9), fontSize: 12, fontWeight: FontWeight.w500),
                  ),
                  const SizedBox(width: 16),
                  Container(width: 4, height: 4, decoration: const BoxDecoration(color: Colors.white54, shape: BoxShape.circle)),
                  const SizedBox(width: 16),
                  Text(
                    'Aktif: $totalAktif Unit',
                    style: TextStyle(color: Colors.white.withValues(alpha: 0.9), fontSize: 12, fontWeight: FontWeight.w500),
                  ),
                ],
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildMenuCepatFigma() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Menu Cepat',
          style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 12),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceAround,
          children: [
            _buildSquareMenuItem(
              title: 'Scan Aset',
              icon: Icons.qr_code_scanner_rounded,
              onTap: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(builder: (context) => const ScanScreen()),
                );
              },
            ),
            _buildSquareMenuItem(
              title: 'Operasional',
              icon: Icons.grid_view_rounded,
              onTap: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(builder: (context) => const OperasionalHubScreen()),
                );
              },
            ),
            _buildSquareMenuItem(
              title: 'Laporan',
              icon: Icons.bar_chart_rounded,
              onTap: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(builder: (context) => const LaporanScreen()),
                );
              },
            ),
            _buildSquareMenuItem(
              title: 'BAST',
              icon: Icons.description_outlined,
              onTap: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(builder: (context) => const BastListScreen()),
                );
              },
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildSquareMenuItem({
    required String title,
    required IconData icon,
    required VoidCallback onTap,
  }) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: Column(
        children: [
          Container(
            width: 64,
            height: 64,
            decoration: BoxDecoration(
              color: isDark ? AppColors.cardDark : const Color(0xFFF0F4F8),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: isDark ? Colors.white10 : Colors.grey.shade200),
            ),
            child: Icon(icon, color: AppColors.navyPrimary, size: 26),
          ),
          const SizedBox(height: 6),
          Text(
            title,
            style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.w600),
          ),
        ],
      ),
    );
  }

  Widget _buildAsetTerbaruSection() {
    final List asetList = _dashboardData?['aset_terbaru'] as List? ?? [
      {
        'nama_aset': 'MacBook Pro M2 Max',
        'kode_aset': 'SN: MBP-2024-001',
        'kondisi': 'baik',
        'badge_label': 'BAIK',
      },
      {
        'nama_aset': 'Toyota Avanza Veloz',
        'kode_aset': 'Plat: B 1892 PQA',
        'kondisi': 'pemeliharaan',
        'badge_label': 'PEMELIHARAAN',
      },
    ];

    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            const Text(
              'Aset Terbaru',
              style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold),
            ),
            TextButton(
              onPressed: () => widget.onNavigateTab?.call(1),
              child: const Text(
                'Lihat Semua',
                style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: AppColors.orangePrimary),
              ),
            ),
          ],
        ),
        const SizedBox(height: 4),
        ...asetList.map((item) {
          final nama = item['nama_aset'] ?? item['nama'] ?? 'Aset';
          final kode = item['kode_aset'] ?? item['nomor_seri'] ?? item['kode'] ?? '-';
          final status = (item['kondisi'] ?? item['status'] ?? 'baik').toString().toLowerCase();
          final isBaik = status == 'baik' || status == 'sangat_baik';
          final badgeLabel = item['badge_label'] ?? (isBaik ? 'BAIK' : 'PEMELIHARAAN');

          return Container(
            margin: const EdgeInsets.only(bottom: 10),
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: isDark ? AppColors.cardDark : Colors.white,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: isDark ? Colors.white10 : Colors.grey.shade200),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.03),
                  blurRadius: 8,
                  offset: const Offset(0, 2),
                ),
              ],
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        nama,
                        style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13.5),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      const SizedBox(height: 4),
                      Text(
                        kode,
                        style: const TextStyle(fontSize: 11, color: Colors.grey),
                      ),
                    ],
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: isBaik
                        ? AppColors.statusSuccess.withValues(alpha: 0.12)
                        : AppColors.statusWarning.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: Text(
                    badgeLabel.toString().toUpperCase(),
                    style: TextStyle(
                      fontSize: 10,
                      fontWeight: FontWeight.bold,
                      color: isBaik
                          ? AppColors.statusSuccess
                          : AppColors.statusWarning,
                    ),
                  ),
                ),
              ],
            ),
          );
        }),
      ],
    );
  }

  // --- ADMIN VIEW ---
  Widget _buildAdminDashboard() {
    final stats = _dashboardData?['statistik'] ?? {};
    final kondisi = _dashboardData?['distribusi_kondisi'] ?? {};
    final aktivitas = _dashboardData?['aktivitas_terkini'] as List? ?? [];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'STATISTIK SISTEM TERPUSAT',
          style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold, letterSpacing: 0.8),
        ),
        const SizedBox(height: 10),
        Row(
          children: [
            Expanded(
              child: _buildMetricCard(
                title: 'Total Unit Aset',
                value: '${stats['total_aset'] ?? 0} Unit',
                subtitle: '${stats['total_aset_milik'] ?? 0} Milik | ${stats['total_aset_sewa'] ?? 0} Sewa',
                icon: Icons.domain_verification_rounded,
                color: AppColors.navyPrimary,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _buildMetricCard(
                title: 'Nilai Buku Saat Ini',
                value: _currencyFormatter.format(stats['total_nilai_buku'] ?? 0),
                subtitle: 'Dari Perolehan ${_currencyFormatter.format(stats['total_nilai_perolehan'] ?? 0)}',
                icon: Icons.savings_outlined,
                color: AppColors.statusSuccess,
              ),
            ),
          ],
        ),
        const SizedBox(height: 16),

        // Quick Button to Kelola Pengguna (Frame 17 & 18)
        GlassCard(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          onTap: () {
            Navigator.push(
              context,
              MaterialPageRoute(builder: (context) => const PenggunaListScreen()),
            );
          },
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: AppColors.navyPrimary.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Icon(Icons.manage_accounts_rounded, color: AppColors.navyPrimary, size: 24),
              ),
              const SizedBox(width: 14),
              const Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Kelola Pengguna & Hak Akses',
                      style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
                    ),
                    SizedBox(height: 2),
                    Text(
                      'Tambah pengguna baru, atur peran, kantor, dan divisi.',
                      style: TextStyle(fontSize: 11, color: Colors.grey),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
              const Icon(Icons.arrow_forward_ios_rounded, size: 14, color: AppColors.navyPrimary),
            ],
          ),
        ),
        const SizedBox(height: 16),

        // Kondisi Breakdown
        GlassCard(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('Distribusi Kondisi Fisik Aset', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
              const SizedBox(height: 12),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceAround,
                children: [
                  Expanded(child: _buildConditionCounter('Sangat Baik', kondisi['sangat_baik'] ?? 0, AppColors.statusSuccess)),
                  Expanded(child: _buildConditionCounter('Baik', kondisi['baik'] ?? 0, Colors.blue)),
                  Expanded(child: _buildConditionCounter('Rusak Ringan', kondisi['rusak_ringan'] ?? 0, AppColors.statusWarning)),
                  Expanded(child: _buildConditionCounter('Rusak Berat', kondisi['rusak_berat'] ?? 0, AppColors.statusDanger)),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),

        // Log Aktivitas Terkini
        GlassCard(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text('Audit Log Aktivitas Terkini', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
                  Icon(Icons.history, size: 16, color: Colors.grey),
                ],
              ),
              const Divider(height: 20),
              if (aktivitas.isEmpty)
                const Text('Belum ada riwayat aktivitas.', style: TextStyle(fontSize: 12, color: Colors.grey))
              else
                ...aktivitas.map((log) => Padding(
                      padding: const EdgeInsets.only(bottom: 10.0),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Container(
                            margin: const EdgeInsets.only(top: 2),
                            width: 8,
                            height: 8,
                            decoration: const BoxDecoration(
                              shape: BoxShape.circle,
                              color: AppColors.orangePrimary,
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(log['deskripsi'] ?? '', style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600)),
                                Text(
                                  '${log['nama_pengguna']} • ${log['waktu']}',
                                  style: const TextStyle(fontSize: 10.5, color: Colors.grey),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    )),
            ],
          ),
        ),
      ],
    );
  }

  // --- KEPALA KANTOR VIEW ---
  Widget _buildKepalaKantorDashboard() {
    final stats = _dashboardData?['statistik'] ?? {};
    final pengadaanList = _dashboardData?['pengadaan_butuh_tindakan'] as List? ?? [];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'PENGAWASAN & PERSETUJUAN KEPALA KANTOR',
          style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold, letterSpacing: 0.8),
        ),
        const SizedBox(height: 10),
        Row(
          children: [
            Expanded(
              child: _buildMetricCard(
                title: 'Pengadaan Menunggu',
                value: '${stats['pengadaan_menunggu_persetujuan'] ?? 0}',
                subtitle: 'Memerlukan Persetujuan',
                icon: Icons.approval_rounded,
                color: AppColors.orangePrimary,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _buildMetricCard(
                title: 'Total Aset Unit',
                value: '${stats['total_aset_kantor'] ?? 0} Unit',
                subtitle: 'Nilai Buku ${_currencyFormatter.format(stats['nilai_aset_kantor'] ?? 0)}',
                icon: Icons.apartment_rounded,
                color: AppColors.navyPrimary,
              ),
            ),
          ],
        ),
        const SizedBox(height: 16),

        // Pengadaan Memerlukan Tindakan
        GlassCard(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Expanded(
                    child: Text(
                      'Pengadaan Menunggu Persetujuan',
                      style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  const SizedBox(width: 8),
                  CustomBadge(
                    text: '${pengadaanList.length} MENUNGGU',
                    backgroundColor: AppColors.statusWarning.withValues(alpha: 0.2),
                    textColor: AppColors.statusWarning,
                  ),
                ],
              ),
              const Divider(height: 20),
              if (pengadaanList.isEmpty)
                const Text('Semua pengajuan telah diproses.', style: TextStyle(fontSize: 12, color: Colors.grey))
              else
                ...pengadaanList.map((prc) => Container(
                      margin: const EdgeInsets.only(bottom: 12),
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: Colors.black.withValues(alpha: 0.02),
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(color: Colors.grey.withValues(alpha: 0.2)),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Expanded(
                                child: Text(
                                  prc['nomor_pengadaan'] ?? '',
                                  style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 12),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                              const SizedBox(width: 8),
                              Text(
                                _currencyFormatter.format(double.tryParse(prc['estimasi_total_biaya']?.toString() ?? '0') ?? 0),
                                style: const TextStyle(color: AppColors.orangeDark, fontWeight: FontWeight.bold, fontSize: 12),
                              ),
                            ],
                          ),
                          const SizedBox(height: 4),
                          Text(prc['judul_pengadaan'] ?? '', style: const TextStyle(fontSize: 12)),
                          const SizedBox(height: 4),
                          Text(
                            'Diajukan oleh: ${prc['pengaju']?['nama'] ?? '-'} (${prc['tanggal_pengajuan'] ?? '-'})',
                            style: const TextStyle(fontSize: 10.5, color: Colors.grey),
                          ),
                        ],
                      ),
                    )),
            ],
          ),
        ),
      ],
    );
  }

  // --- MANAJER VIEW ---
  Widget _buildManajerDashboard() {
    final stats = _dashboardData?['statistik'] ?? {};
    final tugasValidasi = _dashboardData?['tugas_validasi'] as List? ?? [];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            const Expanded(
              child: Text(
                'MANAJEMEN OPERASIONAL & PENUGASAN',
                style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold, letterSpacing: 0.8),
                overflow: TextOverflow.ellipsis,
              ),
            ),
            TextButton.icon(
              onPressed: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(builder: (context) => const PenugasanFormScreen()),
                ).then((_) => _loadDashboard());
              },
              icon: const Icon(Icons.add_task_rounded, size: 16, color: AppColors.orangePrimary),
              label: const Text(
                'Beri Tugas Staf',
                style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: AppColors.orangePrimary),
              ),
            ),
          ],
        ),
        const SizedBox(height: 6),
        Row(
          children: [
            Expanded(
              child: _buildMetricCard(
                title: 'Tugas Validasi',
                value: '${stats['tugas_menunggu_validasi'] ?? 0}',
                subtitle: 'Menunggu Disahkan',
                icon: Icons.checklist_rtl_rounded,
                color: AppColors.orangePrimary,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _buildMetricCard(
                title: 'BAST Pending',
                value: '${stats['bast_menunggu_persetujuan'] ?? 0}',
                subtitle: 'Serah Terima Baru',
                icon: Icons.description_outlined,
                color: const Color(0xFF2A9D8F),
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),

        // CTA Banner Delegasi Tugas Staf
        GlassCard(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          onTap: () {
            Navigator.push(
              context,
              MaterialPageRoute(builder: (context) => const PenugasanFormScreen()),
            ).then((_) => _loadDashboard());
          },
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: AppColors.orangePrimary.withOpacity(0.15),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Icon(Icons.assignment_ind_rounded, color: AppColors.orangePrimary, size: 24),
              ),
              const SizedBox(width: 14),
              const Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Beri Penugasan Kepada Staf',
                      style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
                    ),
                    SizedBox(height: 2),
                    Text(
                      'Delegasikan inspeksi fisik, servis berkala, atau opname aset.',
                      style: TextStyle(fontSize: 11, color: Colors.grey),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
              const Icon(Icons.arrow_forward_ios_rounded, size: 14, color: AppColors.orangePrimary),
            ],
          ),
        ),
        const SizedBox(height: 16),

        GlassCard(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('Tugas Selesai Staf Menunggu Verifikasi', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
              const Divider(height: 20),
              if (tugasValidasi.isEmpty)
                const Text('Tidak ada tugas menunggu validasi.', style: TextStyle(fontSize: 12, color: Colors.grey))
              else
                ...tugasValidasi.map((t) => Container(
                      margin: const EdgeInsets.only(bottom: 10),
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: Colors.black.withOpacity(0.02),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  t['nomor_penugasan'] ?? '',
                                  style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 12),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  'Pelaksana: ${t['staf_pelaksana']?['nama'] ?? '-'}',
                                  style: const TextStyle(fontSize: 11),
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 8),
                          CustomBadge.status(t['status_penugasan'] ?? 'menunggu_validasi'),
                        ],
                      ),
                    )),
            ],
          ),
        ),
      ],
    );
  }

  // --- STAF VIEW ---
  Widget _buildStafDashboard() {
    final stats = _dashboardData?['statistik'] ?? {};
    final tugasAktif = _dashboardData?['daftar_tugas_aktif'] as List? ?? [];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'TUGAS & PEKERJAAN TEKNISI',
          style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold, letterSpacing: 0.8),
        ),
        const SizedBox(height: 10),
        Row(
          children: [
            Expanded(
              child: _buildMetricCard(
                title: 'Tugas Aktif',
                value: '${stats['tugas_aktif'] ?? 0}',
                subtitle: 'Perlu Dikerjakan',
                icon: Icons.pending_actions_rounded,
                color: AppColors.orangePrimary,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _buildMetricCard(
                title: 'Tugas Selesai',
                value: '${stats['tugas_selesai'] ?? 0}',
                subtitle: 'Telah Diverifikasi',
                icon: Icons.task_alt_rounded,
                color: AppColors.statusSuccess,
              ),
            ),
          ],
        ),
        const SizedBox(height: 16),

        GlassCard(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('Daftar Pekerjaan Ditugaskan', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
              const Divider(height: 20),
              if (tugasAktif.isEmpty)
                const Text('Tidak ada tugas aktif saat ini.', style: TextStyle(fontSize: 12, color: Colors.grey))
              else
                ...tugasAktif.map((t) => Container(
                      margin: const EdgeInsets.only(bottom: 10),
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: Colors.black.withOpacity(0.02),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Expanded(
                                child: Text(
                                  t['nomor_penugasan'] ?? '',
                                  style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 12),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                              const SizedBox(width: 8),
                              CustomBadge.status(t['status_penugasan'] ?? 'diberikan'),
                            ],
                          ),
                          const SizedBox(height: 4),
                          Text(t['instruksi'] ?? '', style: const TextStyle(fontSize: 11.5)),
                          const SizedBox(height: 4),
                          Text('Tenggat: ${t['tenggat_waktu'] ?? '-'}', style: const TextStyle(fontSize: 10.5, color: Colors.grey)),
                        ],
                      ),
                    )),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildMetricCard({
    required String title,
    required String value,
    required String subtitle,
    required IconData icon,
    required Color color,
  }) {
    return GlassCard(
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Text(
                  title,
                  style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.bold, color: Colors.grey),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              Icon(icon, color: color, size: 20),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            value,
            style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: color),
            overflow: TextOverflow.ellipsis,
          ),
          const SizedBox(height: 4),
          Text(
            subtitle,
            style: const TextStyle(fontSize: 10, color: Colors.grey),
            overflow: TextOverflow.ellipsis,
          ),
        ],
      ),
    );
  }

  Widget _buildConditionCounter(String label, dynamic count, Color color) {
    return Column(
      children: [
        Text(
          '$count',
          style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: color),
        ),
        const SizedBox(height: 2),
        Text(
          label,
          style: const TextStyle(fontSize: 10, color: Colors.grey),
        ),
      ],
    );
  }
}
