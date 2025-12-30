import 'package:flutter/material.dart';
import '../models/item_model.dart';
import '../services/inventory_service.dart';

class FormItemScreen extends StatefulWidget {
  final InventoryItem? item;
  const FormItemScreen({super.key, this.item});

  @override
  State<FormItemScreen> createState() => _FormItemScreenState();
}

class _FormItemScreenState extends State<FormItemScreen> {
  final _formKey = GlobalKey<FormState>();
  
  final _nameController = TextEditingController();
  final _serialController = TextEditingController();
  final _locationController = TextEditingController();
  final _qtyController = TextEditingController();
  final _descController = TextEditingController(); 
  
  final List<String> _categoryOptions = ['Proyektor', 'Perangkat PC', 'Alat Tulis', 'Pendingin Ruangan', 'Printer', 'Lainnya'];
  final List<String> _conditionOptions = ['Good', 'Broken', 'Maintenance'];

  late String _selectedCategory;
  late String _selectedCondition;
  bool _isLoading = false;

  @override
  void initState() {
    super.initState();
    _selectedCategory = _categoryOptions[0]; 
    _selectedCondition = _conditionOptions[0];

    if (widget.item != null) {
      _nameController.text = widget.item!.itemName;
      _serialController.text = widget.item!.serialNumber;
      _locationController.text = widget.item!.location;
      _qtyController.text = widget.item!.quantity.toString();
      _descController.text = widget.item!.description;
      if (_categoryOptions.contains(widget.item!.category)) _selectedCategory = widget.item!.category;
      if (_conditionOptions.contains(widget.item!.condition)) _selectedCondition = widget.item!.condition;
    }
  }

  @override
  Widget build(BuildContext context) {
    final isEditing = widget.item != null;
    Color headerColor = _selectedCondition == 'Broken' ? Colors.redAccent : _selectedCondition == 'Maintenance' ? Colors.orangeAccent : Colors.teal;

    return Scaffold(
      extendBodyBehindAppBar: true, 
      appBar: AppBar(title: Text(isEditing ? 'Edit Barang' : 'Tambah Barang'), backgroundColor: Colors.transparent, elevation: 0),
      body: Stack(
        children: [
          Hero(
            tag: isEditing ? 'status_strip_${widget.item!.id}' : 'new_item_strip',
            child: AnimatedContainer( // Animasi perubahan warna header
              duration: const Duration(milliseconds: 500),
              height: 220,
              decoration: BoxDecoration(gradient: LinearGradient(colors: [headerColor, headerColor.withOpacity(0.7)], begin: Alignment.topLeft, end: Alignment.bottomRight), borderRadius: const BorderRadius.only(bottomLeft: Radius.circular(30), bottomRight: Radius.circular(30))),
            ),
          ),
          SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(16, 120, 16, 100), 
            child: Form(
              key: _formKey,
              child: Column(
                children: [
                  Card(
                    elevation: 8,
                    child: Padding(
                      padding: const EdgeInsets.all(24.0),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          if (isEditing) ...[
                             Hero(tag: 'item_name_${widget.item!.id}', child: Material(color: Colors.transparent, child: Text(widget.item!.itemName, style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: headerColor)))),
                             const SizedBox(height: 4),
                             AnimatedContainer(duration: const Duration(milliseconds: 300), padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2), decoration: BoxDecoration(color: headerColor.withOpacity(0.1), borderRadius: BorderRadius.circular(12)), child: Text(widget.item!.condition, style: TextStyle(color: headerColor, fontWeight: FontWeight.bold, fontSize: 12))),
                             const Divider(height: 30),
                          ],
                          _buildTextField("Nama Barang", _nameController, Icons.science_outlined),
                          const SizedBox(height: 16),
                          _buildTextField("Nomor Seri", _serialController, Icons.qr_code),
                          const SizedBox(height: 16),
                          TextFormField(controller: _descController, maxLines: 3, decoration: const InputDecoration(labelText: "Deskripsi", alignLabelWithHint: true, prefixIcon: Icon(Icons.description_outlined))),
                          const SizedBox(height: 16),
                          Row(children: [Expanded(child: _buildTextField("Lokasi", _locationController, Icons.place_outlined)), const SizedBox(width: 16), Expanded(child: _buildTextField("Jumlah", _qtyController, Icons.numbers, isNumber: true))]),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 20),
                  Card(
                    elevation: 4,
                    child: Padding(
                      padding: const EdgeInsets.all(24.0),
                      child: Column(children: [
                          _buildDropdown("Kategori", _categoryOptions, _selectedCategory, (val) => setState(() => _selectedCategory = val!)),
                          const SizedBox(height: 16),
                          _buildDropdown("Kondisi", _conditionOptions, _selectedCondition, (val) => setState(() => _selectedCondition = val!)),
                      ]),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
      bottomNavigationBar: Container(padding: const EdgeInsets.all(16), decoration: const BoxDecoration(color: Colors.white, boxShadow: [BoxShadow(color: Colors.black12, blurRadius: 10, offset: Offset(0, -5))]), child: SizedBox(height: 50, child: ElevatedButton(onPressed: _isLoading ? null : _handleSave, style: ElevatedButton.styleFrom(backgroundColor: headerColor), child: _isLoading ? const SizedBox(height: 24, width: 24, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2)) : const Text('SIMPAN DATA', style: TextStyle(fontSize: 16, letterSpacing: 1))))),
    );
  }

  Future<void> _handleSave() async {
    if (_formKey.currentState!.validate()) {
      setState(() => _isLoading = true);
      final inputItem = InventoryItem(
        id: widget.item?.id, 
        itemName: _nameController.text,
        serialNumber: _serialController.text,
        category: _selectedCategory,
        location: _locationController.text,
        quantity: int.parse(_qtyController.text),
        condition: _selectedCondition,
        description: _descController.text,
        dateAdded: widget.item?.dateAdded ?? DateTime.now().toIso8601String(), 
      );
      final service = InventoryService();
      bool success = widget.item == null ? await service.addItem(inputItem) : await service.updateItem(widget.item!.id!, inputItem);
      if (!mounted) return;
      setState(() => _isLoading = false);
      if (success) { Navigator.pop(context); ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Berhasil disimpan!'), backgroundColor: Colors.green)); }
    }
  }

  Widget _buildTextField(String label, TextEditingController controller, IconData icon, {bool isNumber = false}) {
    return TextFormField(controller: controller, keyboardType: isNumber ? TextInputType.number : TextInputType.text, decoration: InputDecoration(labelText: label, prefixIcon: Icon(icon)), validator: (value) => value!.isEmpty ? 'Wajib diisi' : null);
  }

  Widget _buildDropdown(String label, List<String> items, String value, Function(String?) onChanged) {
    return DropdownButtonFormField<String>(value: value, items: items.map((e) => DropdownMenuItem(value: e, child: Text(e))).toList(), onChanged: onChanged, decoration: InputDecoration(labelText: label, prefixIcon: const Icon(Icons.arrow_drop_down_circle_outlined)));
  }
}