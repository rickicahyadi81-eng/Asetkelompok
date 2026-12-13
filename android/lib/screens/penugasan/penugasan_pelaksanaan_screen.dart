import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';
import '../../core/constants/api_endpoints.dart';
import '../../core/constants/colors.dart';
import '../../core/services/api_service.dart';
import '../../core/services/firebase_service.dart';
import '../../core/widgets/custom_badge.dart';
import '../../core/widgets/glass_card.dart';
import '../../models/penugasan_model.dart';

/// Pilihan kondisi aset; nilainya sama dengan validasi `kondisi_sesudah` di backend.
const _pilihanKondisi = <String, String>{
  'sangat_baik': 'Sangat Baik',
  'baik': 'Baik',
  'rusak_ringan': 'Rusak Ringan',
  'rusak_berat': 'Rusak Berat',
  'tidak_ekonomis': 'Tidak Ekonomis',
};

class _ItemChecklist {
  final int asetId;
  final String nama;
  final String kode;
  bool diperiksa;
  String kondisi;

  _ItemChecklist({
    required this.asetId,
    required this.nama,
    required this.kode,
    required this.diperiksa,
    required this.kondisi,
  });
}

class PenugasanPelaksanaanScreen extends StatefulWidget {
  final PenugasanModel task;

  const PenugasanPelaksanaanScreen({super.key, required this.task});

  @override
  State<PenugasanPelaksanaanScreen> createState() => _PenugasanPelaksanaanScreenState();
}

class _PenugasanPelaksanaanScreenState extends State<PenugasanPelaksanaanScreen> {
  final ApiService _apiService = ApiService();
  final FirebaseService _firebaseService = FirebaseService();
  final ImagePicker _imagePicker = ImagePicker();
  final TextEditingController _catatanController = TextEditingController();

  late final List<_ItemChecklist> _items;
  XFile? _foto;
  bool _isSubmitting = false;

  @override
  void initState() {
    super.initState();
    _items = widget.task.items
        .map((item) => _ItemChecklist(
              asetId: item.asetId,
              nama: item.namaAset ?? 'Aset #${item.asetId}',
              kode: item.nomorIndex ?? '-',
              diperiksa: item.statusPengerjaan == 'selesai' && item.kondisiSesudah != null,
              kondisi: _pilihanKondisi.containsKey(item.kondisiSesudah)
                  ? item.kondisiSesudah!
                  : (_pilihanKondisi.containsKey(item.kondisiSebelum) ? item.kondisiSebelum! : 'baik'),
            ))
        .toList();
    _ambilFotoYangTertunda();
  }

  @override
  void dispose() {
    _catatanController.dispose();
    super.dispose();
  }

  int get _jumlahDiperiksa => _items.where((i) => i.diperiksa).length;
  bool get _siapDikirim => _items.isNotEmpty && _jumlahDiperiksa == _items.length && _foto != null;

  /// Di HP dengan RAM kecil, Android bisa menutup aplikasi selama kamera terbuka.
  /// Foto yang sudah diambil lalu dikembalikan lewat retrieveLostData() saat aplikasi dibuka lagi.
  Future<void> _ambilFotoYangTertunda() async {
    if (!Platform.isAndroid) return;
    try {
      final hilang = await _imagePicker.retrieveLostData();
      if (hilang.isEmpty || !mounted) return;
      if (hilang.file != null) {
        setState(() => _foto = hilang.file);
      } else if (hilang.exception != null) {
        _tampilkanPesan('Foto sebelumnya gagal diambil: ${hilang.exception!.message}', error: true);
      }
    } catch (_) {
      // Tidak ada foto tertunda.
    }
  }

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

