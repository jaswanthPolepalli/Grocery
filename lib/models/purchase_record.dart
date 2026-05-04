/// Tracks how often a user purchases a particular grocery item.
class PurchaseRecord {
  final String itemId;
  final String itemName;
  final String category;
  final int frequency;
  final DateTime lastPurchased;
  final List<String> platformsUsed;

  const PurchaseRecord({
    required this.itemId,
    required this.itemName,
    required this.category,
    this.frequency = 1,
    required this.lastPurchased,
    this.platformsUsed = const [],
  });

  factory PurchaseRecord.fromMap(Map<String, dynamic> map, {String? docId}) {
    return PurchaseRecord(
      itemId: docId ?? map['itemId'] ?? '',
      itemName: map['itemName'] ?? '',
      category: map['category'] ?? '',
      frequency: map['frequency'] ?? 1,
      lastPurchased: map['lastPurchased'] != null
          ? DateTime.fromMillisecondsSinceEpoch(map['lastPurchased'])
          : DateTime.now(),
      platformsUsed: List<String>.from(map['platformsUsed'] ?? []),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'itemId': itemId,
      'itemName': itemName,
      'category': category,
      'frequency': frequency,
      'lastPurchased': lastPurchased.millisecondsSinceEpoch,
      'platformsUsed': platformsUsed,
    };
  }

  PurchaseRecord copyWith({
    String? itemId,
    String? itemName,
    String? category,
    int? frequency,
    DateTime? lastPurchased,
    List<String>? platformsUsed,
  }) {
    return PurchaseRecord(
      itemId: itemId ?? this.itemId,
      itemName: itemName ?? this.itemName,
      category: category ?? this.category,
      frequency: frequency ?? this.frequency,
      lastPurchased: lastPurchased ?? this.lastPurchased,
      platformsUsed: platformsUsed ?? this.platformsUsed,
    );
  }
}
