import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pathbondhu/app/theme/app_theme.dart';
import 'package:pathbondhu/core/network/connectivity_service.dart';
import 'package:pathbondhu/domain/entities/progress.dart';
import 'package:pathbondhu/presentation/shared/offline_banner.dart';
import 'package:pathbondhu/presentation/shared/state_views.dart';
import 'package:pathbondhu/presentation/shared/sync_status_chip.dart';

Widget _wrap(Widget child, {Key? key, double textScale = 1.0, List<dynamic> overrides = const []}) =>
    ProviderScope(
      key: key,
      overrides: overrides.cast(),
      child: MaterialApp(
        theme: AppTheme.light,
        home: MediaQuery(
          data: MediaQueryData(textScaler: TextScaler.linear(textScale)),
          child: Scaffold(body: Center(child: child)),
        ),
      ),
    );

void main() {
  testWidgets('SyncStatusChip shows label and icon at 2.0x text scale', (tester) async {
    await tester.pumpWidget(
      _wrap(
        const SyncStatusChip(state: SyncBadgeState.pending, pendingCount: 3),
        textScale: 2.0,
      ),
    );
    expect(find.text('3 pending sync'), findsOneWidget);
    expect(find.byIcon(Icons.cloud_upload_outlined), findsOneWidget);
  });

  testWidgets('OfflineBanner appears offline and hides online', (tester) async {
    await tester.pumpWidget(
      _wrap(
        const OfflineBanner(),
        key: const ValueKey('offline'),
        overrides: [isOnlineProvider.overrideWith((_) => Stream.value(false))],
      ),
    );
    await tester.pump();
    expect(find.textContaining("You're offline — showing saved lessons"), findsOneWidget);

    await tester.pumpWidget(
      _wrap(
        const OfflineBanner(),
        key: const ValueKey('online'),
        overrides: [isOnlineProvider.overrideWith((_) => Stream.value(true))],
      ),
    );
    await tester.pump();
    expect(find.textContaining("You're offline — showing saved lessons"), findsNothing);
  });

  testWidgets('StateErrorView hides raw exception and fires retry', (tester) async {
    var retried = false;
    await tester.pumpWidget(
      _wrap(
        StateErrorView(
          error: Exception('internal stack leak'),
          onRetry: () => retried = true,
        ),
      ),
    );
    expect(find.textContaining('internal stack leak'), findsNothing);
    await tester.tap(find.text('Retry'));
    expect(retried, isTrue);
  });
}
