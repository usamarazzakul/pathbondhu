import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'app/app.dart';
import 'app/l10n/app_strings.dart';
import 'core/storage/local_database.dart';
import 'presentation/state/preferences_notifier.dart';

/// Composition root: restores preferences, licenses, and SQLite before paint.
Future<void> bootstrap() async {
  WidgetsFlutterBinding.ensureInitialized();
  _registerFontLicenses();

  const prefs = AppPrefsStore();
  final localDb = await LocalDatabase.open();
  final initialTheme = await prefs.readThemeMode();
  final initialHaptics = await prefs.readHapticsEnabled();
  final initialLocale = await prefs.readLocale();

  runApp(
    ProviderScope(
      overrides: [
        localDatabaseProvider.overrideWithValue(localDb),
        appPrefsStoreProvider.overrideWithValue(prefs),
        initialThemeModeProvider.overrideWithValue(initialTheme),
        initialHapticsEnabledProvider.overrideWithValue(initialHaptics),
        initialLocaleProvider.overrideWithValue(initialLocale),
      ],
      child: const PathBondhuApp(),
    ),
  );
}

void _registerFontLicenses() {
  LicenseRegistry.addLicense(() async* {
    final spaceGrotesk = await rootBundle.loadString(
      'assets/fonts/licenses/SpaceGrotesk-OFL.txt',
    );
    yield LicenseEntryWithLineBreaks(
      const <String>['SpaceGrotesk'],
      spaceGrotesk,
    );
    final inter = await rootBundle.loadString(
      'assets/fonts/licenses/Inter-OFL.txt',
    );
    yield LicenseEntryWithLineBreaks(const <String>['Inter'], inter);
  });
}
