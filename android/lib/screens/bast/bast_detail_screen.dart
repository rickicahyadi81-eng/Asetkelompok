import 'dart:convert';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:http/http.dart' as http;
import 'package:printing/printing.dart';
import 'package:provider/provider.dart';
import '../../core/utils/format_tanggal.dart';
import '../../core/constants/api_endpoints.dart';
import '../../core/constants/colors.dart';
import '../../core/providers/auth_provider.dart';
import '../../core/services/api_service.dart';
import '../../core/widgets/custom_badge.dart';
import '../../core/widgets/glass_card.dart';
import '../../models/bast_model.dart';

class BastDetailScreen extends StatefulWidget {
  final BastModel bast;

  const BastDetailScreen({super.key, required this.bast});

  @override
  State<BastDetailScreen> createState() => _BastDetailScreenState();
}

class _BastDetailScreenState extends State<BastDetailScreen> {
  final ApiService _apiService = ApiService();
  late BastModel _bast;
  bool _isLoading = false;
  bool _isDownloadingPdf = false;
  List<dynamic> _items = [];
  List<dynamic> _tandaTangan = [];
  final GlobalKey _signatureKey = GlobalKey();
  final List<Offset?> _signaturePoints = [];
  bool _hasDrawnSignature = false;

  @override
  void initState() {
    super.initState();
    _bast = widget.bast;
    _loadDetail();
  }

