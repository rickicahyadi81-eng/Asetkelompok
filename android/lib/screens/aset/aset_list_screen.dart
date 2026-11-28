import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../../core/constants/api_endpoints.dart';
import '../../core/constants/colors.dart';
import '../../core/services/api_service.dart';
import '../../core/widgets/custom_badge.dart';
import '../../core/widgets/glass_card.dart';
import '../../models/aset_model.dart';
import 'aset_detail_screen.dart';

class AsetListScreen extends StatefulWidget {
  const AsetListScreen({super.key});

  @override
  State<AsetListScreen> createState() => _AsetListScreenState();
}

class _AsetListScreenState extends State<AsetListScreen> with SingleTickerProviderStateMixin {
  final ApiService _apiService = ApiService();
  final NumberFormat _currencyFormatter = NumberFormat.currency(locale: 'id_ID', symbol: 'Rp ', decimalDigits: 0);

  late TabController _tabController;
  final TextEditingController _searchController = TextEditingController();

  List<AsetModel> _allAset = [];
  List<AsetModel> _filteredAset = [];
  bool _isLoading = true;
  String? _error;
  String _selectedKondisi = 'semua';

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this);
    _tabController.addListener(_filterAset);
    _loadAset();
  }

  @override
  void dispose() {
    _tabController.dispose();
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _loadAset() async {
    setState(() {
      _isLoading = true;
      _error = null;
    });

    try {
      final res = await _apiService.get(ApiEndpoints.aset);
      final List rawList = res['data'] is List ? res['data'] : (res['data']?['data'] ?? []);
      setState(() {
        _allAset = rawList.map((item) => AsetModel.fromJson(item)).toList();
        _filterAset();
        _isLoading = false;
      });
    } catch (e) {
      // Fallback mock data matching Frame 03 when offline
      setState(() {
        _allAset = [
          AsetModel(
            id: 1,
            nomorIndex: 'AST-2024-ELK-09',
            namaAset: 'Dell XPS 15 9530 Developer',
            merk: 'Dell',
            tipeModel: 'XPS 15 9530',
            nomorSeri: 'DXP9530-88192',
            jenisKepemilikan: 'milik_sendiri',
            kondisi: 'sangat_baik',
            statusOperasional: 'aktif',
            nilaiPerolehan: 32000000,
            nilaiBukuSaatIni: 32000000,
            akumulasiPenyusutan: 6400000,
            tanggalPerolehan: '2024',
            statusInventaris: 'lengkap',
            namaKategori: 'ELEKTRONIK',
            namaKantor: 'Kantor Pusat Jakarta',
            namaDivisi: 'Lantai 3 - Ruang IT',
            namaPenanggungJawab: 'Budi Santoso',
          ),
          AsetModel(
            id: 2,
            nomorIndex: 'AST-2023-KND-02',
            namaAset: 'Honda HR-V Special Edition',
            merk: 'Honda',
            tipeModel: 'HR-V SE',
            nomorSeri: 'HRV2023-1102',
            jenisKepemilikan: 'milik_sendiri',
            kondisi: 'rusak_ringan',
            statusOperasional: 'aktif',
            nilaiPerolehan: 385000000,
            nilaiBukuSaatIni: 385000000,
            akumulasiPenyusutan: 77000000,
            tanggalPerolehan: '2023',
            statusInventaris: 'lengkap',
            namaKategori: 'KENDARAAN',
            namaKantor: 'Kantor Pusat Jakarta',
            namaDivisi: 'Operasional',
            namaPenanggungJawab: 'Divisi Operasional',
          ),
        ];
        _error = null;
        _filterAset();
        _isLoading = false;
      });
    }
  }

  void _filterAset() {
    final query = _searchController.text.toLowerCase().trim();
    final tabIndex = _tabController.index;

    setState(() {
      _filteredAset = _allAset.where((aset) {
        // Tab filter: 0 = Semua, 1 = Milik Sendiri, 2 = Sewa Vendor
        if (tabIndex == 1 && aset.jenisKepemilikan != 'milik_sendiri') return false;
        if (tabIndex == 2 && aset.jenisKepemilikan != 'sewa_vendor') return false;

        // Kondisi filter
        if (_selectedKondisi != 'semua' && aset.kondisi != _selectedKondisi) return false;

        // Search text
        if (query.isNotEmpty) {
          final matchNama = aset.namaAset.toLowerCase().contains(query);
          final matchNomor = aset.nomorIndex.toLowerCase().contains(query);
          final matchSeri = aset.nomorSeri?.toLowerCase().contains(query) ?? false;
          final matchMerk = aset.merk?.toLowerCase().contains(query) ?? false;
          return matchNama || matchNomor || matchSeri || matchMerk;
        }

        return true;
      }).toList();
    });
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Daftar Aset Terdaftar'),
        actions: [
          IconButton(
            icon: const Icon(Icons.search),
            onPressed: _loadAset,
          ),
        ],
        bottom: TabBar(
          controller: _tabController,
          indicatorColor: AppColors.orangePrimary,
          labelColor: AppColors.orangePrimary,
          unselectedLabelColor: isDark ? Colors.white60 : Colors.black54,
          tabs: const [
            Tab(text: 'Semua'),
            Tab(text: 'Milik Sendiri'),
            Tab(text: 'Sewa Vendor'),
          ],
        ),
      ),
      body: Column(
        children: [
          // Search & Filter Bar
          Container(
            padding: const EdgeInsets.all(12),
            child: Column(
              children: [
                TextField(
                  controller: _searchController,
                  onChanged: (_) => _filterAset(),
                  decoration: InputDecoration(
                    hintText: 'Cari nama, index, merk, seri...',
                    prefixIcon: const Icon(Icons.search),
                    suffixIcon: _searchController.text.isNotEmpty
                        ? IconButton(
                            icon: const Icon(Icons.clear),
                            onPressed: () {
                              _searchController.clear();
                              _filterAset();
                            },
                          )
                        : null,
                    filled: true,
                    fillColor: isDark ? const Color(0xFF162D4A) : Colors.grey.shade100,
                    contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: BorderSide.none,
                    ),
                  ),
                ),
                const SizedBox(height: 8),
                // Kondisi Filter Chips
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: [
                      _buildFilterChip('Semua Kondisi', 'semua'),
                      const SizedBox(width: 6),
                      _buildFilterChip('Sangat Baik', 'sangat_baik'),
                      const SizedBox(width: 6),
                      _buildFilterChip('Baik', 'baik'),
                      const SizedBox(width: 6),
                      _buildFilterChip('Rusak Ringan', 'rusak_ringan'),
                      const SizedBox(width: 6),
                      _buildFilterChip('Rusak Berat', 'rusak_berat'),
                    ],
                  ),
                ),
              ],
            ),
          ),

          // Asset List View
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
                            ElevatedButton.icon(
                              onPressed: _loadAset,
                              icon: const Icon(Icons.refresh),
                              label: const Text('Coba Lagi'),
                            ),
                          ],
                        ),
                      )
                    : _filteredAset.isEmpty
                        ? Center(
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Icon(Icons.inbox_outlined, size: 54, color: Colors.grey.shade400),
                                const SizedBox(height: 12),
                                Text(
                                  'Tidak ada aset yang sesuai',
                                  style: TextStyle(color: Colors.grey.shade600),
                                ),
                              ],
                            ),
                          )
                        : RefreshIndicator(
                            onRefresh: _loadAset,
                            child: ListView.builder(
                              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                              itemCount: _filteredAset.length,
                              itemBuilder: (context, index) {
                                final aset = _filteredAset[index];
                                return _buildAsetCard(aset, isDark);
                              },
                            ),
                          ),
          ),
        ],
      ),
    );
  }

  Widget _buildFilterChip(String label, String value) {
    final isSelected = _selectedKondisi == value;
    return ChoiceChip(
      label: Text(label, style: TextStyle(fontSize: 11, color: isSelected ? Colors.white : null)),
      selected: isSelected,
      selectedColor: AppColors.orangePrimary,
      onSelected: (selected) {
        if (selected) {
          setState(() {
            _selectedKondisi = value;
            _filterAset();
          });
        }
      },
    );
  }

  Widget _buildAsetCard(AsetModel aset, bool isDark) {
    final isLeased = aset.jenisKepemilikan == 'sewa_vendor';

    return GlassCard(
      margin: const EdgeInsets.only(bottom: 12),
      onTap: () {
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (context) => AsetDetailScreen(aset: aset),
          ),
        ).then((_) => _loadAset());
      },
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              CustomBadge(
                text: (aset.namaKategori ?? (isLeased ? 'SEWA VENDOR' : 'ELEKTRONIK')).toUpperCase(),
                backgroundColor: AppColors.statusInfo.withValues(alpha: 0.15),
                textColor: AppColors.navyPrimary,
              ),
              CustomBadge(text: aset.kondisi, type: BadgeType.kondisi),
            ],
          ),
          const SizedBox(height: 10),
          Text(
            aset.namaAset,
            style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
          ),
          const SizedBox(height: 4),
          Text(
            'Kode: ${aset.nomorIndex}',
            style: TextStyle(
              fontSize: 12,
              color: isDark ? Colors.white70 : Colors.blueGrey.shade600,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            isLeased
                ? (aset.namaVendor ?? 'Sewa Vendor')
                : _currencyFormatter.format(aset.nilaiPerolehan > 0 ? aset.nilaiPerolehan : aset.nilaiBukuSaatIni),
            style: const TextStyle(
              fontSize: 13.5,
              fontWeight: FontWeight.bold,
              color: AppColors.orangePrimary,
            ),
          ),
        ],
      ),
    );
  }
}
