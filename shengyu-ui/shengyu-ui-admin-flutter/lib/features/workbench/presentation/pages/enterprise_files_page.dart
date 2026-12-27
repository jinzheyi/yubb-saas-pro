import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:shengyu_ui_admin_im/app/router/route_args/file_preview_route_args.dart';
import 'package:shengyu_ui_admin_im/app/router/route_paths.dart';
import 'package:shengyu_ui_admin_im/app/theme/theme_colors.dart';
import 'package:shengyu_ui_admin_im/features/workbench/domain/entities/workbench_entities.dart';
import 'package:shengyu_ui_admin_im/features/workbench/presentation/providers/workbench_providers.dart';
import 'package:shengyu_ui_admin_im/features/workbench/presentation/widgets/workbench_ui_kit.dart';

class EnterpriseFilesPage extends ConsumerStatefulWidget {
  const EnterpriseFilesPage({super.key});

  @override
  ConsumerState<EnterpriseFilesPage> createState() =>
      _EnterpriseFilesPageState();
}

class _EnterpriseFilesPageState extends ConsumerState<EnterpriseFilesPage> {
  final _searchCtrl = TextEditingController();
  String? _fileType;
  bool _loading = true;
  bool _loadingMore = false;
  int _pageNo = 1;
  int _total = 0;
  Object? _error;
  List<EnterpriseFileItem> _items = const [];

  static const _filterOptions = <ImFilterOption<String?>>[
    ImFilterOption(value: null, label: '全部'),
    ImFilterOption(value: 'file', label: '文档'),
    ImFilterOption(value: 'image', label: '图片'),
    ImFilterOption(value: 'video', label: '视频'),
  ];

  @override
  void initState() {
    super.initState();
    _load(reset: true);
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  Future<void> _load({required bool reset}) async {
    if (reset) {
      setState(() {
        _loading = true;
        _error = null;
        _pageNo = 1;
      });
    } else {
      if (_loadingMore || _items.length >= _total) return;
      setState(() => _loadingMore = true);
    }
    try {
      final res = await ref
          .read(workbenchRemoteDataSourceProvider)
          .fetchEnterpriseFiles(
            pageNo: reset ? 1 : _pageNo + 1,
            pageSize: 20,
            fileName: _searchCtrl.text,
            fileType: _fileType,
          );
      if (!mounted) return;
      setState(() {
        if (reset) {
          _items = res.list;
          _pageNo = 1;
        } else {
          _items = [..._items, ...res.list];
          _pageNo += 1;
        }
        _total = res.total;
        _loading = false;
        _loadingMore = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e;
        _loading = false;
        _loadingMore = false;
      });
    }
  }

  String _formatSize(int bytes) {
    if (bytes < 1024) return '${bytes}B';
    if (bytes < 1024 * 1024) return '${(bytes / 1024).toStringAsFixed(1)}KB';
    return '${(bytes / (1024 * 1024)).toStringAsFixed(1)}MB';
  }

  (IconData, Color) _iconForFile(String name, String? mime) {
    final lower = name.toLowerCase();
    if (lower.endsWith('.pdf')) {
      return (Icons.picture_as_pdf_rounded, const Color(0xFFE5484D));
    }
    if (lower.endsWith('.xls') || lower.endsWith('.xlsx') || lower.endsWith('.csv')) {
      return (Icons.table_chart_rounded, const Color(0xFF07C160));
    }
    if (lower.endsWith('.doc') || lower.endsWith('.docx')) {
      return (Icons.description_rounded, const Color(0xFF246BFD));
    }
    if (lower.endsWith('.png') ||
        lower.endsWith('.jpg') ||
        lower.endsWith('.jpeg') ||
        lower.endsWith('.webp') ||
        (mime?.startsWith('image') ?? false)) {
      return (Icons.image_rounded, const Color(0xFF0EA5E9));
    }
    if (lower.endsWith('.mp4') ||
        lower.endsWith('.mov') ||
        (mime?.startsWith('video') ?? false)) {
      return (Icons.videocam_rounded, const Color(0xFF8B5CF6));
    }
    return (Icons.insert_drive_file_rounded, const Color(0xFF64748B));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: ThemeColors.scaffoldBg(context),
      appBar: const ImSubPageAppBar(title: '企业文件', showBottomBorder: false),
      body: Column(
        children: [
          Container(
            color: ThemeColors.surface(context),
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 12),
            child: Column(
              children: [
                ImSearchField(
                  controller: _searchCtrl,
                  hintText: '搜索文件名',
                  onSubmitted: (_) => _load(reset: true),
                  onClear: () => _load(reset: true),
                ),
                const SizedBox(height: 10),
                ImSegmentFilterBar<String?>(
                  options: _filterOptions,
                  selected: _fileType,
                  onSelected: (val) {
                    setState(() => _fileType = val);
                    _load(reset: true);
                  },
                ),
              ],
            ),
          ),
          Divider(
            height: 0.5,
            thickness: 0.5,
            color: ThemeColors.divider(context).withValues(alpha: 0.7),
          ),
          Expanded(
            child: _loading
                ? const Center(child: CircularProgressIndicator())
                : _error != null
                    ? ImPageStateView.error(
                        error: _error!,
                        onRetry: () => _load(reset: true),
                      )
                    : _items.isEmpty
                        ? ImPageStateView.empty(
                            icon: Icons.folder_open_rounded,
                            message: '暂无共享文件',
                          )
                        : RefreshIndicator(
                            onRefresh: () => _load(reset: true),
                            child: NotificationListener<ScrollNotification>(
                              onNotification: (n) {
                                if (n.metrics.pixels >=
                                    n.metrics.maxScrollExtent - 160) {
                                  _load(reset: false);
                                }
                                return false;
                              },
                              child: ListView(
                                padding: const EdgeInsets.only(top: 10, bottom: 24),
                                children: [
                                  ImGroupedSection(
                                    dividerIndent: 68,
                                    children: [
                                      for (final file in _items)
                                        _buildFileRow(context, file),
                                    ],
                                  ),
                                  if (_loadingMore)
                                    const Padding(
                                      padding: EdgeInsets.all(16),
                                      child: Center(
                                        child: CircularProgressIndicator(
                                          strokeWidth: 2,
                                        ),
                                      ),
                                    ),
                                ],
                              ),
                            ),
                          ),
          ),
        ],
      ),
    );
  }

  Widget _buildFileRow(BuildContext context, EnterpriseFileItem file) {
    final (icon, color) = _iconForFile(file.fileName, file.fileType);
    return ImListRow(
      leading: Container(
        width: 40,
        height: 40,
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.12),
          borderRadius: BorderRadius.circular(10),
        ),
        alignment: Alignment.center,
        child: Icon(icon, size: 21, color: color),
      ),
      title: file.fileName,
      subtitle: [
        _formatSize(file.fileSize),
        if (file.uploaderName != null && file.uploaderName!.isNotEmpty)
          file.uploaderName!,
        if (file.createTime != null && file.createTime!.isNotEmpty)
          file.createTime!,
      ].join(' · '),
      onTap: () => context.push(
        RoutePaths.filePreview,
        extra: FilePreviewRouteArgs(
          fileId: file.fileId,
          fileName: file.fileName,
          mimeType: file.fileType,
          fileSize: file.fileSize,
          fileUrl: file.fileUrl,
          sourceType: 'group_file',
        ),
      ),
    );
  }
}
