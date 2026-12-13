import 'package:flutter/material.dart';
import '../../core/constants/api_endpoints.dart';

/// Jenis isian pada form data master.
enum JenisField { teks, angka, desimal, email, telepon, panjang, pilihan, relasi, tanggal, saklar }

/// Satu isian pada form data master. Form dibangun dari definisi ini,
/// sehingga menambah kolom cukup menambah satu baris di sini (tanpa menulis layar baru).
class FieldMaster {
  final String kunci;
  final String label;
  final JenisField jenis;
  final bool wajib;
  final bool hanyaSaatUbah;
  final Map<String, String> opsi; // untuk JenisField.pilihan: nilai -> label
  final String? relasiEndpoint; // untuk JenisField.relasi: daftar diambil dari API
  final String? relasiKunciDaftar;
  final String relasiLabel;
  final String? petunjuk;

  const FieldMaster(
    this.kunci,
    this.label, {
    this.jenis = JenisField.teks,
    this.wajib = false,
    this.hanyaSaatUbah = false,
    this.opsi = const {},
    this.relasiEndpoint,
    this.relasiKunciDaftar,
    this.relasiLabel = 'nama',
    this.petunjuk,
  });
}

/// Definisi satu jenis data master yang dikelola Modul Admin.
class MasterConfig {
  final String kode;
  final String judul;
  final String deskripsi;
  final IconData ikon;
  final Color warna;
  final String Function() endpoint;
  final String kunciDaftar; // properti JSON berisi daftar data
  final String kunciJudul;
  final String Function(Map<String, dynamic>) subjudul;
  final List<FieldMaster> field;
  final List<String> peranTambah; // peran yang boleh tambah & ubah
  final List<String> peranHapus; // kosong = tidak bisa dihapus
  final String labelHapus;

  const MasterConfig({
    required this.kode,
    required this.judul,
    required this.deskripsi,
    required this.ikon,
    required this.warna,
    required this.endpoint,
    this.kunciDaftar = 'data',
    required this.kunciJudul,
    required this.subjudul,
    required this.field,
    this.peranTambah = const ['admin'],
    this.peranHapus = const [],
    this.labelHapus = 'Hapus',
  });

  bool bolehTambah(String? peran) => peranTambah.contains(peran);
  bool bolehHapus(String? peran) => peranHapus.contains(peran);

  /// Status aktif sebuah baris (kolom status_aktif dari MySQL), default aktif.
  static bool aktif(Map<String, dynamic> d) {
    final v = d['status_aktif'];
    return v == null || v == true || v == 1 || v == '1';
  }
}

String _rupiah(dynamic v) {
  final n = double.tryParse('${v ?? 0}') ?? 0;
  final s = n.toStringAsFixed(0).replaceAllMapped(RegExp(r'\B(?=(\d{3})+(?!\d))'), (_) => '.');
  return 'Rp $s';
}

