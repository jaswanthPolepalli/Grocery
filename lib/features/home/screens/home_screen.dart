import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/constants/app_strings.dart';
import '../providers/home_provider.dart';
import '../widgets/grocery_item_card.dart';
import '../widgets/category_chips.dart';
import '../../search/screens/search_screen.dart';
import '../../item_detail/screens/item_detail_screen.dart';

class HomeScreen extends ConsumerWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final homeItems = ref.watch(homeItemsProvider);
    final selectedCategory = ref.watch(selectedCategoryProvider);
    final purchaseHistory = ref.watch(purchaseHistoryProvider);
    final userLocation = ref.watch(userLocationProvider);

    return Scaffold(
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // ─── Top bar: Location + App name ────────────
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
              child: Row(
                children: [
                  // Location indicator
                  userLocation.when(
                    data: (loc) => GestureDetector(
                      onTap: () {
                        // TODO: Navigate to location picker
                      },
                      child: Row(
                        children: [
                          const Icon(Icons.location_on,
                              color: AppColors.primary, size: 20),
                          const SizedBox(width: 4),
                          Text(
                            loc['city']?.toString().isNotEmpty == true
                                ? loc['city'].toString()
                                : loc['pincode']?.toString().isNotEmpty == true
                                    ? loc['pincode'].toString()
                                    : 'Set Location',
                            style: Theme.of(context)
                                .textTheme
                                .bodyMedium
                                ?.copyWith(fontWeight: FontWeight.w600),
                          ),
                          const Icon(Icons.keyboard_arrow_down, size: 18),
                        ],
                      ),
                    ),
                    loading: () => const SizedBox.shrink(),
                    error: (_, __) => const Text('Set Location'),
                  ),
                  const Spacer(),
                  Text(
                    AppStrings.appName,
                    style: Theme.of(context).textTheme.titleLarge?.copyWith(
                          fontWeight: FontWeight.bold,
                          color: AppColors.primary,
                        ),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 16),

            // ─── Search Bar ──────────────────────────────
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: GestureDetector(
                onTap: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                        builder: (_) => const SearchScreen()),
                  );
                },
                child: Container(
                  height: 50,
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  decoration: BoxDecoration(
                    color: AppColors.divider,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Row(
                    children: [
                      const Icon(Icons.search,
                          color: AppColors.textHint, size: 22),
                      const SizedBox(width: 10),
                      Text(
                        AppStrings.searchGroceries,
                        style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                              color: AppColors.textHint,
                            ),
                      ),
                    ],
                  ),
                ),
              ),
            ),

            const SizedBox(height: 16),

            // ─── Category chips ──────────────────────────
            CategoryChips(
              selectedCategory: selectedCategory,
              onCategorySelected: (cat) {
                ref.read(selectedCategoryProvider.notifier).state = cat;
              },
            ),

            const SizedBox(height: 12),

            // ─── Section header ──────────────────────────
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: purchaseHistory.when(
                data: (history) => Text(
                  history.isNotEmpty
                      ? AppStrings.frequentlyBought
                      : AppStrings.popularItems,
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w600,
                      ),
                ),
                loading: () => const SizedBox.shrink(),
                error: (_, __) => Text(
                  AppStrings.popularItems,
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w600,
                      ),
                ),
              ),
            ),

            const SizedBox(height: 8),

            // ─── Items grid ──────────────────────────────
            Expanded(
              child: homeItems.when(
                data: (items) {
                  if (items.isEmpty) {
                    return Center(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Text('🛒', style: TextStyle(fontSize: 64)),
                          const SizedBox(height: 12),
                          Text(
                            'No items found in this category',
                            style: Theme.of(context)
                                .textTheme
                                .bodyLarge
                                ?.copyWith(color: AppColors.textSecondary),
                          ),
                        ],
                      ),
                    );
                  }

                  return LayoutBuilder(
                    builder: (context, constraints) {
                    // Responsive: ~120px per card, min 2 cols, max 6
                    final cols = (constraints.maxWidth / 140).floor().clamp(2, 6);
                    return GridView.builder(
                    padding: const EdgeInsets.fromLTRB(12, 4, 12, 16),
                    gridDelegate:
                        SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: cols,
                      childAspectRatio: 0.85,
                      mainAxisSpacing: 8,
                      crossAxisSpacing: 8,
                    ),
                    itemCount: items.length,
                    itemBuilder: (context, index) {
                      final item = items[index];
                      return GroceryItemCard(
                        item: item,
                        onTap: () {
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) =>
                                  ItemDetailScreen(item: item),
                            ),
                          );
                        },
                      );
                    },
                  );
                    },
                  );
                },
                loading: () => const Center(
                  child: CircularProgressIndicator(color: AppColors.primary),
                ),
                error: (error, _) => Center(
                  child: Text('Error: $error'),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
