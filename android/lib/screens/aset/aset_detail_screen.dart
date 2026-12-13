import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import 'package:qr_flutter/qr_flutter.dart';
import '../../core/utils/format_tanggal.dart';
import '../../core/constants/api_endpoints.dart';
import '../../core/constants/colors.dart';
import '../../core/providers/auth_provider.dart';
import '../../core/services/api_service.dart';
import '../../core/services/label_qr_pdf.dart';
import '../../core/widgets/aset_foto.dart';
import '../../core/widgets/custom_badge.dart';
import '../../core/widgets/glass_card.dart';
import '../../models/aset_model.dart';
import '../penugasan/penugasan_form_screen.dart';

class AsetDetailScreen extends StatefulWidget {
  final AsetModel aset;

  const AsetDetailScreen({super.key, required this.aset});

  @override
  State<AsetDetailScreen> createState() => _AsetDetailScreenState();
}

class _AsetDetailScreenState extends State<AsetDetailScreen> {
  final ApiService _apiService = ApiService();
  final NumberFormat _currencyFormatter = NumberFormat.currency(locale: 'id_ID', symbol: 'Rp ', decimalDigits: 0);

  late AsetModel _aset;
  bool _isLoading = false;
  List<dynamic> _riwayatList = [];

  @override
  void initState() {
    super.initState();
    _aset = widget.aset;
    _loadDetail();
  }

