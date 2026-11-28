import 'package:flutter/material.dart';
import '../../core/constants/api_endpoints.dart';
import '../../core/constants/colors.dart';
import '../../core/services/api_service.dart';
import '../../core/widgets/glass_card.dart';

class PenggunaFormScreen extends StatefulWidget {
  const PenggunaFormScreen({super.key});

  @override
  State<PenggunaFormScreen> createState() => _PenggunaFormScreenState();
}

class _PenggunaFormScreenState extends State<PenggunaFormScreen> {
  final ApiService _apiService = ApiService();
  final _formKey = GlobalKey<FormState>();

  final TextEditingController _namaController = TextEditingController();
  final TextEditingController _emailController = TextEditingController();
  final TextEditingController _nipController = TextEditingController();
  final TextEditingController _passwordController = TextEditingController();

  bool _obscurePassword = true;
  bool _statusAktif = true;
  bool _isSubmitting = false;

  int _selectedPeranId = 4;
  int _selectedKantorId = 1;
  int _selectedDivisiId = 1;

  final List<Map<String, dynamic>> _peranOptions = [
    {'id': 1, 'nama': 'Administrator'},
    {'id': 2, 'nama': 'Kepala Kantor'},
    {'id': 3, 'nama': 'Manajer Operasional'},
    {'id': 4, 'nama': 'Staf Teknisi'},
  ];

  List<Map<String, dynamic>> _kantorOptions = [
    {'id': 1, 'nama': 'Kantor Pusat Jakarta'},
    {'id': 2, 'nama': 'Kantor Cabang Bekasi'},
    {'id': 3, 'nama': 'Kantor Cabang Bandung'},
  ];

  List<Map<String, dynamic>> _divisiOptions = [
    {'id': 1, 'nama': 'Teknologi Informasi'},
    {'id': 2, 'nama': 'Operasional & Pemeliharaan'},
    {'id': 3, 'nama': 'Logistik & Umum'},
  ];

  @override
  void initState() {
    super.initState();
    _loadMasterOptions();
  }

