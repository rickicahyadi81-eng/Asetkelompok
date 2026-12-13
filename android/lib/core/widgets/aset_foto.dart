import 'package:flutter/material.dart';
import '../constants/api_endpoints.dart';
import '../constants/colors.dart';

/// Foto profil aset. Kalau aset belum punya foto (atau gagal dimuat),
/// tampil ikon sesuai kategori supaya kartu tetap rapi.
class AsetFoto extends StatelessWidget {
  final String? fotoPath;
  final String? kategori;
  final double? width;
  final double? height;
  final BorderRadius borderRadius;
  final double iconSize;

  const AsetFoto({
    super.key,
    required this.fotoPath,
    this.kategori,
    this.width,
    this.height,
    this.borderRadius = const BorderRadius.all(Radius.circular(12)),
    this.iconSize = 36,
  });

  static IconData ikonKategori(String? kategori) {
    final k = (kategori ?? '').toLowerCase();
    if (k.contains('kendaraan') || k.contains('mobil') || k.contains('motor')) return Icons.directions_car_filled_rounded;
    if (k.contains('furnitur') || k.contains('mebel') || k.contains('meja') || k.contains('kursi')) return Icons.chair_rounded;
    if (k.contains('jaringan') || k.contains('network') || k.contains('router')) return Icons.router_rounded;
    if (k.contains('server') || k.contains('komputer') || k.contains('laptop') || k.contains('elektronik') || k.contains('it')) {
      return Icons.laptop_mac_rounded;
    }
    if (k.contains('gedung') || k.contains('bangunan') || k.contains('tanah')) return Icons.apartment_rounded;
    if (k.contains('mesin') || k.contains('alat')) return Icons.precision_manufacturing_rounded;
    if (k.contains('printer') || k.contains('kantor')) return Icons.print_rounded;
    return Icons.inventory_2_rounded;
  }

  @override
  Widget build(BuildContext context) {
    final placeholder = Container(
      width: width,
      height: height,
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            AppColors.navyPrimary.withValues(alpha: 0.10),
            AppColors.orangePrimary.withValues(alpha: 0.10),
          ],
        ),
      ),
      child: Icon(ikonKategori(kategori), size: iconSize, color: AppColors.navyPrimary.withValues(alpha: 0.55)),
    );

    final path = fotoPath;
    return ClipRRect(
      borderRadius: borderRadius,
      child: (path == null || path.isEmpty)
          ? placeholder
          : Image.network(
              ApiEndpoints.storageUrl(path),
              width: width,
              height: height,
              fit: BoxFit.cover,
              loadingBuilder: (context, child, progress) => progress == null
                  ? child
                  : SizedBox(
                      width: width,
                      height: height,
                      child: const Center(child: CircularProgressIndicator(strokeWidth: 2)),
                    ),
              errorBuilder: (_, _, _) => placeholder,
            ),
    );
  }
}
