import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shengyu_ui_admin_im/core/network/api_result.dart';
import 'package:shengyu_ui_admin_im/core/network/dio_client.dart';

class NoticeItem {
  const NoticeItem({
    required this.id,
    required this.title,
    this.type = 1,
    this.content = '',
    this.readFlag = false,
    this.createTime,
  });

  final String id;
  final String title;
  final int type;
  final String content;
  final bool readFlag;
  final String? createTime;

  String get typeLabel => type == 2 ? '公告' : '通知';

  static String? formatTime(dynamic raw) {
    if (raw == null) return null;
    final str = raw.toString().trim();
    if (str.isEmpty || str == 'null') return null;
    DateTime? dt;
    if (raw is num) {
      final ms = raw.toInt();
      dt = DateTime.fromMillisecondsSinceEpoch(ms < 100000000000 ? ms * 1000 : ms);
    } else if (RegExp(r'^\d{10,13}$').hasMatch(str)) {
      final ms = int.parse(str);
      dt = DateTime.fromMillisecondsSinceEpoch(str.length == 10 ? ms * 1000 : ms);
    } else {
      dt = DateTime.tryParse(str.replaceFirst(' ', 'T'));
    }
    if (dt == null) return str.replaceFirst('T', ' ');
    final local = dt.toLocal();
    String p2(int v) => v.toString().padLeft(2, '0');
    return '${local.year}-${p2(local.month)}-${p2(local.day)} '
        '${p2(local.hour)}:${p2(local.minute)}:${p2(local.second)}';
  }

  factory NoticeItem.fromJson(Map<String, dynamic> json) {
    return NoticeItem(
      id: (json['id'] ?? '').toString(),
      title: (json['title'] ?? '').toString(),
      type: (json['type'] as num?)?.toInt() ?? 1,
      content: (json['content'] ?? '').toString(),
      readFlag: json['readFlag'] == true,
      createTime: formatTime(json['createTime']),
    );
  }
}

class NotifyMessageItem {
  const NotifyMessageItem({
    required this.id,
    this.templateCode,
    this.templateNickname,
    this.templateContent = '',
    this.templateParams = const {},
    this.templateType = 1,
    this.readStatus = false,
    this.createTime,
  });

  final String id;
  final String? templateCode;
  final String? templateNickname;
  final String templateContent;
  final Map<String, dynamic> templateParams;
  final int templateType;
  final bool readStatus;
  final String? createTime;

  bool get isBpmMessage =>
      (templateCode ?? '').toLowerCase().contains('bpm');

  String? get bpmInstanceId {
    final raw = templateParams['instanceId'] ??
        templateParams['processInstanceId'];
    final text = raw?.toString().trim() ?? '';
    return text.isNotEmpty ? text : null;
  }

  String? get bpmTaskId {
    final text = templateParams['taskId']?.toString().trim() ?? '';
    return text.isNotEmpty ? text : null;
  }

  factory NotifyMessageItem.fromJson(Map<String, dynamic> json) {
    final rawParams = json['templateParams'];
    final params = rawParams is Map
        ? Map<String, dynamic>.from(rawParams)
        : const <String, dynamic>{};
    return NotifyMessageItem(
      id: (json['id'] ?? '').toString(),
      templateCode: json['templateCode']?.toString(),
      templateNickname: json['templateNickname']?.toString(),
      templateContent: (json['templateContent'] ?? '').toString(),
      templateParams: params,
      templateType: (json['templateType'] as num?)?.toInt() ?? 1,
      readStatus: json['readStatus'] == true,
      createTime: NoticeItem.formatTime(json['createTime']),
    );
  }
}

final noticeApiClientProvider = Provider<NoticeApiClient>((ref) {
  return NoticeApiClient(ref.watch(dioProvider));
});

class NoticeApiClient {
  NoticeApiClient(this._dio);

  final Dio _dio;

  Future<({List<NoticeItem> list, int total})> fetchNoticePage({
    int pageNo = 1,
    int pageSize = 20,
    int? type,
    String? title,
    bool? onlyUnread,
  }) async {
    final response = await _dio.get<Map<String, dynamic>>(
      '/system/notice/page',
      queryParameters: {
        'pageNo': pageNo,
        'pageSize': pageSize,
        'type': ?type,
        if (title != null && title.trim().isNotEmpty) 'title': title.trim(),
        if (onlyUnread == true) 'onlyUnread': true,
      },
    );
    final result = ApiResult.fromJson<({List<NoticeItem> list, int total})>(
      response.data ?? const {},
      dataParser: (raw) {
        final map = raw is Map
            ? Map<String, dynamic>.from(raw)
            : const <String, dynamic>{};
        final rawList = map['list'] ?? const [];
        final list = rawList is List
            ? rawList
                .whereType<Map>()
                .map((e) => NoticeItem.fromJson(Map<String, dynamic>.from(e)))
                .toList()
            : <NoticeItem>[];
        return (list: list, total: (map['total'] as num?)?.toInt() ?? list.length);
      },
    );
    return result.requireData();
  }

  Future<NoticeItem?> fetchNoticeDetail(String id) async {
    final response = await _dio.get<Map<String, dynamic>>(
      '/system/notice/get',
      queryParameters: {'id': id},
    );
    final result = ApiResult.fromJson<NoticeItem?>(
      response.data ?? const {},
      dataParser: (raw) {
        if (raw is! Map) return null;
        return NoticeItem.fromJson(Map<String, dynamic>.from(raw));
      },
    );
    return result.requireData();
  }

  Future<({List<NotifyMessageItem> list, int total})> fetchNotifyPage({
    int pageNo = 1,
    int pageSize = 20,
    bool? readStatus,
  }) async {
    final response = await _dio.get<Map<String, dynamic>>(
      '/system/notify-message/my-page',
      queryParameters: {
        'pageNo': pageNo,
        'pageSize': pageSize,
        'readStatus': ?readStatus,
      },
    );
    final result = ApiResult.fromJson<({List<NotifyMessageItem> list, int total})>(
      response.data ?? const {},
      dataParser: (raw) {
        final map = raw is Map
            ? Map<String, dynamic>.from(raw)
            : const <String, dynamic>{};
        final rawList = map['list'] ?? const [];
        final list = rawList is List
            ? rawList
                .whereType<Map>()
                .map(
                  (e) =>
                      NotifyMessageItem.fromJson(Map<String, dynamic>.from(e)),
                )
                .toList()
            : <NotifyMessageItem>[];
        return (list: list, total: (map['total'] as num?)?.toInt() ?? list.length);
      },
    );
    return result.requireData();
  }

  Future<void> markNotifyRead(List<String> ids) async {
    if (ids.isEmpty) return;
    final response = await _dio.put<Map<String, dynamic>>(
      '/system/notify-message/update-read',
      queryParameters: {'ids': ids.join(',')},
    );
    ApiResult.fromJson<bool>(
      response.data ?? const {},
      dataParser: (raw) => raw == true,
    ).requireData();
  }

  Future<void> markAllNotifyRead() async {
    final response = await _dio.put<Map<String, dynamic>>(
      '/system/notify-message/update-all-read',
    );
    ApiResult.fromJson<bool>(
      response.data ?? const {},
      dataParser: (raw) => raw == true,
    ).requireData();
  }
}