  Future<void> _loadDetail() async {
    setState(() => _isLoading = true);
    try {
      final res = await _apiService.get('${ApiEndpoints.bast}/${_bast.id}');
      if (res['data'] != null) {
        setState(() {
          _bast = BastModel.fromJson(res['data']);
          _items = res['data']['detail'] ?? [];
          final ttd = res['data']['tanda_tangan'];
          _tandaTangan = ttd is List ? ttd : [];
        });
      }
    } catch (_) {
      // Keep existing
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  /// Peran penanda tangan untuk pengguna yang sedang login pada BAST ini.
  String? _peranPenandaTangan(dynamic pengguna) {
    if (pengguna == null) return null;
    final bolehSahkan = pengguna.isManajer || pengguna.isAdmin;
    if (bolehSahkan && _bast.statusBast == 'menunggu_persetujuan_manajer') return 'manajer';
    if (pengguna.id == _bast.pihakPenerimaId) return 'penerima';
    if (pengguna.id == _bast.pihakPenyerahId) return 'penyerah';
    if (pengguna.isManajer || pengguna.isAdmin) return 'manajer';
    return null;
  }

  Future<String> _signatureToBase64() async {
    final boundary = _signatureKey.currentContext!.findRenderObject() as RenderRepaintBoundary;
    final ui.Image image = await boundary.toImage(pixelRatio: 2.0);
    final byteData = await image.toByteData(format: ui.ImageByteFormat.png);
    return 'data:image/png;base64,${base64Encode(byteData!.buffer.asUint8List())}';
  }

  Future<void> _simpanTandaTangan(String? peran) async {
    if (peran == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Anda bukan pihak dalam BAST ini.')),
      );
      return;
    }
    if (!_hasDrawnSignature) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Bubuhkan tanda tangan terlebih dahulu.')),
      );
      return;
    }
    setState(() => _isLoading = true);
    try {
      final gambar = await _signatureToBase64();
      await _apiService.post(ApiEndpoints.bastTandaTangan(_bast.id), {
        'peran_penanda_tangan': peran,
        'gambar_tanda_tangan_base64': gambar,
      });
      if (peran == 'manajer') {
        await _apiService.post(ApiEndpoints.bastSahkan(_bast.id), {'disetujui': true});
      }
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text(peran == 'manajer'
              ? 'Tanda tangan manajer tersimpan, BAST disahkan'
              : 'Tanda tangan $peran berhasil disimpan'),
        ));
        setState(() {
          _signaturePoints.clear();
          _hasDrawnSignature = false;
        });
      }
      await _loadDetail();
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

  Future<void> _approveBast() async {
    setState(() => _isLoading = true);
    try {
      await _apiService.post(
        ApiEndpoints.bastSahkan(_bast.id),
        {'disetujui': true},
      );
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('BAST berhasil disetujui dan difinalisasi')),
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

  Future<void> _printOrDownloadPdf() async {
    setState(() => _isDownloadingPdf = true);
    try {
      final token = await _apiService.getToken();
      final url = Uri.parse(ApiEndpoints.bastCetakPdf(_bast.id));
      final response = await http.get(url, headers: {
        'Accept': 'application/pdf',
        if (token != null) 'Authorization': 'Bearer $token',
      });

      if (response.statusCode == 200) {
        await Printing.layoutPdf(
          onLayout: (_) => response.bodyBytes,
          name: 'BAST-${_bast.nomorBast.replaceAll("/", "_")}',
        );
      } else {
        throw Exception('Gagal mengunduh PDF (Status ${response.statusCode})');
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error: $e'), backgroundColor: AppColors.statusDanger),
        );
      }
    } finally {
      if (mounted) setState(() => _isDownloadingPdf = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    final pengguna = auth.pengguna;
    final isManajerOrAdmin = (pengguna?.isManajer ?? false) || (pengguna?.isAdmin ?? false);
    final peran = _peranPenandaTangan(pengguna);
    final sudahDisahkan = _bast.statusBast == 'selesai_disahkan';

    return Scaffold(
      appBar: AppBar(
        title: const Text('Detail BAST'),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: _loadDetail,
          ),
        ],
      ),
      body: _isLoading && _items.isEmpty
          ? const Center(child: CircularProgressIndicator())
          : SingleChildScrollView(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // Main Card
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
                                _bast.nomorBast,
                                style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13, color: AppColors.orangePrimary),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                            const SizedBox(width: 8),
                            CustomBadge(text: _bast.statusBast, type: BadgeType.status),
                          ],
                        ),
                        const SizedBox(height: 8),
                        Text(
                          'BERITA ACARA SERAH TERIMA ASET',
                          style: const TextStyle(fontSize: 15, fontWeight: FontWeight.bold),
                        ),
                        Text(
                          'Jenis: ${_bast.jenisTransaksi.replaceAll("_", " ").toUpperCase()}',
                          style: const TextStyle(fontSize: 12, color: Colors.grey),
                        ),
                        const SizedBox(height: 12),
                        const Divider(),
                        _buildRow('Tanggal Dokumen', formatTanggal(_bast.tanggalBast)),
                        _buildRow('Unit Kantor', _bast.namaKantor ?? '-'),
                        _buildRow('Pihak Yang Menyerahkan', _bast.namaPenyerah ?? '-'),
                        _buildRow('Pihak Yang Menerima', _bast.namaPenerima ?? '-'),
                        _buildRow('Disetujui Manajer', _bast.namaManajer ?? 'Belum disetujui'),
                      ],
                    ),
                  ),

                  const SizedBox(height: 16),

                  // Electronic Signature Canvas Card (Matching Frame 10)
                  GlassCard(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Tanda Tangan Elektronik',
                          style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          sudahDisahkan
                              ? 'Dokumen sudah disahkan.'
                              : peran == null
                                  ? 'Hanya pihak penyerah, penerima, atau manajer yang dapat menandatangani.'
                                  : 'Silakan bubuhkan tanda tangan Anda sebagai pihak $peran',
                          style: const TextStyle(fontSize: 11, color: Colors.grey),
                        ),
                        const SizedBox(height: 12),
                        Container(
                          height: 120,
                          width: double.infinity,
                          decoration: BoxDecoration(
                            color: const Color(0xFFF8FAFC),
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(color: Colors.grey.shade300, width: 1.5),
                          ),
                          child: ClipRRect(
                            borderRadius: BorderRadius.circular(12),
                            child: RepaintBoundary(
                              key: _signatureKey,
                              child: GestureDetector(
                              onPanUpdate: (details) {
                                setState(() {
                                  _signaturePoints.add(details.localPosition);
                                  _hasDrawnSignature = true;
                                });
                              },
                              onPanEnd: (_) => _signaturePoints.add(null),
                              child: CustomPaint(
                                painter: _SignatureCanvasPainter(_signaturePoints),
                                child: Center(
                                  child: _hasDrawnSignature
                                      ? null
                                      : Column(
                                          mainAxisAlignment: MainAxisAlignment.center,
                                          children: [
                                            Icon(Icons.draw_outlined, color: Colors.grey.shade400, size: 28),
                                            const SizedBox(height: 4),
                                            Text(
                                              '${pengguna?.nama ?? "-"} • ${peran ?? "bukan pihak BAST"}',
                                              style: TextStyle(fontSize: 11, color: Colors.grey.shade500),
                                            ),
                                          ],
                                        ),
                                ),
                              ),
                            ),
                            ),
                          ),
                        ),
                        const SizedBox(height: 12),
                        Row(
                          children: [
                            Expanded(
                              child: OutlinedButton(
                                onPressed: () {
                                  setState(() {
                                    _signaturePoints.clear();
                                    _hasDrawnSignature = false;
                                  });
                                },
                                style: OutlinedButton.styleFrom(
                                  side: const BorderSide(color: AppColors.navyPrimary),
                                  padding: const EdgeInsets.symmetric(vertical: 12),
                                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                                ),
                                child: const Text(
                                  'HAPUS TTD',
                                  style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: AppColors.navyPrimary),
                                ),
                              ),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: ElevatedButton(
                                onPressed: (sudahDisahkan || peran == null || _isLoading)
                                    ? null
                                    : () => _simpanTandaTangan(peran),
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: AppColors.orangePrimary,
                                  padding: const EdgeInsets.symmetric(vertical: 12),
                                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                                ),
                                child: Text(
                                  peran == 'manajer' ? 'SIMPAN & SAHKAN' : 'SIMPAN TTD',
                                  style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: Colors.white),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 12),

                  // Electronic Signature Info
                  Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: AppColors.statusSuccess.withOpacity(0.08),
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: AppColors.statusSuccess.withOpacity(0.3)),
                    ),
                    child: Row(
                      children: [
                        const Icon(Icons.verified_user_rounded, color: AppColors.statusSuccess, size: 32),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text('Integritas Tanda Tangan Elektronik', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13, color: AppColors.statusSuccess)),
                              const SizedBox(height: 2),
                              if (_tandaTangan.isEmpty)
                                const Text(
                                  'Belum ada tanda tangan elektronik pada dokumen ini.',
                                  style: TextStyle(fontSize: 11),
                                )
                              else
                                ..._tandaTangan.map((t) {
                                  final hash = '${t['hash_integritas_dokumen'] ?? ''}';
                                  final waktu = t['waktu_tanda_tangan'] == null
                                      ? ''
                                      : formatTanggal(t['waktu_tanda_tangan'], jam: true);
                                  return Padding(
                                    padding: const EdgeInsets.only(top: 2),
                                    child: Text(
                                      '${t['peran_penanda_tangan']}: ${t['penanda_tangan']?['nama'] ?? '-'}'
                                      ' • ${waktu.length >= 16 ? waktu.substring(0, 16).replaceAll('T', ' ') : waktu}'
                                      ' • SHA-256 ${hash.length > 12 ? hash.substring(0, 12) : hash}…',
                                      style: const TextStyle(fontSize: 11),
                                    ),
                                  );
                                }),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 16),

                  // Transferred Assets List
                  const Text('RINCIAN ASET YANG DISERAHTERIMAKAN', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12, letterSpacing: 0.8)),
                  const SizedBox(height: 8),
                  if (_items.isEmpty)
                    const Text('Belum ada rincian aset.', style: TextStyle(fontStyle: FontStyle.italic, color: Colors.grey))
                  else
                    ..._items.map((item) => GlassCard(
                          margin: const EdgeInsets.only(bottom: 8),
                          padding: const EdgeInsets.all(12),
                          child: Row(
                            children: [
                              const Icon(Icons.inventory_2_outlined, color: AppColors.navyPrimary),
                              const SizedBox(width: 10),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(item['aset']?['nama_aset'] ?? 'Aset #${item['aset_id']}', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
                                    Text(item['aset']?['nomor_index'] ?? '-', style: const TextStyle(color: AppColors.orangePrimary, fontSize: 11)),
                                  ],
                                ),
                              ),
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                decoration: BoxDecoration(color: Colors.blueGrey.withOpacity(0.1), borderRadius: BorderRadius.circular(4)),
                                child: Text('Kondisi: ${item['kondisi_saat_serah'] ?? "baik"}', style: const TextStyle(fontSize: 11)),
                              ),
                            ],
                          ),
                        )),

                  const SizedBox(height: 24),

                  // Print & Download PDF
                  ElevatedButton.icon(
                    onPressed: _isDownloadingPdf ? null : _printOrDownloadPdf,
                    icon: _isDownloadingPdf
                        ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                        : const Icon(Icons.picture_as_pdf_rounded, color: Colors.white),
                    label: Text(
                      _isDownloadingPdf ? 'Mempersiapkan Dokumen...' : 'UNDUH PDF DOKUMEN BAST',
                      style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, letterSpacing: 0.5),
                    ),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.navyPrimary,
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                    ),
                  ),

                  // Approval for Manager if waiting
                  if (isManajerOrAdmin && _bast.statusBast == 'menunggu_persetujuan_manajer') ...[
                    const SizedBox(height: 12),
                    ElevatedButton.icon(
                      onPressed: _approveBast,
                      icon: const Icon(Icons.check_circle_outline, color: Colors.white),
                      label: const Text('SAHKAN BAST', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, letterSpacing: 0.5)),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.orangePrimary,
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                      ),
                    ),
                  ],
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

class _SignatureCanvasPainter extends CustomPainter {
  final List<Offset?> points;

  _SignatureCanvasPainter(this.points);

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = AppColors.navyPrimary
      ..strokeCap = StrokeCap.round
      ..strokeWidth = 2.5;

    for (int i = 0; i < points.length - 1; i++) {
      if (points[i] != null && points[i + 1] != null) {
        canvas.drawLine(points[i]!, points[i + 1]!, paint);
      }
    }
  }

  @override
  bool shouldRepaint(covariant _SignatureCanvasPainter oldDelegate) => true;
}