  @override
  void dispose() {
    _namaController.dispose();
    _emailController.dispose();
    _nipController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _loadMasterOptions() async {
    try {
      final resKantor = await _apiService.get(ApiEndpoints.kantor);
      final List rawKantor = resKantor['daftar'] as List? ?? (resKantor['data'] as List? ?? []);
      if (rawKantor.isNotEmpty && mounted) {
        setState(() {
          _kantorOptions = rawKantor
              .map((k) => {'id': k['id'] as int, 'nama': (k['nama_kantor'] ?? k['nama']).toString()})
              .toList();
          _selectedKantorId = _kantorOptions.first['id'] as int;
        });
      }

      final resDivisi = await _apiService.get(ApiEndpoints.divisi);
      final List rawDivisi = resDivisi['daftar'] as List? ?? (resDivisi['data'] as List? ?? []);
      if (rawDivisi.isNotEmpty && mounted) {
        setState(() {
          _divisiOptions = rawDivisi
              .map((d) => {'id': d['id'] as int, 'nama': (d['nama_divisi'] ?? d['nama']).toString()})
              .toList();
          _selectedDivisiId = _divisiOptions.first['id'] as int;
        });
      }
    } catch (_) {
      // Fallback to default master options
    }
  }

  Future<void> _submitPengguna() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _isSubmitting = true);
    try {
      await _apiService.post(ApiEndpoints.pengguna, {
        'nama': _namaController.text.trim(),
        'email': _emailController.text.trim(),
        'nip': _nipController.text.trim(),
        'kata_sandi': _passwordController.text,
        'peran_id': _selectedPeranId,
        'kantor_id': _selectedKantorId,
        'divisi_id': _selectedDivisiId,
        'status_aktif': _statusAktif,
      });

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Pengguna baru berhasil disimpan'),
            backgroundColor: AppColors.statusSuccess,
          ),
        );
        Navigator.pop(context, true);
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Gagal menyimpan pengguna: $e'), backgroundColor: AppColors.statusDanger),
        );
      }
    } finally {
      if (mounted) setState(() => _isSubmitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Tambah Pengguna'),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              GlassCard(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _buildLabel('Nama Lengkap'),
                    TextFormField(
                      controller: _namaController,
                      decoration: _inputDecoration('Contoh: Budi Santoso'),
                      validator: (v) => (v == null || v.trim().isEmpty) ? 'Nama lengkap wajib diisi' : null,
                    ),
                    const SizedBox(height: 14),

                    _buildLabel('Email'),
                    TextFormField(
                      controller: _emailController,
                      keyboardType: TextInputType.emailAddress,
                      decoration: _inputDecoration('Contoh: budi.santoso@siaset.go.id'),
                      validator: (v) => (v == null || !v.contains('@')) ? 'Masukkan email yang valid' : null,
                    ),
                    const SizedBox(height: 14),

                    _buildLabel('NIP'),
                    TextFormField(
                      controller: _nipController,
                      keyboardType: TextInputType.number,
                      decoration: _inputDecoration('Contoh: 199208152020011001'),
                      validator: (v) => (v == null || v.trim().isEmpty) ? 'NIP wajib diisi' : null,
                    ),
                    const SizedBox(height: 14),

                    _buildLabel('Peran'),
                    DropdownButtonFormField<int>(
                      value: _selectedPeranId,
                      isExpanded: true,
                      decoration: _inputDecoration('Pilih peran pengguna'),
                      items: _peranOptions
                          .map((p) => DropdownMenuItem<int>(
                                value: p['id'] as int,
                                child: Text(p['nama'] as String, style: const TextStyle(fontSize: 13)),
                              ))
                          .toList(),
                      onChanged: (val) {
                        if (val != null) setState(() => _selectedPeranId = val);
                      },
                    ),
                    const SizedBox(height: 14),

                    _buildLabel('Kantor'),
                    DropdownButtonFormField<int>(
                      value: _selectedKantorId,
                      isExpanded: true,
                      decoration: _inputDecoration('Pilih unit kantor'),
                      items: _kantorOptions
                          .map((k) => DropdownMenuItem<int>(
                                value: k['id'] as int,
                                child: Text(k['nama'] as String, style: const TextStyle(fontSize: 13)),
                              ))
                          .toList(),
                      onChanged: (val) {
                        if (val != null) setState(() => _selectedKantorId = val);
                      },
                    ),
                    const SizedBox(height: 14),

                    _buildLabel('Divisi'),
                    DropdownButtonFormField<int>(
                      value: _selectedDivisiId,
                      isExpanded: true,
                      decoration: _inputDecoration('Pilih divisi'),
                      items: _divisiOptions
                          .map((d) => DropdownMenuItem<int>(
                                value: d['id'] as int,
                                child: Text(d['nama'] as String, style: const TextStyle(fontSize: 13)),
                              ))
                          .toList(),
                      onChanged: (val) {
                        if (val != null) setState(() => _selectedDivisiId = val);
                      },
                    ),
                    const SizedBox(height: 14),

                    _buildLabel('Kata Sandi Awal'),
                    TextFormField(
                      controller: _passwordController,
                      obscureText: _obscurePassword,
                      decoration: _inputDecoration('Minimal 6 karakter').copyWith(
                        suffixIcon: IconButton(
                          icon: Icon(_obscurePassword ? Icons.visibility_outlined : Icons.visibility_off_outlined, size: 20),
                          onPressed: () => setState(() => _obscurePassword = !_obscurePassword),
                        ),
                      ),
                      validator: (v) => (v == null || v.length < 6) ? 'Kata sandi minimal 6 karakter' : null,
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 14),

              // Status Aktif Toggle Card
              GlassCard(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                child: SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  activeColor: AppColors.orangePrimary,
                  title: const Text('Status Aktif', style: TextStyle(fontSize: 13, fontWeight: FontWeight.bold)),
                  subtitle: const Text('Izinkan pengguna masuk ke sistem', style: TextStyle(fontSize: 11, color: Colors.grey)),
                  value: _statusAktif,
                  onChanged: (val) => setState(() => _statusAktif = val),
                ),
              ),
              const SizedBox(height: 20),

              ElevatedButton(
                onPressed: _isSubmitting ? null : _submitPengguna,
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.orangePrimary,
                  padding: const EdgeInsets.symmetric(vertical: 15),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                ),
                child: Text(
                  _isSubmitting ? 'MENYIMPAN...' : 'SIMPAN PENGGUNA',
                  style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 14),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildLabel(String text) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Text(
        text,
        style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold),
      ),
    );
  }

  InputDecoration _inputDecoration(String hint) {
    return InputDecoration(
      hintText: hint,
      hintStyle: const TextStyle(fontSize: 12.5, color: Colors.grey),
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
    );
  }
}
