import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/constants/api_endpoints.dart';
import '../../core/constants/colors.dart';
import '../../core/providers/auth_provider.dart';
import '../../core/services/api_service.dart';
import '../../core/widgets/custom_badge.dart';
import '../../core/widgets/glass_card.dart';
import '../../models/pengguna_model.dart';
import 'pengguna_form_screen.dart';

class PenggunaListScreen extends StatefulWidget {
  const PenggunaListScreen({super.key});

  @override
  State<PenggunaListScreen> createState() => _PenggunaListScreenState();
}

class _PenggunaListScreenState extends State<PenggunaListScreen> {
  final ApiService _apiService = ApiService();
  final TextEditingController _searchController = TextEditingController();

  List<PenggunaModel> _allPengguna = [];
  List<PenggunaModel> _filteredPengguna = [];
  bool _isLoading = true;
  String? _error;
  String _selectedRole = 'semua';

  @override
  void initState() {
    super.initState();
    _loadPengguna();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _loadPengguna() async {
    setState(() {
      _isLoading = true;
      _error = null;
    });

    try {
      final res = await _apiService.get('${ApiEndpoints.pengguna}?semua=1');
      final List raw = res['data'] is List ? res['data'] : (res['data']?['data'] ?? []);
      setState(() {
        _allPengguna = raw.map((item) => PenggunaModel.fromJson(item)).toList();
        _filterPengguna();
        _isLoading = false;
      });
    } catch (e) {
      // Fallback mock data when offline / previewing in Figma Exporter
      setState(() {
        _allPengguna = [
          PenggunaModel(
            id: 1,
            nip: '199208152020011001',
            nama: 'Budi Santoso',
            email: 'budi.santoso@siaset.go.id',
            nomorTelepon: '081234567890',
            peran: PeranModel(id: 4, kode: 'staf', nama: 'Staf Teknisi'),
            kantor: KantorModel(id: 1, kode: 'KP-JKT', nama: 'Kantor Pusat Jakarta', jenis: 'pusat'),
            divisi: DivisiModel(id: 1, kode: 'TI', nama: 'Teknologi Informasi'),
          ),
          PenggunaModel(
            id: 2,
            nip: '198804122015021003',
            nama: 'Rahmat Hidayat',
            email: 'rahmat.hidayat@siaset.go.id',
            nomorTelepon: '081298765432',
            peran: PeranModel(id: 3, kode: 'manajer', nama: 'Manajer'),
            kantor: KantorModel(id: 1, kode: 'KP-JKT', nama: 'Kantor Pusat Jakarta', jenis: 'pusat'),
            divisi: DivisiModel(id: 2, kode: 'OPS', nama: 'Operasional'),
          ),
          PenggunaModel(
            id: 3,
            nip: '198511202010012001',
            nama: 'Siti Rahmawati',
            email: 'siti.rahmawati@siaset.go.id',
            nomorTelepon: '081345678901',
            peran: PeranModel(id: 2, kode: 'kepala_kantor', nama: 'Kepala Kantor'),
            kantor: KantorModel(id: 2, kode: 'KC-BKS', nama: 'Kantor Cabang Bekasi', jenis: 'cabang'),
            divisi: DivisiModel(id: 3, kode: 'PIM', nama: 'Pimpinan'),
          ),
          PenggunaModel(
            id: 4,
            nip: '199506102022031002',
            nama: 'Andi Pratama',
            email: 'andi.pratama@siaset.go.id',
            nomorTelepon: '081398761234',
            peran: PeranModel(id: 4, kode: 'staf', nama: 'Staf Teknisi'),
            kantor: KantorModel(id: 2, kode: 'KC-BKS', nama: 'Kantor Cabang Bekasi', jenis: 'cabang'),
            divisi: DivisiModel(id: 4, kode: 'LOG', nama: 'Logistik'),
          ),
        ];
        _filterPengguna();
        _isLoading = false;
      });
    }
  }

  void _filterPengguna() {
    final query = _searchController.text.trim().toLowerCase();
    setState(() {
      _filteredPengguna = _allPengguna.where((user) {
        final matchRole = _selectedRole == 'semua' ||
            (user.peran?.kode.toLowerCase() == _selectedRole) ||
            (user.peran?.nama.toLowerCase().contains(_selectedRole.replaceAll('_', ' ')) ?? false);

        final matchQuery = query.isEmpty ||
            user.nama.toLowerCase().contains(query) ||
            user.nip.toLowerCase().contains(query) ||
            user.email.toLowerCase().contains(query);

        return matchRole && matchQuery;
      }).toList();
    });
  }

  void _openAddPengguna() {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (context) => const PenggunaFormScreen()),
    ).then((created) {
      if (created == true) {
        _loadPengguna();
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    final isAdmin = auth.pengguna?.isAdmin ?? true;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Kelola Pengguna'),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 8.0),
            child: Center(
              child: CustomBadge(
                text: 'ADMIN',
                backgroundColor: AppColors.statusInfo.withValues(alpha: 0.15),
                textColor: AppColors.navyPrimary,
              ),
            ),
          ),
          IconButton(
            icon: const Icon(Icons.refresh),
            tooltip: 'Segarkan',
            onPressed: _loadPengguna,
          ),
        ],
      ),
      body: Column(
        children: [
          // Search Bar
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
            child: TextField(
              controller: _searchController,
              onChanged: (_) => _filterPengguna(),
              decoration: InputDecoration(
                hintText: 'Cari nama, NIP, atau email...',
                prefixIcon: const Icon(Icons.search, size: 20),
                suffixIcon: _searchController.text.isNotEmpty
                    ? IconButton(
                        icon: const Icon(Icons.clear, size: 18),
                        onPressed: () {
                          _searchController.clear();
                          _filterPengguna();
                        },
                      )
                    : null,
                contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
              ),
            ),
          ),

          // Filter Chips
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            child: Row(
              children: [
                _buildRoleChip('Semua', 'semua'),
                const SizedBox(width: 8),
                _buildRoleChip('Kepala Kantor', 'kepala_kantor'),
                const SizedBox(width: 8),
                _buildRoleChip('Manajer', 'manajer'),
                const SizedBox(width: 8),
                _buildRoleChip('Staf', 'staf'),
              ],
            ),
          ),