    try {
      final foto = await _imagePicker.pickImage(source: sumber, imageQuality: 70, maxWidth: 1600);
      if (foto != null && mounted) setState(() => _foto = foto);
    } on PlatformException catch (e) {
      final ditolak = e.code.contains('access_denied') || e.code.contains('permission');
      _tampilkanPesan(
        ditolak
            ? 'Izin kamera/galeri ditolak. Aktifkan di Pengaturan > Aplikasi > SI-ASET > Izin.'
            : 'Gagal membuka ${sumber == ImageSource.camera ? 'kamera' : 'galeri'}: ${e.message ?? e.code}',
        error: true,
      );
    }
  }

  Future<void> _pilihKondisi(_ItemChecklist item) async {
    final dipilih = await showModalBottomSheet<String>(
      context: context,
      builder: (ctx) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 4),
              child: Text('Kondisi ${item.nama}', style: const TextStyle(fontWeight: FontWeight.bold)),
            ),
            ..._pilihanKondisi.entries.map((e) => RadioListTile<String>(
                  value: e.key,
                  groupValue: item.kondisi,
                  title: Text(e.value),
                  onChanged: (v) => Navigator.pop(ctx, v),
                )),
          ],
        ),
      ),
    );
    if (dipilih != null) {
      setState(() {
        item.kondisi = dipilih;
        item.diperiksa = true;
      });
    }
  }

  Future<void> _kirimLaporan() async {
    if (!_siapDikirim || _isSubmitting) return;
    setState(() => _isSubmitting = true);

    final task = widget.task;
    final catatan = _catatanController.text.trim().isNotEmpty
        ? _catatanController.text.trim()
        : 'Seluruh aset telah diperiksa sesuai kondisi di lapangan.';

    try {
      // 1) Simpan hasil pemeriksaan + foto bukti.
      final fields = <String, String>{'catatan_pelaksanaan': catatan};
      for (var i = 0; i < _items.length; i++) {
        fields['detail_aset[$i][aset_id]'] = '${_items[i].asetId}';
        fields['detail_aset[$i][kondisi_sesudah]'] = _items[i].kondisi;
      }
      await _apiService.multipartPost(
        ApiEndpoints.penugasanKerjakan(task.id),
        fields: fields,
        file: File(_foto!.path),
      );

      // 2) Ajukan validasi ke manajer.
      await _apiService.post(ApiEndpoints.penugasanKirimValidasi(task.id));
    } catch (e) {
      if (mounted) setState(() => _isSubmitting = false);
      _tampilkanPesan('Gagal mengirim laporan: $e', error: true);
      return;
    }

    // 3) Catatan di Firestore hanya pelengkap; kegagalannya tidak membatalkan laporan
    //    yang sudah tersimpan di server.
    if (_firebaseService.isInitialized) {
      try {
        await _firebaseService.kirimNotifikasiFirebase(
          judul: 'Laporan Tugas Menunggu Validasi',
          pesan: 'Tugas "${task.nomorPenugasan}" telah diselesaikan staf dan siap divalidasi Manajer.',
          tipe: 'penugasan',
          pengirim: 'Staf Pelaksana',
        );
      } catch (_) {}
    }

    if (!mounted) return;
    _tampilkanPesan('Laporan pelaksanaan tugas berhasil dikirim ke Manajer');
    Navigator.pop(context, true);
  }

  void _tampilkanPesan(String pesan, {bool error = false}) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: Text(pesan),
      backgroundColor: error ? AppColors.statusDanger : AppColors.statusSuccess,
    ));
  }

  @override
  Widget build(BuildContext context) {
    final total = _items.length;

    return Scaffold(
      appBar: AppBar(title: const Text('Pelaksanaan Tugas')),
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
            Text(widget.task.instruksi, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
            const SizedBox(height: 4),
            Text(widget.task.nomorPenugasan, style: const TextStyle(fontSize: 12, color: Colors.grey)),
            const SizedBox(height: 16),
            _buildChecklist(total),
            const SizedBox(height: 16),
            const Text('Foto Bukti (Wajib)', style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.bold)),
            const SizedBox(height: 6),
            _buildFoto(),
            const SizedBox(height: 16),
            const Text('Catatan Temuan', style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.bold)),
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
            ElevatedButton(
              onPressed: (_siapDikirim && !_isSubmitting) ? _kirimLaporan : null,
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.orangePrimary,
                disabledBackgroundColor: Colors.grey.shade300,
                padding: const EdgeInsets.symmetric(vertical: 15),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              ),
              child: _isSubmitting
                  ? const SizedBox(
                      height: 20,
                      width: 20,
                      child: CircularProgressIndicator(strokeWidth: 2.5, color: Colors.white),
                    )
                  : Text(
                      'KIRIM LAPORAN KE MANAJER',
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        color: _siapDikirim ? Colors.white : Colors.grey.shade600,
                      ),
                    ),
            ),
            const SizedBox(height: 6),
            Text(
              _siapDikirim
                  ? 'Laporan akan diteruskan ke Manajer untuk divalidasi.'
                  : '*Periksa semua aset (pilih kondisinya) dan lampirkan foto bukti untuk mengirim.',
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 10.5, color: Colors.grey),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildChecklist(int total) {
    return GlassCard(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text('Checklist Aset', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13.5)),
              Text(
                '$_jumlahDiperiksa dari $total diperiksa',
                style: const TextStyle(fontSize: 12, color: Colors.grey, fontWeight: FontWeight.w600),
              ),
            ],
          ),
          const SizedBox(height: 8),
          ClipRRect(
            borderRadius: BorderRadius.circular(6),
            child: LinearProgressIndicator(
              value: total > 0 ? _jumlahDiperiksa / total : 0,
              minHeight: 7,
              backgroundColor: Colors.grey.shade200,
              valueColor: const AlwaysStoppedAnimation<Color>(AppColors.orangePrimary),
            ),
          ),
          const SizedBox(height: 6),
          const Text(
            'Ketuk aset untuk memilih kondisinya setelah diperiksa.',
            style: TextStyle(fontSize: 11, color: Colors.grey),
          ),
          const SizedBox(height: 4),
          if (_items.isEmpty)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 12),
              child: Text(
                'Tugas ini tidak memiliki aset. Hubungi Manajer pemberi tugas.',
                style: TextStyle(fontStyle: FontStyle.italic, color: Colors.grey),
              ),
            ),
          for (var i = 0; i < _items.length; i++) _buildItem(_items[i], i > 0),
        ],
      ),
    );
  }

  Widget _buildItem(_ItemChecklist item, bool garisAtas) {
    return InkWell(
      onTap: () => _pilihKondisi(item),
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 10),
        decoration: BoxDecoration(
          border: garisAtas ? Border(top: BorderSide(color: Colors.grey.withValues(alpha: 0.15))) : null,
        ),
        child: Row(
          children: [
            Icon(
              item.diperiksa ? Icons.check_circle_rounded : Icons.radio_button_unchecked,
              color: item.diperiksa ? AppColors.statusSuccess : Colors.grey.shade400,
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(item.nama, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
                  Text(item.kode, style: const TextStyle(fontSize: 11, color: Colors.grey)),
                ],
              ),
            ),
            if (item.diperiksa)
              CustomBadge.kondisi(item.kondisi)
            else
              const Text(
                'PILIH KONDISI',
                style: TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: AppColors.orangePrimary),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildFoto() {
    final adaFoto = _foto != null;
    return InkWell(
      onTap: _isSubmitting ? null : _pilihFoto,
      borderRadius: BorderRadius.circular(14),
      child: Container(
        height: 92,
        decoration: BoxDecoration(
          color: adaFoto ? AppColors.statusSuccess.withValues(alpha: 0.08) : Theme.of(context).cardColor,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: adaFoto ? AppColors.statusSuccess : Colors.grey.shade300, width: 1.5),
        ),
        child: adaFoto
            ? Row(
                children: [
                  ClipRRect(
                    borderRadius: const BorderRadius.horizontal(left: Radius.circular(13)),
                    child: Image.file(
                      File(_foto!.path),
                      width: 92,
                      height: 92,
                      fit: BoxFit.cover,
                      errorBuilder: (_, _, _) => const SizedBox(width: 92, child: Icon(Icons.broken_image_outlined)),
                    ),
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
                  const Icon(Icons.camera_alt_outlined, color: AppColors.orangePrimary, size: 28),
                  const SizedBox(height: 6),
                  Text(
                    'Ambil foto kondisi aset di lapangan',
                    style: TextStyle(fontSize: 11.5, color: Colors.grey.shade600),
                  ),
                ],
              ),
      ),
    );
  }
}
