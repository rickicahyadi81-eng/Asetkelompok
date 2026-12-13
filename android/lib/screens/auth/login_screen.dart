import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/constants/api_endpoints.dart';
import '../../core/widgets/pilihan_server_cepat.dart';
import '../../core/constants/colors.dart';
import '../../core/providers/auth_provider.dart';
import '../../core/widgets/glass_card.dart';
import 'register_screen.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final TextEditingController _identitasController = TextEditingController(text: 'budi.santoso@siaset.go.id');
  final TextEditingController _kataSandiController = TextEditingController(text: 'password123');
  bool _obscurePassword = true;

  void _pilihRoleDemo(String identitas, String peran) {
    setState(() {
      _identitasController.text = identitas;
      _kataSandiController.text = 'password123';
    });
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('Akun demo role $peran dipilih.'),
        duration: const Duration(seconds: 1),
      ),
    );
  }

  void _tampilkanDialogLupaPassword() {
    final emailCtrl = TextEditingController(
      text: _identitasController.text.contains('@') ? _identitasController.text.trim() : '',
    );
    bool sedangMengirim = false;

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          title: const Row(
            children: [
              Icon(Icons.lock_reset_rounded, color: AppColors.orangePrimary),
              SizedBox(width: 8),
              Expanded(
                child: Text(
                  'Lupa Kata Sandi (Firebase)',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                ),
              ),
            ],
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Masukkan alamat email akun Anda. Firebase Authentication akan mengirimkan tautan pemulihan kata sandi langsung ke kotak masuk email Anda.',
                style: TextStyle(fontSize: 12.5, color: Colors.grey),
              ),
              const SizedBox(height: 14),
              TextField(
                controller: emailCtrl,
                keyboardType: TextInputType.emailAddress,
                decoration: const InputDecoration(
                  labelText: 'Alamat Email',
                  hintText: 'nama@gmail.com',
                  prefixIcon: Icon(Icons.email_outlined),
                ),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: sedangMengirim ? null : () => Navigator.pop(ctx),
              child: const Text('Batal'),
            ),
            ElevatedButton.icon(
              onPressed: sedangMengirim
                  ? null
                  : () async {
                      final email = emailCtrl.text.trim();
                      if (email.isEmpty || !email.contains('@')) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content: Text('Masukkan alamat email yang valid.'),
                            backgroundColor: AppColors.statusDanger,
                          ),
                        );
                        return;
                      }

                      setDialogState(() => sedangMengirim = true);
                      try {
                        await context.read<AuthProvider>().lupaPassword(email);
                        if (ctx.mounted) Navigator.pop(ctx);
                        if (mounted) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text(
                                'Tautan reset kata sandi telah dikirim ke $email. Periksa Inbox atau folder Spam Anda.',
                              ),
                              backgroundColor: AppColors.statusSuccess,
                              duration: const Duration(seconds: 4),
                            ),
                          );
                        }
                      } catch (e) {
                        setDialogState(() => sedangMengirim = false);
                        if (mounted) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text(e.toString()),
                              backgroundColor: AppColors.statusDanger,
                            ),
                          );
                        }
                      }
                    },
              icon: sedangMengirim
                  ? const SizedBox(
                      width: 16,
                      height: 16,
                      child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                    )
                  : const Icon(Icons.send_rounded, size: 16),
              label: Text(sedangMengirim ? 'Mengirim...' : 'Kirim Email Reset'),
            ),
          ],
        ),
      ),
    );
  }

  void _ubahServerUrl() {
    final controller = TextEditingController(text: ApiEndpoints.baseUrl);
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Pengaturan Host Server API'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Default: server hosting. Untuk server lokal di emulator gunakan http://10.0.2.2:8000/api/v1',
              style: TextStyle(fontSize: 12, color: Colors.grey),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: controller,
              decoration: const InputDecoration(labelText: 'URL Base API'),
            ),
            const SizedBox(height: 8),
            PilihanServerCepat(controller: controller),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Batal'),
          ),
          ElevatedButton(
            onPressed: () {
              setState(() {
                ApiEndpoints.baseUrl = controller.text.trim();
              });
              Navigator.pop(ctx);
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(content: Text('URL API diatur ke: ${ApiEndpoints.baseUrl}')),
              );
            },
            child: const Text('Simpan'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      body: Stack(
        children: [
          // Background Gradient & Abstract Orbs
          Container(
            decoration: BoxDecoration(
              gradient: isDark
                  ? const LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: [AppColors.navyDarkest, Color(0xFF0C2444)],
                    )
                  : const LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: [Color(0xFFE8EEF5), Color(0xFFF7F9FC)],
                    ),
            ),
          ),
          Positioned(
            top: -60,
            right: -60,
            child: Container(
              width: 240,
              height: 240,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: AppColors.orangePrimary.withOpacity(isDark ? 0.2 : 0.15),
              ),
            ),
          ),
          Positioned(
            bottom: -80,
            left: -80,
            child: Container(
              width: 260,
              height: 260,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: AppColors.navyPrimary.withOpacity(isDark ? 0.35 : 0.1),
              ),
            ),
          ),

          // Main Login Content
          SafeArea(
            child: Center(
              child: SingleChildScrollView(
                padding: const EdgeInsets.symmetric(horizontal: 24.0, vertical: 20.0),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    // Header Logo & Branding (Rounded Square matching Frame 01)
                    Container(
                      width: 68,
                      height: 68,
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(18),
                        color: AppColors.orangePrimary,
                        boxShadow: const [
                          BoxShadow(
                            color: Color(0x33FF7A00),
                            blurRadius: 16,
                            offset: Offset(0, 6),
                          ),
                        ],
                      ),
                      alignment: Alignment.center,
                      child: const Text(
                        'SA',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 26,
                          fontWeight: FontWeight.w800,
                          letterSpacing: 1,
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),
                    Text(
                      'SI-ASET Mobile',
                      style: Theme.of(context).textTheme.headlineLarge?.copyWith(
                            letterSpacing: 0.5,
                            fontWeight: FontWeight.bold,
                            color: isDark ? Colors.white : AppColors.navyDark,
                          ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      'Sistem Informasi Manajemen Aset Terpadu',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 13,
                        color: isDark ? Colors.white70 : Colors.blueGrey.shade700,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                    const SizedBox(height: 32),

                    // Glassmorphic Login Card
                    GlassCard(
                      borderRadius: 24,
                      padding: const EdgeInsets.all(24.0),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Text(
                            'Masuk ke Akun',
                            style: Theme.of(context).textTheme.titleLarge,
                          ),
                          const SizedBox(height: 4),
                          Text(
                            'Gunakan Email atau NIP dan kata sandi Anda.',
                            style: Theme.of(context).textTheme.bodyMedium,
                          ),
                          const SizedBox(height: 24),

                          // Identitas Input
                          TextField(
                            controller: _identitasController,
                            decoration: const InputDecoration(
                              labelText: 'Email atau NIP',
                              hintText: 'admin@siaset.com / 19850101001',
                              prefixIcon: Icon(Icons.person_outline),
                            ),
                          ),
                          const SizedBox(height: 16),

                          // Password Input
                          TextField(
                            controller: _kataSandiController,
                            obscureText: _obscurePassword,
                            decoration: InputDecoration(
                              labelText: 'Kata Sandi',
                              prefixIcon: const Icon(Icons.lock_outline),
                              suffixIcon: IconButton(
                                icon: Icon(_obscurePassword ? Icons.visibility_off : Icons.visibility),
                                onPressed: () {
                                  setState(() {
                                    _obscurePassword = !_obscurePassword;
                                  });
                                },
                              ),
                            ),
                          ),
                          Align(
                            alignment: Alignment.centerRight,
                            child: TextButton(
                              onPressed: auth.isLoading ? null : _tampilkanDialogLupaPassword,
                              style: TextButton.styleFrom(
                                padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 4),
                                minimumSize: Size.zero,
                                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                              ),
                              child: const Text(
                                'Lupa Kata Sandi?',
                                style: TextStyle(
                                  fontSize: 12.5,
                                  fontWeight: FontWeight.w600,
                                  color: AppColors.orangePrimary,
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(height: 14),

                          // Error Message if any
                          if (auth.errorMessage != null)
                            Container(
                              padding: const EdgeInsets.all(12),
                              margin: const EdgeInsets.only(bottom: 16),
                              decoration: BoxDecoration(
                                color: AppColors.statusDanger.withOpacity(0.12),
                                borderRadius: BorderRadius.circular(10),
                                border: Border.all(color: AppColors.statusDanger.withOpacity(0.4)),
                              ),
                              child: Row(
                                children: [
                                  const Icon(Icons.error_outline, color: AppColors.statusDanger, size: 20),
                                  const SizedBox(width: 8),
                                  Expanded(
                                    child: Text(
                                      auth.errorMessage!,
                                      style: const TextStyle(color: AppColors.statusDanger, fontSize: 12.5),
                                    ),
                                  ),
                                ],
                              ),
                            ),

                          // Submit Button
                          SizedBox(
                            height: 50,
                            child: ElevatedButton(
                              onPressed: auth.isLoading
                                  ? null
                                  : () async {
                                      final success = await auth.login(
                                        _identitasController.text,
                                        _kataSandiController.text,
                                      );
                                      if (!success && mounted && auth.errorMessage != null) {
                                        ScaffoldMessenger.of(context).showSnackBar(
                                          SnackBar(
                                            content: Text(auth.errorMessage!),
                                            backgroundColor: AppColors.statusDanger,
                                          ),
                                        );
                                      }
                                    },
                              child: auth.isLoading
                                  ? const SizedBox(
                                      height: 22,
                                      width: 22,
                                      child: CircularProgressIndicator(strokeWidth: 2.5, color: Colors.white),
                                    )
                                  : const Row(
                                      mainAxisAlignment: MainAxisAlignment.center,
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        Flexible(
                                          child: Text(
                                            'MASUK SEKARANG',
                                            style: TextStyle(fontSize: 14.5, fontWeight: FontWeight.bold, letterSpacing: 0.8),
                                            overflow: TextOverflow.ellipsis,
                                          ),
                                        ),
                                        SizedBox(width: 8),
                                        Icon(Icons.arrow_forward_rounded, size: 18),
                                      ],
                                    ),
                            ),
                          ),
                          const SizedBox(height: 14),

                          // Divider ATAU FIREBASE AUTH
                          Row(
                            children: [
                              Expanded(child: Divider(color: Colors.grey.withValues(alpha: 0.35))),
                              Padding(
                                padding: const EdgeInsets.symmetric(horizontal: 10),
                                child: Text(
                                  'ATAU FIREBASE AUTH',
                                  style: TextStyle(
                                    fontSize: 10.5,
                                    fontWeight: FontWeight.bold,
                                    letterSpacing: 0.8,
                                    color: isDark ? Colors.white60 : Colors.blueGrey.shade500,
                                  ),
                                ),
                              ),
                              Expanded(child: Divider(color: Colors.grey.withValues(alpha: 0.35))),
                            ],
                          ),
                          const SizedBox(height: 14),

                          // Google Sign-In Button
                          SizedBox(
                            height: 48,
                            child: OutlinedButton(
                              onPressed: auth.isLoading
                                  ? null
                                  : () async {
                                      final success = await auth.loginWithGoogle();
                                      if (!success && context.mounted && auth.errorMessage != null) {
                                        ScaffoldMessenger.of(context).showSnackBar(
                                          SnackBar(
                                            content: Text(auth.errorMessage!),
                                            backgroundColor: AppColors.statusDanger,
                                          ),
                                        );
                                      }
                                    },
                              style: OutlinedButton.styleFrom(
                                backgroundColor: isDark ? AppColors.cardDark : Colors.white,
                                side: BorderSide(
                                  color: isDark ? Colors.white24 : Colors.grey.shade300,
                                  width: 1.4,
                                ),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(14),
                                ),
                              ),
                              child: Row(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Container(
                                    width: 24,
                                    height: 24,
                                    alignment: Alignment.center,
                                    decoration: BoxDecoration(
                                      color: Colors.white,
                                      shape: BoxShape.circle,
                                      border: Border.all(color: Colors.grey.shade300),
                                    ),
                                    child: const Text(
                                      'G',
                                      style: TextStyle(
                                        color: Color(0xFFEA4335),
                                        fontWeight: FontWeight.w900,
                                        fontSize: 14,
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 10),
                                  Flexible(
                                    child: Text(
                                      'Masuk dengan Google',
                                      style: TextStyle(
                                        fontSize: 13.5,
                                        fontWeight: FontWeight.w700,
                                        color: isDark ? Colors.white : AppColors.navyDark,
                                      ),
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                          const SizedBox(height: 10),

                          // Register Account Link
                          Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Text(
                                'Belum punya akun?',
                                style: TextStyle(
                                  fontSize: 12.5,
                                  color: isDark ? Colors.white70 : Colors.blueGrey.shade700,
                                ),
                              ),
                              TextButton(
                                onPressed: auth.isLoading
                                    ? null
                                    : () {
                                        Navigator.push(
                                          context,
                                          MaterialPageRoute(
                                            builder: (_) => const RegisterScreen(),
                                          ),
                                        );
                                      },
                                child: const Text(
                                  'Daftar Akun Baru',
                                  style: TextStyle(
                                    fontSize: 12.5,
                                    fontWeight: FontWeight.bold,
                                    color: AppColors.orangePrimary,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 24),

                    // Quick Role Switcher for Testing Demo
                    Text(
                      'PILIH ROLE DEMO CEPAT (1-KLIK):',
                      style: TextStyle(
                        fontSize: 11,
                        letterSpacing: 1,
                        fontWeight: FontWeight.bold,
                        color: isDark ? Colors.white60 : Colors.blueGrey.shade600,
                      ),
                    ),
                    const SizedBox(height: 10),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      alignment: WrapAlignment.center,
                      children: [
                        _buildRoleChip('Admin', 'admin@siaset.com', Icons.shield_outlined),
                        _buildRoleChip('Kepala Kantor', 'kepala.bekasi@siaset.com', Icons.account_balance_outlined),
                        _buildRoleChip('Manajer', 'manajer.aset@siaset.com', Icons.assignment_ind_outlined),
                        _buildRoleChip('Staf Teknisi', 'staf.budi@siaset.com', Icons.handyman_outlined),
                      ],
                    ),
                    const SizedBox(height: 20),

                    // Server Configuration Link
                    TextButton.icon(
                      onPressed: _ubahServerUrl,
                      icon: const Icon(Icons.settings_ethernet, size: 16),
                      label: ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 220),
                        child: Text(
                          'Server: ${ApiEndpoints.baseUrl}',
                          style: const TextStyle(fontSize: 11.5),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildRoleChip(String label, String email, IconData icon) {
    return ActionChip(
      avatar: Icon(icon, size: 16, color: AppColors.orangePrimary),
      label: Text(label, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600)),
      onPressed: () => _pilihRoleDemo(email, label),
      backgroundColor: Theme.of(context).brightness == Brightness.dark
          ? AppColors.cardDark
          : Colors.white.withOpacity(0.9),
      elevation: 1,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
    );
  }
}
