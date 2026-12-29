import '../../core/errors/result.dart';
import '../entities/user.dart';

/// Auth contract supporting login, register, restore, and full local wipe on logout.
abstract interface class AuthRepository {
  Future<Result<UserEntity?>> restoreSession();

  Future<Result<AuthSession>> login({
    required String email,
    required String password,
    String deviceName = 'PathBondhu Mobile',
  });

  Future<Result<AuthSession>> register({
    required String name,
    required String email,
    required String password,
    String deviceName = 'PathBondhu Mobile',
  });

  Future<Result<void>> logout();
}