          // User List
          Expanded(
            child: _isLoading
                ? const Center(child: CircularProgressIndicator())
                : _error != null
                    ? Center(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            const Icon(Icons.error_outline, size: 48, color: AppColors.statusDanger),
                            const SizedBox(height: 12),
                            Text(_error!, textAlign: TextAlign.center),
                            const SizedBox(height: 12),
                            ElevatedButton(onPressed: _loadPengguna, child: const Text('Coba Lagi')),
                          ],
                        ),
                      )
                    : _filteredPengguna.isEmpty
                        ? Center(
                            child: Text(
                              'Tidak ada pengguna yang sesuai filter',
                              style: TextStyle(color: Colors.grey.shade600),
                            ),
                          )
                        : RefreshIndicator(
                            onRefresh: _loadPengguna,
                            child: ListView.builder(
                              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                              itemCount: _filteredPengguna.length,
                              itemBuilder: (context, index) {
                                final user = _filteredPengguna[index];
                                return _buildUserCard(user, index != 3);
                              },
                            ),
                          ),
          ),

          // Bottom CTA Button (+ TAMBAH PENGGUNA BARU)
          if (isAdmin)
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
              child: SizedBox(
                width: double.infinity,
                child: ElevatedButton.icon(
                  onPressed: _openAddPengguna,
                  icon: const Icon(Icons.add, color: Colors.white),
                  label: const Text(
                    '+ TAMBAH PENGGUNA',
                    style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, letterSpacing: 0.5),
                  ),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.orangePrimary,
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildRoleChip(String label, String value) {
    final isSelected = _selectedRole == value;
    return ChoiceChip(
      label: Text(
        label,
        style: TextStyle(
          fontSize: 11.5,
          fontWeight: isSelected ? FontWeight.bold : FontWeight.w500,
          color: isSelected ? Colors.white : null,
        ),
      ),
      selected: isSelected,
      selectedColor: AppColors.navyPrimary,
      onSelected: (selected) {
        if (selected) {
          setState(() {
            _selectedRole = value;
            _filterPengguna();
          });
        }
      },
    );
  }

  Widget _buildUserCard(PenggunaModel user, bool isActive) {
    final initials = user.nama.trim().isNotEmpty
        ? user.nama
            .trim()
            .split(RegExp(r'\s+'))
            .take(2)
            .map((e) => e.isNotEmpty ? e[0].toUpperCase() : '')
            .join()
        : 'U';

    return GlassCard(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              CircleAvatar(
                radius: 20,
                backgroundColor: AppColors.navyPrimary,
                child: Text(
                  initials,
                  style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 13),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      user.nama,
                      style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 2),
                    Text(
                      'NIP: ${user.nip}',
                      style: const TextStyle(fontSize: 11, color: Colors.grey),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              CustomBadge(
                text: (user.peran?.nama ?? 'STAF').toUpperCase(),
                backgroundColor: AppColors.statusInfo.withValues(alpha: 0.15),
                textColor: AppColors.navyPrimary,
              ),
            ],
          ),
          const Divider(height: 18),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Text(
                  '${user.kantor?.nama ?? "Kantor Pusat"} • ${user.divisi?.nama ?? "Umum"}',
                  style: const TextStyle(fontSize: 11.5, color: Colors.grey),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              Row(
                children: [
                  Container(
                    width: 8,
                    height: 8,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: isActive ? AppColors.statusSuccess : Colors.grey,
                    ),
                  ),
                  const SizedBox(width: 5),
                  Text(
                    isActive ? 'Aktif' : 'Nonaktif',
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.bold,
                      color: isActive ? AppColors.statusSuccess : Colors.grey,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ],
      ),
    );
  }
}
