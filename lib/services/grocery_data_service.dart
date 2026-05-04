import 'dart:convert';
import 'package:flutter/services.dart';
import '../models/grocery_item.dart';

/// Service to load grocery items from the local JSON seed file.
/// This is used to populate the catalog without requiring Firestore reads.
class GroceryDataService {
  List<GroceryItem>? _cachedItems;

  /// Load all items from the bundled JSON asset.
  Future<List<GroceryItem>> loadItems() async {
    if (_cachedItems != null) return _cachedItems!;

    final jsonString =
        await rootBundle.loadString('assets/data/grocery_items.json');
    final List<dynamic> jsonList = json.decode(jsonString);

    _cachedItems = jsonList
        .map((item) => GroceryItem.fromMap(item as Map<String, dynamic>))
        .toList();

    // Sort by popularity descending
    _cachedItems!.sort((a, b) => b.popularity.compareTo(a.popularity));
    return _cachedItems!;
  }

  /// Search items locally by query string.
  Future<List<GroceryItem>> searchItems(String query) async {
    final items = await loadItems();
    if (query.trim().isEmpty) return items;
    return items.where((item) => item.matchesQuery(query)).toList();
  }

  /// Get items filtered by category.
  Future<List<GroceryItem>> getByCategory(String category) async {
    final items = await loadItems();
    if (category == 'All') return items;
    return items.where((item) => item.category == category).toList();
  }

  /// Get a single item by ID.
  Future<GroceryItem?> getItemById(String id) async {
    final items = await loadItems();
    try {
      return items.firstWhere((item) => item.id == id);
    } catch (_) {
      return null;
    }
  }

  /// Get all unique categories.
  Future<List<String>> getCategories() async {
    final items = await loadItems();
    final cats = items.map((i) => i.category).toSet().toList();
    cats.sort();
    return ['All', ...cats];
  }
}
