import '../../models/platform.dart' as model;

/// Builds search URLs for all supported e-commerce/quick-commerce platforms.
class PlatformConfig {
  PlatformConfig._();

  static final List<model.Platform> platforms = [
    model.Platform(
      id: 'blinkit',
      name: 'Blinkit',
      logoAsset: 'assets/images/blinkit.png',
      color: '0xFFF8CB46',
      isQuickCommerce: true,
      coverage: 'metros',
      buildSearchUrl: (String query, {String? pincode}) {
        final encoded = Uri.encodeComponent(query);
        return 'https://blinkit.com/s/?q=$encoded';
      },
    ),
    model.Platform(
      id: 'zepto',
      name: 'Zepto',
      logoAsset: 'assets/images/zepto.png',
      color: '0xFF7B2D8E',
      isQuickCommerce: true,
      coverage: 'metros',
      buildSearchUrl: (String query, {String? pincode}) {
        final encoded = Uri.encodeComponent(query);
        return 'https://www.zeptonow.com/search?query=$encoded';
      },
    ),
    model.Platform(
      id: 'swiggy',
      name: 'Swiggy Instamart',
      logoAsset: 'assets/images/swiggy.png',
      color: '0xFFFC8019',
      isQuickCommerce: true,
      coverage: 'metros',
      buildSearchUrl: (String query, {String? pincode}) {
        final encoded = Uri.encodeComponent(query);
        return 'https://www.swiggy.com/instamart/search?query=$encoded';
      },
    ),
    model.Platform(
      id: 'bigbasket',
      name: 'BigBasket',
      logoAsset: 'assets/images/bigbasket.png',
      color: '0xFF84C225',
      isQuickCommerce: false,
      coverage: 'select-cities',
      buildSearchUrl: (String query, {String? pincode}) {
        final encoded = Uri.encodeComponent(query);
        return 'https://www.bigbasket.com/ps/?q=$encoded';
      },
    ),
    model.Platform(
      id: 'jiomart',
      name: 'JioMart',
      logoAsset: 'assets/images/jiomart.png',
      color: '0xFF0078AD',
      isQuickCommerce: false,
      coverage: 'pan-india',
      buildSearchUrl: (String query, {String? pincode}) {
        final encoded = Uri.encodeComponent(query);
        final base = 'https://www.jiomart.com/search/$encoded';
        if (pincode != null && pincode.isNotEmpty) {
          return '$base?pincode=$pincode';
        }
        return base;
      },
    ),
    model.Platform(
      id: 'amazon',
      name: 'Amazon Fresh',
      logoAsset: 'assets/images/amazon.png',
      color: '0xFFFF9900',
      isQuickCommerce: false,
      coverage: 'select-cities',
      buildSearchUrl: (String query, {String? pincode}) {
        final encoded = Uri.encodeComponent(query);
        return 'https://www.amazon.in/s?k=$encoded&i=nowstore';
      },
    ),
    model.Platform(
      id: 'flipkart',
      name: 'Flipkart Grocery',
      logoAsset: 'assets/images/flipkart.png',
      color: '0xFF2874F0',
      isQuickCommerce: false,
      coverage: 'pan-india',
      buildSearchUrl: (String query, {String? pincode}) {
        final encoded = Uri.encodeComponent(query);
        return 'https://www.flipkart.com/search?q=$encoded&marketplace=GROCERY';
      },
    ),
    model.Platform(
      id: 'milkbasket',
      name: 'Milkbasket',
      logoAsset: 'assets/images/milkbasket.png',
      color: '0xFF1A73E8',
      isQuickCommerce: true,
      coverage: 'select-cities',
      buildSearchUrl: (String query, {String? pincode}) {
        final encoded = Uri.encodeComponent(query);
        return 'https://www.milkbasket.com/search/$encoded';
      },
    ),
    model.Platform(
      id: 'shopsy',
      name: 'Shopsy',
      logoAsset: 'assets/images/shopsy.png',
      color: '0xFFE91E63',
      isQuickCommerce: false,
      coverage: 'pan-india',
      buildSearchUrl: (String query, {String? pincode}) {
        final encoded = Uri.encodeComponent(query);
        return 'https://www.shopsy.in/search?q=$encoded';
      },
    ),
  ];

  /// Get a platform by its ID.
  static model.Platform? getById(String id) {
    try {
      return platforms.firstWhere((p) => p.id == id);
    } catch (_) {
      return null;
    }
  }
}
