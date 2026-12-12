import 'package:android/core/utils/format_tanggal.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('format tanggal ISO menjadi tanggal Indonesia', () {
    expect(formatTanggal('2026-12-11'), '11 Des 2026');
    expect(formatTanggal('2026-05-03T09:05:00', jam: true), '3 Mei 2026, 09:05');
    expect(formatTanggal(''), '-');
    expect(formatTanggal(null), '-');
    expect(formatTanggal('10 menit yang lalu'), '10 menit yang lalu');
  });
}
