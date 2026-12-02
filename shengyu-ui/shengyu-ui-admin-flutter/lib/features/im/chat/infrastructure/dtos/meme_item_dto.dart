import 'package:shengyu_ui_admin_im/app/config/app_config.dart';
import 'package:shengyu_ui_admin_im/features/im/chat/domain/entities/meme_item.dart';

class MemeItemDto {
  const MemeItemDto({
    required this.id,
    required this.title,
    required this.url,
    required this.thumbUrl,
    required this.width,
    required this.height,
    required this.mimeType,
    required this.category,
    required this.tags,
  });

  factory MemeItemDto.fromJson(Map<String, dynamic> json) {
    final rawTags = json['tags'] as List<dynamic>? ?? const [];
    final rawUrl = json['url'] as String? ?? '';
    final rawThumbUrl = json['thumbUrl'] as String? ?? rawUrl;
    return MemeItemDto(
      id: json['id']?.toString() ?? '',
      title: json['title'] as String? ?? '',
      url: AppConfig.normalizeLocalUrl(rawUrl),
      thumbUrl: AppConfig.normalizeLocalUrl(rawThumbUrl),
      width: (json['width'] as num?)?.toInt() ?? 200,
      height: (json['height'] as num?)?.toInt() ?? 200,
      mimeType: json['mimeType'] as String? ?? 'image/jpeg',
      category: json['category'] as String? ?? '热门',
      tags: rawTags.map((e) => e.toString()).toList(growable: false),
    );
  }

  final String id;
  final String title;
  final String url;
  final String thumbUrl;
  final int width;
  final int height;
  final String mimeType;
  final String category;
  final List<String> tags;

  MemeItem toEntity() {
    return MemeItem(
      id: id,
      title: title,
      url: url,
      thumbUrl: thumbUrl.isNotEmpty ? thumbUrl : url,
      width: width,
      height: height,
      mimeType: mimeType,
      category: category,
      tags: tags,
    );
  }
}
