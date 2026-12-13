import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import '../../core/constants/api_endpoints.dart';
import '../../core/constants/colors.dart';
import '../../core/providers/auth_provider.dart';
import '../../core/services/api_service.dart';
import '../../core/utils/format_tanggal.dart';

/// Form tambah aset baru (Admin/Manajer) lengkap dengan foto profil barang.
class AsetFormScreen extends StatefulWidget {
  const AsetFormScreen({super.key});

  @override
  State<AsetFormScreen> createState() => _AsetFormScreenState();
}

class _AsetFormScreenState extends State<AsetFormScreen> {
  final ApiService _api = ApiService();
  final _formKey = GlobalKey<FormState>();
  final _picker = ImagePicker();

  final _namaCtrl = TextEditingController();
  final _merkCtrl = TextEditingController();
  final _tipeCtrl = TextEditingController();
  final _seriCtrl = TextEditingController();
  final _nilaiCtrl = TextEditingController();
  final _spesifikasiCtrl = TextEditingController();

  List<Map<String, dynamic>> _kategoriList = [];
  List<Map<String, dynamic>> _kantorList = [];
  List<Map<String, dynamic>> _kontrakList = [];

  int? _kategoriId;
  int? _kantorId;
  int? _kontrakId;
  String _kepemilikan = 'milik_sendiri';
  String _kondisi = 'baik';
  DateTime _tanggalPerolehan = DateTime.now();
  XFile? _foto;

