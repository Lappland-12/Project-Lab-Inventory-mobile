class InventoryItem {
  final int? id;
  final String itemName;
  final String serialNumber;
  final String category;
  final String location;
  final int quantity;
  final String condition;
  final String description;
  final String dateAdded;

  InventoryItem({
    this.id,
    required this.itemName,
    required this.serialNumber,
    required this.category,
    required this.location,
    required this.quantity,
    required this.condition,
    this.description = '-', 
    required this.dateAdded,
  });

  factory InventoryItem.fromJson(Map<String, dynamic> json) {
    return InventoryItem(
      id: json['id'] != null ? int.parse(json['id'].toString()) : null,
      itemName: json['item_name'],
      serialNumber: json['serial_number'],
      category: json['category'],
      location: json['location'],
      quantity: int.parse(json['quantity'].toString()),
      condition: json['condition_status'],
      description: json['description'] ?? '-',
      dateAdded: json['date_added'] ?? DateTime.now().toIso8601String(),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'item_name': itemName,
      'serial_number': serialNumber,
      'category': category,
      'location': location,
      'quantity': quantity,
      'condition_status': condition,
      'description': description,
      'date_added': dateAdded,
    };
  }
}