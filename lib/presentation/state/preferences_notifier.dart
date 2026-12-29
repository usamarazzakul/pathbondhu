import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

import '../../app/l10n/app_strings.dart';
import '../../app/theme/haptic_theme.dart';

/// Persists device-level UI preferences independently of user logout wipes.
final class AppPrefsStore {
  const AppPrefsStore([this._storage = const FlutterSecureStorage()]);

  final FlutterSecureStorage _storage;

  static const String _themeKey = 'pb_pref_theme_mode';
  static const String _hapticsKey = 'pb_pref_haptics';
  static const String _localeKey = 'pb_pref_locale';

  Future<ThemeMode> readThemeMode() async {
    try {
      final raw = await _storage.read(key: _themeKey);
      return switch (raw) {
        'dark' => ThemeMode.dark,
        'system' => ThemeMode.system,
        _ => ThemeMode.light,
      };
    } on Object {
      return ThemeMode.light;
    }
  }

  Future<void> writeThemeMode(ThemeMode mode) async {
    try {
      await _storage.write(key: _themeKey, value: mode.name);
    } on Object {
      // Ignore storage write failures on unsupported platforms/tests.
    }
  }

  Future<bool> readHapticsEnabled() async {
    try {
      final raw = await _storage.read(key: _hapticsKey);
      return raw != 'false';
    } on Object {
      return true;
    }
  }

  Future<void> writeHapticsEnabled(bool enabled) async {
    try {
      await _storage.write(key: _hapticsKey, value: enabled ? 'true' : 'false');
    } on Object {
      // Ignore storage write failures on unsupported platforms/tests.
    }
  }

  Future<AppLocale> readLocale() async {
    try {
      final raw = await _storage.read(key: _localeKey);
      return raw == 'bn' ? AppLocale.bn : AppLocale.en;
    } on Object {
      return AppLocale.en;
    }
  }

  Future<void> writeLocale(AppLocale locale) async {
    try {
      await _storage.write(key: _localeKey, value: locale.name);
    } on Object {
      // Ignore storage write failures on unsupported platforms/tests.
    }
  }
}

final Provider<AppPrefsStore> appPrefsStoreProvider = Provider<AppPrefsStore>(
  (ref) => const AppPrefsStore(),
);

final Provider<ThemeMode> initialThemeModeProvider = Provider<ThemeMode>(
  (ref) => ThemeMode.light,
);

final Provider<bool> initialHapticsEnabledProvider = Provider<bool>(
  (ref) => true,
);

class ThemeModeNotifier extends Notifier<ThemeMode> {
  @override
  ThemeMode build() => ref.watch(initialThemeModeProvider);

  void setMode(ThemeMode mode) {
    state = mode;
    unawaited(ref.read(appPrefsStoreProvider).writeThemeMode(mode));
  }
}

final NotifierProvider<ThemeModeNotifier, ThemeMode> themeModeProvider =
    NotifierProvider<ThemeModeNotifier, ThemeMode>(ThemeModeNotifier.new);

class HapticsEnabledNotifier extends Notifier<bool> {
  @override
  bool build() => ref.watch(initialHapticsEnabledProvider);

  void setEnabled(bool enabled) {
    state = enabled;
    unawaited(ref.read(appPrefsStoreProvider).writeHapticsEnabled(enabled));
  }
}

final NotifierProvider<HapticsEnabledNotifier, bool> hapticsEnabledProvider =
    NotifierProvider<HapticsEnabledNotifier, bool>(HapticsEnabledNotifier.new);

/// Fires a themed haptic slot once when the central app toggle is enabled.
void fireHaptic(
  BuildContext context,
  WidgetRef ref,
  Future<void> Function()? Function(HapticTheme haptics) slot,
) {
  if (!ref.read(hapticsEnabledProvider)) return;
  final cb = slot(HapticTheme.of(context));
  if (cb != null) unawaited(cb());
}

/// Switches active language immediately and persists it across restarts/logout.
void setAppLocale(WidgetRef ref, AppLocale locale) {
  ref.read(localeProvider.notifier).setLocale(locale);
  unawaited(ref.read(appPrefsStoreProvider).writeLocale(locale));
}
