import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import '../../core/constants/api_endpoints.dart';
import '../../core/widgets/pilihan_server_cepat.dart';
import '../../core/constants/colors.dart';
import '../../core/providers/auth_provider.dart';
import '../../core/providers/theme_provider.dart';
import '../../core/services/firebase_service.dart';
import '../../core/widgets/custom_badge.dart';
import '../../core/widgets/glass_card.dart';
import '../auth/login_screen.dart';
import '../../core/services/mirror_siaran.dart';
import '../mirror/mirror_screen.dart';

class ProfilScreen extends StatefulWidget {
  const ProfilScreen({super.key});

  @override
  State<ProfilScreen> createState() => _ProfilScreenState();
}

class _ProfilScreenState extends State<ProfilScreen> {
  final FirebaseService _firebaseService = FirebaseService();
  bool _sedangProsesEmail = false;

  void _showEditServerDialog(BuildContext context) {
    final controller = TextEditingController(text: ApiEndpoints.baseUrl);

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Konfigurasi Server API', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Alamat endpoint Laravel API:', style: TextStyle(fontSize: 12)),
            const SizedBox(height: 8),
            TextField(
              controller: controller,
              decoration: const InputDecoration(
                hintText: ApiEndpoints.serverHosting,
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 8),
            PilihanServerCepat(controller: controller),
            const SizedBox(height: 4),
            const Text(
              'Hosting untuk pemakaian normal. Lokal: 10.0.2.2 (emulator) atau IP laptop, misal 192.168.1.5, untuk HP fisik.',
              style: TextStyle(fontSize: 11, color: Colors.grey),
            ),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Batal')),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: AppColors.orangePrimary),
            onPressed: () {
              setState(() {
                ApiEndpoints.setBaseUrl(controller.text.trim());
              });
              Navigator.pop(ctx);
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('Alamat server diperbarui')),
              );
            },
            child: const Text('Simpan', style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );
  }

  Future<void> _kirimEmailVerifikasi() async {
    setState(() => _sedangProsesEmail = true);
    try {
      await _firebaseService.sendVerificationEmailAgain();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Email verifikasi berhasil dikirim! Periksa Inbox atau folder Spam Anda.'),
            backgroundColor: AppColors.statusSuccess,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(e.toString()), backgroundColor: AppColors.statusDanger),
        );
      }
    } finally {
      if (mounted) setState(() => _sedangProsesEmail = false);
    }
  }

  Future<void> _segarkanStatusFirebase() async {
    await _firebaseService.reloadCurrentUser();
    if (mounted) {
      setState(() {});
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Status akun Firebase diperbarui.')),
      );
    }
  }

  void _confirmLogout(BuildContext context) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Keluar dari Akun?', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
        content: const Text('Token sesi Anda akan dicabut dan Anda harus memasukkan kata sandi kembali untuk masuk.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Batal')),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: AppColors.statusDanger),
            onPressed: () async {
              Navigator.pop(ctx);
              final auth = context.read<AuthProvider>();
              await auth.logout();
              if (context.mounted) {
                Navigator.of(context).pushAndRemoveUntil(
                  MaterialPageRoute(builder: (context) => const LoginScreen()),
                  (route) => false,
                );
              }
            },
            child: const Text('Ya, Keluar', style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );
  }

  String _formatWaktu(dynamic iso) {
    if (iso == null) return '-';
    try {
      final dt = DateTime.parse(iso.toString()).toLocal();
      return DateFormat('dd MMM HH:mm').format(dt);
    } catch (_) {
      return iso.toString();
    }
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    final themeProvider = context.watch<ThemeProvider>();
    final pengguna = auth.pengguna;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final fbUser = _firebaseService.currentFirebaseUser;
    final fcmToken = _firebaseService.fcmToken;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Profil Pengguna'),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // User Header Profile Card
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                gradient: AppColors.navyGradient,
                borderRadius: BorderRadius.circular(20),
                boxShadow: [
                  BoxShadow(color: AppColors.navyDark.withValues(alpha: 0.3), blurRadius: 14, offset: const Offset(0, 6)),
                ],
              ),
              child: Column(
                children: [
                  CircleAvatar(
                    radius: 36,
                    backgroundColor: AppColors.navyDark,
                    child: Text(
                      ((pengguna?.nama ?? '').isNotEmpty
                              ? pengguna!.nama.split(' ').where((e) => e.isNotEmpty).map((e) => e[0]).take(2).join()
                              : 'BS')
                          .toUpperCase(),
                      style: const TextStyle(color: Colors.white, fontSize: 24, fontWeight: FontWeight.bold),
                    ),
                  ),
                  const SizedBox(height: 12),
                  Text(
                    pengguna?.nama ?? '-',
                    style: const TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 4),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
                    decoration: BoxDecoration(
                      color: AppColors.orangePrimary,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Text(
                      (pengguna?.peran?.nama ?? 'STAF').toUpperCase(),
                      style: const TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.bold),
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    pengguna?.email ?? '-',
                    style: const TextStyle(color: Colors.white70, fontSize: 12),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 16),

            // Organizational Position
            GlassCard(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('PENEMPATAN ORGANISASI', style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold, letterSpacing: 0.8)),
                  const SizedBox(height: 10),
                  _buildProfileRow(Icons.badge_outlined, 'NIP', pengguna?.nip ?? '-'),
                  _buildProfileRow(Icons.account_balance_outlined, 'Kantor / Cabang', pengguna?.kantor?.nama ?? '-'),
                  _buildProfileRow(Icons.apartment_outlined, 'Divisi / Bagian', pengguna?.divisi?.nama ?? '-'),
                  _buildProfileRow(Icons.phone_android_outlined, 'Nomor Telepon', pengguna?.telepon ?? '-'),
                ],
              ),
            ),

            // Firebase Auth, Email Verification & Cloud Firestore Output Card
            if (_firebaseService.isInitialized) ...[
              const SizedBox(height: 16),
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
                            'STATUS FIREBASE & EMAIL NOTIFIKASI',
                            style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold, letterSpacing: 0.8),
                          ),
                        ),
                        CustomBadge(
                          text: fbUser != null ? 'FIREBASE AKTIF' : 'HYBRID MODE',
                          backgroundColor: AppColors.statusSuccess.withValues(alpha: 0.15),
                          textColor: AppColors.statusSuccess,
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    _buildProfileRow(Icons.cloud_outlined, 'Project ID', 'si-aset-kelompok1'),
                    _buildProfileRow(
                      Icons.fingerprint_rounded,
                      'UID Firebase',
                      fbUser != null ? '${fbUser.uid.substring(0, 12)}...' : 'Sesi Sanctum MySQL',
                    ),
                    _buildProfileRow(
                      Icons.mark_email_read_outlined,
                      'Verifikasi Email',
                      fbUser == null
                          ? 'Tidak lewat Firebase'
                          : (fbUser.emailVerified ? 'Terverifikasi' : 'Belum Diverifikasi'),
                    ),
                    if (fbUser != null && !fbUser.emailVerified) ...[
                      const SizedBox(height: 8),
                      Row(
                        children: [
                          Expanded(
                            child: OutlinedButton.icon(
                              onPressed: _sedangProsesEmail ? null : _kirimEmailVerifikasi,
                              icon: const Icon(Icons.outgoing_mail, size: 16),
                              label: Text(
                                _sedangProsesEmail ? 'Mengirim...' : 'Kirim Email Verifikasi',
                                style: const TextStyle(fontSize: 11.5),
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          IconButton(
                            tooltip: 'Cek Ulang Status Verifikasi',
                            onPressed: _segarkanStatusFirebase,
                            icon: const Icon(Icons.refresh_rounded, color: AppColors.orangePrimary),
                          ),
                        ],
                      ),
                    ],
                    if (fcmToken != null && fcmToken.isNotEmpty) ...[
                      const Divider(height: 18),
                      InkWell(
                        onTap: () {
                          Clipboard.setData(ClipboardData(text: fcmToken));
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(content: Text('FCM Token disalin ke clipboard (untuk tes Push di Firebase Console)')),
                          );
                        },
                        child: Row(
                          children: [
                            const Icon(Icons.notifications_active_outlined, size: 17, color: AppColors.orangePrimary),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                'FCM Token: ${fcmToken.substring(0, 22)}... (Ketuk salin)',
                                style: const TextStyle(fontSize: 11, color: Colors.grey),
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                            const Icon(Icons.copy_rounded, size: 15, color: Colors.grey),
                          ],
                        ),
                      ),
                    ],
                    const Divider(height: 22),
                    const Text(
                      'OUTPUT DATA CLOUD FIRESTORE (LOG AKTIVITAS REAL-TIME)',
                      style: TextStyle(fontSize: 10.5, fontWeight: FontWeight.bold, letterSpacing: 0.6),
                    ),
                    const SizedBox(height: 8),
                    StreamBuilder<List<Map<String, dynamic>>>(
                      stream: _firebaseService.streamAktivitasFirebase(userEmail: pengguna?.email),
                      builder: (context, snapshot) {
                        final logs = snapshot.data ?? [];
                        if (logs.isEmpty) {
                          return const Padding(
                            padding: EdgeInsets.symmetric(vertical: 8),
                            child: Text(
                              'Belum ada riwayat aktivitas di Cloud Firestore.',
                              style: TextStyle(fontSize: 11.5, color: Colors.grey),
                            ),
                          );
                        }
                        return Column(
                          children: logs.take(4).map((log) {
                            return Container(
                              margin: const EdgeInsets.only(bottom: 8),
                              padding: const EdgeInsets.all(10),
                              decoration: BoxDecoration(
                                color: isDark
                                    ? Colors.white.withValues(alpha: 0.04)
                                    : AppColors.navyPrimary.withValues(alpha: 0.04),
                                borderRadius: BorderRadius.circular(10),
                              ),
                              child: Row(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  const Icon(Icons.bolt_rounded, size: 16, color: AppColors.orangePrimary),
                                  const SizedBox(width: 8),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        Row(
                                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                          children: [
                                            Expanded(
                                              child: Text(
                                                (log['aksi'] ?? 'Aktivitas').toString(),
                                                style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold),
                                                overflow: TextOverflow.ellipsis,
                                              ),
                                            ),
                                            Text(
                                              _formatWaktu(log['waktu_iso']),
                                              style: const TextStyle(fontSize: 10, color: Colors.grey),
                                            ),
                                          ],
                                        ),
                                        const SizedBox(height: 2),
                                        Text(
                                          (log['detail'] ?? '').toString(),
                                          style: const TextStyle(fontSize: 11, color: Colors.grey),
                                        ),
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                            );
                          }).toList(),
                        );
                      },
                    ),
                  ],
                ),
              ),
            ],

            const SizedBox(height: 16),

            // App Settings
            GlassCard(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('PENGATURAN APLIKASI', style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold, letterSpacing: 0.8)),
                  const SizedBox(height: 10),

                  // Dark Mode Switch
                  Material(
                    type: MaterialType.transparency,
                    child: SwitchListTile(
                      contentPadding: EdgeInsets.zero,
                      secondary: Icon(isDark ? Icons.dark_mode_outlined : Icons.light_mode_outlined, color: AppColors.orangePrimary),
                      title: const Text('Tema Gelap (Dark Mode)', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
                      subtitle: Text(isDark ? 'Mode gelap aktif' : 'Mode terang aktif', style: const TextStyle(fontSize: 11)),
                      value: isDark,
                      onChanged: (val) => themeProvider.toggleTheme(val),
                    ),
                  ),

                  const Divider(),

                  // Mirror ke TV: siarkan layar HP ke halaman /mirror untuk presentasi
                  AnimatedBuilder(
                    animation: MirrorSiaran.instance,
                    builder: (context, _) {
                      final siaran = MirrorSiaran.instance;
                      final tampil = siaran.status == StatusMirror.tersambung;
                      return Material(
                        type: MaterialType.transparency,
                        child: ListTile(
                          contentPadding: EdgeInsets.zero,
                          leading: Icon(tampil ? Icons.cast_connected_rounded : Icons.cast_rounded,
                              color: tampil ? const Color(0xFF16A34A) : AppColors.orangePrimary),
                          title: const Text('Mirror ke TV', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
                          subtitle: Text(
                            tampil
                                ? 'Sedang tampil di TV (slot ${siaran.nomorSlot})'
                                : siaran.aktif
                                    ? 'Menyambungkan…'
                                    : 'Tampilkan layar HP ini di layar presentasi',
                            style: const TextStyle(fontSize: 11),
                          ),
                          trailing: const Icon(Icons.chevron_right),
                          onTap: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const MirrorScreen())),
                        ),
                      );
                    },
                  ),

                  const Divider(),

                  // Server Configuration
                  Material(
                    type: MaterialType.transparency,
                    child: ListTile(
                      contentPadding: EdgeInsets.zero,
                      leading: const Icon(Icons.dns_outlined, color: AppColors.navyPrimary),
                      title: const Text('Host Server API', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
                      subtitle: Text(ApiEndpoints.baseUrl, style: const TextStyle(fontSize: 11), overflow: TextOverflow.ellipsis),
                      trailing: const Icon(Icons.chevron_right),
                      onTap: () => _showEditServerDialog(context),
                    ),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 16),

            // System info
            Center(
              child: Column(
                children: [
                  Text('SI-ASET Mobile v1.1.0', style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: Colors.grey.shade600)),
                  Text('Laravel 12 Backend • MySQL + Firebase Hybrid', style: TextStyle(fontSize: 10, color: Colors.grey.shade500)),
                ],
              ),
            ),

            const SizedBox(height: 20),

            // Logout Button
            ElevatedButton.icon(
              onPressed: () => _confirmLogout(context),
              icon: const Icon(Icons.logout_rounded, color: Colors.white),
              label: const Text('Keluar dari Akun', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.statusDanger,
                padding: const EdgeInsets.symmetric(vertical: 14),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildProfileRow(IconData icon, String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        children: [
          Icon(icon, size: 18, color: Colors.grey),
          const SizedBox(width: 10),
          Text(label, style: const TextStyle(fontSize: 12, color: Colors.grey)),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              value,
              textAlign: TextAlign.end,
              style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ],
      ),
    );
  }
}
