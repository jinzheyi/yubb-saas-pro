import 'dart:convert';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:shengyu_ui_admin_im/app/config/app_config.dart';

/// 手写签名弹窗（落笔渲染为 PNG 字节流，供上传至 /infra/file/upload 存 URL）
class BpmSignaturePadDialog extends StatefulWidget {
  const BpmSignaturePadDialog({super.key});

  static Future<Uint8List?> show(BuildContext context) {
    return showDialog<Uint8List?>(
      context: context,
      barrierDismissible: false,
      builder: (_) => const BpmSignaturePadDialog(),
    );
  }

  @override
  State<BpmSignaturePadDialog> createState() => _BpmSignaturePadDialogState();
}

class _BpmSignaturePadDialogState extends State<BpmSignaturePadDialog> {
  final GlobalKey _padKey = GlobalKey();
  final List<List<Offset>> _strokes = [];
  List<Offset> _current = [];

  Size _padSize() {
    final box = _padKey.currentContext?.findRenderObject() as RenderBox?;
    if (box != null && box.hasSize && !box.size.isEmpty) {
      return box.size;
    }
    return const Size(340, 220);
  }

  Offset _clampToPad(Offset local) {
    final size = _padSize();
    return Offset(
      local.dx.clamp(0.0, size.width),
      local.dy.clamp(0.0, size.height),
    );
  }

  Future<void> _exportAndPop() async {
    if (_strokes.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('请先手写签名')),
      );
      return;
    }
    const width = 600.0;
    const height = 260.0;
    final srcSize = _padSize();
    final scaleX = width / srcSize.width;
    final scaleY = height / srcSize.height;
    final recorder = ui.PictureRecorder();
    final canvas = Canvas(recorder);
    canvas.drawRect(
      const Rect.fromLTWH(0, 0, width, height),
      Paint()..color = Colors.white,
    );
    final paint = Paint()
      ..color = Colors.black
      ..strokeWidth = 3.2
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round
      ..style = PaintingStyle.stroke;

    for (final stroke in _strokes) {
      if (stroke.length < 2) continue;
      final path = Path()
        ..moveTo(stroke.first.dx * scaleX, stroke.first.dy * scaleY);
      for (var i = 1; i < stroke.length; i++) {
        path.lineTo(stroke[i].dx * scaleX, stroke[i].dy * scaleY);
      }
      canvas.drawPath(path, paint);
    }

    final picture = recorder.endRecording();
    final image = await picture.toImage(width.toInt(), height.toInt());
    final byteData = await image.toByteData(format: ui.ImageByteFormat.png);
    if (!mounted) return;
    Navigator.of(context).pop(byteData?.buffer.asUint8List());
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('手写签名'),
      content: SizedBox(
        width: 340,
        height: 220,
        child: Container(
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: Colors.grey.shade300),
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(9),
            child: GestureDetector(
              key: _padKey,
              behavior: HitTestBehavior.opaque,
              onPanStart: (details) {
                setState(() {
                  _current = [_clampToPad(details.localPosition)];
                  _strokes.add(_current);
                });
              },
              onPanUpdate: (details) {
                setState(() {
                  _current.add(_clampToPad(details.localPosition));
                });
              },
              child: CustomPaint(
                painter: _SignaturePainter(_strokes),
                size: Size.infinite,
              ),
            ),
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => setState(() => _strokes.clear()),
          child: const Text('清空'),
        ),
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('取消'),
        ),
        FilledButton(
          onPressed: _exportAndPop,
          child: const Text('确认签名'),
        ),
      ],
    );
  }
}

class _SignaturePainter extends CustomPainter {
  const _SignaturePainter(this.strokes);

  final List<List<Offset>> strokes;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = Colors.black87
      ..strokeWidth = 2.8
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round
      ..style = PaintingStyle.stroke;

    for (final stroke in strokes) {
      if (stroke.length < 2) continue;
      final path = Path()..moveTo(stroke.first.dx, stroke.first.dy);
      for (var i = 1; i < stroke.length; i++) {
        path.lineTo(stroke[i].dx, stroke[i].dy);
      }
      canvas.drawPath(path, paint);
    }
  }

  @override
  bool shouldRepaint(covariant _SignaturePainter oldDelegate) => true;
}

/// 通用电子签章渲染组件：兼容 HTTP URL、Base64 PNG/JPEG 与 SVG 演示签章
class BpmSignatureImage extends StatelessWidget {
  const BpmSignatureImage({
    super.key,
    required this.url,
    this.height = 40,
  });

  final String url;
  final double height;

  @override
  Widget build(BuildContext context) {
    final trimmed = url.trim();
    if (trimmed.isEmpty) return const SizedBox.shrink();

    if (trimmed.startsWith('data:image/svg+xml')) {
      final decoded = _decodeSvgUri(trimmed);
      final textMatch = RegExp(r'<text[^>]*>([^<]+)</text>').firstMatch(decoded);
      final label = textMatch?.group(1)?.trim() ?? '已签章';
      final isDark = Theme.of(context).brightness == Brightness.dark;
      return Align(
        alignment: Alignment.centerLeft,
        child: Container(
          constraints: BoxConstraints(minHeight: height * 0.72),
          padding: const EdgeInsets.symmetric(horizontal: 2, vertical: 2),
          decoration: BoxDecoration(
            border: Border(
              bottom: BorderSide(
                color: (isDark ? Colors.white : const Color(0xFF1E293B))
                    .withValues(alpha: 0.18),
                width: 0.8,
              ),
            ),
          ),
          child: Text(
            label,
            style: TextStyle(
              fontSize: 18,
              height: 1.25,
              fontWeight: FontWeight.w600,
              fontStyle: FontStyle.italic,
              fontFamily: 'serif',
              color: isDark ? const Color(0xFFE2E8F0) : const Color(0xFF1E293B),
              letterSpacing: 2.0,
            ),
          ),
        ),
      );
    }

    if (trimmed.startsWith('data:image/')) {
      final commaIdx = trimmed.indexOf(',');
      if (commaIdx > 0) {
        try {
          final bytes = base64Decode(trimmed.substring(commaIdx + 1));
          return Image.memory(bytes, height: height, fit: BoxFit.contain);
        } catch (_) {
          return const SizedBox.shrink();
        }
      }
    }

    final resolvedUrl = AppConfig.normalizeLocalUrl(trimmed);
    return Image.network(
      resolvedUrl,
      height: height,
      fit: BoxFit.contain,
      errorBuilder: (_, _, _) => const SizedBox.shrink(),
    );
  }

  static String _decodeSvgUri(String uri) {
    final commaIdx = uri.indexOf(',');
    if (commaIdx < 0) return uri;
    final body = uri.substring(commaIdx + 1);
    if (uri.substring(0, commaIdx).contains(';base64')) {
      try {
        return utf8.decode(base64Decode(body));
      } catch (_) {
        return body;
      }
    }
    try {
      return Uri.decodeComponent(body);
    } catch (_) {
      return body;
    }
  }
}
