import 'package:flutter_test/flutter_test.dart';
import 'package:pathbondhu/app/app.dart';

void main() {
  testWidgets('PathBondhuApp mounts with Daylight Study theme', (tester) async {
    await tester.pumpWidget(const PathBondhuApp());

    expect(find.text('PathBondhu'), findsOneWidget);
    expect(
      find.text('Keep learning, even when your connection drops.'),
      findsOneWidget,
    );
  });
}
