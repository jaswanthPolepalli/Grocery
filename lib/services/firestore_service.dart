import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/models.dart';

/// Service for all Firestore database operations.
class FirestoreService {
  final FirebaseFirestore _db = FirebaseFirestore.instance;

  // ─── User ──────────────────────────────────────────────────

  /// Create or update a user document.
  Future<void> saveUser(AppUser user) async {
    await _db.collection('users').doc(user.uid).set(
          user.toMap(),
          SetOptions(merge: true),
        );
  }

  /// Get user by UID.
  Future<AppUser?> getUser(String uid) async {
    final doc = await _db.collection('users').doc(uid).get();
    if (!doc.exists || doc.data() == null) return null;
    return AppUser.fromMap(doc.data()!, uid: uid);
  }

  // ─── Purchase History ──────────────────────────────────────

  /// Record a purchase (increment frequency, update timestamp).
  Future<void> recordPurchase({
    required String uid,
    required String itemId,
    required String itemName,
    required String category,
    required String platformUsed,
  }) async {
    final ref = _db
        .collection('users')
        .doc(uid)
        .collection('purchaseHistory')
        .doc(itemId);

    final doc = await ref.get();
    if (doc.exists) {
      await ref.update({
        'frequency': FieldValue.increment(1),
        'lastPurchased': DateTime.now().millisecondsSinceEpoch,
        'platformsUsed': FieldValue.arrayUnion([platformUsed]),
      });
    } else {
      await ref.set(PurchaseRecord(
        itemId: itemId,
        itemName: itemName,
        category: category,
        frequency: 1,
        lastPurchased: DateTime.now(),
        platformsUsed: [platformUsed],
      ).toMap());
    }
  }

  /// Get purchase history sorted by frequency (most bought first).
  Future<List<PurchaseRecord>> getPurchaseHistory(String uid) async {
    final snap = await _db
        .collection('users')
        .doc(uid)
        .collection('purchaseHistory')
        .orderBy('frequency', descending: true)
        .limit(50)
        .get();

    return snap.docs
        .map((doc) => PurchaseRecord.fromMap(doc.data(), docId: doc.id))
        .toList();
  }

  // ─── Grocery Lists ────────────────────────────────────────

  /// Save a grocery list.
  Future<void> saveGroceryList(String uid, GroceryList list) async {
    await _db
        .collection('users')
        .doc(uid)
        .collection('lists')
        .doc(list.id)
        .set(list.toMap());
  }

  /// Get all grocery lists for a user.
  Future<List<GroceryList>> getGroceryLists(String uid) async {
    final snap = await _db
        .collection('users')
        .doc(uid)
        .collection('lists')
        .orderBy('updatedAt', descending: true)
        .get();

    return snap.docs
        .map((doc) => GroceryList.fromMap(doc.data(), docId: doc.id))
        .toList();
  }

  /// Delete a grocery list.
  Future<void> deleteGroceryList(String uid, String listId) async {
    await _db
        .collection('users')
        .doc(uid)
        .collection('lists')
        .doc(listId)
        .delete();
  }

  // ─── Seed Items (admin) ───────────────────────────────────

  /// Upload seed items to Firestore (run once).
  Future<void> seedItems(List<GroceryItem> items) async {
    final batch = _db.batch();
    for (final item in items) {
      batch.set(_db.collection('items').doc(item.id), item.toMap());
    }
    await batch.commit();
  }

  /// Get all seed items from Firestore.
  Future<List<GroceryItem>> getAllItems() async {
    final snap = await _db
        .collection('items')
        .orderBy('popularity', descending: true)
        .get();
    return snap.docs
        .map((doc) => GroceryItem.fromMap(doc.data(), docId: doc.id))
        .toList();
  }
}
