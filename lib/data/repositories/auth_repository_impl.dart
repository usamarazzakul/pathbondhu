import 'package:dio/dio.dart';

import '../../core/errors/error_mapper.dart';
import '../../core/errors/result.dart';
import '../../core/storage/local_database.dart';
import '../../core/storage/token_store.dart';
import '../../domain/entities/user.dart';
import '../../domain/repositories/auth_repository.dart';
import '../datasources/local_cache_store.dart';
import '../models/auth_dto.dart';
import '../models/learning_dto.dart';

/// Auth implementation backed by REST endpoints + secure tokens + cached user.
final class AuthRepositoryImpl implements AuthRepository {
  AuthRepositoryImpl({
    required this._dio,
    required this._tokenStore,
    required this._cache,
    required this._localDb,
  });

  final Dio _dio;
  final TokenStore _tokenStore;
  final LocalCacheStore _cache;
  final LocalDatabase _localDb;

  static const String _userEntity = 'me_user';
  static const String _userKey = 'current';

  @override
  Future<Result<UserEntity?>> restoreSession() async {
    final tokens = await _tokenStore.readTokens();
    if (tokens == null) return const Ok<UserEntity?>(null);

    final cached = await _cache.getOne(_userEntity, _userKey);
    if (cached != null) {
      return Ok<UserEntity?>(AuthDto.parseUser(cached));
    }

    try {
      final res = await _dio.get<dynamic>('/me');
      final data = LearningDto.asMap(LearningDto.asMap(res.data)['data']);
      final user = AuthDto.parseUser(data);
      await _cache.put(_userEntity, _userKey, AuthDto.userToJson(user));
      return Ok<UserEntity?>(user);
    } on DioException catch (e) {
      return Err<UserEntity?>(ErrorMapper.fromDio(e));
    }
  }

  @override
  Future<Result<AuthSession>> login({
    required String email,
    required String password,
    String deviceName = 'PathBondhu Mobile',
  }) => _authenticate(
    '/auth/login',
    <String, dynamic>{
      'email': email.trim(),
      'password': password,
      'deviceName': deviceName,
    },
  );

  @override
  Future<Result<AuthSession>> register({
    required String name,
    required String email,
    required String password,
    String deviceName = 'PathBondhu Mobile',
  }) => _authenticate(
    '/auth/register',
    <String, dynamic>{
      'name': name.trim(),
      'email': email.trim(),
      'password': password,
      'deviceName': deviceName,
    },
  );

  Future<Result<AuthSession>> _authenticate(
    String path,
    Map<String, dynamic> body,
  ) async {
    try {
      final res = await _dio.post<dynamic>(path, data: body);
      final data = LearningDto.asMap(LearningDto.asMap(res.data)['data']);
      final (session, tokens) = AuthDto.parseAuthResult(data);
      await _tokenStore.saveTokens(tokens);
      await _cache.put(_userEntity, _userKey, AuthDto.userToJson(session.user));
      return Ok<AuthSession>(session);
    } on DioException catch (e) {
      return Err<AuthSession>(ErrorMapper.fromDio(e));
    } on Object catch (e) {
      return Err<AuthSession>(ErrorMapper.fromException(e));
    }
  }

  @override
  Future<Result<void>> logout() async {
    try {
      await _dio.post<dynamic>('/auth/logout');
    } on DioException {
      // Proceed to wipe local credentials and cursor even if offline.
    }
    await _tokenStore.clear();
    await _localDb.clearAllUserData();
    return const Ok<void>(null);
  }
}
