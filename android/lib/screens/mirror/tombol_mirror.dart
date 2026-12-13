import 'package:flutter/material.dart';

import '../../core/services/mirror_siaran.dart';
import 'mirror_screen.dart';

/// Tombol "Mirror ke TV" di pojok kanan atas. Berubah menjadi tanda LIVE merah selama layar
/// tampil di TV; diketuk untuk membuka layar Mirror (pindai QR atau hentikan siaran).
class TombolMirror extends StatelessWidget {
  const TombolMirror({super.key});

  @override
  Widget build(BuildContext context) {
    final siaran = MirrorSiaran.instance;
    return AnimatedBuilder(
      animation: siaran,
      builder: (context, _) {
        void buka() => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const MirrorScreen()));

        if (siaran.status == StatusMirror.tersambung) {
          return Padding(
            padding: const EdgeInsets.symmetric(horizontal: 4),
            child: Tooltip(
              message: 'Sedang tampil di TV (slot ${siaran.nomorSlot})',
              child: InkWell(
                onTap: buka,
                borderRadius: BorderRadius.circular(20),
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                  decoration: BoxDecoration(color: Colors.red, borderRadius: BorderRadius.circular(20)),
                  child: const Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Icons.fiber_manual_record, size: 10, color: Colors.white),
                      SizedBox(width: 4),
                      Text('LIVE', style: TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.w800, letterSpacing: .5)),
                    ],
                  ),
                ),
              ),
            ),
          );
        }

        return IconButton(
          tooltip: 'Mirror ke TV',
          onPressed: buka,
          icon: siaran.aktif
              ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2.5))
              : const Icon(Icons.cast_rounded),
        );
      },
    );
  }
}
