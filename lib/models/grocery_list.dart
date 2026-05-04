/// Represents a saved grocery list (e.g., "Monthly Essentials").
class GroceryList {
  final String id;
  final String name;
  final List<GroceryListItem> items;
  final DateTime createdAt;
  final DateTime updatedAt;

  const GroceryList({
    required this.id,
    required this.name,
    this.items = const [],
    required this.createdAt,
    required this.updatedAt,
  });

  factory GroceryList.fromMap(Map<String, dynamic> map, {String? docId}) {
    return GroceryList(
      id: docId ?? map['id'] ?? '',
      name: map['name'] ?? '',
      items: (map['items'] as List<dynamic>?)
              ?.map((e) => GroceryListItem.fromMap(e as Map<String, dynamic>))
              .toList() ??
          [],
      createdAt: map['createdAt'] != null
          ? DateTime.fromMillisecondsSinceEpoch(map['createdAt'])
          : DateTime.now(),
      updatedAt: map['updatedAt'] != null
          ? DateTime.fromMillisecondsSinceEpoch(map['updatedAt'])
          : DateTime.now(),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'name': name,
      'items': items.map((e) => e.toMap()).toList(),
      'createdAt': createdAt.millisecondsSinceEpoch,
      'updatedAt': updatedAt.millisecondsSinceEpoch,
    };
  }

  GroceryList copyWith({
    String? id,
    String? name,
    List<GroceryListItem>? items,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return GroceryList(
      id: id ?? this.id,
      name: name ?? this.name,
      items: items ?? this.items,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }
}

/// A single item within a grocery list.
class GroceryListItem {
  final String itemId;
  final String itemName;
  final String quantity;
  final bool isChecked;

  const GroceryListItem({
    required this.itemId,
    required this.itemName,
    this.quantity = '1',
    this.isChecked = false,
  });

  factory GroceryListItem.fromMap(Map<String, dynamic> map) {
    return GroceryListItem(
      itemId: map['itemId'] ?? '',
      itemName: map['itemName'] ?? '',
      quantity: map['quantity'] ?? '1',
      isChecked: map['isChecked'] ?? false,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'itemId': itemId,
      'itemName': itemName,
      'quantity': quantity,
      'isChecked': isChecked,
    };
  }

  GroceryListItem copyWith({
    String? itemId,
    String? itemName,
    String? quantity,
    bool? isChecked,
  }) {
    return GroceryListItem(
      itemId: itemId ?? this.itemId,
      itemName: itemName ?? this.itemName,
      quantity: quantity ?? this.quantity,
      isChecked: isChecked ?? this.isChecked,
    );
  }
}
