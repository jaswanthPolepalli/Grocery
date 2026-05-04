import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:firebase_core/firebase_core.dart';
import 'firebase_options.dart';
import 'core/theme/app_theme.dart';
import 'core/constants/app_strings.dart';
import 'core/providers/service_providers.dart';
import 'features/auth/providers/auth_provider.dart';
import 'features/auth/screens/phone_input_screen.dart';
import 'features/location/screens/location_setup_screen.dart';
import 'features/app_shell.dart';

/// Whether Firebase initialized successfully with real credentials.
bool _firebaseReady = false;

/// Check if using placeholder Firebase credentials.
bool get _isPlaceholderConfig {
  final opts = DefaultFirebaseOptions.currentPlatform;
  return opts.apiKey.contains('YOUR-API-KEY-HERE');
}

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  try {
    await Firebase.initializeApp(
      options: DefaultFirebaseOptions.currentPlatform,
    );
    _firebaseReady = !_isPlaceholderConfig;
  } catch (e) {
    debugPrint('⚠️  Firebase init failed (demo mode): $e');
  }

  if (!_firebaseReady) {
    debugPrint('🛒 Running in DEMO MODE — replace firebase_options.dart with real config');
  }

  runApp(
    const ProviderScope(
      child: GrocerEaseApp(),
    ),
  );
}

class GrocerEaseApp extends ConsumerWidget {
  const GrocerEaseApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return MaterialApp(
      title: AppStrings.appName,
      debugShowCheckedModeBanner: false,
      theme: AppTheme.lightTheme,
      home: const AuthGate(),
    );
  }
}

/// Routes to the correct screen based on authentication state.
class AuthGate extends ConsumerWidget {
  const AuthGate({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // If Firebase not configured, go straight to app (demo/UI preview mode)
    if (!_firebaseReady) {
      return const _LocationGate();
    }

    final authState = ref.watch(authStateProvider);

    return authState.when(
      data: (user) {
        if (user != null) {
          return const _LocationGate();
        }
        return const PhoneInputScreen();
      },
      loading: () => const Scaffold(
        body: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text('🛒', style: TextStyle(fontSize: 64)),
              SizedBox(height: 16),
              CircularProgressIndicator(color: AppColors.primary),
            ],
          ),
        ),
      ),
      error: (error, _) => Scaffold(
        body: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.error_outline,
                  size: 48, color: AppColors.error),
              const SizedBox(height: 16),
              Text('Error: $error'),
              const SizedBox(height: 16),
              ElevatedButton(
                onPressed: () => ref.invalidate(authStateProvider),
                child: const Text('Retry'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Checks if the user has a saved location; shows setup screen if not.
class _LocationGate extends ConsumerWidget {
  const _LocationGate();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final locationCheck = ref.watch(hasLocationProvider);

    return locationCheck.when(
      data: (hasLocation) {
        if (hasLocation) return const AppShell();
        return const LocationSetupScreen();
      },
      loading: () => const Scaffold(
        body: Center(child: CircularProgressIndicator()),
      ),
      error: (_, __) => const AppShell(), // fallback to app on error
    );
  }
}
