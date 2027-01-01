import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shengyu_ui_admin_im/core/auth/auth_session_provider.dart';
import 'package:shengyu_ui_admin_im/core/error/app_error_mapper.dart';
import 'package:shengyu_ui_admin_im/core/network/api_exception.dart';
import 'package:shengyu_ui_admin_im/core/network/dio_client.dart';
import 'package:shengyu_ui_admin_im/features/im/badge/badge_service.dart';
import 'package:shengyu_ui_admin_im/features/workbench/domain/entities/workbench_entities.dart';
import 'package:shengyu_ui_admin_im/features/workbench/infrastructure/datasources/workbench_local_cache_datasource.dart';
import 'package:shengyu_ui_admin_im/features/workbench/infrastructure/datasources/workbench_remote_datasource.dart';

final workbenchRemoteDataSourceProvider = Provider<WorkbenchRemoteDataSource>((
  ref,
) {
  return WorkbenchRemoteDataSource(ref.watch(dioProvider));
});

final workbenchLocalCacheDataSourceProvider =
    Provider<WorkbenchLocalCacheDataSource>((ref) {
  return WorkbenchLocalCacheDataSource();
});

class WorkbenchHomeState {
  const WorkbenchHomeState({
    this.snapshot,
    this.isLoading = false,
    this.isRefreshing = false,
    this.errorMessage,
  });

  final WorkbenchHomeSnapshot? snapshot;
  final bool isLoading;
  final bool isRefreshing;
  final String? errorMessage;

  WorkbenchHomeState copyWith({
    WorkbenchHomeSnapshot? snapshot,
    bool? isLoading,
    bool? isRefreshing,
    String? errorMessage,
    bool clearError = false,
  }) {
    return WorkbenchHomeState(
      snapshot: snapshot ?? this.snapshot,
      isLoading: isLoading ?? this.isLoading,
      isRefreshing: isRefreshing ?? this.isRefreshing,
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
    );
  }
}

class WorkbenchHomeController extends StateNotifier<WorkbenchHomeState> {
  WorkbenchHomeController(
    this._remote,
    this._cache, {
    required this.tenantId,
    required this.userId,
    this.onSummarySynced,
  }) : super(const WorkbenchHomeState(isLoading: true)) {
    _bootstrap();
  }

  final WorkbenchRemoteDataSource _remote;
  final WorkbenchLocalCacheDataSource _cache;
  final String tenantId;
  final String userId;
  final void Function(WorkbenchSummary summary)? onSummarySynced;

  Future<void> _bootstrap() async {
    // 1. Stale-While-Revalidate：0ms 先读本地租户快照
    final cached = await _cache.read(tenantId: tenantId, userId: userId);
    if (!mounted) return;
    if (cached != null) {
      state = state.copyWith(
        snapshot: cached,
        isLoading: false,
        isRefreshing: true,
        clearError: true,
      );
    }
    await refresh();
  }

  Future<void> refresh() async {
    if (!mounted) return;
    state = state.copyWith(
      isLoading: state.snapshot == null,
      isRefreshing: state.snapshot != null,
      clearError: true,
    );
    try {
      final fresh = await _remote.fetchHome();
      if (!mounted) return;
      state = WorkbenchHomeState(snapshot: fresh);
      // 双向对齐：工作台首页拿到最新服务端汇总后立即同步至全局 BadgeService，
      // 彻底消除“工作台页内有角标、底部 Tab 无角标或数字滞后”的割裂问题。
      onSummarySynced?.call(fresh.summary);
      await _cache.write(
        tenantId: tenantId,
        userId: userId,
        snapshot: fresh,
      );
    } catch (e) {
      if (!mounted) return;
      // 401 会话失效时由全局 AuthResponseInterceptor 清理会话并自动跳转登录页，避免页面闪烁原始报错
      if (e is ApiException && e.code == 401) {
        state = state.copyWith(isLoading: false, isRefreshing: false);
        return;
      }
      state = state.copyWith(
        isLoading: false,
        isRefreshing: false,
        errorMessage: AppErrorMapper.map(e).message,
      );
    }
  }

  Future<void> updateCommonApps(List<String> commonAppCodes) async {
    final previous = state.snapshot;
    if (previous != null) {
      final optimistic = previous.copyWith(commonAppCodes: commonAppCodes);
      state = state.copyWith(snapshot: optimistic);
      await _cache.write(
        tenantId: tenantId,
        userId: userId,
        snapshot: optimistic,
      );
    }
    try {
      await _remote.savePreference(
        commonAppCodes: commonAppCodes,
        layoutMode: previous?.layoutMode ?? 'GRID',
      );
    } catch (e) {
      if (previous != null && mounted) {
        state = state.copyWith(snapshot: previous);
        await _cache.write(
          tenantId: tenantId,
          userId: userId,
          snapshot: previous,
        );
      }
      rethrow;
    }
  }
}

/// 监听 authSessionProvider 的 tenantId 与 userId，切企业时自动重建并隔离状态
final workbenchHomeProvider =
    StateNotifierProvider<WorkbenchHomeController, WorkbenchHomeState>((ref) {
  final session = ref.watch(authSessionProvider);
  return WorkbenchHomeController(
    ref.watch(workbenchRemoteDataSourceProvider),
    ref.watch(workbenchLocalCacheDataSourceProvider),
    tenantId: session.tenantId,
    userId: session.userId,
    onSummarySynced: (summary) {
      ref.read(badgeServiceProvider.notifier).syncWorkbenchSummary(
        pendingBpm: summary.pendingApprovalCount,
        unreadNotice: summary.unreadNoticeCount,
        unreadNotify: summary.unreadNotifyCount,
      );
    },
  );
});
