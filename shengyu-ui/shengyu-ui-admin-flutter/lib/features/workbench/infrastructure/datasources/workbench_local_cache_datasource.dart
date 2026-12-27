import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';
import 'package:shengyu_ui_admin_im/features/workbench/domain/entities/workbench_entities.dart';

/// 按 tenantId + userId 严格隔离的工作台首屏快照缓存（支撑 Stale-While-Revalidate 秒开）
class WorkbenchLocalCacheDataSource {
  static String _cacheKey(String tenantId, String userId) =>
      'workbench_home_snapshot_v1_${tenantId}_$userId';

  Future<WorkbenchHomeSnapshot?> read({
    required String tenantId,
    required String userId,
  }) async {
    if (tenantId.isEmpty || userId.isEmpty) return null;
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(_cacheKey(tenantId, userId));
      if (raw == null || raw.isEmpty) return null;
      final decoded = jsonDecode(raw);
      if (decoded is! Map) return null;
      return WorkbenchHomeSnapshot.fromJson(Map<String, dynamic>.from(decoded));
    } catch (_) {
      return null;
    }
  }

  Future<void> write({
    required String tenantId,
    required String userId,
    required WorkbenchHomeSnapshot snapshot,
  }) async {
    if (tenantId.isEmpty || userId.isEmpty) return;
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(
        _cacheKey(tenantId, userId),
        jsonEncode(snapshot.toJson()),
      );
    } catch (_) {
      // 忽略本地存储写入异常，不阻塞业务主链路
    }
  }
}
