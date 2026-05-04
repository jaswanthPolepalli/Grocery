import 'dart:convert';
import 'package:http/http.dart' as http;
import '../../models/grocery_item.dart';
import '../../models/price_result.dart';
import '../../services/location_service.dart';

/// Fetches real prices from the GrocerEase backend API which scrapes
/// live data from Indian e-commerce platforms.
class PriceService {
  /// Backend API base URL. Change to your deployed URL in production.
  static const String _baseUrl = 'http://localhost:8001';

  /// Fetches price comparisons for a grocery item across all platforms.
  /// Returns results sorted by pricePerUnit (cheapest first).
  /// Automatically includes user's saved pincode for delivery filtering.
  static Future<PriceResponse> fetchPrices(
    GroceryItem item, {
    List<String>? platformIds,
    int limit = 5,
  }) async {
    try {
      // Get saved pincode for location-aware scraping
      final locationService = LocationService();
      final pincode = await locationService.getSavedPincode();

      final queryParams = {
        'query': item.name,
        'limit': limit.toString(),
      };
      if (platformIds != null && platformIds.isNotEmpty) {
        queryParams['platforms'] = platformIds.join(',');
      }
      if (pincode.isNotEmpty) {
        queryParams['pincode'] = pincode;
      }

      final uri = Uri.parse('$_baseUrl/prices').replace(queryParameters: queryParams);
      final response = await http.get(uri).timeout(const Duration(seconds: 30));

      if (response.statusCode == 200) {
        final data = json.decode(response.body) as Map<String, dynamic>;
        final results = (data['results'] as List<dynamic>? ?? [])
            .map((r) => PriceResult.fromJson(r as Map<String, dynamic>))
            .toList();

        final platformStatus = <String, PlatformStatus>{};
        final statusMap = data['platform_status'] as Map<String, dynamic>? ?? {};
        for (final entry in statusMap.entries) {
          final val = entry.value as Map<String, dynamic>;
          platformStatus[entry.key] = PlatformStatus(
            name: val['name'] ?? '',
            status: val['status'] ?? 'error',
            count: val['count'] ?? 0,
            searchUrl: val['search_url'] ?? '',
          );
        }

        return PriceResponse(
          results: results,
          platformStatus: platformStatus,
          totalResults: data['total_results'] ?? results.length,
          elapsedSeconds: (data['elapsed_seconds'] ?? 0).toDouble(),
          fromCache: data['from_cache'] ?? false,
          error: null,
        );
      } else {
        return PriceResponse.error(
          'Server returned ${response.statusCode}',
        );
      }
    } catch (e) {
      return PriceResponse.error(
        'Could not connect to price server. Make sure the backend is running.\n$e',
      );
    }
  }

  /// Check if the backend is reachable.
  static Future<bool> isBackendAvailable() async {
    try {
      final response = await http
          .get(Uri.parse('$_baseUrl/health'))
          .timeout(const Duration(seconds: 5));
      return response.statusCode == 200;
    } catch (_) {
      return false;
    }
  }
}

/// Status of a platform's scraping attempt.
class PlatformStatus {
  final String name;
  final String status; // "ok", "no_results", "error"
  final int count;
  final String searchUrl;

  const PlatformStatus({
    required this.name,
    required this.status,
    required this.count,
    this.searchUrl = '',
  });
}

/// Response from the price API.
class PriceResponse {
  final List<PriceResult> results;
  final Map<String, PlatformStatus> platformStatus;
  final int totalResults;
  final double elapsedSeconds;
  final bool fromCache;
  final String? error;

  const PriceResponse({
    required this.results,
    this.platformStatus = const {},
    this.totalResults = 0,
    this.elapsedSeconds = 0,
    this.fromCache = false,
    this.error,
  });

  bool get hasError => error != null;
  bool get isEmpty => results.isEmpty && !hasError;

  factory PriceResponse.error(String message) {
    return PriceResponse(
      results: [],
      error: message,
    );
  }
}
