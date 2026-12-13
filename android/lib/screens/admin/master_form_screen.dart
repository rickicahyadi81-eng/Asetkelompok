import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../core/constants/colors.dart';
import '../../core/services/api_service.dart';
import 'master_config.dart';

/// Form generik tambah/ubah data master. Isian dibangun otomatis dari
/// [MasterConfig.field]; pilihan relasi (kantor, divisi, vendor) diambil dari API,
/// bukan ditulis langsung di kode.
class MasterFormScreen extends StatefulWidget {
  final MasterConfig config;
  final Map<String, dynamic>? data;
  const MasterFormScreen({super.key, required this.config, this.data});

  @override
  State<MasterFormScreen> createState() => _MasterFormScreenState();
}

class _MasterFormScreenState extends State<MasterFormScreen> {
  final _formKey = GlobalKey<FormState>();
  final ApiService _api = ApiService();
  final Map<String, TextEditingController> _teks = {};
  final Map<String, dynamic> _nilai = {};
  final Map<String, List<Map<String, dynamic>>> _opsiRelasi = {};
  bool _menyimpan = false;
  bool _memuatRelasi = true;

  bool get _modeUbah => widget.data != null;
  List<FieldMaster> get _field =>
      widget.config.field.where((f) => _modeUbah || !f.hanyaSaatUbah).toList();

  bool _pakaiTeks(FieldMaster f) =>
      f.jenis != JenisField.pilihan && f.jenis != JenisField.relasi && f.jenis != JenisField.saklar;

  @override
  void initState() {
    super.initState();
    final d = widget.data ?? {};
    for (final f in _field) {
      final v = d[f.kunci];
      if (_pakaiTeks(f)) {
        var s = v == null ? '' : '$v';
        if (f.jenis == JenisField.tanggal && s.length >= 10) s = s.substring(0, 10);
        if (f.jenis == JenisField.desimal && s.endsWith('.00')) s = s.substring(0, s.length - 3);
        _teks[f.kunci] = TextEditingController(text: s);
      } else if (f.jenis == JenisField.saklar) {
        _nilai[f.kunci] = MasterConfig.aktif({f.kunci: v});
      } else {
        _nilai[f.kunci] = v;
      }
    }
    _muatRelasi();
  }

  @override
  void dispose() {
    for (final c in _teks.values) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _muatRelasi() async {
    final sumber = _field.where((f) => f.jenis == JenisField.relasi && f.relasiEndpoint != null).map((f) => f.relasiEndpoint!).toSet();
    for (final kode in sumber) {
      try {
        final res = await _api.get(endpointRelasi(kode));
        final f = _field.firstWhere((x) => x.relasiEndpoint == kode);
        // Hanya data aktif; data yang sedang diubah tidak boleh menjadi induk dirinya sendiri.
        final relasiDiriSendiri = kode == widget.config.kode;
        _opsiRelasi[kode] = ambilDaftar(res, f.relasiKunciDaftar ?? 'data')
            .where((e) => MasterConfig.aktif(e) && !(relasiDiriSendiri && e['id'] == widget.data?['id']))
            .toList();
      } catch (_) {
        _opsiRelasi[kode] = [];
      }
    }
    if (mounted) setState(() => _memuatRelasi = false);
  }

  Future<void> _simpan() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _menyimpan = true);

    final body = <String, dynamic>{};
    for (final f in _field) {
      if (_pakaiTeks(f)) {
        final s = _teks[f.kunci]!.text.trim();
        if (s.isEmpty) {
          if (_modeUbah) body[f.kunci] = null;
          continue;
        }
        body[f.kunci] = switch (f.jenis) {
          JenisField.angka => int.tryParse(s) ?? s,
          JenisField.desimal => double.tryParse(s.replaceAll(',', '.')) ?? s,
          _ => s,
        };
      } else {
        final v = _nilai[f.kunci];
        if (v != null || _modeUbah) body[f.kunci] = v;
      }
    }

