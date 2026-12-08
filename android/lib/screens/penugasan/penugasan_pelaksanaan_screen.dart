import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:image_picker/image_picker.dart';
import '../../core/constants/api_endpoints.dart';
import '../../core/constants/colors.dart';
import '../../core/services/api_service.dart';
import '../../core/services/firebase_service.dart';
import '../../core/widgets/custom_badge.dart';
import '../../core/widgets/glass_card.dart';
import '../../models/penugasan_model.dart';

class PenugasanPelaksanaanScreen extends StatefulWidget {
  final PenugasanModel? task;

  const PenugasanPelaksanaanScreen({super.key, this.task});

  @override
  State<PenugasanPelaksanaanScreen> createState() => _PenugasanPelaksanaanScreenState();
}

class _PenugasanPelaksanaanScreenState extends State<PenugasanPelaksanaanScreen> {
  final ApiService _apiService = ApiService();
  final FirebaseService _firebaseService = FirebaseService();
  final ImagePicker _imagePicker = ImagePicker();
  final TextEditingController _catatanController = TextEditingController();

  XFile? _foto;
  bool get _hasAttachedPhoto => _foto != null;
  bool _isSubmitting = false;

  late List<Map<String, dynamic>> _checklistItems;

  @override
  void initState() {
    super.initState();
    if (widget.task != null && widget.task!.items.isNotEmpty) {
      _checklistItems = widget.task!.items
          .map((item) => {
                'id': item.id,
                'aset_id': item.asetId,
                'nama': item.namaAset ?? 'Aset #${item.asetId}',
                'kode': item.nomorIndex ?? '-',
                'checked': item.kondisiSesudah != null,
                'kondisi': item.kondisiSesudah ?? item.kondisiSebelum ?? 'baik',
              })
          .toList();
    } else {
      _checklistItems = [
        {
          'id': 1,
          'nama': 'Dell XPS 15 9530 Developer',
          'kode': 'AST-2024-ELK-09',
          'checked': true,
          'kondisi': 'baik',
        },
        {
          'id': 2,
          'nama': 'MacBook Pro M2 Max',
          'kode': 'AST-2024-ELK-01',
          'checked': true,
          'kondisi': 'rusak_ringan',
        },
        {
          'id': 3,
          'nama': 'Proyektor Epson EB-X500',
          'kode': 'AST-2023-ELK-14',
          'checked': false,
          'kondisi': 'belum_dicek',
        },
      ];
    }
  }

  @override
  void dispose() {
    _catatanController.dispose();
    super.dispose();
  }

  int get _completedCount => _checklistItems.where((i) => i['checked'] == true).length;
  bool get _allCompleted => _completedCount == _checklistItems.length && _hasAttachedPhoto;

