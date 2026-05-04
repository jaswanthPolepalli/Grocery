import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../models/grocery_item.dart';
import '../../../core/providers/service_providers.dart';

/// Holds the current search query.
final searchQueryProvider = StateProvider<String>((ref) => '');

/// Provides search results based on the current query.
final searchResultsProvider = FutureProvider<List<GroceryItem>>((ref) async {
  final query = ref.watch(searchQueryProvider);
  final groceryService = ref.read(groceryDataServiceProvider);
  return groceryService.searchItems(query);
});
