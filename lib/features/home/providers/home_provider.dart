import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../models/models.dart';
import '../../../core/providers/service_providers.dart';
import '../../auth/providers/auth_provider.dart';

// ─── All grocery items (from local JSON) ───────────────────

final allGroceryItemsProvider = FutureProvider<List<GroceryItem>>((ref) async {
  final service = ref.read(groceryDataServiceProvider);
  return service.loadItems();
});

// ─── Purchase history for the current user ─────────────────

final purchaseHistoryProvider =
    FutureProvider<List<PurchaseRecord>>((ref) async {
  final authState = ref.watch(authStateProvider);
  final user = authState.value;
  if (user == null) return [];

  final service = ref.read(firestoreServiceProvider);
  return service.getPurchaseHistory(user.uid);
});

// ─── Selected category filter ──────────────────────────────

final selectedCategoryProvider = StateProvider<String>((ref) => 'All');

// ─── Filtered items based on category ──────────────────────

final filteredItemsProvider = FutureProvider<List<GroceryItem>>((ref) async {
  final category = ref.watch(selectedCategoryProvider);
  final service = ref.read(groceryDataServiceProvider);
  return service.getByCategory(category);
});

// ─── Home items: purchase history items for returning users,
//     popular items for new users ────────────────────────────

final homeItemsProvider = FutureProvider<List<GroceryItem>>((ref) async {
  final purchaseHistory = await ref.watch(purchaseHistoryProvider.future);
  final allItems = await ref.watch(allGroceryItemsProvider.future);
  final category = ref.watch(selectedCategoryProvider);

  if (purchaseHistory.isNotEmpty) {
    // Returning user: map purchase history to grocery items
    final purchasedItemIds = purchaseHistory.map((p) => p.itemId).toSet();
    final purchasedItems = allItems
        .where((item) => purchasedItemIds.contains(item.id))
        .toList();

    // Sort by purchase frequency
    purchasedItems.sort((a, b) {
      final freqA = purchaseHistory
          .firstWhere((p) => p.itemId == a.id,
              orElse: () => PurchaseRecord(
                  itemId: '', itemName: '', category: '', lastPurchased: DateTime.now()))
          .frequency;
      final freqB = purchaseHistory
          .firstWhere((p) => p.itemId == b.id,
              orElse: () => PurchaseRecord(
                  itemId: '', itemName: '', category: '', lastPurchased: DateTime.now()))
          .frequency;
      return freqB.compareTo(freqA);
    });

    if (category != 'All') {
      return purchasedItems
          .where((item) => item.category == category)
          .toList();
    }
    return purchasedItems;
  }

  // New user: return popular items
  if (category != 'All') {
    return allItems.where((item) => item.category == category).toList();
  }
  return allItems.take(30).toList();
});

// ─── User location info ────────────────────────────────────

final userLocationProvider = FutureProvider<Map<String, dynamic>>((ref) async {
  final locationService = ref.read(locationServiceProvider);
  return locationService.getSavedLocation();
});
