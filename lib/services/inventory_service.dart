import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/item_model.dart';

class InventoryService {
  static const String _storageKey = 'inventory_data_local';

  Future<List<InventoryItem>> getAllItems() async {
    final prefs = await SharedPreferences.getInstance();
    final String? itemsString = prefs.getString(_storageKey);
    if (itemsString != null) {
      List<dynamic> jsonList = json.decode(itemsString);
      return jsonList.map((json) => InventoryItem.fromJson(json)).toList();
    } else {
      return [];
    }
  }

  Future<void> _saveToPrefs(List<InventoryItem> items) async {
    final prefs = await SharedPreferences.getInstance();
    String data = json.encode(items.map((e) => e.toJson()).toList());
    await prefs.setString(_storageKey, data);
  }

  Future<bool> addItem(InventoryItem newItem) async {
    try {
      List<InventoryItem> currentItems = await getAllItems();
      final itemWithId = InventoryItem(
        id: DateTime.now().millisecondsSinceEpoch, 
        itemName: newItem.itemName,
        serialNumber: newItem.serialNumber,
        category: newItem.category,
        location: newItem.location,
        quantity: newItem.quantity,
        condition: newItem.condition,
        description: newItem.description,
        dateAdded: newItem.dateAdded,
      );
      currentItems.add(itemWithId);
      await _saveToPrefs(currentItems);
      return true;
    } catch (e) {
      return false;
    }
  }

  Future<bool> updateItem(int id, InventoryItem updatedItem) async {
    try {
      List<InventoryItem> currentItems = await getAllItems();
      int index = currentItems.indexWhere((item) => item.id == id);
      if (index != -1) {
        currentItems[index] = InventoryItem(
          id: id,
          itemName: updatedItem.itemName,
          serialNumber: updatedItem.serialNumber,
          category: updatedItem.category,
          location: updatedItem.location,
          quantity: updatedItem.quantity,
          condition: updatedItem.condition,
          description: updatedItem.description,
          dateAdded: updatedItem.dateAdded,
        );
        await _saveToPrefs(currentItems);
        return true;
      }
      return false;
    } catch (e) {
      return false;
    }
  }

  Future<bool> deleteItem(int id) async {
    try {
      List<InventoryItem> currentItems = await getAllItems();
      currentItems.removeWhere((item) => item.id == id);
      await _saveToPrefs(currentItems);
      return true;
    } catch (e) {
      return false;
    }
  }
}