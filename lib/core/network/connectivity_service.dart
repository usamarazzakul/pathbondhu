import 'dart:async';

import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Watches device connectivity changes and exposes a clean online/offline boolean.
abstract interface class ConnectivityService {
  Stream<bool> get onStatusChanged;
  Future<bool> checkOnline();
}

final class DeviceConnectivityService implements ConnectivityService {
  DeviceConnectivityService([Connectivity? connectivity])
    : _connectivity = connectivity ?? Connectivity();

  final Connectivity _connectivity;

  bool _hasConnection(List<ConnectivityResult> results) =>
      results.any((r) => r != ConnectivityResult.none);

  @override
  Stream<bool> get onStatusChanged =>
      _connectivity.onConnectivityChanged.map(_hasConnection).distinct();

  @override
  Future<bool> checkOnline() async {
    final results = await _connectivity.checkConnectivity();
    return _hasConnection(results);
  }
}

final Provider<ConnectivityService> connectivityServiceProvider =
    Provider<ConnectivityService>((ref) => DeviceConnectivityService());

/// Live online status stream watched by banners and the sync worker.
final StreamProvider<bool> isOnlineProvider = StreamProvider<bool>((ref) async* {
  final service = ref.watch(connectivityServiceProvider);
  yield await service.checkOnline();
  yield* service.onStatusChanged;
});