  Future<void> _pilihFoto() async {
    final sumber = await showModalBottomSheet<ImageSource>(
      context: context,
      builder: (ctx) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.camera_alt_outlined),
              title: const Text('Ambil dari Kamera'),
              onTap: () => Navigator.pop(ctx, ImageSource.camera),
            ),
            ListTile(
              leading: const Icon(Icons.photo_library_outlined),
              title: const Text('Pilih dari Galeri'),
              onTap: () => Navigator.pop(ctx, ImageSource.gallery),
            ),
          ],
        ),
      ),
    );
    if (sumber == null) return;
    final foto = await _imagePicker.pickImage(source: sumber, imageQuality: 70, maxWidth: 1600);
    if (foto != null && mounted) setState(() => _foto = foto);
  }

  Future<void> _submitLaporan() async {
    if (!_allCompleted) return;

    setState(() => _isSubmitting = true);
    try {
      if (widget.task != null) {
        final catatan = _catatanController.text.trim().isNotEmpty
            ? _catatanController.text.trim()
            : 'Seluruh item checklist telah diperiksa dan sesuai kondisi lapangan.';

        // 1) Simpan hasil checklist + foto bukti (multipart) ke /kerjakan
        final token = await _apiService.getToken();
        final req = http.MultipartRequest('POST', Uri.parse(ApiEndpoints.penugasanKerjakan(widget.task!.id)))
          ..headers['Accept'] = 'application/json'
          ..fields['catatan_pelaksanaan'] = catatan;
        if (token != null) req.headers['Authorization'] = 'Bearer $token';
        var i = 0;
        for (final item in _checklistItems) {
          if (item['aset_id'] == null) continue;
          req.fields['detail_aset[$i][aset_id]'] = '${item['aset_id']}';
          req.fields['detail_aset[$i][kondisi_sesudah]'] = '${item['kondisi']}';
          i++;
        }
        req.files.add(await http.MultipartFile.fromPath('foto', _foto!.path));
        final res = await http.Response.fromStream(await req.send());
        if (res.statusCode >= 400) {
          String pesan = 'Status ${res.statusCode}';
          try {
            pesan = jsonDecode(res.body)['pesan'] ?? pesan;
          } catch (_) {}
          throw pesan;
        }

        // 2) Ajukan validasi ke manajer
        await _apiService.post(
          ApiEndpoints.penugasanKirimValidasi(widget.task!.id),
          {
            'catatan_pelaksanaan': catatan,
            'kondisi_sesudah': 'baik',
          },
        );
      }

      if (_firebaseService.isInitialized) {
        await _firebaseService.kirimNotifikasiFirebase(
          judul: 'Laporan Tugas Menunggu Validasi',
          pesan:
              'Tugas "${widget.task?.nomorPenugasan ?? 'SPK Lapangan'}" telah diselesaikan staf dan siap divalidasi Manajer.',
          tipe: 'penugasan',
          pengirim: 'Staf Pelaksana',
        );
      }

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Laporan pelaksanaan tugas berhasil dikirim ke Manajer'),
            backgroundColor: AppColors.statusSuccess,
          ),
        );
        Navigator.pop(context, true);
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Gagal mengirim laporan: $e'), backgroundColor: AppColors.statusDanger),
        );
      }
    } finally {
      if (mounted) setState(() => _isSubmitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final total = _checklistItems.length;
    final progress = total > 0 ? _completedCount / total : 0.0;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Pelaksanaan Tugas'),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Align(
              alignment: Alignment.centerLeft,
              child: CustomBadge(
                text: 'SEDANG DIKERJAKAN',
                backgroundColor: AppColors.statusWarning.withValues(alpha: 0.2),
                textColor: const Color(0xFF8F4D00),
              ),
            ),
            const SizedBox(height: 8),
            Text(
              widget.task?.instruksi ?? 'Stock Opname Aset IT Lantai 3',
              style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 16),

            // Checklist Card with Progress Bar
            GlassCard(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text(
                        'Checklist Aset',
                        style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13.5),
                      ),
                      Text(
                        '$_completedCount dari $total Selesai',
                        style: const TextStyle(fontSize: 12, color: Colors.grey, fontWeight: FontWeight.w600),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(6),
                    child: LinearProgressIndicator(
                      value: progress,
                      minHeight: 7,
                      backgroundColor: Colors.grey.shade200,
                      valueColor: const AlwaysStoppedAnimation<Color>(AppColors.orangePrimary),
                    ),
                  ),
                  const SizedBox(height: 12),

                  ...List.generate(_checklistItems.length, (index) {
                    final item = _checklistItems[index];
                    final isChecked = item['checked'] == true;
                    return Container(
                      padding: const EdgeInsets.symmetric(vertical: 8),
                      decoration: BoxDecoration(
                        border: index > 0
                            ? Border(top: BorderSide(color: Colors.grey.withValues(alpha: 0.15)))
                            : null,
                      ),
                      child: Row(
                        children: [
                          InkWell(
                            onTap: () {
                              setState(() {
                                item['checked'] = !isChecked;
                                item['kondisi'] = item['checked'] ? 'baik' : 'belum_dicek';
                              });
                            },
                            borderRadius: BorderRadius.circular(6),
                            child: Container(
                              width: 24,
                              height: 24,
                              decoration: BoxDecoration(
                                color: isChecked ? AppColors.statusSuccess : Colors.transparent,
                                borderRadius: BorderRadius.circular(6),
                                border: Border.all(
                                  color: isChecked ? AppColors.statusSuccess : Colors.grey.shade400,
                                  width: 2,
                                ),
                              ),
                              child: isChecked
                                  ? const Icon(Icons.check, size: 16, color: Colors.white)
                                  : null,
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  item['nama'] as String,
                                  style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
                                ),
                                Text(
                                  item['kode'] as String,
                                  style: const TextStyle(fontSize: 11, color: Colors.grey),
                                ),
                              ],
                            ),
                          ),
                          if (isChecked)
                            CustomBadge.kondisi(item['kondisi'] as String)
                          else
                            const Text(
                              'BELUM DICEK',
                              style: TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: Colors.grey),
                            ),
                        ],
                      ),
                    );
                  }),
                ],
              ),
            ),

            const SizedBox(height: 16),

            // Upload Foto Bukti (Wajib)
            const Text(
              'Upload Foto Bukti (Wajib)',
              style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 6),
            InkWell(
              onTap: _pilihFoto,
              borderRadius: BorderRadius.circular(14),
              child: Container(
                height: 92,
                decoration: BoxDecoration(
                  color: _hasAttachedPhoto
                      ? AppColors.statusSuccess.withValues(alpha: 0.08)
                      : Theme.of(context).cardColor,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(
                    color: _hasAttachedPhoto ? AppColors.statusSuccess : Colors.grey.shade300,
                    width: 1.5,
                  ),
                ),
                child: _hasAttachedPhoto
                    ? Row(
                        children: [
                          ClipRRect(
                            borderRadius: const BorderRadius.horizontal(left: Radius.circular(13)),
                            child: Image.file(File(_foto!.path), width: 92, height: 92, fit: BoxFit.cover),
                          ),
                          const SizedBox(width: 12),
                          const Expanded(
                            child: Text(
                              'Foto bukti terlampir (ketuk untuk ganti)',
                              style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.bold, color: AppColors.statusSuccess),
                            ),
                          ),
                        ],
                      )
                    : Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(
                      _hasAttachedPhoto ? Icons.check_circle_rounded : Icons.camera_alt_outlined,
                      color: _hasAttachedPhoto ? AppColors.statusSuccess : AppColors.orangePrimary,
                      size: 28,
                    ),
                    const SizedBox(height: 6),
                    Text(
                      _hasAttachedPhoto
                          ? 'Foto Bukti Kondisi Sebelum & Sesudah Terlampir (Ketuk untuk ubah)'
                          : 'Ambil Foto Kondisi Sebelum & Sesudah',
                      style: TextStyle(
                        fontSize: 11.5,
                        fontWeight: _hasAttachedPhoto ? FontWeight.bold : FontWeight.normal,
                        color: _hasAttachedPhoto ? AppColors.statusSuccess : Colors.grey.shade600,
                      ),
                    ),
                  ],
                ),
              ),
            ),

            const SizedBox(height: 16),

            // Catatan Temuan
            const Text(
              'Catatan Temuan',
              style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 6),
            TextField(
              controller: _catatanController,
              maxLines: 3,
              decoration: InputDecoration(
                hintText: 'Tuliskan hasil pengecekan fisik aset...',
                hintStyle: const TextStyle(fontSize: 12.5, color: Colors.grey),
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
              ),
            ),

            const SizedBox(height: 20),

            // Submit Button (Poka-Yoke: disabled until all checklist items & photo are completed)
            ElevatedButton(
              onPressed: (_allCompleted && !_isSubmitting) ? _submitLaporan : null,
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.orangePrimary,
                disabledBackgroundColor: Colors.grey.shade300,
                padding: const EdgeInsets.symmetric(vertical: 15),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              ),
              child: Text(
                _isSubmitting ? 'MENGIRIM LAPORAN...' : 'KIRIM LAPORAN KE MANAJER',
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                  color: _allCompleted ? Colors.white : Colors.grey.shade600,
                ),
              ),
            ),
            const SizedBox(height: 6),
            const Text(
              '*Selesaikan semua checklist & foto bukti untuk mengirim',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 10.5, color: Colors.grey),
            ),
          ],
        ),
      ),
    );
  }
}
