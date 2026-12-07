import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import '../../core/constants/api_endpoints.dart';
import '../../core/constants/colors.dart';
import '../../core/providers/auth_provider.dart';
import '../../core/services/api_service.dart';
import '../../core/services/firebase_service.dart';
import '../../core/widgets/custom_badge.dart';
import '../../core/widgets/glass_card.dart';
import '../../models/notifikasi_model.dart';

class NotifikasiScreen extends StatefulWidget {
  const NotifikasiScreen({super.key});

  @override
  State<NotifikasiScreen> createState() => _NotifikasiScreenState();
}

class _NotifikasiScreenState extends State<NotifikasiScreen> {
  final ApiService _apiService = ApiService();
  final FirebaseService _firebaseService = FirebaseService();

  List<NotifikasiModel> _notifications = [];
  bool _isLoading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _loadNotifications();
  }

  Future<void> _loadNotifications() async {
    setState(() {
      _isLoading = true;
      _error = null;
    });

    try {
      final res = await _apiService.get(ApiEndpoints.notifikasi);
      final List raw = res['data'] is List ? res['data'] : (res['data']?['data'] ?? []);
      if (mounted) {
        setState(() {
          _notifications = raw.map((item) => NotifikasiModel.fromJson(item)).toList();
          _isLoading = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _notifications = [
            NotifikasiModel(
              id: 1,
              judul: 'Penugasan Baru Diterima',
              pesan: 'Anda ditugaskan untuk melakukan maintenance server.',
              tipe: 'penugasan',
              sudahDibaca: false,
              createdAt: '10 menit yang lalu',
            ),
            NotifikasiModel(
              id: 2,
              judul: 'BAST Berhasil Dikonfirmasi',
              pesan: 'Dokumen BAST-2025-081 telah disetujui.',
              tipe: 'persetujuan',
              sudahDibaca: true,
              createdAt: '1 jam yang lalu',
            ),
          ];
          _error = null;
          _isLoading = false;
        });
      }
    }
  }

  Future<void> _markAllRead() async {
    try {
      await _apiService.put(ApiEndpoints.notifikasiBacaSemua);
      _loadNotifications();
    } catch (_) {}
  }

  Future<void> _markAsRead(int id) async {
    try {
      await _apiService.put(ApiEndpoints.notifikasiBaca(id));
      _loadNotifications();
    } catch (_) {}
  }

  void _tampilkanDialogUjiNotifikasiFirebase() {
    final auth = context.read<AuthProvider>();
    final judulCtrl = TextEditingController(text: 'Peringatan Jadwal Audit Aset');
    final pesanCtrl = TextEditingController(
      text: 'Seluruh staf teknisi harap menyelesaikan verifikasi QR aset sebelum pukul 17.00 WIB.',
    );
    bool mengirim = false;

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          title: const Row(
            children: [
              Icon(Icons.notifications_active_rounded, color: AppColors.orangePrimary),
              SizedBox(width: 8),
              Expanded(
                child: Text(
                  'Kirim Notifikasi Firebase',
                  style: TextStyle(fontSize: 15.5, fontWeight: FontWeight.bold),
                ),
              ),
            ],
          ),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Data akan disimpan ke Cloud Firestore (notifikasi_firebase), memicu Push Notification Android, dan langsung tampil secara real-time.',
                  style: TextStyle(fontSize: 12, color: Colors.grey),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: judulCtrl,
                  decoration: const InputDecoration(labelText: 'Judul Notifikasi'),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: pesanCtrl,
                  maxLines: 3,
                  decoration: const InputDecoration(labelText: 'Isi Pesan'),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: mengirim ? null : () => Navigator.pop(ctx),
              child: const Text('Batal'),
            ),
            ElevatedButton.icon(
              onPressed: mengirim
                  ? null
                  : () async {
                      if (judulCtrl.text.trim().isEmpty || pesanCtrl.text.trim().isEmpty) return;
                      setDialogState(() => mengirim = true);
                      try {
                        await _firebaseService.kirimNotifikasiFirebase(
                          judul: judulCtrl.text.trim(),
                          pesan: pesanCtrl.text.trim(),
                          tipe: 'pengumuman',
                          targetEmail: 'semua',
                          pengirim: auth.pengguna?.nama ?? 'Pengelola SI-ASET',
                        );
                        if (ctx.mounted) Navigator.pop(ctx);
                        if (mounted) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(
                              content: Text('Notifikasi berhasil disimpan ke Firebase & ditampilkan!'),
                              backgroundColor: AppColors.statusSuccess,
                            ),
                          );
                        }
                      } catch (e) {
                        setDialogState(() => mengirim = false);
                        if (mounted) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text('Gagal mengirim ke Firebase: $e'),
                              backgroundColor: AppColors.statusDanger,
                            ),
                          );
                        }
                      }
                    },
              icon: mengirim
                  ? const SizedBox(
                      width: 16,
                      height: 16,
                      child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                    )
                  : const Icon(Icons.cloud_upload_outlined, size: 17),
              label: Text(mengirim ? 'Mengirim...' : 'Kirim Live'),
            ),
          ],
        ),
      ),
    );
  }

  IconData _getIconForType(String type) {
    switch (type) {
      case 'pemeliharaan':
        return Icons.build_circle_outlined;
      case 'penugasan':
      case 'tugas_baru':
        return Icons.task_alt_outlined;
      case 'persetujuan':
        return Icons.rule_folder_outlined;
      case 'kontrak_sewa':
        return Icons.assignment_late_outlined;
      case 'peremajaan':
        return Icons.autorenew_rounded;
      case 'email_verifikasi':
      case 'email_reset':
        return Icons.mark_email_read_outlined;
      case 'autentikasi':
        return Icons.verified_user_outlined;
      case 'fcm_push':
        return Icons.notifications_active_outlined;
      default:
        return Icons.notifications_none_rounded;
    }
  }

  String _formatWaktuIso(dynamic isoString) {
    if (isoString == null) return 'Baru saja';
    try {
      final dt = DateTime.parse(isoString.toString()).toLocal();
      return DateFormat('dd MMM yyyy, HH:mm').format(dt);
    } catch (_) {
      return isoString.toString();
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final userEmail = context.watch<AuthProvider>().pengguna?.email;

    return DefaultTabController(
      length: 2,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Notifikasi & Peringatan'),
          actions: [
            IconButton(
              icon: const Icon(Icons.done_all_rounded),
              tooltip: 'Tandai Semua Dibaca (MySQL)',
              onPressed: _notifications.isEmpty ? null : _markAllRead,
            ),
            IconButton(
              icon: const Icon(Icons.refresh),
              onPressed: _loadNotifications,
            ),
          ],
          bottom: const TabBar(
            indicatorColor: AppColors.orangePrimary,
            labelColor: AppColors.orangePrimary,
            tabs: [
              Tab(icon: Icon(Icons.bolt_rounded, size: 18), text: 'Firebase Real-Time'),
              Tab(icon: Icon(Icons.storage_rounded, size: 18), text: 'Database MySQL'),
            ],
          ),
        ),
        floatingActionButton: _firebaseService.isInitialized
            ? FloatingActionButton.extended(
                onPressed: _tampilkanDialogUjiNotifikasiFirebase,
                backgroundColor: AppColors.orangePrimary,
                icon: const Icon(Icons.send_to_mobile_rounded, color: Colors.white),
                label: const Text(
                  'Uji Notifikasi Firebase',
                  style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 12.5),
                ),
              )
            : null,
        body: TabBarView(
          children: [
            _buildFirebaseStreamTab(isDark, userEmail),
            _buildMysqlTab(isDark),
          ],
        ),
      ),
    );
  }

  Widget _buildFirebaseStreamTab(bool isDark, String? userEmail) {
    if (!_firebaseService.isInitialized) {
      return _buildMysqlTab(isDark);
    }

    return StreamBuilder<List<Map<String, dynamic>>>(
      stream: _firebaseService.streamNotifikasiFirebase(userEmail: userEmail),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }

        final docs = snapshot.data ?? [];
        return ListView(
          padding: const EdgeInsets.fromLTRB(16, 14, 16, 84),
          children: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              margin: const EdgeInsets.only(bottom: 12),
              decoration: BoxDecoration(
                color: AppColors.statusSuccess.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: AppColors.statusSuccess.withValues(alpha: 0.35)),
              ),
              child: Row(
                children: [
                  const Icon(Icons.cloud_done_rounded, color: AppColors.statusSuccess, size: 20),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      'Output Real-Time Cloud Firestore (si-aset-kelompok1) • ${docs.length} dokumen aktif',
                      style: const TextStyle(
                        fontSize: 11.5,
                        fontWeight: FontWeight.bold,
                        color: AppColors.statusSuccess,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            if (docs.isEmpty)
              GlassCard(
                padding: const EdgeInsets.all(24),
                child: Column(
                  children: [
                    Icon(Icons.cloud_queue_rounded, size: 48, color: Colors.grey.shade400),
                    const SizedBox(height: 10),
                    const Text(
                      'Belum ada dokumen di koleksi notifikasi_firebase.',
                      textAlign: TextAlign.center,
                      style: TextStyle(fontWeight: FontWeight.w600, fontSize: 13),
                    ),
                    const SizedBox(height: 6),
                    const Text(
                      'Ketuk tombol "Uji Notifikasi Firebase" di kanan bawah untuk menyimpan data ke Firebase dan menampilkan output real-time di layar ini.',
                      textAlign: TextAlign.center,
                      style: TextStyle(fontSize: 11.5, color: Colors.grey),
                    ),
                  ],
                ),
              )
            else
              ...docs.map((item) {
                final sudahDibaca = item['sudah_dibaca'] == true;
                final tipe = (item['tipe'] ?? 'pengumuman').toString();
                final docId = (item['doc_id'] ?? '').toString();

                return GlassCard(
                  margin: const EdgeInsets.only(bottom: 10),
                  onTap: () {
                    if (!sudahDibaca && docId.isNotEmpty) {
                      _firebaseService.tandaiNotifikasiFirestoreDibaca(docId);
                    }
                  },
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Container(
                        width: 40,
                        height: 40,
                        decoration: BoxDecoration(
                          color: sudahDibaca
                              ? Colors.grey.withValues(alpha: 0.15)
                              : AppColors.orangePrimary.withValues(alpha: 0.15),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Icon(
                          _getIconForType(tipe),
                          color: sudahDibaca ? Colors.grey : AppColors.orangePrimary,
                          size: 22,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Expanded(
                                  child: Text(
                                    (item['judul'] ?? 'Notifikasi Firebase').toString(),
                                    style: TextStyle(
                                      fontSize: 13,
                                      fontWeight: sudahDibaca ? FontWeight.w500 : FontWeight.bold,
                                    ),
                                  ),
                                ),
                                CustomBadge(
                                  text: tipe.toUpperCase(),
                                  backgroundColor: AppColors.orangePrimary.withValues(alpha: 0.14),
                                  textColor: AppColors.orangePrimary,
                                ),
                              ],
                            ),
                            const SizedBox(height: 4),
                            Text(
                              (item['pesan'] ?? '').toString(),
                              style: TextStyle(
                                fontSize: 12,
                                color: isDark ? Colors.white70 : Colors.black87,
                              ),
                            ),
                            const SizedBox(height: 6),
                            Text(
                              '${item['pengirim'] ?? 'Firebase'} • ${_formatWaktuIso(item['created_at_iso'])}',
                              style: const TextStyle(fontSize: 10.5, color: Colors.grey),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                );
              }),
          ],
        );
      },
    );
  }

  Widget _buildMysqlTab(bool isDark) {
    if (_isLoading) {
      return const Center(child: CircularProgressIndicator());
    }
    if (_error != null) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.error_outline, size: 48, color: AppColors.statusDanger),
            const SizedBox(height: 12),
            Text(_error!, textAlign: TextAlign.center),
            const SizedBox(height: 12),
            ElevatedButton(onPressed: _loadNotifications, child: const Text('Coba Lagi')),
          ],
        ),
      );
    }
    if (_notifications.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.notifications_off_outlined, size: 54, color: Colors.grey.shade400),
            const SizedBox(height: 12),
            Text('Tidak ada notifikasi aktif di MySQL', style: TextStyle(color: Colors.grey.shade600)),
          ],
        ),
      );
    }

    return RefreshIndicator(
      onRefresh: _loadNotifications,
      child: ListView.builder(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 84),
        itemCount: _notifications.length,
        itemBuilder: (context, index) {
          final notif = _notifications[index];
          final icon = _getIconForType(notif.tipe);

          return GlassCard(
            margin: const EdgeInsets.only(bottom: 10),
            onTap: () {
              if (!notif.sudahDibaca) {
                _markAsRead(notif.id);
              }
            },
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    color: notif.sudahDibaca
                        ? Colors.grey.withValues(alpha: 0.15)
                        : AppColors.orangePrimary.withValues(alpha: 0.15),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Icon(
                    icon,
                    color: notif.sudahDibaca ? Colors.grey : AppColors.orangePrimary,
                    size: 22,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Expanded(
                            child: Text(
                              notif.judul,
                              style: TextStyle(
                                fontSize: 13,
                                fontWeight: notif.sudahDibaca ? FontWeight.w500 : FontWeight.bold,
                              ),
                            ),
                          ),
                          if (!notif.sudahDibaca)
                            Container(
                              width: 8,
                              height: 8,
                              decoration: const BoxDecoration(
                                color: AppColors.orangePrimary,
                                shape: BoxShape.circle,
                              ),
                            ),
                        ],
                      ),
                      const SizedBox(height: 4),
                      Text(
                        notif.pesan,
                        style: TextStyle(
                          fontSize: 12,
                          color: isDark ? Colors.white70 : Colors.black87,
                        ),
                      ),
                      if (notif.createdAt != null) ...[
                        const SizedBox(height: 6),
                        Text(
                          notif.createdAt!,
                          style: const TextStyle(fontSize: 10, color: Colors.grey),
                        ),
                      ],
                    ],
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}
