import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/constants/colors.dart';
import '../../core/providers/auth_provider.dart';
import '../../core/services/api_service.dart';
import '../../core/widgets/glass_card.dart';
import 'master_config.dart';
import 'master_form_screen.dart';

/// Daftar generik satu data master (kategori, vendor, kantor, divisi, kontrak sewa).
/// Isi, kolom, dan hak akses seluruhnya diambil dari [MasterConfig].
class MasterListScreen extends StatefulWidget {
  final MasterConfig config;
  const MasterListScreen({super.key, required this.config});

  @override
  State<MasterListScreen> createState() => _MasterListScreenState();
}

class _MasterListScreenState extends State<MasterListScreen> {
  final ApiService _api = ApiService();
  final TextEditingController _cari = TextEditingController();
  List<Map<String, dynamic>> _semua = [];
  bool _memuat = true;
  String? _error;
  bool _tampilNonaktif = false;

  MasterConfig get c => widget.config;

  @override
  void initState() {
    super.initState();
    _muat();
  }

  @override
  void dispose() {
    _cari.dispose();
    super.dispose();
  }

  Future<void> _muat() async {
    setState(() {
      _memuat = true;
      _error = null;
    });
    try {
      final res = await _api.get(c.endpoint());
      setState(() {
        _semua = ambilDaftar(res, c.kunciDaftar);
        _memuat = false;
      });
    } catch (e) {
      setState(() {
        _error = e.toString();
        _memuat = false;
      });
    }
  }

  List<Map<String, dynamic>> get _tersaring {
    final q = _cari.text.trim().toLowerCase();
    return _semua.where((d) {
      if (!_tampilNonaktif && !MasterConfig.aktif(d)) return false;
      if (q.isEmpty) return true;
      return d.values.any((v) => v is! Map && v is! List && '$v'.toLowerCase().contains(q));
    }).toList();
  }

  Future<void> _bukaForm([Map<String, dynamic>? data]) async {
    final berubah = await Navigator.push<bool>(
      context,
      MaterialPageRoute(builder: (_) => MasterFormScreen(config: c, data: data)),
    );
    if (berubah == true) _muat();
  }

  Future<void> _hapus(Map<String, dynamic> d) async {
    final nama = '${d[c.kunciJudul] ?? ''}';
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('${c.labelHapus} ${c.judul}?'),
        content: Text(c.labelHapus == 'Hapus'
            ? '"$nama" akan dihapus. Data yang masih dipakai aset akan ditolak oleh server.'
            : '"$nama" akan dinonaktifkan dan tidak muncul lagi di pilihan form.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Batal')),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: AppColors.statusDanger),
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(c.labelHapus),
          ),
        ],
      ),
    );
    if (ok != true || !mounted) return;
    try {
      final res = await _api.delete('${c.endpoint()}/${d['id']}');
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text('${res['pesan'] ?? 'Berhasil.'}'),
        backgroundColor: AppColors.statusSuccess,
      ));
      _muat();
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('$e'), backgroundColor: AppColors.statusDanger));
    }
  }

  @override
  Widget build(BuildContext context) {
    final peran = context.watch<AuthProvider>().pengguna?.peran?.kode;
    final bolehUbah = c.bolehTambah(peran);
    final bolehHapus = c.bolehHapus(peran);
    final data = _tersaring;
    final adaNonaktif = _semua.any((d) => !MasterConfig.aktif(d));

    return Scaffold(
      appBar: AppBar(title: Text(c.judul)),
      floatingActionButton: bolehUbah
          ? FloatingActionButton.extended(
              onPressed: () => _bukaForm(),
              backgroundColor: AppColors.orangePrimary,
              foregroundColor: Colors.white,
              icon: const Icon(Icons.add_rounded),
              label: Text('Tambah ${c.judul}'),
            )
          : null,
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
            child: TextField(
              controller: _cari,
              onChanged: (_) => setState(() {}),
              decoration: InputDecoration(
                hintText: 'Cari ${c.judul.toLowerCase()}...',
                prefixIcon: const Icon(Icons.search_rounded),
                isDense: true,
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Row(
              children: [
                Text('${data.length} data', style: const TextStyle(fontSize: 12, color: Colors.grey)),
                const Spacer(),
                if (adaNonaktif)
                  FilterChip(
                    label: const Text('Tampilkan nonaktif', style: TextStyle(fontSize: 11)),
                    selected: _tampilNonaktif,
                    onSelected: (v) => setState(() => _tampilNonaktif = v),
                    visualDensity: VisualDensity.compact,
                  ),
              ],
            ),
          ),
          Expanded(
            child: RefreshIndicator(
              onRefresh: _muat,
              child: _memuat
                  ? const Center(child: CircularProgressIndicator())
                  : _error != null
                      ? ListView(children: [
                          const SizedBox(height: 120),
                          const Icon(Icons.cloud_off_rounded, size: 48, color: Colors.grey),
                          const SizedBox(height: 8),
                          Center(child: Padding(padding: const EdgeInsets.all(16), child: Text(_error!, textAlign: TextAlign.center))),
                          Center(child: TextButton(onPressed: _muat, child: const Text('Coba lagi'))),
                        ])
                      : data.isEmpty
                          ? ListView(children: const [
                              SizedBox(height: 120),
                              Icon(Icons.inbox_rounded, size: 48, color: Colors.grey),
                              SizedBox(height: 8),
                              Center(child: Text('Belum ada data.')),
                            ])
                          : ListView.builder(
                              padding: const EdgeInsets.fromLTRB(16, 8, 16, 96),
                              itemCount: data.length,
                              itemBuilder: (_, i) => _kartu(data[i], bolehUbah, bolehHapus),
                            ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _kartu(Map<String, dynamic> d, bool bolehUbah, bool bolehHapus) {
    final aktif = MasterConfig.aktif(d);
    return GlassCard(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.fromLTRB(14, 12, 4, 12),
      onTap: bolehUbah ? () => _bukaForm(d) : null,
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: c.warna.withValues(alpha: aktif ? 0.12 : 0.05),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(c.ikon, color: aktif ? c.warna : Colors.grey, size: 22),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(children: [
                  Flexible(
                    child: Text('${d[c.kunciJudul] ?? '-'}',
                        style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13.5, color: aktif ? null : Colors.grey),
                        overflow: TextOverflow.ellipsis),
                  ),
                  if (!aktif) ...[
                    const SizedBox(width: 6),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
                      decoration: BoxDecoration(color: Colors.grey.withValues(alpha: 0.18), borderRadius: BorderRadius.circular(6)),
                      child: const Text('Nonaktif', style: TextStyle(fontSize: 10, color: Colors.grey)),
                    ),
                  ],
                ]),
                const SizedBox(height: 3),
                Text(c.subjudul(d), style: const TextStyle(fontSize: 11.5, color: Colors.grey), maxLines: 2, overflow: TextOverflow.ellipsis),
              ],
            ),
          ),
          if (bolehUbah || (bolehHapus && aktif))
            PopupMenuButton<String>(
              icon: const Icon(Icons.more_vert_rounded, size: 20),
              onSelected: (v) => v == 'ubah' ? _bukaForm(d) : _hapus(d),
              itemBuilder: (_) => [
                if (bolehUbah) const PopupMenuItem(value: 'ubah', child: Text('Ubah')),
                if (bolehHapus && aktif)
                  PopupMenuItem(value: 'hapus', child: Text(c.labelHapus, style: const TextStyle(color: AppColors.statusDanger))),
              ],
            ),
        ],
      ),
    );
  }
}