  Future<void> _loadDetail() async {
    setState(() => _isLoading = true);
    try {
      final res = await _apiService.get('${ApiEndpoints.aset}/${_aset.id}');
      if (res['data'] != null) {
        setState(() {
          _aset = AsetModel.fromJson(res['data']);
          _riwayatList = res['data']['riwayat'] ?? [];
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

  bool _isUploadingFoto = false;

  Future<void> _gantiFoto() async {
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
      final foto = await ImagePicker().pickImage(source: sumber, imageQuality: 75, maxWidth: 1600);
      if (foto == null) return;
      setState(() => _isUploadingFoto = true);
      // PUT multipart tidak dibaca PHP, jadi kirim POST dengan _method=PUT (method spoofing Laravel).
      await _apiService.multipartPost(
        '${ApiEndpoints.aset}/${_aset.id}',
        fields: {'_method': 'PUT'},
        file: File(foto.path),
      );
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Foto aset berhasil diperbarui')));
      }
      await _loadDetail();
    } on PlatformException catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text('Gagal membuka kamera/galeri: ${e.message ?? e.code}'),
          backgroundColor: AppColors.statusDanger,
        ));
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Gagal mengunggah foto: $e'), backgroundColor: AppColors.statusDanger),
        );
      }
    } finally {
      if (mounted) setState(() => _isUploadingFoto = false);
    }
  }

  void _lihatFoto() {
    showDialog(
      context: context,
      builder: (ctx) => Dialog(
        insetPadding: const EdgeInsets.all(12),
        clipBehavior: Clip.antiAlias,
        child: InteractiveViewer(
          child: Image.network(ApiEndpoints.storageUrl(_aset.fotoAset!), fit: BoxFit.contain),
        ),
      ),
    );
  }

  void _showOpnameDialog() {
    String selectedKondisi = _aset.kondisi;
    String selectedStatusInventaris = 'ditemukan';
    final TextEditingController catatanController = TextEditingController();

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: const Text('Inventarisasi Fisik (Opname)', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Aset: ${_aset.namaAset}', style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13)),
                Text('Index: ${_aset.nomorIndex}', style: const TextStyle(color: AppColors.orangePrimary, fontSize: 12)),
                const SizedBox(height: 14),

                const Text('Kondisi Fisik Saat Ini:', style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold)),
                DropdownButton<String>(
                  value: selectedKondisi,
                  isExpanded: true,
                  items: const [
                    DropdownMenuItem(value: 'sangat_baik', child: Text('Sangat Baik')),
                    DropdownMenuItem(value: 'baik', child: Text('Baik')),
                    DropdownMenuItem(value: 'rusak_ringan', child: Text('Rusak Ringan')),
                    DropdownMenuItem(value: 'rusak_berat', child: Text('Rusak Berat')),
                    DropdownMenuItem(value: 'tidak_ekonomis', child: Text('Tidak Ekonomis')),
                  ],
                  onChanged: (val) {
                    if (val != null) setDialogState(() => selectedKondisi = val);
                  },
                ),
                const SizedBox(height: 12),

                const Text('Hasil Pemeriksaan:', style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold)),
                DropdownButton<String>(
                  value: selectedStatusInventaris,
                  isExpanded: true,
                  items: const [
                    DropdownMenuItem(value: 'ditemukan', child: Text('Ditemukan & Sesuai Lokasi')),
                    DropdownMenuItem(value: 'lokasi_berbeda', child: Text('Ditemukan di Lokasi Lain')),
                    DropdownMenuItem(value: 'rusak', child: Text('Ditemukan Dalam Keadaan Rusak')),
                    DropdownMenuItem(value: 'hilang', child: Text('Tidak Ditemukan / Hilang')),
                  ],
                  onChanged: (val) {
                    if (val != null) setDialogState(() => selectedStatusInventaris = val);
                  },
                ),
                const SizedBox(height: 12),

                TextField(
                  controller: catatanController,
                  maxLines: 2,
                  decoration: const InputDecoration(
                    labelText: 'Catatan Pemeriksaan',
                    hintText: 'Misal: Kabel adaptor diganti, stiker label utuh',
                    border: OutlineInputBorder(),
                  ),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Batal'),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(backgroundColor: AppColors.orangePrimary),
              onPressed: () async {
                Navigator.pop(ctx);
                try {
                  await _apiService.post(
                    ApiEndpoints.asetInventarisasi(_aset.id),
                    {
                      'kondisi': selectedKondisi,
                      'status_inventaris': selectedStatusInventaris,
                      'catatan': catatanController.text,
                    },
                  );
                  if (mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text('Hasil inventarisasi berhasil disimpan')),
                    );
                  }
                  _loadDetail();
                } catch (e) {
                  if (mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(content: Text('Gagal: $e'), backgroundColor: AppColors.statusDanger),
                    );
                  }
                }
              },
              child: const Text('Simpan Opname', style: TextStyle(color: Colors.white)),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final isLeased = _aset.jenisKepemilikan == 'sewa_vendor';
    final auth = context.watch<AuthProvider>();
    final canAssignTask = auth.pengguna?.isManajer == true || auth.pengguna?.isAdmin == true;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Detail Aset'),
        actions: [
          IconButton(
            icon: const Icon(Icons.qr_code_2_rounded),
            tooltip: 'Tampilkan QR Code',
            onPressed: () => _showQrModal(context),
          ),
        ],
      ),
      body: _isLoading && _riwayatList.isEmpty
          ? const Center(child: CircularProgressIndicator())
          : SingleChildScrollView(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // Foto profil aset
                  SizedBox(
                    height: 220,
                    child: Stack(
                      fit: StackFit.expand,
                      children: [
                        GestureDetector(
                          onTap: _aset.fotoAset == null ? null : () => _lihatFoto(),
                          child: Hero(
                            tag: 'aset-foto-${_aset.id}',
                            child: AsetFoto(
                              fotoPath: _aset.fotoAset,
                              kategori: _aset.namaKategori,
                              borderRadius: BorderRadius.circular(16),
                              iconSize: 64,
                            ),
                          ),
                        ),
                        if (canAssignTask)
                          Positioned(
                            right: 10,
                            bottom: 10,
                            child: FilledButton.tonalIcon(
                              onPressed: _isUploadingFoto ? null : _gantiFoto,
                              icon: _isUploadingFoto
                                  ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2))
                                  : const Icon(Icons.photo_camera_outlined, size: 18),
                              label: Text(_aset.fotoAset == null ? 'Tambah Foto' : 'Ganti Foto'),
                            ),
                          ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 14),

                  // Badges Row (Matching Frame 04)
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      CustomBadge(
                        text: (_aset.namaKategori ?? '-').toUpperCase(),
                        backgroundColor: AppColors.statusInfo.withValues(alpha: 0.15),
                        textColor: AppColors.navyPrimary,
                      ),
                      CustomBadge(text: _aset.kondisi, type: BadgeType.kondisi),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Text(
                    _aset.namaAset,
                    style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Kode Aset: ${_aset.nomorIndex}',
                    style: const TextStyle(fontSize: 13, color: Colors.grey, fontWeight: FontWeight.w600),
                  ),
                  const SizedBox(height: 16),

                  // Spesifikasi & Detail Card (Matching Frame 04)
                  GlassCard(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Spesifikasi & Detail',
                          style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold),
                        ),
                        const SizedBox(height: 10),
                        _buildInfoRow('Nomor Seri:', _aset.nomorSeri ?? '-'),
                        _buildInfoRow('Tahun Perolehan:', _aset.tanggalPerolehan.isNotEmpty ? _aset.tanggalPerolehan.split('-').first : '2024'),
                        _buildInfoRow('Pengguna Aset:', _aset.namaPenanggungJawab ?? '-'),
                        _buildInfoRow('Lokasi:', _aset.namaDivisi ?? '-'),
                        _buildInfoRow('Kantor:', _aset.namaKantor ?? '-'),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),

                  // Primary CTA: CETAK LABEL QR CODE (Matching Frame 04)
                  ElevatedButton.icon(
                    onPressed: () => _showQrModal(context),
                    icon: const Icon(Icons.qr_code_2_rounded, color: Colors.white),
                    label: const Text(
                      'CETAK LABEL QR CODE',
                      style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
                    ),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.orangePrimary,
                      padding: const EdgeInsets.symmetric(vertical: 15),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                    ),
                  ),

                  const SizedBox(height: 16),

                  // Financial Card (Depreciation & Valuation)
                  GlassCard(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            const Icon(Icons.account_balance_wallet_outlined, size: 20, color: AppColors.orangePrimary),
                            const SizedBox(width: 8),
                            const Text(
                              'Nilai & Penyusutan Aset',
                              style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
                            ),
                            const Spacer(),
                            if (isLeased)
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                                decoration: BoxDecoration(
                                  color: Colors.purple.withOpacity(0.15),
                                  borderRadius: BorderRadius.circular(6),
                                ),
                                child: const Text(
                                  'Bebas Depresiasi',
                                  style: TextStyle(color: Colors.purple, fontSize: 10, fontWeight: FontWeight.bold),
                                ),
                              ),
                          ],
                        ),
                        const SizedBox(height: 14),
                        if (isLeased)
                          const Padding(
                            padding: EdgeInsets.symmetric(vertical: 8),
                            child: Text(
                              'Aset sewa dibiayai berdasarkan kontrak berkala dan tidak termasuk dalam perhitungan akumulasi depresiasi aset milik perusahaan.',
                              style: TextStyle(fontSize: 12, fontStyle: FontStyle.italic),
                            ),
                          )
                        else ...[
                          _buildFinancialTile('Nilai Perolehan Awal', _currencyFormatter.format(_aset.nilaiPerolehan), Colors.blueGrey),
                          _buildFinancialTile('Akumulasi Penyusutan', '- ${_currencyFormatter.format(_aset.akumulasiPenyusutan)}', AppColors.statusDanger),
                          _buildFinancialTile('Nilai Buku Saat Ini', _currencyFormatter.format(_aset.nilaiBukuSaatIni), AppColors.statusSuccess, isBold: true),
                        ],
                        const SizedBox(height: 6),
                        _buildInfoRow('Tanggal Perolehan', formatTanggal(_aset.tanggalPerolehan)),
                      ],
                    ),
                  ),

                  const SizedBox(height: 16),

                  // Location & Custodian
                  GlassCard(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Row(
                          children: [
                            Icon(Icons.location_on_outlined, size: 20, color: AppColors.navyPrimary),
                            SizedBox(width: 8),
                            Text('Penempatan & Penanggung Jawab', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
                          ],
                        ),
                        const SizedBox(height: 12),
                        _buildInfoRow('Kantor Cabang/Unit', _aset.namaKantor ?? '-'),
                        _buildInfoRow('Divisi / Bagian', _aset.namaDivisi ?? '-'),
                        _buildInfoRow('Penanggung Jawab', _aset.namaPenanggungJawab ?? '-'),
                        _buildInfoRow('Status Inventaris', _aset.statusInventaris.replaceAll('_', ' ').toUpperCase()),
                      ],
                    ),
                  ),

                  const SizedBox(height: 20),

                  // Action Button: Opname Fisik
                  ElevatedButton.icon(
                    onPressed: _showOpnameDialog,
                    icon: const Icon(Icons.fact_check_outlined, color: Colors.white),
                    label: const Text('Lakukan Inventarisasi Fisik / Opname', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.orangePrimary,
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                    ),
                  ),

                  // Action Button for Manager: Tugaskan Staf untuk Aset Ini
                  if (canAssignTask) ...[
                    const SizedBox(height: 10),
                    OutlinedButton.icon(
                      onPressed: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (context) => PenugasanFormScreen(preselectedAsetId: _aset.id),
                          ),
                        );
                      },
                      icon: const Icon(Icons.assignment_ind_rounded, color: AppColors.orangePrimary),
                      label: const Text(
                        'Tugaskan Pemeriksaan / Servis Aset Ini',
                        style: TextStyle(color: AppColors.orangePrimary, fontWeight: FontWeight.bold),
                      ),
                      style: OutlinedButton.styleFrom(
                        side: const BorderSide(color: AppColors.orangePrimary),
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                      ),
                    ),
                  ],

                  const SizedBox(height: 20),

                  // Audit Trail (Riwayat Mutasi & Perubahan)
                  if (_riwayatList.isNotEmpty) ...[
                    const Text('RIWAYAT AUDIT & PERUBAHAN ASET', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12, letterSpacing: 0.8)),
                    const SizedBox(height: 10),
                    ..._riwayatList.map((riwayat) => _buildRiwayatItem(riwayat, isDark)),
                  ],
                ],
              ),
            ),
    );
  }

  void _showQrModal(BuildContext context) {
    final messenger = ScaffoldMessenger.of(context);
    String? proses; // 'cetak' | 'pdf' saat sedang berjalan

    Future<void> jalankan(String jenis, StateSetter setSheet, Future<void> Function() aksi) async {
      if (proses != null) return;
      setSheet(() => proses = jenis);
      try {
        await aksi();
      } catch (e) {
        messenger.showSnackBar(SnackBar(
          content: Text('Gagal ${jenis == 'cetak' ? 'mencetak' : 'membuat PDF'} label: $e'),
          backgroundColor: AppColors.statusDanger,
        ));
      } finally {
        if (mounted) setSheet(() => proses = null);
      }
    }

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSheet) => SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(24, 12, 24, 20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(width: 40, height: 4, decoration: BoxDecoration(color: Colors.grey.shade400, borderRadius: BorderRadius.circular(2))),
                const SizedBox(height: 16),
                const Text('Label QR Code Resmi Aset', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                const SizedBox(height: 6),
                Text(_aset.namaAset, textAlign: TextAlign.center, style: const TextStyle(fontSize: 13)),
                Text(_aset.nomorIndex, style: const TextStyle(fontWeight: FontWeight.bold, color: AppColors.orangePrimary)),
                const SizedBox(height: 20),
                Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: Colors.grey.shade300),
                  ),
                  child: QrImageView(
                    data: _aset.nomorIndex,
                    version: QrVersions.auto,
                    size: 180.0,
                    eyeStyle: const QrEyeStyle(eyeShape: QrEyeShape.square, color: AppColors.navyPrimary),
                    dataModuleStyle: const QrDataModuleStyle(dataModuleShape: QrDataModuleShape.square, color: AppColors.navyPrimary),
                  ),
                ),
                const SizedBox(height: 14),
                const Text('Dapat dipindai oleh modul scan SI-ASET di Android', style: TextStyle(fontSize: 11, color: Colors.grey)),
                const SizedBox(height: 20),
                Row(
                  children: [
                    Expanded(
                      child: _tombolLabel(
                        label: 'Cetak',
                        ikon: Icons.print_rounded,
                        utama: true,
                        sibuk: proses == 'cetak',
                        aktif: proses == null,
                        onTap: () => jalankan('cetak', setSheet, () => LabelQrPdf.cetak(_aset)),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: _tombolLabel(
                        label: 'Export PDF',
                        ikon: Icons.picture_as_pdf_rounded,
                        utama: false,
                        sibuk: proses == 'pdf',
                        aktif: proses == null,
                        onTap: () => jalankan('pdf', setSheet, () => LabelQrPdf.exportPdf(_aset)),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Text('Ukuran label 80 x 50 mm', style: TextStyle(fontSize: 11, color: Colors.grey.shade600)),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _tombolLabel({
    required String label,
    required IconData ikon,
    required bool utama,
    required bool sibuk,
    required bool aktif,
    required VoidCallback onTap,
  }) {
    final warna = utama ? Colors.white : AppColors.navyPrimary;
    final isi = sibuk
        ? SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2.2, color: warna))
        : Icon(ikon, color: warna, size: 20);
    final teks = Text(label, style: TextStyle(fontWeight: FontWeight.bold, color: warna));
    final bentuk = RoundedRectangleBorder(borderRadius: BorderRadius.circular(12));
    const jarak = EdgeInsets.symmetric(vertical: 14);

    return utama
        ? ElevatedButton.icon(
            onPressed: aktif ? onTap : null,
            icon: isi,
            label: teks,
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.orangePrimary,
              disabledBackgroundColor: AppColors.orangePrimary.withValues(alpha: .6),
              padding: jarak,
              shape: bentuk,
            ),
          )
        : OutlinedButton.icon(
            onPressed: aktif ? onTap : null,
            icon: isi,
            label: teks,
            style: OutlinedButton.styleFrom(
              side: const BorderSide(color: AppColors.navyPrimary, width: 1.4),
              padding: jarak,
              shape: bentuk,
            ),
          );
  }

  Widget _buildInfoRow(String label, String value) {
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

  Widget _buildFinancialTile(String label, String value, Color color, {bool isBold = false}) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: TextStyle(fontSize: 12, fontWeight: isBold ? FontWeight.bold : FontWeight.normal)),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              value,
              textAlign: TextAlign.end,
              style: TextStyle(fontSize: isBold ? 14 : 12, fontWeight: isBold ? FontWeight.bold : FontWeight.w600, color: color),
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildRiwayatItem(dynamic r, bool isDark) {
    return GlassCard(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.all(12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                (r['jenis_kegiatan'] ?? 'perubahan').toString().toUpperCase().replaceAll('_', ' '),
                style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 11, color: AppColors.orangePrimary),
              ),
              Text(formatTanggal(r['tanggal_perubahan']), style: const TextStyle(fontSize: 10, color: Colors.grey)),
            ],
          ),
          const SizedBox(height: 4),
          Text(r['keterangan'] ?? '-', style: const TextStyle(fontSize: 12)),
          if (r['pelaksana'] != null)
            Text('Oleh: ${r['pelaksana']['nama'] ?? "-"}', style: const TextStyle(fontSize: 10, fontStyle: FontStyle.italic)),
        ],
      ),
    );
  }
}
