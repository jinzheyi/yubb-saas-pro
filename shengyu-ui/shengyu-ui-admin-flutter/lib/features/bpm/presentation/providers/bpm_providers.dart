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
