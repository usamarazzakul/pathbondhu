import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pathbondhu/app/app.dart';
import 'package:pathbondhu/core/errors/result.dart';
import 'package:pathbondhu/domain/entities/user.dart';
import 'package:pathbondhu/domain/repositories/auth_repository.dart';
import 'package:pathbondhu/presentation/state/app_providers.dart';

final class _SignedOutAuthRepo implements AuthRepository {
  @override
  Future<Result<UserEntity?>> restoreSession() async => const Ok<UserEntity?>(null);

  @override
  Future<Result<AuthSession>> login({
    required String email,
    required String password,
    String deviceName = 'Test',
  }) => throw UnimplementedError();

  @override
  Future<Result<AuthSession>> register({
    required String name,
    required String email,
    required String password,
    String deviceName = 'Test',
  }) => throw UnimplementedError();

  @override
  Future<Result<void>> logout() async => const Ok<void>(null);
}

void main() {
  testWidgets('PathBondhuApp opens LoginScreen when signed out', (tester) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [authRepositoryProvider.overrideWithValue(_SignedOutAuthRepo())],
        child: const PathBondhuApp(),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('PathBondhu'), findsOneWidget);
    expect(find.text('Sign in'), findsWidgets);
    expect(find.text('Create account'), findsOneWidget);
  });
}
