import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/errors/failure.dart';
import '../../core/errors/result.dart';
import '../../domain/entities/user.dart';
import 'app_providers.dart';

/// Auth session ViewModel backed by `AuthRepository`.
class AuthNotifier extends AsyncNotifier<UserEntity?> {
  @override
  Future<UserEntity?> build() async {
    final result = await ref.read(authRepositoryProvider).restoreSession();
    return switch (result) {
      Ok<UserEntity?>(:final value) => () {
        if (value != null) {
          unawaited(ref.read(wsClientProvider).connect());
        }
        return value;
      }(),
      Err<UserEntity?>() => null,
    };
  }

  Future<Failure?> login({
    required String email,
    required String password,
  }) async {
    final result = await ref
        .read(authRepositoryProvider)
        .login(email: email, password: password);
    if (!ref.mounted) return null;
    switch (result) {
      case Ok<AuthSession>(:final value):
        state = AsyncData<UserEntity?>(value.user);
        unawaited(ref.read(wsClientProvider).connect());
        return null;
      case Err<AuthSession>(:final failure):
        return failure;
    }
  }

  Future<Failure?> register({
    required String name,
    required String email,
    required String password,
  }) async {
    final result = await ref
        .read(authRepositoryProvider)
        .register(name: name, email: email, password: password);
    if (!ref.mounted) return null;
    switch (result) {
      case Ok<AuthSession>(:final value):
        state = AsyncData<UserEntity?>(value.user);
        unawaited(ref.read(wsClientProvider).connect());
        return null;
      case Err<AuthSession>(:final failure):
        return failure;
    }
  }

  Future<void> logout() async {
    await ref.read(wsClientProvider).disconnect();
    await ref.read(authRepositoryProvider).logout();
    if (!ref.mounted) return;
    state = const AsyncData<UserEntity?>(null);
  }
}

final AsyncNotifierProvider<AuthNotifier, UserEntity?> authProvider =
    AsyncNotifierProvider<AuthNotifier, UserEntity?>(AuthNotifier.new);