/// Daftar seluruh data master. Urutan di sini = urutan menu di Modul Admin.
final List<MasterConfig> daftarMaster = [
  MasterConfig(
    kode: 'kategori',
    judul: 'Kategori Aset',
    deskripsi: 'Jenis aset, masa manfaat & metode penyusutan',
    ikon: Icons.category_rounded,
    warna: const Color(0xFF13315C),
    endpoint: () => ApiEndpoints.kategori,
    kunciJudul: 'nama_kategori',
    subjudul: (d) =>
        '${d['kode_kategori'] ?? '-'} · ${d['masa_manfaat_bulan'] ?? '-'} bln · ${'${d['metode_penyusutan_default'] ?? ''}'.replaceAll('_', ' ')} · ${d['aset_count'] ?? 0} aset',
    peranTambah: const ['admin', 'manajer'],
    peranHapus: const ['admin'],
    field: const [
      FieldMaster('kode_kategori', 'Kode Kategori', wajib: true, petunjuk: 'Contoh: KTG-IT'),
      FieldMaster('nama_kategori', 'Nama Kategori', wajib: true),
      FieldMaster('tipe_aset', 'Tipe Aset', jenis: JenisField.pilihan, wajib: true, opsi: {
        'perusahaan': 'Milik Perusahaan',
        'sewa': 'Sewa',
      }),
      FieldMaster('masa_manfaat_bulan', 'Masa Manfaat (bulan)', jenis: JenisField.angka, wajib: true),
      FieldMaster('persentase_residu', 'Nilai Residu (%)', jenis: JenisField.desimal, petunjuk: '0 - 100'),
      FieldMaster('metode_penyusutan_default', 'Metode Penyusutan', jenis: JenisField.pilihan, wajib: true, opsi: {
        'garis_lurus': 'Garis Lurus',
        'saldo_menurun': 'Saldo Menurun',
        'tanpa_penyusutan': 'Tanpa Penyusutan',
      }),
      FieldMaster('deskripsi', 'Deskripsi', jenis: JenisField.panjang),
    ],
  ),
  MasterConfig(
    kode: 'vendor',
    judul: 'Vendor',
    deskripsi: 'Pemasok & mitra sewa aset',
    ikon: Icons.storefront_rounded,
    warna: const Color(0xFFFF7A00),
    endpoint: () => ApiEndpoints.vendor,
    kunciJudul: 'nama_vendor',
    subjudul: (d) =>
        '${d['kode_vendor'] ?? '-'} · ${d['kontak_person'] ?? 'tanpa kontak'} · ${d['kontrak_sewa_count'] ?? 0} kontrak',
    peranTambah: const ['admin', 'manajer'],
    peranHapus: const ['admin'],
    labelHapus: 'Nonaktifkan',
    field: const [
      FieldMaster('kode_vendor', 'Kode Vendor', wajib: true, petunjuk: 'Contoh: VND-001'),
      FieldMaster('nama_vendor', 'Nama Vendor', wajib: true),
      FieldMaster('kontak_person', 'Kontak Person'),
      FieldMaster('nomor_telepon', 'Nomor Telepon', jenis: JenisField.telepon),
      FieldMaster('email', 'Email', jenis: JenisField.email),
      FieldMaster('alamat', 'Alamat', jenis: JenisField.panjang),
      FieldMaster('status_aktif', 'Vendor Aktif', jenis: JenisField.saklar, hanyaSaatUbah: true),
    ],
  ),
  MasterConfig(
    kode: 'kantor',
    judul: 'Kantor',
    deskripsi: 'Kantor pusat, cabang & unit pembantu',
    ikon: Icons.apartment_rounded,
    warna: const Color(0xFF2A9D8F),
    endpoint: () => ApiEndpoints.kantor,
    kunciDaftar: 'daftar',
    kunciJudul: 'nama_kantor',
    subjudul: (d) => '${d['kode_kantor'] ?? '-'} · ${'${d['jenis_kantor'] ?? ''}'.replaceAll('_', ' ')}',
    field: const [
      FieldMaster('kode_kantor', 'Kode Kantor', wajib: true, petunjuk: 'Contoh: KC-BKS'),
      FieldMaster('nama_kantor', 'Nama Kantor', wajib: true),
      FieldMaster('jenis_kantor', 'Jenis Kantor', jenis: JenisField.pilihan, wajib: true, opsi: {
        'pusat': 'Kantor Pusat',
        'cabang': 'Kantor Cabang',
        'unit_pembantu': 'Unit Pembantu',
      }),
      FieldMaster('induk_kantor_id', 'Kantor Induk', jenis: JenisField.relasi,
          relasiEndpoint: 'kantor', relasiKunciDaftar: 'daftar', relasiLabel: 'nama_kantor'),
      FieldMaster('alamat', 'Alamat', jenis: JenisField.panjang),
      FieldMaster('nomor_telepon', 'Nomor Telepon', jenis: JenisField.telepon),
      FieldMaster('email', 'Email', jenis: JenisField.email),
      FieldMaster('status_aktif', 'Kantor Aktif', jenis: JenisField.saklar, hanyaSaatUbah: true),
    ],
  ),
  MasterConfig(
    kode: 'divisi',
    judul: 'Divisi',
    deskripsi: 'Divisi/unit kerja per kantor',
    ikon: Icons.account_tree_rounded,
    warna: const Color(0xFF1D5A9C),
    endpoint: () => ApiEndpoints.divisi,
    kunciJudul: 'nama_divisi',
    subjudul: (d) => '${d['kode_divisi'] ?? '-'} · ${(d['kantor'] is Map ? d['kantor']['nama_kantor'] : null) ?? '-'}',
    field: const [
      FieldMaster('kode_divisi', 'Kode Divisi', wajib: true, petunjuk: 'Contoh: DIV-IT'),
      FieldMaster('nama_divisi', 'Nama Divisi', wajib: true),
      FieldMaster('kantor_id', 'Kantor', jenis: JenisField.relasi, wajib: true,
          relasiEndpoint: 'kantor', relasiKunciDaftar: 'daftar', relasiLabel: 'nama_kantor'),
      FieldMaster('induk_divisi_id', 'Divisi Induk', jenis: JenisField.relasi,
          relasiEndpoint: 'divisi', relasiKunciDaftar: 'data', relasiLabel: 'nama_divisi'),
      FieldMaster('status_aktif', 'Divisi Aktif', jenis: JenisField.saklar, hanyaSaatUbah: true),
    ],
  ),
  MasterConfig(
    kode: 'kontrak',
    judul: 'Kontrak Sewa',
    deskripsi: 'Kontrak aset sewa beserta vendornya',
    ikon: Icons.description_rounded,
    warna: const Color(0xFFE63946),
    endpoint: () => ApiEndpoints.kontrakSewa,
    kunciJudul: 'judul_kontrak',
    subjudul: (d) =>
        '${d['nomor_kontrak'] ?? '-'} · ${(d['vendor'] is Map ? d['vendor']['nama_vendor'] : null) ?? '-'} · ${_rupiah(d['biaya_sewa'])} · ${d['status_kontrak'] ?? '-'}',
    peranTambah: const ['admin', 'manajer'],
    field: const [
      FieldMaster('nomor_kontrak', 'Nomor Kontrak', wajib: true),
      FieldMaster('judul_kontrak', 'Judul Kontrak', wajib: true),
      FieldMaster('vendor_id', 'Vendor', jenis: JenisField.relasi, wajib: true,
          relasiEndpoint: 'vendor', relasiKunciDaftar: 'data', relasiLabel: 'nama_vendor'),
      FieldMaster('tanggal_mulai', 'Tanggal Mulai', jenis: JenisField.tanggal, wajib: true),
      FieldMaster('tanggal_selesai', 'Tanggal Selesai', jenis: JenisField.tanggal, wajib: true),
      FieldMaster('biaya_sewa', 'Biaya Sewa (Rp)', jenis: JenisField.desimal),
      FieldMaster('periode_pembayaran', 'Periode Pembayaran', jenis: JenisField.pilihan, opsi: {
        'bulanan': 'Bulanan',
        'kuartal': 'Kuartal',
        'semester': 'Semester',
        'tahunan': 'Tahunan',
      }),
      FieldMaster('status_kontrak', 'Status Kontrak', jenis: JenisField.pilihan, opsi: {
        'aktif': 'Aktif',
        'berakhir': 'Berakhir',
        'diperpanjang': 'Diperpanjang',
        'dibatalkan': 'Dibatalkan',
      }),
      FieldMaster('penanggung_jawab_pemeliharaan', 'PJ Pemeliharaan', jenis: JenisField.pilihan, opsi: {
        'vendor': 'Vendor',
        'internal': 'Internal',
      }),
      FieldMaster('ketentuan_pemeliharaan', 'Ketentuan Pemeliharaan', jenis: JenisField.panjang),
    ],
  ),
];

/// Endpoint sumber pilihan untuk field relasi.
String endpointRelasi(String kode) {
  switch (kode) {
    case 'kantor':
      return ApiEndpoints.kantor;
    case 'divisi':
      return ApiEndpoints.divisi;
    case 'vendor':
      return ApiEndpoints.vendor;
    default:
      return ApiEndpoints.kategori;
  }
}

/// Ambil daftar dari respons API sesuai kunci (data / daftar / data.data).
List<Map<String, dynamic>> ambilDaftar(Map<String, dynamic> res, String kunci) {
  dynamic raw = res[kunci] ?? res['data'];
  if (raw is Map && raw['data'] is List) raw = raw['data'];
  if (raw is! List) return [];
  return raw.whereType<Map>().map((e) => Map<String, dynamic>.from(e)).toList();
}
