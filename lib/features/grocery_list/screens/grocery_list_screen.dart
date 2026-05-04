import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/constants/app_strings.dart';
import '../../../models/models.dart';
import '../providers/grocery_list_provider.dart';

class GroceryListScreen extends ConsumerWidget {
  const GroceryListScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final listsState = ref.watch(groceryListNotifierProvider);

    return Scaffold(
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Header
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
              child: Row(
                children: [
                  Text(
                    AppStrings.myList,
                    style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                          fontWeight: FontWeight.bold,
                        ),
                  ),
                  const Spacer(),
                  IconButton(
                    onPressed: () => _showCreateListDialog(context, ref),
                    icon: const Icon(Icons.add_rounded),
                    style: IconButton.styleFrom(
                      backgroundColor: AppColors.primary,
                      foregroundColor: Colors.white,
                    ),
                  ),
                ],
              ),
            ),

            // Lists
            Expanded(
              child: listsState.when(
                data: (lists) {
                  if (lists.isEmpty) {
                    return _buildEmptyState(context, ref);
                  }
                  return ListView.separated(
                    padding: const EdgeInsets.all(16),
                    itemCount: lists.length,
                    separatorBuilder: (_, __) => const SizedBox(height: 12),
                    itemBuilder: (context, index) {
                      final list = lists[index];
                      return _GroceryListCard(list: list);
                    },
                  );
                },
                loading: () => const Center(
                  child: CircularProgressIndicator(color: AppColors.primary),
                ),
                error: (e, _) => Center(child: Text('Error: $e')),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildEmptyState(BuildContext context, WidgetRef ref) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text('📝', style: TextStyle(fontSize: 64)),
            const SizedBox(height: 16),
            Text(
              AppStrings.emptyList,
              style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                    color: AppColors.textSecondary,
                  ),
            ),
            const SizedBox(height: 16),
            ElevatedButton.icon(
              onPressed: () => _showCreateListDialog(context, ref),
              icon: const Icon(Icons.add),
              label: const Text(AppStrings.createList),
            ),
          ],
        ),
      ),
    );
  }

  void _showCreateListDialog(BuildContext context, WidgetRef ref) {
    final nameController = TextEditingController(text: 'Monthly Essentials');
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('New Grocery List'),
        content: TextField(
          controller: nameController,
          autofocus: true,
          decoration: const InputDecoration(
            hintText: 'List name',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () {
              final name = nameController.text.trim();
              if (name.isNotEmpty) {
                ref
                    .read(groceryListNotifierProvider.notifier)
                    .createList(name);
                Navigator.pop(ctx);
              }
            },
            child: const Text('Create'),
          ),
        ],
      ),
    );
  }
}

class _GroceryListCard extends ConsumerWidget {
  final GroceryList list;

  const _GroceryListCard({required this.list});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final checkedCount = list.items.where((i) => i.isChecked).length;
    final totalCount = list.items.length;

    return Container(
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.border),
      ),
      child: Theme(
        data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
        child: ExpansionTile(
          tilePadding: const EdgeInsets.symmetric(horizontal: 16),
          childrenPadding:
              const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          title: Text(
            list.name,
            style: Theme.of(context).textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w600,
                ),
          ),
          subtitle: Text(
            '$checkedCount / $totalCount items checked',
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  color: AppColors.textSecondary,
                ),
          ),
          trailing: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              // Progress indicator
              SizedBox(
                width: 32,
                height: 32,
                child: CircularProgressIndicator(
                  value: totalCount > 0 ? checkedCount / totalCount : 0,
                  strokeWidth: 3,
                  backgroundColor: AppColors.border,
                  color: AppColors.accent,
                ),
              ),
              const SizedBox(width: 8),
              const Icon(Icons.expand_more),
            ],
          ),
          children: [
            if (list.items.isEmpty)
              Padding(
                padding: const EdgeInsets.all(16),
                child: Text(
                  'No items yet. Search and add items from the home screen.',
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: AppColors.textHint,
                      ),
                ),
              ),
            ...list.items.map((item) => _GroceryListItemTile(
                  listId: list.id,
                  item: item,
                )),
            // Delete list button
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: Align(
                alignment: Alignment.centerRight,
                child: TextButton.icon(
                  onPressed: () {
                    ref
                        .read(groceryListNotifierProvider.notifier)
                        .deleteList(list.id);
                  },
                  icon: const Icon(Icons.delete_outline,
                      size: 18, color: AppColors.error),
                  label: Text(
                    'Delete List',
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          color: AppColors.error,
                        ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _GroceryListItemTile extends ConsumerWidget {
  final String listId;
  final GroceryListItem item;

  const _GroceryListItemTile({
    required this.listId,
    required this.item,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return ListTile(
      contentPadding: EdgeInsets.zero,
      leading: Checkbox(
        value: item.isChecked,
        onChanged: (_) {
          ref
              .read(groceryListNotifierProvider.notifier)
              .toggleItem(listId, item.itemId);
        },
        activeColor: AppColors.accent,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(4)),
      ),
      title: Text(
        item.itemName,
        style: Theme.of(context).textTheme.bodyMedium?.copyWith(
              decoration:
                  item.isChecked ? TextDecoration.lineThrough : null,
              color: item.isChecked
                  ? AppColors.textHint
                  : AppColors.textPrimary,
            ),
      ),
      subtitle: Text(
        'Qty: ${item.quantity}',
        style: Theme.of(context).textTheme.bodySmall?.copyWith(
              color: AppColors.textHint,
            ),
      ),
      trailing: IconButton(
        icon: const Icon(Icons.remove_circle_outline,
            size: 20, color: AppColors.error),
        onPressed: () {
          ref
              .read(groceryListNotifierProvider.notifier)
              .removeItemFromList(listId, item.itemId);
        },
      ),
    );
  }
}
