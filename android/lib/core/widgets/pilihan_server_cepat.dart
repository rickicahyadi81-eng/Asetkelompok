import 'package:flutter/material.dart';

import '../constants/api_endpoints.dart';

/// Tombol cepat untuk mengisi alamat server: Hosting atau Lokal (emulator).
class PilihanServerCepat extends StatelessWidget {
  final TextEditingController controller;

  const PilihanServerCepat({super.key, required this.controller});

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: 8,
      runSpacing: 4,
      children: [
        ActionChip(
          avatar: const Icon(Icons.cloud_done_rounded, size: 18),
          label: const Text('Hosting'),
          onPressed: () => controller.text = ApiEndpoints.serverHosting,
        ),
        ActionChip(
          avatar: const Icon(Icons.laptop_rounded, size: 18),
          label: const Text('Lokal (emulator)'),
          onPressed: () => controller.text = ApiEndpoints.serverLokalEmulator,
        ),
      ],
    );
  }
}
