import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import '../../core/constants/api_endpoints.dart';
import '../../core/constants/colors.dart';
import '../../core/providers/auth_provider.dart';
import '../../core/services/api_service.dart';
import '../../core/widgets/aset_foto.dart';
import '../../core/widgets/custom_badge.dart';
import '../../models/aset_model.dart';
import 'aset_detail_screen.dart';
import 'aset_form_screen.dart';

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
      final res = await _apiService.get(ApiEndpoints.aset, queryParams: {'per_page': 100});
      final List rawList = res['data'] is List ? res['data'] : (res['data']?['data'] ?? []);
      setState(() {
        _allAset = rawList.map((item) => AsetModel.fromJson(item)).toList();
        _filterAset();
        _isLoading = false;
      });
    } catch (e) {
      setState(() {
        _error = e.toString();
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
    final pengguna = context.watch<AuthProvider>().pengguna;
    final bolehTambah = (pengguna?.isAdmin ?? false) || (pengguna?.isManajer ?? false);

    return Scaffold(
      floatingActionButton: bolehTambah
          ? FloatingActionButton.extended(
              onPressed: () async {
                final tersimpan = await Navigator.push<bool>(
                  context,
                  MaterialPageRoute(builder: (_) => const AsetFormScreen()),
                );
                if (tersimpan == true) _loadAset();
              },
              backgroundColor: AppColors.orangePrimary,
              icon: const Icon(Icons.add_a_photo_outlined, color: Colors.white),
              label: const Text('Tambah Aset', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
            )
          : null,
      appBar: AppBar(
        title: const Text('Daftar Aset Terdaftar'),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            tooltip: 'Muat ulang',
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
                            child: GridView.builder(
                              padding: const EdgeInsets.fromLTRB(12, 6, 12, 88),
                              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                                crossAxisCount: 2,
                                mainAxisSpacing: 12,
                                crossAxisSpacing: 12,
                                childAspectRatio: 0.66,
                              ),
                              itemCount: _filteredAset.length,
                              itemBuilder: (context, index) => _buildAsetCard(_filteredAset[index], isDark),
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

  /// Kartu bergaya marketplace: foto di atas, info ringkas di bawah.
  Widget _buildAsetCard(AsetModel aset, bool isDark) {
    final isLeased = aset.jenisKepemilikan == 'sewa_vendor';

    return Material(
      color: isDark ? AppColors.cardDark : Colors.white,
      borderRadius: BorderRadius.circular(14),
      clipBehavior: Clip.antiAlias,
      elevation: 1.5,
      shadowColor: Colors.black26,
      child: InkWell(
        onTap: () {
          Navigator.push(
            context,
            MaterialPageRoute(builder: (context) => AsetDetailScreen(aset: aset)),
          ).then((_) => _loadAset());
        },
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Expanded(
              child: Stack(
                fit: StackFit.expand,
                children: [
                  Hero(
                    tag: 'aset-foto-${aset.id}',
                    child: AsetFoto(
                      fotoPath: aset.fotoAset,
                      kategori: aset.namaKategori,
                      borderRadius: BorderRadius.zero,
                      iconSize: 44,
                    ),
                  ),
                  Positioned(top: 8, right: 8, child: CustomBadge(text: aset.kondisi, type: BadgeType.kondisi)),
                  if (isLeased)
                    Positioned(
                      top: 8,
                      left: 8,
                      child: CustomBadge(
                        text: 'SEWA',
                        backgroundColor: AppColors.navyPrimary,
                        textColor: Colors.white,
                      ),
                    ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(10, 8, 10, 10),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    (aset.namaKategori ?? (isLeased ? 'Sewa Vendor' : 'Aset')).toUpperCase(),
                    style: const TextStyle(fontSize: 9.5, fontWeight: FontWeight.w700, color: AppColors.navyPrimary, letterSpacing: 0.4),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 2),
                  Text(
                    aset.namaAset,
                    style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13, height: 1.2),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 4),
                  Text(
                    isLeased
                        ? (aset.namaVendor ?? 'Sewa Vendor')
                        : _currencyFormatter.format(aset.nilaiPerolehan > 0 ? aset.nilaiPerolehan : aset.nilaiBukuSaatIni),
                    style: const TextStyle(fontSize: 13, fontWeight: FontWeight.bold, color: AppColors.orangePrimary),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 2),
                  Text(
                    aset.nomorIndex,
                    style: TextStyle(fontSize: 10, color: isDark ? Colors.white60 : Colors.blueGrey.shade500),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
