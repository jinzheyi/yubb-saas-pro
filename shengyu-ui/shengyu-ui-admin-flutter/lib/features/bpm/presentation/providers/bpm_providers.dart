import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shengyu_ui_admin_im/features/bpm/data/bpm_api_client.dart';
import 'package:shengyu_ui_admin_im/features/bpm/data/bpm_models.dart';

final bpmPendingCountProvider = FutureProvider.autoDispose<int>((ref) async {
  return ref.watch(bpmApiClientProvider).fetchPendingCount();
});

final bpmLaunchCategoriesProvider =
    FutureProvider.autoDispose<List<BpmProcessCategory>>((ref) async {
  return ref.watch(bpmApiClientProvider).fetchCategoryLaunchList();
});

final bpmLaunchOverviewProvider =
    FutureProvider.autoDispose<BpmLaunchOverview>((ref) async {
  return ref.watch(bpmApiClientProvider).fetchLaunchOverview();
});

final bpmLaunchDetailProvider = FutureProvider.autoDispose
    .family<BpmProcessItem, String>((ref, processId) async {
  return ref.watch(bpmApiClientProvider).fetchLaunchDetail(processId);
});

final bpmTaskListProvider = FutureProvider.autoDispose
    .family<BpmPageResult<BpmTaskItem>, BpmTabKind>((ref, tab) async {
  return ref.watch(bpmApiClientProvider).fetchTaskPage(tab);
});

typedef BpmDetailArgs = ({String instanceId, String? taskId});

final bpmApprovalDetailProvider = FutureProvider.autoDispose
    .family<BpmApprovalDetail, BpmDetailArgs>((ref, args) async {
  return ref.watch(bpmApiClientProvider).fetchApprovalInfo(
        instanceId: args.instanceId,
        taskId: args.taskId,
      );
});

final bpmTransferConfigProvider =
    FutureProvider.autoDispose<BpmTransferConfig?>((ref) async {
  return ref.watch(bpmApiClientProvider).fetchMyTransferConfig();
});

final bpmUserContextProvider =
    FutureProvider.autoDispose<Map<String, dynamic>>((ref) async {
  return ref.watch(bpmApiClientProvider).fetchBpmUserContext();
});

String _normalizeCalendarDateKey(dynamic raw) {
  if (raw == null) return '';
  if (raw is List && raw.length >= 3) {
    final y = raw[0].toString();
    final m = raw[1].toString().padLeft(2, '0');
    final d = raw[2].toString().padLeft(2, '0');
    return '$y-$m-$d';
  }
  final s = raw.toString();
  return s.length >= 10 ? s.substring(0, 10) : s;
}

final bpmWorkCalendarProvider = FutureProvider.autoDispose
    .family<Map<String, ({int dayType, String name})>, int>((ref, year) async {
  final list =
      await ref.watch(bpmApiClientProvider).fetchPublicWorkCalendar(year);
  final map = <String, ({int dayType, String name})>{};
  for (final item in list) {
    final key = _normalizeCalendarDateKey(item['calendarDate']);
    if (key.isEmpty) continue;
    final dayType = (item['dayType'] as num?)?.toInt() ?? 0;
    final name = (item['name'] ?? '').toString();
    map[key] = (dayType: dayType, name: name);
  }
  return map;
});
