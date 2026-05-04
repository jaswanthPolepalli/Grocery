import 'package:flutter/material.dart';
import '../../../core/theme/app_theme.dart';
import '../../../models/platform.dart' as model;

/// A card showing a platform's branding with a "Search on [Platform]" button.
class PlatformLinkCard extends StatelessWidget {
  final model.Platform platform;
  final String searchUrl;
  final VoidCallback onTap;

  const PlatformLinkCard({
    super.key,
    required this.platform,
    required this.searchUrl,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final brandColor = Color(int.parse(platform.color));

    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: AppColors.border),
        ),
        child: Row(
          children: [
            // Platform logo placeholder
            Container(
              width: 48,
              height: 48,
              decoration: BoxDecoration(
                color: brandColor.withOpacity(0.15),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Center(
                child: Text(
                  _getInitials(platform.name),
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                    color: brandColor,
                  ),
                ),
              ),
            ),
            const SizedBox(width: 14),
            // Platform info
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    platform.name,
                    style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                          fontWeight: FontWeight.w600,
                        ),
                  ),
                  const SizedBox(height: 2),
                  Row(
                    children: [
                      if (platform.isQuickCommerce) ...[
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 6, vertical: 1),
                          decoration: BoxDecoration(
                            color: AppColors.accentLight,
                            borderRadius: BorderRadius.circular(4),
                          ),
                          child: Text(
                            '⚡ Quick',
                            style: Theme.of(context)
                                .textTheme
                                .labelSmall
                                ?.copyWith(
                                  color: AppColors.accent,
                                  fontWeight: FontWeight.w500,
                                  fontSize: 10,
                                ),
                          ),
                        ),
                        const SizedBox(width: 6),
                      ],
                      Text(
                        _coverageLabel(platform.coverage),
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
                              color: AppColors.textHint,
                              fontSize: 11,
                            ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            // CTA button
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
              decoration: BoxDecoration(
                color: brandColor,
                borderRadius: BorderRadius.circular(8),
              ),
              child: Text(
                'Search',
                style: Theme.of(context).textTheme.labelMedium?.copyWith(
                      color: _textColorForBg(brandColor),
                      fontWeight: FontWeight.w600,
                    ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  String _getInitials(String name) {
    final words = name.split(' ');
    if (words.length >= 2) {
      return '${words[0][0]}${words[1][0]}'.toUpperCase();
    }
    return name.substring(0, 2).toUpperCase();
  }

  String _coverageLabel(String coverage) {
    switch (coverage) {
      case 'metros':
        return 'Metro cities';
      case 'pan-india':
        return 'Pan India';
      case 'select-cities':
        return 'Select cities';
      default:
        return coverage;
    }
  }

  Color _textColorForBg(Color bg) {
    // Use white text for dark backgrounds, dark text for light
    final luminance = bg.computeLuminance();
    return luminance > 0.5 ? AppColors.textPrimary : Colors.white;
  }
}