  bool _isLoadingMaster = true;
  String? _loadError;
  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
    _loadMaster();
    _ambilFotoYangTertunda();
  }

  @override
  void dispose() {
    for (final c in [_namaCtrl, _merkCtrl, _tipeCtrl, _seriCtrl, _nilaiCtrl, _spesifikasiCtrl]) {
      c.dispose();
    }
    super.dispose();
  }

  List<Map<String, dynamic>> _daftar(Map<String, dynamic> res, String kunci) {
    final raw = res[kunci] ?? res['data'];
    final list = raw is Map ? raw['data'] : raw;
    return list is List ? list.whereType<Map<String, dynamic>>().toList() : [];
  }

  Future<void> _loadMaster() async {
    setState(() {
      _isLoadingMaster = true;
      _loadError = null;
    });
    try {
      final hasil = await Future.wait([
        _api.get(ApiEndpoints.kategori),
        _api.get(ApiEndpoints.kantor),
        _api.get(ApiEndpoints.kontrakSewa),
      ]);
      if (!mounted) return;
      final kantorPengguna = context.read<AuthProvider>().pengguna?.kantor?.id;
      setState(() {
        _kategoriList = _daftar(hasil[0], 'data');
        _kantorList = _daftar(hasil[1], 'daftar');
        _kontrakList = _daftar(hasil[2], 'data');
        _kantorId = _kantorList.any((k) => k['id'] == kantorPengguna)
            ? kantorPengguna
            : (_kantorList.isNotEmpty ? _kantorList.first['id'] as int : null);
        _isLoadingMaster = false;
      });
    } catch (e) {
      if (mounted) {
        setState(() {
          _loadError = 'Gagal memuat data kategori/kantor: $e';
          _isLoadingMaster = false;
        });
      }
    }
  }

  Future<void> _ambilFotoYangTertunda() async {
    if (!Platform.isAndroid) return;
    try {
      final hilang = await _picker.retrieveLostData();
      if (!hilang.isEmpty && hilang.file != null && mounted) setState(() => _foto = hilang.file);
    } catch (_) {}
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
            if (_foto != null)
              ListTile(
                leading: const Icon(Icons.delete_outline, color: AppColors.statusDanger),
                title: const Text('Hapus Foto'),
                onTap: () {
                  Navigator.pop(ctx);
                  setState(() => _foto = null);
                },
              ),
          ],
        ),
      ),
    );
    if (sumber == null) return;
    try {
      final foto = await _picker.pickImage(source: sumber, imageQuality: 75, maxWidth: 1600);
      if (foto != null && mounted) setState(() => _foto = foto);
    } on PlatformException catch (e) {
      _pesan('Gagal membuka kamera/galeri: ${e.message ?? e.code}', error: true);
    }
  }

  Future<void> _pilihTanggal() async {
    final dipilih = await showDatePicker(
      context: context,
      initialDate: _tanggalPerolehan,
      firstDate: DateTime(1990),
      lastDate: DateTime.now(),
    );
    if (dipilih != null) setState(() => _tanggalPerolehan = dipilih);
  }

  Future<void> _simpan() async {
    if (!_formKey.currentState!.validate() || _isSaving) return;
    setState(() => _isSaving = true);

    final fields = <String, String>{
      'nama_aset': _namaCtrl.text.trim(),
      'kategori_aset_id': '$_kategoriId',
      'jenis_kepemilikan': _kepemilikan,
      'kantor_id': '$_kantorId',
      'kondisi': _kondisi,
      'tanggal_perolehan': DateFormat('yyyy-MM-dd').format(_tanggalPerolehan),
      if (_kepemilikan == 'sewa_vendor' && _kontrakId != null) 'kontrak_sewa_id': '$_kontrakId',
      if (_merkCtrl.text.trim().isNotEmpty) 'merk': _merkCtrl.text.trim(),
      if (_tipeCtrl.text.trim().isNotEmpty) 'tipe_model': _tipeCtrl.text.trim(),
      if (_seriCtrl.text.trim().isNotEmpty) 'nomor_seri': _seriCtrl.text.trim(),
      if (_spesifikasiCtrl.text.trim().isNotEmpty) 'spesifikasi_teknis': _spesifikasiCtrl.text.trim(),
      if (_kepemilikan == 'milik_sendiri' && _nilaiCtrl.text.trim().isNotEmpty)
        'nilai_perolehan': _nilaiCtrl.text.replaceAll(RegExp(r'[^0-9]'), ''),
    };

    try {
      await _api.multipartPost(
        ApiEndpoints.aset,
        fields: fields,
        file: _foto == null ? null : File(_foto!.path),
      );
      if (!mounted) return;
      _pesan('Aset baru berhasil didaftarkan');
      Navigator.pop(context, true);
    } catch (e) {
      _pesan('Gagal menyimpan aset: $e', error: true);
      if (mounted) setState(() => _isSaving = false);
    }
  }

  void _pesan(String teks, {bool error = false}) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: Text(teks),
      backgroundColor: error ? AppColors.statusDanger : AppColors.statusSuccess,
    ));
  }

  InputDecoration _dekorasi(String label, {String? hint, IconData? icon}) => InputDecoration(
        labelText: label,
        hintText: hint,
        prefixIcon: icon == null ? null : Icon(icon, size: 20),
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
        contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
      );

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Tambah Aset Baru')),
      body: _isLoadingMaster
          ? const Center(child: CircularProgressIndicator())
          : _loadError != null
              ? Center(
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(Icons.error_outline, size: 48, color: AppColors.statusDanger),
                        const SizedBox(height: 12),
                        Text(_loadError!, textAlign: TextAlign.center),
                        const SizedBox(height: 12),
                        ElevatedButton.icon(
                          onPressed: _loadMaster,
                          icon: const Icon(Icons.refresh),
                          label: const Text('Coba Lagi'),
                        ),
                      ],
                    ),
                  ),
                )
              : Form(
                  key: _formKey,
                  child: ListView(
                    padding: const EdgeInsets.all(16),
                    children: [
                      _buildFotoPicker(),
                      const SizedBox(height: 20),
                      TextFormField(
                        controller: _namaCtrl,
                        decoration: _dekorasi('Nama Aset *', hint: 'Contoh: Laptop Lenovo ThinkPad T14', icon: Icons.inventory_2_outlined),
                        textCapitalization: TextCapitalization.words,
                        validator: (v) => (v == null || v.trim().isEmpty) ? 'Nama aset wajib diisi' : null,
                      ),
                      const SizedBox(height: 14),
                      DropdownButtonFormField<int>(
                        initialValue: _kategoriId,
                        isExpanded: true,
                        decoration: _dekorasi('Kategori *', icon: Icons.category_outlined),
                        items: _kategoriList
                            .map((k) => DropdownMenuItem<int>(value: k['id'] as int, child: Text('${k['nama_kategori']}')))
                            .toList(),
                        onChanged: (v) => setState(() => _kategoriId = v),
                        validator: (v) => v == null ? 'Pilih kategori aset' : null,
                      ),
                      const SizedBox(height: 14),
                      DropdownButtonFormField<int>(
                        initialValue: _kantorId,
                        isExpanded: true,
                        decoration: _dekorasi('Kantor *', icon: Icons.apartment_outlined),
                        items: _kantorList
                            .map((k) => DropdownMenuItem<int>(value: k['id'] as int, child: Text('${k['nama_kantor']}')))
                            .toList(),
                        onChanged: (v) => setState(() => _kantorId = v),
                        validator: (v) => v == null ? 'Pilih kantor' : null,
                      ),
                      const SizedBox(height: 14),
                      SegmentedButton<String>(
                        segments: const [
                          ButtonSegment(value: 'milik_sendiri', label: Text('Milik Sendiri'), icon: Icon(Icons.business_center_outlined)),
                          ButtonSegment(value: 'sewa_vendor', label: Text('Sewa Vendor'), icon: Icon(Icons.handshake_outlined)),
                        ],
                        selected: {_kepemilikan},
                        onSelectionChanged: (v) => setState(() => _kepemilikan = v.first),
                      ),
                      const SizedBox(height: 14),
                      if (_kepemilikan == 'sewa_vendor')
                        DropdownButtonFormField<int>(
                          initialValue: _kontrakId,
                          isExpanded: true,
                          decoration: _dekorasi('Kontrak Sewa *', icon: Icons.description_outlined),
                          items: _kontrakList
                              .map((k) => DropdownMenuItem<int>(
                                    value: k['id'] as int,
                                    child: Text('${k['nomor_kontrak']} · ${k['judul_kontrak'] ?? ''}', overflow: TextOverflow.ellipsis),
                                  ))
                              .toList(),
                          onChanged: (v) => setState(() => _kontrakId = v),
                          validator: (v) => v == null ? 'Aset sewa wajib terhubung ke kontrak' : null,
                        )
                      else
                        TextFormField(
                          controller: _nilaiCtrl,
                          keyboardType: TextInputType.number,
                          inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                          decoration: _dekorasi('Nilai Perolehan (Rp)', hint: 'Contoh: 15000000', icon: Icons.payments_outlined),
                        ),
                      const SizedBox(height: 14),
                      Row(
                        children: [
                          Expanded(
                            child: DropdownButtonFormField<String>(
                              initialValue: _kondisi,
                              isExpanded: true,
                              decoration: _dekorasi('Kondisi *'),
                              items: const [
                                DropdownMenuItem(value: 'sangat_baik', child: Text('Sangat Baik')),
                                DropdownMenuItem(value: 'baik', child: Text('Baik')),
                                DropdownMenuItem(value: 'rusak_ringan', child: Text('Rusak Ringan')),
                                DropdownMenuItem(value: 'rusak_berat', child: Text('Rusak Berat')),
                                DropdownMenuItem(value: 'tidak_ekonomis', child: Text('Tidak Ekonomis')),
                              ],
                              onChanged: (v) => setState(() => _kondisi = v ?? 'baik'),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: InkWell(
                              onTap: _pilihTanggal,
                              borderRadius: BorderRadius.circular(12),
                              child: InputDecorator(
                                decoration: _dekorasi('Tgl Perolehan *'),
                                child: Text(formatTanggal(_tanggalPerolehan.toIso8601String())),
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 14),
                      Row(
                        children: [
                          Expanded(child: TextFormField(controller: _merkCtrl, decoration: _dekorasi('Merk'))),
                          const SizedBox(width: 12),
                          Expanded(child: TextFormField(controller: _tipeCtrl, decoration: _dekorasi('Tipe / Model'))),
                        ],
                      ),
                      const SizedBox(height: 14),
                      TextFormField(
                        controller: _seriCtrl,
                        decoration: _dekorasi('Nomor Seri', icon: Icons.qr_code_2_outlined),
                      ),
                      const SizedBox(height: 14),
                      TextFormField(
                        controller: _spesifikasiCtrl,
                        maxLines: 3,
                        decoration: _dekorasi('Spesifikasi Teknis', hint: 'Contoh: Core i7, RAM 16GB, SSD 512GB'),
                      ),
                      const SizedBox(height: 24),
                      ElevatedButton.icon(
                        onPressed: _isSaving ? null : _simpan,
                        icon: _isSaving
                            ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                            : const Icon(Icons.save_outlined, color: Colors.white),
                        label: Text(
                          _isSaving ? 'MENYIMPAN...' : 'SIMPAN ASET',
                          style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
                        ),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppColors.orangePrimary,
                          padding: const EdgeInsets.symmetric(vertical: 15),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                        ),
                      ),
                      const SizedBox(height: 8),
                      const Text(
                        'Nomor index aset dan QR Code dibuat otomatis oleh sistem.',
                        textAlign: TextAlign.center,
                        style: TextStyle(fontSize: 11, color: Colors.grey),
                      ),
                    ],
                  ),
                ),
    );
  }

  Widget _buildFotoPicker() {
    return InkWell(
      onTap: _isSaving ? null : _pilihFoto,
      borderRadius: BorderRadius.circular(16),
      child: AspectRatio(
        aspectRatio: 4 / 3,
        child: Container(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            color: AppColors.navyPrimary.withValues(alpha: 0.05),
            border: Border.all(color: AppColors.navyPrimary.withValues(alpha: 0.2), width: 1.5),
          ),
          clipBehavior: Clip.antiAlias,
          child: _foto == null
              ? const Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(Icons.add_a_photo_outlined, size: 44, color: AppColors.orangePrimary),
                    SizedBox(height: 8),
                    Text('Tambahkan Foto Aset', style: TextStyle(fontWeight: FontWeight.bold)),
                    SizedBox(height: 2),
                    Text('Kamera atau galeri · opsional', style: TextStyle(fontSize: 11.5, color: Colors.grey)),
                  ],
                )
              : Stack(
                  fit: StackFit.expand,
                  children: [
                    Image.file(File(_foto!.path), fit: BoxFit.cover),
                    Positioned(
                      right: 10,
                      bottom: 10,
                      child: FilledButton.tonalIcon(
                        onPressed: _isSaving ? null : _pilihFoto,
                        icon: const Icon(Icons.edit_outlined, size: 18),
                        label: const Text('Ganti'),
                      ),
                    ),
                  ],
                ),
        ),
      ),
    );
  }
}
