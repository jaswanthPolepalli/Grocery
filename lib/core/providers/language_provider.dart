import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Available second-language options.
class LanguageOption {
  final String code;
  final String label;
  final String nativeLabel;

  const LanguageOption({
    required this.code,
    required this.label,
    required this.nativeLabel,
  });

  String get displayLabel => '$label ($nativeLabel)';
}

const List<LanguageOption> availableLanguages = [
  LanguageOption(code: 'te', label: 'Telugu', nativeLabel: 'తెలుగు'),
  LanguageOption(code: 'ta', label: 'Tamil', nativeLabel: 'தமிழ்'),
  LanguageOption(code: 'hi', label: 'Hindi', nativeLabel: 'हिन्दी'),
];

const _kSecondLangEnabledKey = 'second_language_enabled';
const _kSecondLangCodeKey = 'second_language_code';

/// Whether the second language subtitle is enabled (default: true).
final secondLanguageEnabledProvider =
    StateNotifierProvider<_BoolPrefNotifier, bool>((ref) {
  return _BoolPrefNotifier(_kSecondLangEnabledKey, defaultValue: true);
});

/// The selected second-language code (default: 'te' for Telugu).
final secondLanguageCodeProvider =
    StateNotifierProvider<_StringPrefNotifier, String>((ref) {
  return _StringPrefNotifier(_kSecondLangCodeKey, defaultValue: 'te');
});

// ── Internal notifiers with SharedPreferences persistence ──

class _BoolPrefNotifier extends StateNotifier<bool> {
  final String _key;

  _BoolPrefNotifier(this._key, {required bool defaultValue})
      : super(defaultValue) {
    _load(defaultValue);
  }

  Future<void> _load(bool fallback) async {
    final prefs = await SharedPreferences.getInstance();
    state = prefs.getBool(_key) ?? fallback;
  }

  Future<void> toggle() async {
    state = !state;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_key, state);
  }

  Future<void> setValue(bool value) async {
    state = value;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_key, value);
  }
}

class _StringPrefNotifier extends StateNotifier<String> {
  final String _key;

  _StringPrefNotifier(this._key, {required String defaultValue})
      : super(defaultValue) {
    _load(defaultValue);
  }

  Future<void> _load(String fallback) async {
    final prefs = await SharedPreferences.getInstance();
    state = prefs.getString(_key) ?? fallback;
  }

  Future<void> setValue(String value) async {
    state = value;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_key, value);
  }
}
