/// Represents an e-commerce / quick-commerce platform.
class Platform {
  final String id;
  final String name;
  final String logoAsset; // asset path or URL
  final String color; // hex color for branding
  final bool isQuickCommerce;
  final String coverage; // 'metros', 'pan-india', 'select-cities'
  final String Function(String query, {String? pincode}) buildSearchUrl;

  const Platform({
    required this.id,
    required this.name,
    required this.logoAsset,
    required this.color,
    this.isQuickCommerce = false,
    this.coverage = 'pan-india',
    required this.buildSearchUrl,
  });
}
