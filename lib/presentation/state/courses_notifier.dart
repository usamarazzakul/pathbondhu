import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/errors/result.dart';
import '../../core/network/connectivity_service.dart';
import '../../data/datasources/learning_local_reader.dart';
import '../../domain/entities/course.dart';
import '../../domain/entities/playback.dart';
import '../../domain/entities/progress.dart';
import 'app_providers.dart';

enum MyCourseFilter { inProgress, completed, savedOffline }

class MyCourseFilterNotifier extends Notifier<MyCourseFilter> {
  @override
  MyCourseFilter build() => MyCourseFilter.inProgress;
  void setFilter(MyCourseFilter filter) => state = filter;
}

final NotifierProvider<MyCourseFilterNotifier, MyCourseFilter>
myCourseFilterProvider =
    NotifierProvider<MyCourseFilterNotifier, MyCourseFilter>(
      MyCourseFilterNotifier.new,
    );

class MyCoursesNotifier extends AsyncNotifier<List<EnrolledCourseItem>> {
  @override
  Future<List<EnrolledCourseItem>> build() async {
    final repo = ref.read(learningRepositoryProvider);
    final online = ref.read(isOnlineProvider).value ?? true;
    final res = await repo.loadMyCourses(refresh: online);
    return switch (res) {
      Ok<List<EnrolledCourseItem>>(:final value) => value,
      Err<List<EnrolledCourseItem>>(:final failure) => throw failure,
    };
  }

  Future<void> refresh() async {
    final res = await ref
        .read(learningRepositoryProvider)
        .loadMyCourses(refresh: true);
    if (!ref.mounted) return;
    if (res case Ok<List<EnrolledCourseItem>>(:final value)) {
      state = AsyncData<List<EnrolledCourseItem>>(value);
    }
  }
}

final AsyncNotifierProvider<MyCoursesNotifier, List<EnrolledCourseItem>>
myCoursesProvider =
    AsyncNotifierProvider<MyCoursesNotifier, List<EnrolledCourseItem>>(
      MyCoursesNotifier.new,
    );

class CatalogQueryNotifier extends Notifier<String> {
  @override
  String build() => '';
  void setQuery(String value) => state = value;
}

final NotifierProvider<CatalogQueryNotifier, String> catalogQueryProvider =
    NotifierProvider<CatalogQueryNotifier, String>(CatalogQueryNotifier.new);

class CatalogSortNotifier extends Notifier<CatalogSort> {
  @override
  CatalogSort build() => CatalogSort.popular;
  void setSort(CatalogSort value) => state = value;
}

final NotifierProvider<CatalogSortNotifier, CatalogSort> catalogSortProvider =
    NotifierProvider<CatalogSortNotifier, CatalogSort>(CatalogSortNotifier.new);

final catalogProvider = FutureProvider.autoDispose<List<CourseEntity>>((ref) async {
      final query = ref.watch(catalogQueryProvider);
      final sort = ref.watch(catalogSortProvider);
      final online = ref.read(isOnlineProvider).value ?? true;
      final res = await ref
          .read(learningRepositoryProvider)
          .loadCatalog(query: query, refresh: online);
      return switch (res) {
        Ok<List<CourseEntity>>(:final value) => sortCourses(value, sort),
        Err<List<CourseEntity>>(:final failure) => throw failure,
      };
    });

/// Coordinates manual & reconnect-triggered outbox push + delta pull cycles.
class SyncController extends Notifier<SyncDiagnostics> {
  bool _syncing = false;

  @override
  SyncDiagnostics build() {
    ref.listen<AsyncValue<bool>>(isOnlineProvider, (prev, next) {
      final wasOnline = prev?.value ?? false;
      final nowOnline = next.value ?? false;
      if (!wasOnline && nowOnline) {
        unawaited(syncNow());
      }
    });
    final ws = ref.read(wsClientProvider);
    final frameSub = ws.frames.listen((frame) {
      if (frame.type == 'sync.changed') unawaited(syncNow());
    });
    final statusSub = ws.statuses.listen((_) => unawaited(_refreshDiagnostics()));
    ref.onDispose(() {
      unawaited(frameSub.cancel());
      unawaited(statusSub.cancel());
    });
    unawaited(_refreshDiagnostics());
    return const SyncDiagnostics(
      isOnline: true,
      wsConnected: false,
      pendingCount: 0,
      cachedEntityCount: 0,
      cursor: null,
    );
  }

  Future<void> syncNow() async {
    if (_syncing) return;
    _syncing = true;
    try {
      final res = await ref.read(syncRepositoryProvider).syncNow();
      if (!ref.mounted) return;
      if (res case Ok<SyncRunResult>()) {
        ref.invalidate(myCoursesProvider);
        ref.invalidate(catalogProvider);
      }
      await _refreshDiagnostics();
    } finally {
      _syncing = false;
    }
  }

  Future<void> clearCache() async {
    await ref.read(syncRepositoryProvider).clearLocalCache();
    if (!ref.mounted) return;
    ref.invalidate(myCoursesProvider);
    ref.invalidate(catalogProvider);
    await _refreshDiagnostics();
  }

  Future<void> _refreshDiagnostics() async {
    final online = ref.read(isOnlineProvider).value ?? true;
    final ws = ref.read(wsClientProvider).status;
    final diag = await ref
        .read(syncRepositoryProvider)
        .getDiagnostics(
          isOnline: online,
          wsConnected: ws.name == 'authenticated',
        );
    if (ref.mounted) state = diag;
  }
}

final NotifierProvider<SyncController, SyncDiagnostics> syncControllerProvider =
    NotifierProvider<SyncController, SyncDiagnostics>(SyncController.new);
