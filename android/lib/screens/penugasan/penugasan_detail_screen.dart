import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/utils/format_tanggal.dart';
import '../../core/constants/api_endpoints.dart';
import '../../core/constants/colors.dart';
import '../../core/providers/auth_provider.dart';
import '../../core/services/api_service.dart';
import '../../core/widgets/custom_badge.dart';
import '../../core/widgets/glass_card.dart';
import '../../models/penugasan_model.dart';
import 'penugasan_pelaksanaan_screen.dart';

class PenugasanDetailScreen extends StatefulWidget {
  final PenugasanModel task;

  const PenugasanDetailScreen({super.key, required this.task});

  @override
  State<PenugasanDetailScreen> createState() => _PenugasanDetailScreenState();
}

class _PenugasanDetailScreenState extends State<PenugasanDetailScreen> {
  final ApiService _apiService = ApiService();
  late PenugasanModel _task;
  bool _isLoading = false;

  @override
  void initState() {
    super.initState();
    _task = widget.task;
    _loadDetail();
  }

  Future<void> _loadDetail() async {
    setState(() => _isLoading = true);
    try {
      final res = await _apiService.get('${ApiEndpoints.penugasan}/${_task.id}');
      if (res['data'] != null) {
        setState(() {
          _task = PenugasanModel.fromJson(res['data']);
        });
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Gagal memuat data terbaru: $e'), backgroundColor: AppColors.statusDanger),
        );
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _submitKerjakan() async {
    setState(() => _isLoading = true);
    try {
      await _apiService.post(ApiEndpoints.penugasanKerjakan(_task.id), {
        'catatan_pelaksanaan': 'Tugas mulai dikerjakan oleh staf pelaksana.',
      });
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Status tugas diubah menjadi Sedang Dikerjakan')),
        );
      }
      _loadDetail();
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Gagal: $e'), backgroundColor: AppColors.statusDanger),
        );
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  void _showValidationDialog(bool disetujui) {
    final TextEditingController alasanController = TextEditingController();

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(
          disetujui ? 'Validasi & Setujui Tugas' : 'Kembalikan untuk Perbaikan',
          style: TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.bold,
            color: disetujui ? AppColors.statusSuccess : AppColors.statusDanger,
          ),
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              disetujui
                  ? 'Pastikan bukti foto dan hasil pekerjaan staf telah diperiksa secara seksama.'
                  : 'Berikan alasan rinci mengapa pekerjaan ini perlu direvisi oleh staf:',
              style: const TextStyle(fontSize: 13),
            ),
            if (!disetujui) ...[
              const SizedBox(height: 10),
              TextField(
                controller: alasanController,
                maxLines: 2,
                decoration: const InputDecoration(
                  hintText: 'Contoh: Foto bukti kabel grounding belum terlampir',
                  border: OutlineInputBorder(),
                ),
              ),
            ],
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Batal'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: disetujui ? AppColors.statusSuccess : AppColors.statusDanger,
            ),
            onPressed: () async {
              Navigator.pop(ctx);
              setState(() => _isLoading = true);
              try {
                await _apiService.post(
                  ApiEndpoints.penugasanValidasi(_task.id),
                  {
                    'keputusan': disetujui ? 'setujui' : 'revisi',
                    'catatan': alasanController.text.trim().isEmpty
                        ? (disetujui ? null : 'Perlu perbaikan.')
                        : alasanController.text.trim(),
                  },
                );
                if (mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text(disetujui ? 'Penugasan telah disetujui dan diselesaikan' : 'Penugasan dikembalikan ke staf'),
                    ),
                  );
                }
                _loadDetail();
              } catch (e) {
                if (mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text('Gagal: $e'), backgroundColor: AppColors.statusDanger),
                  );
                }
              } finally {
                if (mounted) setState(() => _isLoading = false);
              }
            },
            child: Text(disetujui ? 'Setujui' : 'Kembalikan', style: const TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    final pengguna = auth.pengguna;
    final isStaf = pengguna?.isStaf ?? false;
    final isManajerOrAdmin = (pengguna?.isManajer ?? false) || (pengguna?.isAdmin ?? false);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Detail Penugasan'),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: _loadDetail,
          ),
        ],
      ),
      body: _isLoading && _task.items.isEmpty
          ? const Center(child: CircularProgressIndicator())
          : SingleChildScrollView(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // Task Info Header Card
                  GlassCard(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Expanded(
                              child: Text(
                                _task.nomorPenugasan,
                                style: const TextStyle(color: AppColors.orangePrimary, fontWeight: FontWeight.bold, fontSize: 13),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                            const SizedBox(width: 8),
                            CustomBadge(text: _task.statusPenugasan, type: BadgeType.status),
                          ],
                        ),
                        const SizedBox(height: 8),
                        Text(
                          _task.instruksi,
                          style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                        ),
                        const SizedBox(height: 12),
                        const Divider(),
                        _buildRow('Jenis Tugas', _task.jenisPenugasan.replaceAll('_', ' ').toUpperCase()),
                        _buildRow('Prioritas', _task.prioritas.toUpperCase()),
                        _buildRow('Pemberi Tugas', _task.namaPemberi ?? '-'),
                        _buildRow('Pelaksana (Staf)', _task.namaStaf ?? '-'),
                        _buildRow('Tanggal Penugasan', formatTanggal(_task.tanggalPenugasan)),
                        _buildRow('Tenggat Waktu', formatTanggal(_task.tenggatWaktu)),
                      ],
                    ),
                  ),

                  const SizedBox(height: 16),

                  // Execution Notes & Rejection info
                  if (_task.catatanPelaksanaan != null && _task.catatanPelaksanaan!.isNotEmpty)
                    GlassCard(
                      padding: const EdgeInsets.all(14),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Row(
                            children: [
                              Icon(Icons.notes_rounded, size: 18, color: AppColors.orangePrimary),
                              SizedBox(width: 6),
                              Text('Catatan Pelaksanaan Staf', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
                            ],
                          ),
                          const SizedBox(height: 8),
                          Text(_task.catatanPelaksanaan!, style: const TextStyle(fontSize: 13)),
                        ],
                      ),
                    ),

                  if (_task.alasanRevisi != null && _task.alasanRevisi!.isNotEmpty) ...[
                    const SizedBox(height: 12),
                    Container(
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: AppColors.statusDanger.withValues(alpha: 0.1),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: AppColors.statusDanger.withValues(alpha: 0.3)),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Row(
                            children: [
                              Icon(Icons.warning_amber_rounded, size: 18, color: AppColors.statusDanger),
                              SizedBox(width: 6),
                              Text('Catatan Revisi dari Atasan:', style: TextStyle(fontWeight: FontWeight.bold, color: AppColors.statusDanger)),
                            ],
                          ),
                          const SizedBox(height: 6),
                          Text(_task.alasanRevisi!, style: const TextStyle(fontSize: 13)),
                        ],
                      ),
                    ),
                  ],

                  const SizedBox(height: 16),

                  _buildFotoBukti(),

                  const SizedBox(height: 16),

                  // Target Asset List
                  const Text('DAFTAR ASET TERKAIT TUGAS', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12, letterSpacing: 0.8)),
                  const SizedBox(height: 8),
                  if (_task.items.isEmpty)
                    const Text('Belum ada rincian aset.', style: TextStyle(fontStyle: FontStyle.italic, color: Colors.grey))
                  else
                    ..._task.items.map((item) => GlassCard(
                          margin: const EdgeInsets.only(bottom: 8),
                          padding: const EdgeInsets.all(12),
                          child: Row(
                            children: [
                              const Icon(Icons.devices, color: AppColors.navyPrimary),
                              const SizedBox(width: 10),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(item.namaAset ?? 'Aset #${item.asetId}', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
                                    Text(item.nomorIndex ?? '-', style: const TextStyle(color: AppColors.orangePrimary, fontSize: 11)),
                                  ],
                                ),
                              ),
                              Column(
                                crossAxisAlignment: CrossAxisAlignment.end,
                                children: [
                                  if (item.kondisiSebelum != null)
                                    Text(
                                      'Awal: ${item.kondisiSebelum!.replaceAll('_', ' ')}',
                                      style: const TextStyle(fontSize: 11, color: Colors.grey),
                                    ),
                                  if (item.kondisiSesudah != null && item.statusPengerjaan == 'selesai') ...[
                                    const SizedBox(height: 4),
                                    CustomBadge.kondisi(item.kondisiSesudah!),
                                  ],
                                ],
                              ),
                            ],
                          ),
                        )),

                  const SizedBox(height: 24),

                  // ACTION BUTTONS FOR STAF
                  if (isStaf) ...[
                    if (_task.statusPenugasan == 'diberikan' || _task.statusPenugasan == 'revisi')
                      _tombolAksi(
                        label: _task.statusPenugasan == 'revisi' ? 'Kerjakan Ulang (Revisi)' : 'Mulai Kerjakan Tugas Ini',
                        icon: Icons.play_arrow_rounded,
                        onPressed: _isLoading ? null : _submitKerjakan,
                      ),
                    if (_task.statusPenugasan == 'sedang_dikerjakan')
                      _tombolAksi(
                        label: 'Isi Checklist & Kirim Laporan',
                        icon: Icons.playlist_add_check_rounded,
                        onPressed: () async {
                          final terkirim = await Navigator.push<bool>(
                            context,
                            MaterialPageRoute(builder: (_) => PenugasanPelaksanaanScreen(task: _task)),
                          );
                          if (terkirim == true) _loadDetail();
                        },
                      ),
                    if (_task.statusPenugasan == 'menunggu_validasi')
                      const Text(
                        'Laporan sudah dikirim dan sedang menunggu validasi Manajer.',
                        textAlign: TextAlign.center,
                        style: TextStyle(fontSize: 12, color: Colors.grey),
                      ),
                  ],

                  // ACTION BUTTONS FOR MANAJER (VALIDATION)
                  if (isManajerOrAdmin && _task.statusPenugasan == 'menunggu_validasi') ...[
                    Row(
                      children: [
                        Expanded(
                          child: OutlinedButton.icon(
                            onPressed: () => _showValidationDialog(false),
                            icon: const Icon(Icons.replay, color: AppColors.statusDanger),
                            label: const Text('Minta Revisi', style: TextStyle(color: AppColors.statusDanger)),
                            style: OutlinedButton.styleFrom(
                              side: const BorderSide(color: AppColors.statusDanger),
                              padding: const EdgeInsets.symmetric(vertical: 14),
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                            ),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: ElevatedButton.icon(
                            onPressed: () => _showValidationDialog(true),
                            icon: const Icon(Icons.verified, color: Colors.white),
                            label: const Text('Validasi & Selesai', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: AppColors.statusSuccess,
                              padding: const EdgeInsets.symmetric(vertical: 14),
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ],
              ),
            ),
    );
  }

  Widget _tombolAksi({required String label, required IconData icon, required VoidCallback? onPressed}) {
    return ElevatedButton.icon(
      onPressed: onPressed,
      icon: Icon(icon, color: Colors.white),
      label: Text(label, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
      style: ElevatedButton.styleFrom(
        backgroundColor: AppColors.orangePrimary,
        padding: const EdgeInsets.symmetric(vertical: 14),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
    );
  }

  Widget _buildFotoBukti() {
    final foto = _task.fotoBukti;
    return GlassCard(
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text('Foto Bukti Pekerjaan', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
              Text('${foto.length} Foto', style: const TextStyle(fontSize: 11, color: Colors.grey)),
            ],
          ),
          const SizedBox(height: 10),
          if (foto.isEmpty)
            const Text(
              'Belum ada foto bukti dari staf pelaksana.',
              style: TextStyle(fontSize: 12, fontStyle: FontStyle.italic, color: Colors.grey),
            )
          else
            SizedBox(
              height: 80,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                itemCount: foto.length,
                separatorBuilder: (_, _) => const SizedBox(width: 8),
                itemBuilder: (_, i) {
                  final url = ApiEndpoints.storageUrl(foto[i]);
                  return GestureDetector(
                    onTap: () => _lihatFoto(url),
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(10),
                      child: Image.network(
                        url,
                        width: 80,
                        height: 80,
                        fit: BoxFit.cover,
                        errorBuilder: (_, _, _) => Container(
                          width: 80,
                          color: Colors.blueGrey.withValues(alpha: 0.1),
                          child: const Icon(Icons.broken_image_outlined, color: Colors.blueGrey),
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),
        ],
      ),
    );
  }

  void _lihatFoto(String url) {
    showDialog(
      context: context,
      builder: (ctx) => Dialog(
        insetPadding: const EdgeInsets.all(12),
        child: Stack(
          children: [
            InteractiveViewer(child: Image.network(url, fit: BoxFit.contain)),
            Positioned(
              right: 4,
              top: 4,
              child: IconButton.filled(
                icon: const Icon(Icons.close),
                onPressed: () => Navigator.pop(ctx),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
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