    try {
      final url = widget.config.endpoint();
      final res = _modeUbah ? await _api.put('$url/${widget.data!['id']}', body) : await _api.post(url, body);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text('${res['pesan'] ?? 'Data berhasil disimpan.'}'),
        backgroundColor: AppColors.statusSuccess,
      ));
      Navigator.pop(context, true);
    } catch (e) {
      if (!mounted) return;
      setState(() => _menyimpan = false);
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('$e'), backgroundColor: AppColors.statusDanger));
    }
  }

  Future<void> _pilihTanggal(FieldMaster f) async {
    final ctrl = _teks[f.kunci]!;
    final awal = DateTime.tryParse(ctrl.text) ?? DateTime.now();
    final t = await showDatePicker(context: context, initialDate: awal, firstDate: DateTime(2000), lastDate: DateTime(2100));
    if (t != null) {
      ctrl.text = '${t.year}-${t.month.toString().padLeft(2, '0')}-${t.day.toString().padLeft(2, '0')}';
    }
  }

  InputDecoration _dekor(FieldMaster f) => InputDecoration(
        labelText: f.wajib ? '${f.label} *' : f.label,
        hintText: f.petunjuk,
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
        isDense: true,
      );

  String? _wajib(FieldMaster f, Object? v) =>
      f.wajib && (v == null || '$v'.trim().isEmpty) ? '${f.label} wajib diisi' : null;

  Widget _isian(FieldMaster f) {
    switch (f.jenis) {
      case JenisField.saklar:
        return SwitchListTile(
          contentPadding: EdgeInsets.zero,
          title: Text(f.label),
          value: _nilai[f.kunci] == true,
          activeThumbColor: AppColors.statusSuccess,
          onChanged: (v) => setState(() => _nilai[f.kunci] = v),
        );
      case JenisField.pilihan:
        final nilai = f.opsi.containsKey('${_nilai[f.kunci]}') ? '${_nilai[f.kunci]}' : null;
        return DropdownButtonFormField<String>(
          initialValue: nilai,
          isExpanded: true,
          decoration: _dekor(f),
          items: [
            if (!f.wajib) const DropdownMenuItem<String>(value: null, child: Text('- Tidak dipilih -')),
            ...f.opsi.entries.map((e) => DropdownMenuItem(value: e.key, child: Text(e.value))),
          ],
          validator: (v) => _wajib(f, v),
          onChanged: (v) => setState(() => _nilai[f.kunci] = v),
        );
      case JenisField.relasi:
        final opsi = _opsiRelasi[f.relasiEndpoint] ?? [];
        final terpilih = int.tryParse('${_nilai[f.kunci]}');
        final ada = opsi.any((e) => e['id'] == terpilih);
        return DropdownButtonFormField<int>(
          initialValue: ada ? terpilih : null,
          isExpanded: true,
          decoration: _dekor(f).copyWith(helperText: _memuatRelasi ? 'Memuat pilihan dari server...' : null),
          items: [
            if (!f.wajib) const DropdownMenuItem<int>(value: null, child: Text('- Tidak ada -')),
            ...opsi.map((e) => DropdownMenuItem<int>(value: e['id'] as int, child: Text('${e[f.relasiLabel] ?? e['id']}', overflow: TextOverflow.ellipsis))),
          ],
          validator: (v) => _wajib(f, v),
          onChanged: (v) => setState(() => _nilai[f.kunci] = v),
        );
      default:
        final ctrl = _teks[f.kunci]!;
        return TextFormField(
          controller: ctrl,
          readOnly: f.jenis == JenisField.tanggal,
          onTap: f.jenis == JenisField.tanggal ? () => _pilihTanggal(f) : null,
          maxLines: f.jenis == JenisField.panjang ? 3 : 1,
          keyboardType: switch (f.jenis) {
            JenisField.angka => TextInputType.number,
            JenisField.desimal => const TextInputType.numberWithOptions(decimal: true),
            JenisField.email => TextInputType.emailAddress,
            JenisField.telepon => TextInputType.phone,
            JenisField.panjang => TextInputType.multiline,
            _ => TextInputType.text,
          },
          inputFormatters: f.jenis == JenisField.angka ? [FilteringTextInputFormatter.digitsOnly] : null,
          decoration: _dekor(f).copyWith(
            suffixIcon: f.jenis == JenisField.tanggal ? const Icon(Icons.calendar_month_rounded) : null,
          ),
          validator: (v) {
            final w = _wajib(f, v);
            if (w != null) return w;
            final s = (v ?? '').trim();
            if (s.isEmpty) return null;
            if (f.jenis == JenisField.email && !RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(s)) return 'Format email tidak valid';
            if (f.jenis == JenisField.desimal && double.tryParse(s.replaceAll(',', '.')) == null) return 'Harus berupa angka';
            return null;
          },
        );
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = widget.config;
    return Scaffold(
      appBar: AppBar(title: Text(_modeUbah ? 'Ubah ${c.judul}' : 'Tambah ${c.judul}')),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
          children: [
            for (final f in _field) ...[_isian(f), const SizedBox(height: 14)],
            const SizedBox(height: 8),
            SizedBox(
              height: 48,
              child: FilledButton.icon(
                style: FilledButton.styleFrom(backgroundColor: AppColors.navyPrimary),
                onPressed: _menyimpan ? null : _simpan,
                icon: _menyimpan
                    ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                    : const Icon(Icons.save_rounded),
                label: Text(_menyimpan ? 'Menyimpan...' : 'Simpan'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
