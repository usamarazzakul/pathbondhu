import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'app/app.dart';
import 'core/storage/local_database.dart';

/// Composition root: initializes bundled font licenses and SQLite before paint.
Future<void> bootstrap() async {
  WidgetsFlutterBinding.ensureInitialized();
  _registerFontLicenses();

  final localDb = await LocalDatabase.open();

  runApp(
    ProviderScope(
      overrides: [
        localDatabaseProvider.overrideWithValue(localDb),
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
