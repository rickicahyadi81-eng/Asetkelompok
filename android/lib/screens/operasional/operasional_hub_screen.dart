import 'package:flutter/material.dart';
import '../../core/constants/colors.dart';
import '../../core/widgets/glass_card.dart';
import '../bast/bast_list_screen.dart';
import '../laporan/laporan_screen.dart';
import '../pengadaan/pengadaan_list_screen.dart';
import '../penugasan/penugasan_list_screen.dart';

class OperasionalHubScreen extends StatelessWidget {
  final int initialSubTab;
  const OperasionalHubScreen({super.key, this.initialSubTab = 0});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Operasional Hub'),
      ),
      body: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // 2x2 Grid matching Frame 11 (Pengadaan, Perawatan, BAST, Laporan)
            Row(
              children: [
                Expanded(
                  child: _buildHubCard(
                    context,
                    title: 'Pengadaan',
                    emoji: '📦',
                    icon: Icons.inventory_2_outlined,
                    onTap: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(builder: (context) => const PengadaanListScreen()),
                      );
                    },
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: _buildHubCard(
                    context,
                    title: 'Perawatan',
                    emoji: '🔧',
                    icon: Icons.build_outlined,
                    onTap: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(builder: (context) => const PenugasanListScreen()),
                      );
                    },
                  ),
                ),
              ],
            ),
            const SizedBox(width: 14, height: 14),
            Row(
              children: [
                Expanded(
                  child: _buildHubCard(
                    context,
                    title: 'BAST',
                    emoji: '📜',
                    icon: Icons.description_outlined,
                    onTap: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(builder: (context) => const BastListScreen()),
                      );
                    },
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: _buildHubCard(
                    context,
                    title: 'Laporan',
                    emoji: '📊',
                    icon: Icons.analytics_outlined,
                    onTap: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(builder: (context) => const LaporanScreen()),
                      );
                    },
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildHubCard(
    BuildContext context, {
    required String title,
    required String emoji,
    required IconData icon,
    required VoidCallback onTap,
  }) {
    return GlassCard(
      onTap: onTap,
      padding: const EdgeInsets.symmetric(vertical: 28, horizontal: 16),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            width: 48,
            height: 48,
            decoration: BoxDecoration(
              color: AppColors.navyPrimary.withValues(alpha: 0.08),
              borderRadius: BorderRadius.circular(14),
            ),
            alignment: Alignment.center,
            child: Icon(icon, color: AppColors.navyPrimary, size: 26),
          ),
          const SizedBox(height: 12),
          Text(
            title,
            style: const TextStyle(
              fontWeight: FontWeight.bold,
              fontSize: 14,
            ),
          ),
        ],
      ),
    );
  }
}
