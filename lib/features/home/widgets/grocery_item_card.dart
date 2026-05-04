import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/providers/language_provider.dart';
import '../../../core/utils/item_image_helper.dart';
import '../../../models/grocery_item.dart';

/// A compact card displaying a grocery item in a grid.
class GroceryItemCard extends ConsumerWidget {
  final GroceryItem item;
  final VoidCallback onTap;
  final VoidCallback? onAddToList;

  const GroceryItemCard({
    super.key,
    required this.item,
    required this.onTap,
    this.onAddToList,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final langEnabled = ref.watch(secondLanguageEnabledProvider);
    final langCode = ref.watch(secondLanguageCodeProvider);
    final localName = langEnabled ? item.getLocalName(langCode) : '';

    return GestureDetector(
      onTap: onTap,
      child: Container(
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: AppColors.border),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.04),
              blurRadius: 4,
              offset: const Offset(0, 1),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Item image area
            Expanded(
              child: Container(
              width: double.infinity,
              decoration: BoxDecoration(
                color: AppColors.primaryLight.withValues(alpha: 0.35),
                borderRadius: const BorderRadius.only(
                  topLeft: Radius.circular(10),
                  topRight: Radius.circular(10),
                ),
              ),
              child: Stack(
                children: [
                  Center(
                    child: _buildItemImage(item),
                  ),
                  // Add button overlay
                  if (onAddToList != null)
                    Positioned(
                      top: 4,
                      right: 4,
                      child: GestureDetector(
                        onTap: onAddToList,
                        child: Container(
                          padding: const EdgeInsets.all(2),
                          decoration: BoxDecoration(
                            color: Colors.white.withValues(alpha: 0.85),
                            shape: BoxShape.circle,
                          ),
                          child: const Icon(
                            Icons.add_rounded,
                            size: 18,
                            color: AppColors.primary,
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 5),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    item.name,
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          fontWeight: FontWeight.w600,
                          fontSize: 12,
                        ),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                  if (localName.isNotEmpty) ...[
                    const SizedBox(height: 1),
                    Text(
                      localName,
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                            color: AppColors.textSecondary,
                            fontSize: 10,
                          ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                  const SizedBox(height: 4),
                  // Unit tag
                  Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 5, vertical: 1),
                    decoration: BoxDecoration(
                      color: AppColors.accentLight,
                      borderRadius: BorderRadius.circular(3),
                    ),
                    child: Text(
                      item.unit,
                      style: Theme.of(context)
                          .textTheme
                          .labelSmall
                          ?.copyWith(
                            color: AppColors.accent,
                            fontWeight: FontWeight.w500,
                            fontSize: 9,
                          ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// Tries network image, falls back to emoji.
  static Widget _buildItemImage(GroceryItem item) {
    final imageUrl = ItemImageHelper.getSmallImageUrl(item.id);
    if (imageUrl == null) {
      return Text(
        _getCategoryEmoji(item.category),
        style: const TextStyle(fontSize: 28),
      );
    }
    return Image.network(
      imageUrl,
      height: 52,
      width: 52,
      fit: BoxFit.contain,
      errorBuilder: (_, __, ___) => Text(
        _getCategoryEmoji(item.category),
        style: const TextStyle(fontSize: 28),
      ),
      loadingBuilder: (_, child, progress) {
        if (progress == null) return child;
        return Text(
          _getCategoryEmoji(item.category),
          style: const TextStyle(fontSize: 28),
        );
      },
    );
  }

  static String _getCategoryEmoji(String category) {
    const map = {
      'Dals & Pulses': '🫘',
      'Rice & Flour': '🌾',
      'Cooking Oil': '🫒',
      'Spices & Masala': '🌶️',
      'Essentials': '🧂',
      'Dairy': '🥛',
      'Vegetables': '🥬',
      'Fruits': '🍎',
      'Snacks & Instant': '🍪',
      'Beverages': '☕',
      'Cleaning': '🧹',
      'Personal Care': '🧴',
      'Dry Fruits & Nuts': '🥜',
      'Frozen Foods': '🧊',
      'Breakfast': '🥣',
      'Sauces & Condiments': '🫙',
      'Kitchen Essentials': '🍽️',
      'Puja Essentials': '🪔',
      'Household': '🏠',
      'Eggs & Meat': '🥚',
      'Ready to Eat': '🍱',
    };
    return map[category] ?? '🛒';
  }
}
