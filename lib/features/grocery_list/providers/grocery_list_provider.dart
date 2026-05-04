import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';
import '../../../models/models.dart';
import '../../../services/firestore_service.dart';
import '../../../core/providers/service_providers.dart';
import '../../auth/providers/auth_provider.dart';

const _uuid = Uuid();

/// Provider for the user's grocery lists.
final groceryListsProvider =
    FutureProvider<List<GroceryList>>((ref) async {
  final authState = ref.watch(authStateProvider);
  final user = authState.value;
  if (user == null) return [];

  final service = ref.read(firestoreServiceProvider);
  return service.getGroceryLists(user.uid);
});

/// Notifier for managing grocery list operations.
class GroceryListNotifier extends StateNotifier<AsyncValue<List<GroceryList>>> {
  final FirestoreService _firestoreService;
  final String? _uid;

  GroceryListNotifier(this._firestoreService, this._uid)
      : super(const AsyncValue.loading()) {
    _loadLists();
  }

  Future<void> _loadLists() async {
    if (_uid == null) {
      state = const AsyncValue.data([]);
      return;
    }
    state = const AsyncValue.loading();
    try {
      final lists = await _firestoreService.getGroceryLists(_uid);
      state = AsyncValue.data(lists);
    } catch (e, st) {
      state = AsyncValue.error(e, st);
    }
  }

  /// Create a new grocery list.
  Future<void> createList(String name) async {
    if (_uid == null) return;
    final now = DateTime.now();
    final list = GroceryList(
      id: _uuid.v4(),
      name: name,
      items: [],
      createdAt: now,
      updatedAt: now,
    );
    await _firestoreService.saveGroceryList(_uid, list);
    await _loadLists();
  }

  /// Add an item to a specific list.
  Future<void> addItemToList(String listId, GroceryListItem item) async {
    if (_uid == null) return;
    final currentLists = state.value ?? [];
    final listIndex = currentLists.indexWhere((l) => l.id == listId);
    if (listIndex == -1) return;

    final list = currentLists[listIndex];
    // Don't add duplicate items
    if (list.items.any((i) => i.itemId == item.itemId)) return;

    final updatedList = list.copyWith(
      items: [...list.items, item],
      updatedAt: DateTime.now(),
    );
    await _firestoreService.saveGroceryList(_uid, updatedList);
    await _loadLists();
  }

  /// Toggle an item's checked state.
  Future<void> toggleItem(String listId, String itemId) async {
    if (_uid == null) return;
    final currentLists = state.value ?? [];
    final listIndex = currentLists.indexWhere((l) => l.id == listId);
    if (listIndex == -1) return;

    final list = currentLists[listIndex];
    final updatedItems = list.items.map((item) {
      if (item.itemId == itemId) {
        return item.copyWith(isChecked: !item.isChecked);
      }
      return item;
    }).toList();

    final updatedList = list.copyWith(
      items: updatedItems,
      updatedAt: DateTime.now(),
    );
    await _firestoreService.saveGroceryList(_uid, updatedList);
    await _loadLists();
  }

  /// Remove an item from a list.
  Future<void> removeItemFromList(String listId, String itemId) async {
    if (_uid == null) return;
    final currentLists = state.value ?? [];
    final listIndex = currentLists.indexWhere((l) => l.id == listId);
    if (listIndex == -1) return;

    final list = currentLists[listIndex];
    final updatedItems =
        list.items.where((item) => item.itemId != itemId).toList();

    final updatedList = list.copyWith(
      items: updatedItems,
      updatedAt: DateTime.now(),
    );
    await _firestoreService.saveGroceryList(_uid, updatedList);
    await _loadLists();
  }

  /// Delete an entire list.
  Future<void> deleteList(String listId) async {
    if (_uid == null) return;
    await _firestoreService.deleteGroceryList(_uid, listId);
    await _loadLists();
  }

  /// Refresh lists from Firestore.
  Future<void> refresh() async {
    await _loadLists();
  }
}

final groceryListNotifierProvider = StateNotifierProvider<GroceryListNotifier,
    AsyncValue<List<GroceryList>>>((ref) {
  final authState = ref.watch(authStateProvider);
  final user = authState.value;
  final firestoreService = ref.read(firestoreServiceProvider);
  return GroceryListNotifier(firestoreService, user?.uid);
});
