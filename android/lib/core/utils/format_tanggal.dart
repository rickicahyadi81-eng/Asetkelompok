const _bulan = ['Jan', 'Feb', 'Mar', 'Apr', 'Mei', 'Jun', 'Jul', 'Agu', 'Sep', 'Okt', 'Nov', 'Des'];

/// Ubah tanggal ISO dari server menjadi "11 Des 2026" (atau "11 Des 2026, 15:30").
/// Teks yang bukan tanggal dikembalikan apa adanya.
String formatTanggal(Object? nilai, {bool jam = false}) {
  final teks = nilai?.toString() ?? '';
  if (teks.isEmpty) return '-';
  final waktu = DateTime.tryParse(teks)?.toLocal();
  if (waktu == null) return teks;

  final tanggal = '${waktu.day} ${_bulan[waktu.month - 1]} ${waktu.year}';
  if (!jam) return tanggal;
  String dua(int n) => n.toString().padLeft(2, '0');
  return '$tanggal, ${dua(waktu.hour)}:${dua(waktu.minute)}';
}
