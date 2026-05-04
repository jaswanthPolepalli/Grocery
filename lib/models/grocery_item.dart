/// Represents a grocery item in the catalog.
class GroceryItem {
  final String id;
  final String name;
  final String nameHindi;
  final String nameTelugu;
  final String nameTamil;
  final String category;
  final String subcategory;
  final String imageUrl;
  final String unit; // e.g., "kg", "litre", "pack"
  final List<String> commonBrands;
  final int popularity; // higher = more popular
  final List<String> searchAliases; // alternate names for search

  const GroceryItem({
    required this.id,
    required this.name,
    this.nameHindi = '',
    this.nameTelugu = '',
    this.nameTamil = '',
    required this.category,
    this.subcategory = '',
    this.imageUrl = '',
    this.unit = 'kg',
    this.commonBrands = const [],
    this.popularity = 0,
    this.searchAliases = const [],
  });

  /// Returns the local name for the given language code.
  /// Codes: 'te' = Telugu, 'ta' = Tamil, 'hi' = Hindi, '' = none.
  String getLocalName(String langCode) {
    switch (langCode) {
      case 'te':
        return nameTelugu;
      case 'ta':
        return nameTamil;
      case 'hi':
        return nameHindi;
      default:
        return '';
    }
  }

  factory GroceryItem.fromMap(Map<String, dynamic> map, {String? docId}) {
    return GroceryItem(
      id: docId ?? map['id'] ?? '',
      name: map['name'] ?? '',
      nameHindi: map['nameHindi'] ?? '',
      nameTelugu: map['nameTelugu'] ?? '',
      nameTamil: map['nameTamil'] ?? '',
      category: map['category'] ?? '',
      subcategory: map['subcategory'] ?? '',
      imageUrl: map['imageUrl'] ?? '',
      unit: map['unit'] ?? 'kg',
      commonBrands: List<String>.from(map['commonBrands'] ?? []),
      popularity: map['popularity'] ?? 0,
      searchAliases: List<String>.from(map['searchAliases'] ?? []),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'name': name,
      'nameHindi': nameHindi,
      'nameTelugu': nameTelugu,
      'nameTamil': nameTamil,
      'category': category,
      'subcategory': subcategory,
      'imageUrl': imageUrl,
      'unit': unit,
      'commonBrands': commonBrands,
      'popularity': popularity,
      'searchAliases': searchAliases,
    };
  }

  /// Checks if item matches a search query (case-insensitive).
  bool matchesQuery(String query) {
    final q = query.toLowerCase().trim();
    if (q.isEmpty) return true;
    return name.toLowerCase().contains(q) ||
        nameHindi.toLowerCase().contains(q) ||
        nameTelugu.toLowerCase().contains(q) ||
        nameTamil.toLowerCase().contains(q) ||
        category.toLowerCase().contains(q) ||
        searchAliases.any((alias) => alias.toLowerCase().contains(q)) ||
        commonBrands.any((brand) => brand.toLowerCase().contains(q));
  }

  GroceryItem copyWith({
    String? id,
    String? name,
    String? nameHindi,
    String? nameTelugu,
    String? nameTamil,
    String? category,
    String? subcategory,
    String? imageUrl,
    String? unit,
    List<String>? commonBrands,
    int? popularity,
    List<String>? searchAliases,
  }) {
    return GroceryItem(
      id: id ?? this.id,
      name: name ?? this.name,
      nameHindi: nameHindi ?? this.nameHindi,
      nameTelugu: nameTelugu ?? this.nameTelugu,
      nameTamil: nameTamil ?? this.nameTamil,
      category: category ?? this.category,
      subcategory: subcategory ?? this.subcategory,
      imageUrl: imageUrl ?? this.imageUrl,
      unit: unit ?? this.unit,
      commonBrands: commonBrands ?? this.commonBrands,
      popularity: popularity ?? this.popularity,
      searchAliases: searchAliases ?? this.searchAliases,
    );
  }
}
