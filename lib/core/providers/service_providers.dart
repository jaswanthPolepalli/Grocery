import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../services/firestore_service.dart';
import '../../services/location_service.dart';
import '../../services/grocery_data_service.dart';

/// Core service providers — shared across all features.

final firestoreServiceProvider = Provider<FirestoreService>((ref) {
  return FirestoreService();
});

final locationServiceProvider = Provider<LocationService>((ref) {
  return LocationService();
});

final groceryDataServiceProvider = Provider<GroceryDataService>((ref) {
  return GroceryDataService();
});

/// Whether the user has a saved delivery location.
final hasLocationProvider = FutureProvider<bool>((ref) async {
  final locationService = ref.read(locationServiceProvider);
  return locationService.hasLocation();
});
