import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:url_launcher/url_launcher.dart';

/// Utility to open URLs (deep links to platforms).
class UrlHelper {
  UrlHelper._();

  /// Opens a URL. On web opens a new tab, on mobile tries native app first.
  static Future<bool> openUrl(String url) async {
    final uri = Uri.parse(url);
    try {
      if (kIsWeb) {
        // On web, open in a new browser tab
        return await launchUrl(
          uri,
          webOnlyWindowName: '_blank',
        );
      }
      // On mobile, try external app first (e.g., Blinkit app)
      final launched = await launchUrl(
        uri,
        mode: LaunchMode.externalApplication,
      );
      return launched;
    } catch (_) {
      // Fall back to in-app browser
      try {
        return await launchUrl(
          uri,
          mode: LaunchMode.inAppBrowserView,
        );
      } catch (_) {
        return false;
      }
    }
  }
}
