import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/constants/app_strings.dart';
import '../../../core/constants/platform_config.dart';
import '../../../core/utils/url_helper.dart';
import '../../../core/utils/item_image_helper.dart';
import '../../../core/services/price_service.dart';
import '../../../models/models.dart';
import '../../../models/price_result.dart';
import '../../../core/providers/service_providers.dart';
import '../../../core/providers/language_provider.dart';
import '../../auth/providers/auth_provider.dart';

class ItemDetailScreen extends ConsumerStatefulWidget {
  final GroceryItem item;

  const ItemDetailScreen({super.key, required this.item});

  @override
  ConsumerState<ItemDetailScreen> createState() => _ItemDetailScreenState();
}

class _ItemDetailScreenState extends ConsumerState<ItemDetailScreen> {
  PriceResponse? _priceResponse;
  bool _isLoading = true;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    _fetchPrices();
  }

  Future<void> _fetchPrices() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    final response = await PriceService.fetchPrices(widget.item);

    if (mounted) {
      setState(() {
        _priceResponse = response;
        _isLoading = false;
        if (response.hasError) {
          _errorMessage = response.error;
        }
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final item = widget.item;
    final langEnabled = ref.watch(secondLanguageEnabledProvider);
    final langCode = ref.watch(secondLanguageCodeProvider);
    final localName = langEnabled ? item.getLocalName(langCode) : '';

    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_rounded),
          onPressed: () => Navigator.pop(context),
        ),
        title: Text(item.name),
        actions: [
          IconButton(
            icon: const Icon(Icons.playlist_add_rounded),
            tooltip: AppStrings.addToList,
            onPressed: () => _showAddToListDialog(context),
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: _fetchPrices,
        child: SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // ─── Compact item header ─────────────────
              _buildCompactHeader(context, item, localName),

              const SizedBox(height: 12),

              // ─── Price comparison section ────────────
              _buildPriceSection(context),

              const SizedBox(height: 24),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildCompactHeader(
      BuildContext context, GroceryItem item, String localName) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      color: AppColors.primaryLight.withValues(alpha: 0.2),
      child: Row(
        children: [
          // Small product image
          Container(
            width: 56,
            height: 56,
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: AppColors.border),
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(9),
              child: _buildSmallImage(item),
            ),
          ),
          const SizedBox(width: 12),
          // Info
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  item.name,
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                ),
                if (localName.isNotEmpty) ...[
                  const SizedBox(height: 2),
                  Text(
                    localName,
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          color: AppColors.textSecondary,
                        ),
                  ),
                ],
                const SizedBox(height: 6),
                Row(
                  children: [
                    _buildTag(context, item.category, AppColors.accentLight,
                        AppColors.accent),
                    const SizedBox(width: 6),
                    _buildTag(context, 'per ${item.unit}',
                        AppColors.secondaryLight, AppColors.secondary),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPriceSection(BuildContext context) {
    if (_isLoading) {
      return _buildLoadingState(context);
    }

    if (_errorMessage != null) {
      return _buildErrorState(context);
    }

    final response = _priceResponse;
    if (response == null || response.isEmpty) {
      return _buildEmptyState(context);
    }

    final results = response.results;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Section header
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Row(
            children: [
              Text(
                'Price Comparison',
                style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w600,
                    ),
              ),
              const Spacer(),
              if (response.fromCache)
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                  decoration: BoxDecoration(
                    color: Colors.blue.shade50,
                    borderRadius: BorderRadius.circular(4),
                  ),
                  child: Text(
                    'cached',
                    style: TextStyle(fontSize: 10, color: Colors.blue.shade700),
                  ),
                ),
              const SizedBox(width: 8),
              Text(
                '${results.length} results • ${response.elapsedSeconds}s',
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      color: AppColors.textHint,
                      fontSize: 11,
                    ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 4),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Text(
            'Sorted by price per unit (cheapest first). Tap to buy.',
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  color: AppColors.textSecondary,
                  fontSize: 11,
                ),
          ),
        ),
        const SizedBox(height: 8),
        // Delivery disclaimer banner
        Container(
          margin: const EdgeInsets.symmetric(horizontal: 16),
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
          decoration: BoxDecoration(
            color: Colors.amber.shade50,
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: Colors.amber.shade200),
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(Icons.info_outline_rounded,
                  size: 16, color: Colors.amber.shade800),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  'Delivery availability may vary by your pincode. Please verify on the store before ordering.',
                  style: TextStyle(
                    fontSize: 11,
                    color: Colors.amber.shade900,
                    height: 1.3,
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 10),

        // Price cards
        ListView.separated(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          padding: const EdgeInsets.symmetric(horizontal: 16),
          itemCount: results.length,
          separatorBuilder: (_, __) => const SizedBox(height: 8),
          itemBuilder: (context, index) {
            return _buildPriceCard(context, results[index], index == 0);
          },
        ),

        // Platforms with no results — show "Visit" links
        if (response.platformStatus.isNotEmpty) ...[
          const SizedBox(height: 16),
          _buildNoResultPlatforms(context, response.platformStatus),
        ],
      ],
    );
  }

  Widget _buildPriceCard(
      BuildContext context, PriceResult result, bool isCheapest) {
    final platformColor = _getPlatformColor(result.platformId);
    final isUnavailable = !result.inStock;
    // Don't mark as cheapest if it's not in stock
    final showAsCheapest = isCheapest && !isUnavailable;

    return GestureDetector(
      onTap: () => _openProduct(result),
      child: Opacity(
        opacity: isUnavailable ? 0.55 : 1.0,
        child: Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: isUnavailable
                ? Colors.grey.shade50
                : (showAsCheapest ? Colors.green.shade50 : AppColors.surface),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: isUnavailable
                  ? Colors.grey.shade300
                  : (showAsCheapest ? Colors.green.shade300 : AppColors.border),
              width: showAsCheapest ? 1.5 : 1,
            ),
            boxShadow: showAsCheapest
                ? [
                    BoxShadow(
                      color: Colors.green.withValues(alpha: 0.1),
                      blurRadius: 8,
                      offset: const Offset(0, 2),
                    )
                  ]
                : null,
          ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Platform logo / product image
            Container(
              width: 48,
              height: 48,
              decoration: BoxDecoration(
                color: platformColor.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(8),
              ),
              child: result.imageUrl.isNotEmpty
                  ? ClipRRect(
                      borderRadius: BorderRadius.circular(8),
                      child: Image.network(
                        result.imageUrl,
                        fit: BoxFit.cover,
                        errorBuilder: (_, __, ___) => Center(
                          child: Text(
                            _getPlatformInitials(result.platformName),
                            style: TextStyle(
                              fontWeight: FontWeight.bold,
                              color: platformColor,
                              fontSize: 14,
                            ),
                          ),
                        ),
                      ),
                    )
                  : Center(
                      child: Text(
                        _getPlatformInitials(result.platformName),
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          color: platformColor,
                          fontSize: 14,
                        ),
                      ),
                    ),
            ),
            const SizedBox(width: 10),

            // Product details
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Platform name + cheapest badge
                  Row(
                    children: [
                      Text(
                        result.platformName,
                        style:
                            Theme.of(context).textTheme.labelMedium?.copyWith(
                                  color: platformColor,
                                  fontWeight: FontWeight.w600,
                                ),
                      ),
                      if (showAsCheapest) ...[
                        const SizedBox(width: 6),
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 6, vertical: 1),
                          decoration: BoxDecoration(
                            color: Colors.green.shade600,
                            borderRadius: BorderRadius.circular(4),
                          ),
                          child: const Text(
                            'BEST PRICE',
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 9,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                  const SizedBox(height: 3),

                  // Product name
                  Text(
                    result.productName,
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          fontSize: 12,
                        ),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 2),

                  // Brand + quantity
                  if (result.brand.isNotEmpty || result.displayQuantity.isNotEmpty)
                    Text(
                      [
                        if (result.brand.isNotEmpty) result.brand,
                        if (result.displayQuantity.isNotEmpty)
                          result.displayQuantity,
                      ].join(' • '),
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                            color: AppColors.textHint,
                            fontSize: 11,
                          ),
                    ),

                  if (!result.inStock)
                    Padding(
                      padding: const EdgeInsets.only(top: 2),
                      child: Text(
                        'Out of stock',
                        style: TextStyle(
                          color: Colors.red.shade600,
                          fontSize: 11,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ),
                ],
              ),
            ),
            const SizedBox(width: 8),

            // Price column
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(
                  result.formattedPrice,
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.bold,
                        color: showAsCheapest
                            ? Colors.green.shade700
                            : AppColors.textPrimary,
                      ),
                ),
                if (result.mrp != null && result.discountPercent > 0) ...[
                  const SizedBox(height: 1),
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        result.formattedMrp,
                        style:
                            Theme.of(context).textTheme.bodySmall?.copyWith(
                                  decoration: TextDecoration.lineThrough,
                                  color: AppColors.textHint,
                                  fontSize: 11,
                                ),
                      ),
                      const SizedBox(width: 4),
                      Text(
                        '-${result.discountPercent}%',
                        style: TextStyle(
                          color: Colors.green.shade700,
                          fontSize: 10,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ],
                const SizedBox(height: 3),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                  decoration: BoxDecoration(
                    color: AppColors.accentLight,
                    borderRadius: BorderRadius.circular(4),
                  ),
                  child: Text(
                    result.formattedPerUnit,
                    style: Theme.of(context).textTheme.labelSmall?.copyWith(
                          color: AppColors.accent,
                          fontWeight: FontWeight.w600,
                          fontSize: 10,
                        ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
      ),
    );
  }

  Widget _buildNoResultPlatforms(
      BuildContext context, Map<String, PlatformStatus> status) {
    final noResults = status.entries
        .where((e) => e.value.status != 'ok' && e.value.searchUrl.isNotEmpty)
        .toList();

    if (noResults.isEmpty) return const SizedBox.shrink();

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Also check on:',
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  color: AppColors.textSecondary,
                  fontWeight: FontWeight.w500,
                ),
          ),
          const SizedBox(height: 6),
          Wrap(
            spacing: 8,
            runSpacing: 6,
            children: noResults.map((entry) {
              final color = _getPlatformColor(entry.key);
              return ActionChip(
                avatar: CircleAvatar(
                  backgroundColor: color.withValues(alpha: 0.15),
                  radius: 12,
                  child: Text(
                    _getPlatformInitials(entry.value.name),
                    style: TextStyle(
                        fontSize: 9,
                        fontWeight: FontWeight.bold,
                        color: color),
                  ),
                ),
                label: Text(
                  entry.value.name,
                  style: const TextStyle(fontSize: 12),
                ),
                onPressed: () => UrlHelper.openUrl(entry.value.searchUrl),
              );
            }).toList(),
          ),
        ],
      ),
    );
  }

  Widget _buildLoadingState(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(32),
      child: Column(
        children: [
          const CircularProgressIndicator(color: AppColors.primary),
          const SizedBox(height: 16),
          Text(
            'Fetching live prices from 7 platforms...',
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  color: AppColors.textSecondary,
                ),
          ),
          const SizedBox(height: 8),
          Text(
            'Checking BigBasket, JioMart, Amazon, Flipkart,\nBlinkit, Zepto, Swiggy Instamart',
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  color: AppColors.textHint,
                ),
          ),
        ],
      ),
    );
  }

  Widget _buildErrorState(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        children: [
          Icon(Icons.wifi_off_rounded, size: 48, color: Colors.orange.shade400),
          const SizedBox(height: 12),
          Text(
            'Could not fetch prices',
            style: Theme.of(context).textTheme.titleSmall?.copyWith(
                  fontWeight: FontWeight.w600,
                ),
          ),
          const SizedBox(height: 8),
          Text(
            _errorMessage ?? 'Unknown error',
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  color: AppColors.textSecondary,
                ),
          ),
          const SizedBox(height: 16),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              ElevatedButton.icon(
                onPressed: _fetchPrices,
                icon: const Icon(Icons.refresh, size: 18),
                label: const Text('Retry'),
              ),
              const SizedBox(width: 12),
              OutlinedButton(
                onPressed: () => _showFallbackLinks(context),
                child: const Text('Search manually'),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildEmptyState(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        children: [
          Icon(Icons.search_off_rounded,
              size: 48, color: Colors.grey.shade400),
          const SizedBox(height: 12),
          Text(
            'No prices found',
            style: Theme.of(context).textTheme.titleSmall?.copyWith(
                  fontWeight: FontWeight.w600,
                ),
          ),
          const SizedBox(height: 8),
          Text(
            'None of the platforms returned results for "${widget.item.name}".\nTry searching directly:',
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  color: AppColors.textSecondary,
                ),
          ),
          const SizedBox(height: 12),
          _buildFallbackLinks(context),
        ],
      ),
    );
  }

  Widget _buildFallbackLinks(BuildContext context) {
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      alignment: WrapAlignment.center,
      children: PlatformConfig.platforms.map((p) {
        final color = Color(int.parse(p.color));
        final url = p.buildSearchUrl(widget.item.name);
        return ActionChip(
          avatar: CircleAvatar(
            backgroundColor: color.withValues(alpha: 0.15),
            radius: 12,
            child: Text(
              _getPlatformInitials(p.name),
              style: TextStyle(
                  fontSize: 9, fontWeight: FontWeight.bold, color: color),
            ),
          ),
          label: Text(p.name, style: const TextStyle(fontSize: 12)),
          onPressed: () => UrlHelper.openUrl(url),
        );
      }).toList(),
    );
  }

  void _showFallbackLinks(BuildContext context) {
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
      ),
      builder: (ctx) => Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Search "${widget.item.name}" on:',
              style: Theme.of(context).textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w600,
                  ),
            ),
            const SizedBox(height: 12),
            _buildFallbackLinks(context),
            const SizedBox(height: 16),
          ],
        ),
      ),
    );
  }

  Future<void> _openProduct(PriceResult result) async {
    String url = result.productUrl;
    if (url.isEmpty) {
      // Fallback: open platform search
      final platform = PlatformConfig.getById(result.platformId);
      if (platform != null) {
        url = platform.buildSearchUrl(widget.item.name);
      }
    }
    if (url.isNotEmpty) {
      final success = await UrlHelper.openUrl(url);
      if (!success && mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Could not open ${result.platformName}'),
          ),
        );
      }

      // Record the purchase attempt
      final authState = ref.read(authStateProvider);
      final user = authState.value;
      if (user != null) {
        ref.read(firestoreServiceProvider).recordPurchase(
              uid: user.uid,
              itemId: widget.item.id,
              itemName: widget.item.name,
              category: widget.item.category,
              platformUsed: result.platformId,
            );
      }
    }
  }

  Widget _buildSmallImage(GroceryItem item) {
    final imageUrl = ItemImageHelper.getSmallImageUrl(item.id);
    if (imageUrl == null) {
      return Center(
        child: Text(
          _getCategoryEmoji(item.category),
          style: const TextStyle(fontSize: 28),
        ),
      );
    }
    return Image.network(
      imageUrl,
      fit: BoxFit.contain,
      errorBuilder: (_, __, ___) => Center(
        child: Text(
          _getCategoryEmoji(item.category),
          style: const TextStyle(fontSize: 28),
        ),
      ),
    );
  }

  Widget _buildTag(
      BuildContext context, String text, Color bgColor, Color textColor) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(5),
      ),
      child: Text(
        text,
        style: Theme.of(context).textTheme.labelSmall?.copyWith(
              color: textColor,
              fontWeight: FontWeight.w600,
              fontSize: 10,
            ),
      ),
    );
  }

  void _showAddToListDialog(BuildContext context) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Add to List'),
        content:
            Text('Add "${widget.item.name}" to your Monthly Essentials list?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () {
              Navigator.pop(ctx);
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text('${widget.item.name} added to your list!'),
                  backgroundColor: AppColors.success,
                ),
              );
            },
            child: const Text('Add'),
          ),
        ],
      ),
    );
  }

  Color _getPlatformColor(String platformId) {
    const colors = {
      'bigbasket': Color(0xFF84C225),
      'jiomart': Color(0xFF0078AD),
      'amazon': Color(0xFFFF9900),
      'flipkart': Color(0xFF2874F0),
      'blinkit': Color(0xFFF8CB46),
      'zepto': Color(0xFF7B2D8E),
      'swiggy': Color(0xFFFC8019),
      'milkbasket': Color(0xFF1A73E8),
      'shopsy': Color(0xFFE91E63),
    };
    return colors[platformId] ?? AppColors.primary;
  }

  String _getPlatformInitials(String name) {
    final words = name.split(' ');
    if (words.length >= 2) {
      return '${words[0][0]}${words[1][0]}'.toUpperCase();
    }
    return name.substring(0, 2).toUpperCase();
  }

  String _getCategoryEmoji(String category) {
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
