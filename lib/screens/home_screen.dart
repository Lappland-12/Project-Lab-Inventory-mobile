import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../models/item_model.dart';
import '../services/inventory_service.dart';
import 'form_item_screen.dart';
import '../main.dart'; // Import untuk akses themeNotifier

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final InventoryService _service = InventoryService();
  List<InventoryItem> _allItems = [];
  List<InventoryItem> _filteredItems = [];
  bool _isLoading = true;
  
  // State Filter & Sort
  String _searchQuery = "";
  String _filterStatus = "Semua"; 
  String _sortOption = "Terbaru";
  
  // FITUR 5: Variable Filter Kategori
  String _filterCategory = "Semua"; 
  List<String> _availableCategories = ["Semua"]; // Akan diisi otomatis dari data

  final TextEditingController _searchController = TextEditingController();

  @override
  void initState() {
    super.initState();
    _loadData();
    _searchController.addListener(() {
      setState(() {
        _searchQuery = _searchController.text;
        _applyFilterAndSort();
      });
    });
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _loadData() async {
    if (_allItems.isEmpty) setState(() => _isLoading = true); 
    
    try {
      final items = await _service.getAllItems();
      if (!mounted) return;
      
      // FITUR 5: Ambil Kategori Unik dari Data
      Set<String> categories = {"Semua"};
      for (var item in items) {
        categories.add(item.category);
      }

      setState(() {
        _allItems = items;
        _availableCategories = categories.toList(); // Update dropdown list
        _applyFilterAndSort(); 
        _isLoading = false;
      });
    } catch (e) {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  void _applyFilterAndSort() {
    List<InventoryItem> tempItems = _allItems;

    // Filter Status (Kondisi)
    if (_filterStatus != "Semua") {
      tempItems = tempItems.where((i) => i.condition == _filterStatus).toList();
    }

    // FITUR 5: Logika Filter Kategori
    if (_filterCategory != "Semua") {
      tempItems = tempItems.where((i) => i.category == _filterCategory).toList();
    }

    // Search
    if (_searchQuery.isNotEmpty) {
      tempItems = tempItems.where((item) {
        return item.itemName.toLowerCase().contains(_searchQuery.toLowerCase()) ||
               item.serialNumber.toLowerCase().contains(_searchQuery.toLowerCase());
      }).toList();
    }

    // Sort
    if (_sortOption == "Terbaru") {
      tempItems.sort((a, b) => b.dateAdded.compareTo(a.dateAdded));
    } else if (_sortOption == "A-Z") {
      tempItems.sort((a, b) => a.itemName.toLowerCase().compareTo(b.itemName.toLowerCase()));
    } else if (_sortOption == "Z-A") {
      tempItems.sort((a, b) => b.itemName.toLowerCase().compareTo(a.itemName.toLowerCase()));
    }

    _filteredItems = tempItems;
  }

  // --- FITUR 3: SMART DASHBOARD WIDGET ---
  Widget _buildSmartDashboard() {
    // Hitung Statistik
    int totalItems = _allItems.length;
    Map<String, int> categoryDistribution = {};
    
    for (var item in _allItems) {
      categoryDistribution[item.category] = (categoryDistribution[item.category] ?? 0) + 1;
    }

    // Urutkan kategori terbanyak untuk ditampilkan
    var sortedCategories = categoryDistribution.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: Theme.of(context).primaryColor, // Warna menyesuaikan tema (Teal di Light, Dark Grey di Dark)
        borderRadius: const BorderRadius.only(bottomLeft: Radius.circular(30), bottomRight: Radius.circular(30)),
        boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.2), blurRadius: 10, offset: const Offset(0, 5))],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text("Ringkasan Aset", style: TextStyle(color: Colors.white70, fontSize: 14)),
          const SizedBox(height: 5),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text("$totalItems Unit", style: const TextStyle(color: Colors.white, fontSize: 32, fontWeight: FontWeight.bold)),
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(color: Colors.white.withOpacity(0.2), borderRadius: BorderRadius.circular(12)),
                child: const Icon(Icons.analytics, color: Colors.white),
              )
            ],
          ),
          const SizedBox(height: 20),
          const Text("Distribusi Kategori Terbanyak", style: TextStyle(color: Colors.white70, fontSize: 12)),
          const SizedBox(height: 10),
          
          // Visualisasi Bar Sederhana untuk Distribusi
          if (totalItems > 0)
            Column(
              children: sortedCategories.take(3).map((entry) {
                double percentage = entry.value / totalItems;
                return Padding(
                  padding: const EdgeInsets.only(bottom: 8.0),
                  child: Row(
                    children: [
                      SizedBox(
                        width: 80, 
                        child: Text(entry.key, style: const TextStyle(color: Colors.white, fontSize: 12), overflow: TextOverflow.ellipsis)
                      ),
                      Expanded(
                        child: Stack(
                          children: [
                            Container(height: 8, decoration: BoxDecoration(color: Colors.white12, borderRadius: BorderRadius.circular(4))),
                            FractionallySizedBox(
                              widthFactor: percentage,
                              child: Container(height: 8, decoration: BoxDecoration(color: Colors.tealAccent, borderRadius: BorderRadius.circular(4))),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 8),
                      Text("${entry.value}", style: const TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.bold)),
                    ],
                  ),
                );
              }).toList(),
            )
          else 
            const Text("Belum ada data.", style: TextStyle(color: Colors.white54, fontStyle: FontStyle.italic)),
        ],
      ),
    );
  }

  void _exportData() {
    if (_allItems.isEmpty) return;
    String csvData = "Nama,Serial,Kategori,Lokasi,Kondisi,Stok,Tanggal,Deskripsi\n";
    for (var item in _allItems) {
      csvData += "${item.itemName},${item.serialNumber},${item.category},${item.location},${item.condition},${item.quantity},${item.dateAdded},${item.description}\n";
    }
    Clipboard.setData(ClipboardData(text: csvData));
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Data disalin ke Clipboard!'), backgroundColor: Colors.teal, behavior: SnackBarBehavior.floating),
    );
  }

  void _navigateToAddOrEdit({InventoryItem? item}) async {
    await Navigator.push(
      context,
      MaterialPageRoute(builder: (context) => FormItemScreen(item: item)),
    );
    _loadData(); 
  }

  // --- SHEET DETAIL (Tidak berubah drastis, hanya perbaikan UI minor) ---
  void _showDetailSheet(InventoryItem item) {
    Color statusColor = item.condition == 'Good' ? Colors.green : item.condition == 'Broken' ? Colors.redAccent : Colors.orange;
    
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => DraggableScrollableSheet(
        initialChildSize: 0.65,
        minChildSize: 0.5,
        maxChildSize: 0.95,
        builder: (_, controller) => Container(
          decoration: BoxDecoration(
            color: Theme.of(context).cardColor, // Adaptif Dark Mode
            borderRadius: const BorderRadius.vertical(top: Radius.circular(25)),
          ),
          child: ListView(
            controller: controller,
            padding: const EdgeInsets.fromLTRB(24, 10, 24, 24),
            children: [
              Center(child: Container(width: 40, height: 5, decoration: BoxDecoration(color: Colors.grey[300], borderRadius: BorderRadius.circular(10)))),
              const SizedBox(height: 25),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                    decoration: BoxDecoration(color: statusColor.withOpacity(0.1), borderRadius: BorderRadius.circular(8)),
                    child: Text(item.condition.toUpperCase(), style: TextStyle(color: statusColor, fontWeight: FontWeight.bold, letterSpacing: 1)),
                  ),
                  Text("Stok: ${item.quantity}", style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                ],
              ),
              const SizedBox(height: 16),
              Text(item.itemName, style: TextStyle(fontSize: 28, fontWeight: FontWeight.bold, color: Theme.of(context).colorScheme.primary)),
              const SizedBox(height: 8),
              Row(children: [
                const Icon(Icons.qr_code, size: 16, color: Colors.grey), const SizedBox(width: 5), Text(item.serialNumber, style: const TextStyle(color: Colors.grey)),
                const SizedBox(width: 15),
                const Icon(Icons.category_outlined, size: 16, color: Colors.grey), const SizedBox(width: 5), Text(item.category, style: const TextStyle(color: Colors.grey)),
              ]),
              const Divider(height: 30),
              _buildDetailRow(Icons.place, "Lokasi", item.location),
              const SizedBox(height: 15),
              _buildDetailRow(Icons.calendar_month, "Diinput pada", item.dateAdded.substring(0, 10)),
              const SizedBox(height: 20),
              const Text("Deskripsi", style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
              const SizedBox(height: 8),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Theme.of(context).brightness == Brightness.dark ? Colors.grey[800] : Colors.grey[50], 
                  borderRadius: BorderRadius.circular(12), border: Border.all(color: Colors.grey.withOpacity(0.3))),
                child: Text(item.description.isEmpty || item.description == '-' ? "Tidak ada deskripsi." : item.description, style: TextStyle(color: Theme.of(context).textTheme.bodyMedium?.color, height: 1.5)),
              ),
              const SizedBox(height: 30),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: () { Navigator.pop(context); _confirmDelete(item); }, 
                      icon: const Icon(Icons.delete_outline, color: Colors.redAccent),
                      label: const Text("Hapus", style: TextStyle(color: Colors.redAccent)),
                      style: OutlinedButton.styleFrom(padding: const EdgeInsets.symmetric(vertical: 16), side: const BorderSide(color: Colors.redAccent)),
                    ),
                  ),
                  const SizedBox(width: 15),
                  Expanded(
                    child: ElevatedButton.icon(
                      onPressed: () { Navigator.pop(context); _navigateToAddOrEdit(item: item); },
                      icon: const Icon(Icons.edit_outlined),
                      label: const Text("Edit"),
                      style: ElevatedButton.styleFrom(padding: const EdgeInsets.symmetric(vertical: 16)),
                    ),
                  ),
                ],
              )
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildDetailRow(IconData icon, String label, String value) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, color: Theme.of(context).primaryColor, size: 20),
        const SizedBox(width: 12),
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(label, style: TextStyle(color: Colors.grey[500], fontSize: 12)),
            Text(value, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w500)),
          ],
        )
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Row(mainAxisSize: MainAxisSize.min, children: [Icon(Icons.inventory_2_outlined), SizedBox(width: 8), Text('Lab Inventory Pro')]),
        actions: [
          // FITUR 2: TOMBOL GANTI TEMA (DARK MODE TOGGLE)
          IconButton(
            icon: Icon(themeNotifier.value == ThemeMode.light ? Icons.dark_mode : Icons.light_mode),
            tooltip: 'Ganti Tema',
            onPressed: () {
              themeNotifier.value = themeNotifier.value == ThemeMode.light ? ThemeMode.dark : ThemeMode.light;
            },
          ),
          PopupMenuButton<String>(
            onSelected: (value) {
              if (value == 'export') _exportData();
              else { setState(() { _sortOption = value; _applyFilterAndSort(); }); }
            },
            itemBuilder: (context) => [
              const PopupMenuItem(enabled: false, child: Text('URUTKAN:', style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold))),
              const PopupMenuItem(value: 'Terbaru', child: Text('Terbaru')),
              const PopupMenuItem(value: 'A-Z', child: Text('Nama (A-Z)')),
              const PopupMenuItem(value: 'Z-A', child: Text('Nama (Z-A)')),
              const PopupMenuDivider(),
              const PopupMenuItem(value: 'export', child: Row(children: [Icon(Icons.copy, size: 18, color: Colors.teal), SizedBox(width: 8), Text('Salin CSV')])),
            ],
          ),
        ],
      ),
      body: Column(
        children: [
          // FITUR 3: Dashboard Baru
          _buildSmartDashboard(),
          
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            // Hapus warna background agar transparan mengikuti tema
            child: Column(
              children: [
                TextField(
                  controller: _searchController,
                  decoration: InputDecoration(
                    hintText: 'Cari nama, serial, lokasi...',
                    prefixIcon: const Icon(Icons.search),
                    contentPadding: const EdgeInsets.symmetric(horizontal: 16),
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(30), borderSide: BorderSide.none),
                    suffixIcon: _searchQuery.isNotEmpty ? IconButton(icon: const Icon(Icons.clear), onPressed: () => _searchController.clear()) : null,
                  ),
                ),
                const SizedBox(height: 10),
                
                // AREA FILTER (FITUR 5)
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: [
                      // Chip Filter Status (Kondisi)
                      _buildFilterChip("Semua", Colors.teal, isCategory: false),
                      const SizedBox(width: 8),
                      _buildFilterChip("Good", Colors.green, isCategory: false),
                      const SizedBox(width: 8),
                      _buildFilterChip("Broken", Colors.redAccent, isCategory: false),
                      const SizedBox(width: 8),
                      _buildFilterChip("Maintenance", Colors.orange, isCategory: false),
                      
                      const SizedBox(width: 16),
                      Container(height: 30, width: 1, color: Colors.grey[300]), // Divider vertikal
                      const SizedBox(width: 16),
                      
                      const Text("Kategori: ", style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: Colors.grey)),
                      const SizedBox(width: 8),
                      // Dropdown Filter Kategori (FITUR 5)
                      DropdownButton<String>(
                        value: _availableCategories.contains(_filterCategory) ? _filterCategory : "Semua",
                        underline: Container(), // Hilangkan garis bawah default
                        icon: const Icon(Icons.arrow_drop_down, color: Colors.teal),
                        style: TextStyle(color: Theme.of(context).textTheme.bodyMedium?.color, fontWeight: FontWeight.bold),
                        dropdownColor: Theme.of(context).cardColor,
                        onChanged: (String? newValue) {
                          setState(() {
                            _filterCategory = newValue!;
                            _applyFilterAndSort();
                          });
                        },
                        items: _availableCategories.map<DropdownMenuItem<String>>((String value) {
                          return DropdownMenuItem<String>(
                            value: value,
                            child: Text(value),
                          );
                        }).toList(),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),

          Expanded(
            child: _isLoading
                ? const Center(child: CircularProgressIndicator())
                : _filteredItems.isEmpty
                    ? _buildEmptyState()
                    : ListView.separated(
                        key: ValueKey(_filteredItems.length), 
                        padding: const EdgeInsets.fromLTRB(16, 16, 16, 80),
                        itemCount: _filteredItems.length,
                        separatorBuilder: (context, index) => const SizedBox(height: 12),
                        itemBuilder: (context, index) {
                          final item = _filteredItems[index];
                          return _buildAnimatedItem(
                            index, 
                            Dismissible(
                              key: ValueKey(item.id),
                              background: _buildSwipeAction(Colors.teal, Icons.edit, Alignment.centerLeft),
                              secondaryBackground: _buildSwipeAction(Colors.redAccent, Icons.delete, Alignment.centerRight),
                              confirmDismiss: (direction) async {
                                if (direction == DismissDirection.endToStart) {
                                  _confirmDelete(item);
                                  return false; 
                                } else {
                                  _navigateToAddOrEdit(item: item);
                                  return false;
                                }
                              },
                              child: _buildModernItemCard(item),
                            )
                          );
                        },
                      ),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _navigateToAddOrEdit(),
        label: const Text('Tambah'),
        icon: const Icon(Icons.add),
        backgroundColor: Colors.teal,
        foregroundColor: Colors.white,
      ),
    );
  }

  // Helper Widget Filter Chip
  Widget _buildFilterChip(String label, Color color, {required bool isCategory}) {
    // Tentukan apakah chip ini sedang dipilih
    bool isSelected = isCategory ? (_filterCategory == label) : (_filterStatus == label);
    
    return FilterChip(
      label: Text(label),
      selected: isSelected,
      onSelected: (bool selected) { 
        setState(() { 
          if (isCategory) {
             // Logic untuk kategori sudah dipindah ke dropdown, tapi jika ingin pakai chip bisa disini
          } else {
            _filterStatus = label; 
          }
          _applyFilterAndSort(); 
        }); 
      },
      backgroundColor: Theme.of(context).brightness == Brightness.dark ? Colors.grey[800] : Colors.white,
      selectedColor: color.withOpacity(0.2),
      checkmarkColor: color,
      labelStyle: TextStyle(
        color: isSelected ? color : Colors.grey[600], 
        fontWeight: isSelected ? FontWeight.bold : FontWeight.normal
      ),
      side: BorderSide(color: isSelected ? color : Colors.grey.withOpacity(0.3)),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
    );
  }

  // ... (Sisa fungsi animasi, swipe action, empty state, item card, dan confirm delete tetap sama seperti kode Anda sebelumnya, namun pastikan menggunakan Theme.of(context) untuk warna teks agar support Dark Mode) ...
  
  // Widget Animasi Item
  Widget _buildAnimatedItem(int index, Widget child) {
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: const Duration(milliseconds: 500),
      curve: Curves.easeOutQuart,
      builder: (context, value, _) {
        double start = (index * 0.1).clamp(0.0, 1.0); 
        double adjustedValue = (value - start) / (1.0 - start); 
        if (adjustedValue < 0) adjustedValue = 0;
        return Transform.translate(
          offset: Offset(0, 50 * (1 - adjustedValue)), 
          child: Opacity(opacity: adjustedValue, child: child),
        );
      },
    );
  }

  Widget _buildSwipeAction(Color color, IconData icon, Alignment alignment) {
    return Container(
      decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(16)),
      alignment: alignment,
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: Icon(icon, color: Colors.white, size: 30),
    );
  }

  Widget _buildEmptyState() {
    return Center(child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [Icon(Icons.filter_list_off, size: 80, color: Colors.grey.shade300), const SizedBox(height: 16), Text("Data tidak ditemukan", style: TextStyle(fontSize: 18, color: Colors.grey[600]))]));
  }

  Widget _buildModernItemCard(InventoryItem item) {
    Color statusColor = item.condition == 'Good' ? Colors.green : item.condition == 'Broken' ? Colors.redAccent : Colors.orange;

    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () => _showDetailSheet(item),
        child: IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Hero(tag: 'status_strip_${item.id}', child: Container(width: 6, color: statusColor)),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.all(14),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Expanded(child: Text(item.itemName, style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Theme.of(context).textTheme.bodyLarge?.color), maxLines: 1)),
                          Container(padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2), decoration: BoxDecoration(color: Theme.of(context).brightness == Brightness.dark ? Colors.grey[700] : Colors.grey[100], borderRadius: BorderRadius.circular(4)), child: Text(item.category, style: TextStyle(fontSize: 10, color: Theme.of(context).brightness == Brightness.dark ? Colors.white70 : Colors.grey[800]))),
                        ],
                      ),
                      const SizedBox(height: 4),
                      Text("Lokasi: ${item.location}", style: TextStyle(fontSize: 12, color: Colors.grey[600])),
                      const SizedBox(height: 8),
                      Row(children: [
                         Icon(Icons.circle, size: 10, color: statusColor), const SizedBox(width: 4), Text(item.condition, style: TextStyle(fontSize: 12, color: statusColor, fontWeight: FontWeight.bold)),
                         const Spacer(),
                         Text("Stok: ${item.quantity}", style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: Colors.teal)),
                      ]),
                    ],
                  ),
                ),
              ),
              const Icon(Icons.chevron_right, color: Colors.grey),
              const SizedBox(width: 10),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _confirmDelete(InventoryItem item) async {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text("Hapus Barang?"),
        content: Text("Yakin ingin menghapus ${item.itemName}?"),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text("Batal")),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: Colors.redAccent, foregroundColor: Colors.white),
            onPressed: () async { Navigator.pop(ctx); await _service.deleteItem(item.id!); _loadData(); }, 
            child: const Text("Hapus"),
          )
        ],
      )
    );
  }
}