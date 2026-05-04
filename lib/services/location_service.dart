import 'package:geolocator/geolocator.dart';
import 'package:geocoding/geocoding.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Service for handling location — GPS + manual pincode fallback.
class LocationService {
  static const String _keyPincode = 'user_pincode';
  static const String _keyCity = 'user_city';
  static const String _keyLat = 'user_lat';
  static const String _keyLng = 'user_lng';

  /// Attempt to get current position via GPS.
  Future<Position?> getCurrentPosition() async {
    bool serviceEnabled = await Geolocator.isLocationServiceEnabled();
    if (!serviceEnabled) return null;

    LocationPermission permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
      if (permission == LocationPermission.denied) return null;
    }
    if (permission == LocationPermission.deniedForever) return null;

    try {
      return await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.medium,
          timeLimit: Duration(seconds: 10),
        ),
      );
    } catch (_) {
      return null;
    }
  }

  /// Reverse geocode coordinates to get pincode and city.
  Future<Map<String, String>> reverseGeocode(double lat, double lng) async {
    try {
      final placemarks = await placemarkFromCoordinates(lat, lng);
      if (placemarks.isNotEmpty) {
        final place = placemarks.first;
        return {
          'pincode': place.postalCode ?? '',
          'city': place.locality ?? place.subAdministrativeArea ?? '',
          'area': place.subLocality ?? '',
        };
      }
    } catch (_) {}
    return {'pincode': '', 'city': '', 'area': ''};
  }

  /// Save location to SharedPreferences for quick access.
  Future<void> saveLocation({
    required String pincode,
    required String city,
    double? lat,
    double? lng,
  }) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_keyPincode, pincode);
    await prefs.setString(_keyCity, city);
    if (lat != null) await prefs.setDouble(_keyLat, lat);
    if (lng != null) await prefs.setDouble(_keyLng, lng);
  }

  /// Get saved pincode.
  Future<String> getSavedPincode() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(_keyPincode) ?? '';
  }

  /// Get saved city.
  Future<String> getSavedCity() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(_keyCity) ?? '';
  }

  /// Get full saved location.
  Future<Map<String, dynamic>> getSavedLocation() async {
    final prefs = await SharedPreferences.getInstance();
    return {
      'pincode': prefs.getString(_keyPincode) ?? '',
      'city': prefs.getString(_keyCity) ?? '',
      'lat': prefs.getDouble(_keyLat),
      'lng': prefs.getDouble(_keyLng),
    };
  }

  /// Check if location is saved.
  Future<bool> hasLocation() async {
    final pincode = await getSavedPincode();
    return pincode.isNotEmpty;
  }
}
