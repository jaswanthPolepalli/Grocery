import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/providers/service_providers.dart';
import '../../home/providers/home_provider.dart';

/// First-run screen asking the user to set their delivery pincode / city
/// either via GPS auto-detect or manual entry.
class LocationSetupScreen extends ConsumerStatefulWidget {
  const LocationSetupScreen({super.key});

  @override
  ConsumerState<LocationSetupScreen> createState() =>
      _LocationSetupScreenState();
}

class _LocationSetupScreenState extends ConsumerState<LocationSetupScreen> {
  final _pincodeController = TextEditingController();
  final _cityController = TextEditingController();
  bool _isDetecting = false;
  bool _isSaving = false;
  String? _errorMessage;

  @override
  void dispose() {
    _pincodeController.dispose();
    _cityController.dispose();
    super.dispose();
  }

  // ─── Auto-detect via GPS ──────────────────────────────────

  Future<void> _detectLocation() async {
    setState(() {
      _isDetecting = true;
      _errorMessage = null;
    });

    try {
      final locationService = ref.read(locationServiceProvider);
      final position = await locationService.getCurrentPosition();

      if (position == null) {
        setState(() {
          _isDetecting = false;
          _errorMessage =
              'Could not access location. Please enter your pincode manually.';
        });
        return;
      }

      final geo = await locationService.reverseGeocode(
        position.latitude,
        position.longitude,
      );

      if (geo['pincode']!.isNotEmpty) {
        _pincodeController.text = geo['pincode']!;
        _cityController.text =
            geo['area']!.isNotEmpty ? '${geo['area']}, ${geo['city']}' : geo['city']!;

        await locationService.saveLocation(
          pincode: geo['pincode']!,
          city: _cityController.text,
          lat: position.latitude,
          lng: position.longitude,
        );

        ref.invalidate(userLocationProvider);

        if (mounted) _navigateToApp();
      } else {
        setState(() {
          _errorMessage =
              'Could not determine your pincode. Please enter it manually.';
        });
      }
    } catch (e) {
      setState(() {
        _errorMessage = 'Location detection failed. Please try manually.';
      });
    } finally {
      if (mounted) setState(() => _isDetecting = false);
    }
  }

  // ─── Manual save ──────────────────────────────────────────

  Future<void> _saveManualLocation() async {
    final pincode = _pincodeController.text.trim();
    if (pincode.length != 6) {
      setState(() => _errorMessage = 'Please enter a valid 6-digit pincode.');
      return;
    }

    setState(() {
      _isSaving = true;
      _errorMessage = null;
    });

    try {
      final locationService = ref.read(locationServiceProvider);
      final city = _cityController.text.trim();

      await locationService.saveLocation(
        pincode: pincode,
        city: city.isNotEmpty ? city : 'India',
      );

      ref.invalidate(userLocationProvider);

      if (mounted) _navigateToApp();
    } catch (e) {
      setState(() => _errorMessage = 'Failed to save location.');
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  void _navigateToApp() {
    // Invalidate so _LocationGate in main.dart rebuilds and shows AppShell
    ref.invalidate(hasLocationProvider);
  }

  // ─── Build ────────────────────────────────────────────────

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 40),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const SizedBox(height: 40),

              // Illustration / emoji header
              Center(
                child: Column(
                  children: [
                    const Text('📍', style: TextStyle(fontSize: 64)),
                    const SizedBox(height: 16),
                    Text(
                      'Set your delivery location',
                      style:
                          Theme.of(context).textTheme.headlineSmall?.copyWith(
                                fontWeight: FontWeight.bold,
                              ),
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'We\'ll show you platforms that deliver to your area',
                      style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                            color: AppColors.textSecondary,
                          ),
                      textAlign: TextAlign.center,
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 40),

              // ── GPS Detect Button ──
              SizedBox(
                width: double.infinity,
                height: 52,
                child: ElevatedButton.icon(
                  onPressed: _isDetecting ? null : _detectLocation,
                  icon: _isDetecting
                      ? const SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white,
                          ),
                        )
                      : const Icon(Icons.my_location),
                  label: Text(
                    _isDetecting ? 'Detecting...' : 'Use GPS to detect',
                  ),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.primary,
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                ),
              ),

              const SizedBox(height: 24),

              // ── Divider ──
              Row(
                children: [
                  Expanded(child: Divider(color: AppColors.border)),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    child: Text(
                      'OR enter manually',
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                            color: AppColors.textHint,
                          ),
                    ),
                  ),
                  Expanded(child: Divider(color: AppColors.border)),
                ],
              ),

              const SizedBox(height: 24),

              // ── Pincode field ──
              Text(
                'Pincode *',
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                      fontWeight: FontWeight.w600,
                    ),
              ),
              const SizedBox(height: 8),
              TextField(
                controller: _pincodeController,
                keyboardType: TextInputType.number,
                maxLength: 6,
                inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                decoration: InputDecoration(
                  hintText: 'e.g. 400001',
                  counterText: '',
                  prefixIcon: const Icon(Icons.pin_drop_outlined),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide:
                        const BorderSide(color: AppColors.primary, width: 2),
                  ),
                ),
              ),

              const SizedBox(height: 16),

              // ── City field (optional) ──
              Text(
                'City (optional)',
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                      fontWeight: FontWeight.w600,
                    ),
              ),
              const SizedBox(height: 8),
              TextField(
                controller: _cityController,
                textCapitalization: TextCapitalization.words,
                decoration: InputDecoration(
                  hintText: 'e.g. Mumbai',
                  prefixIcon: const Icon(Icons.location_city_outlined),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide:
                        const BorderSide(color: AppColors.primary, width: 2),
                  ),
                ),
              ),

              const SizedBox(height: 24),

              // ── Error message ──
              if (_errorMessage != null)
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(12),
                  margin: const EdgeInsets.only(bottom: 16),
                  decoration: BoxDecoration(
                    color: AppColors.error.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Row(
                    children: [
                      const Icon(Icons.info_outline,
                          size: 18, color: AppColors.error),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          _errorMessage!,
                          style: const TextStyle(
                            color: AppColors.error,
                            fontSize: 13,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),

              // ── Continue button ──
              SizedBox(
                width: double.infinity,
                height: 52,
                child: ElevatedButton(
                  onPressed: _isSaving ? null : _saveManualLocation,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.secondary,
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  child: _isSaving
                      ? const SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white,
                          ),
                        )
                      : const Text(
                          'Continue',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                ),
              ),

              const SizedBox(height: 16),

              // ── Skip option ──
              Center(
                child: TextButton(
                  onPressed: () => _navigateToApp(),
                  child: Text(
                    'Skip for now',
                    style: TextStyle(
                      color: AppColors.textHint,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
