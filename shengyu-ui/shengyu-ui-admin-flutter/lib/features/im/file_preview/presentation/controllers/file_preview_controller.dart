import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shengyu_ui_admin_im/core/error/app_error_mapper.dart';
import 'package:shengyu_ui_admin_im/features/im/chat/domain/repositories/file_repository.dart';
import 'package:shengyu_ui_admin_im/features/im/file_preview/application/coordinators/file_open_coordinator.dart';
import 'package:shengyu_ui_admin_im/features/im/file_preview/application/services/file_download_service.dart';
import 'package:shengyu_ui_admin_im/features/im/file_preview/application/services/file_external_opener_service.dart';
import 'package:shengyu_ui_admin_im/features/im/file_preview/application/services/file_preview_capability_service.dart';
import 'package:shengyu_ui_admin_im/features/im/file_preview/domain/entities/file_preview_action.dart';
import 'package:shengyu_ui_admin_im/features/im/file_preview/domain/entities/file_preview_args.dart';
import 'package:shengyu_ui_admin_im/features/im/file_preview/domain/entities/file_preview_descriptor.dart';
import 'package:shengyu_ui_admin_im/features/im/file_preview/domain/entities/file_preview_status.dart';
import 'package:shengyu_ui_admin_im/features/im/file_preview/presentation/states/file_preview_state.dart';

class FilePreviewController extends StateNotifier<FilePreviewState> {
  FilePreviewController(
    this._fileRepository,
    this._fileOpenCoordinator,
    this._capabilityService,
    this._externalOpenerService,
    this._downloadService,
  ) : super(const FilePreviewState());

  final FileRepository _fileRepository;
  final FileOpenCoordinator _fileOpenCoordinator;
  final FilePreviewCapabilityService _capabilityService;
  final FileExternalOpenerService _externalOpenerService;
  final FileDownloadService _downloadService;

  static final Map<String, _CachedDescriptor> _descriptorCache = {};
  static const Duration _descriptorCacheTtl = Duration(seconds: 60);

  String _cacheKey(FilePreviewArgs args) {
    final fid = args.fileId.trim();
    if (fid.isNotEmpty) return 'fid:$fid';
    return 'url:${(args.fileUrl ?? '').trim()}';
  }

  Future<void> initialize(FilePreviewArgs args) async {
    final key = _cacheKey(args);
    final cached = _descriptorCache[key];
    if (cached != null &&
        DateTime.now().difference(cached.cachedAt) < _descriptorCacheTtl) {
      final capability = _capabilityService.resolve(cached.descriptor);
      final openPlan = _fileOpenCoordinator.resolve(
        descriptor: cached.descriptor,
        capability: capability,
      );
      state = FilePreviewState(
        args: args,
        descriptor: cached.descriptor,
        capability: capability,
        openPlan: openPlan,
        status: openPlan.shouldDownloadOnly
            ? FilePreviewStatus.downloadOnly
            : FilePreviewStatus.rendering,
      );
      return;
    }

    state = FilePreviewState(
      args: args,
      status: FilePreviewStatus.loadingStrategy,
    );

    try {
      final descriptor = await _fileRepository.getFilePreviewDescriptor(args);
      if (_descriptorCache.length >= 100) {
        _descriptorCache.clear();
      }
      _descriptorCache[key] = _CachedDescriptor(descriptor);
      final capability = _capabilityService.resolve(descriptor);
      final openPlan = _fileOpenCoordinator.resolve(
        descriptor: descriptor,
        capability: capability,
      );

      if (!mounted) return;
      state = state.copyWith(
        descriptor: descriptor,
        capability: capability,
        openPlan: openPlan,
        status: openPlan.shouldDownloadOnly
            ? FilePreviewStatus.downloadOnly
            : FilePreviewStatus.rendering,
      );
    } catch (error, stackTrace) {
      if (!mounted) return;
      state = state.copyWith(
        status: FilePreviewStatus.failed,
        error: AppErrorMapper.map(error, stackTrace),
      );
    }
  }

  Future<void> retry() async {
    final args = state.args;
    if (args == null) {
      return;
    }
    _descriptorCache.remove(_cacheKey(args));
    state = state.copyWith(pendingAction: FilePreviewAction.retrying);
    await initialize(args);
    if (!mounted) return;
    state = state.copyWith(pendingAction: FilePreviewAction.none);
  }

  Future<void> download() async {
    final uri = await _resolveDownloadUri();
    if (uri == null) {
      return;
    }
    final fileName = _resolveSuggestedFileName();

    state = state.copyWith(
      pendingAction: FilePreviewAction.downloading,
      downloadProgress: 0,
    );
    try {
      await _downloadService.download(
        uri,
        suggestedFileName: fileName,
        onProgress: (received, total) {
          if (!mounted) {
            return;
          }
          state = state.copyWith(
            downloadProgress:
                total > 0 ? (received / total).clamp(0.0, 1.0) : null,
          );
        },
      );
    } finally {
      if (mounted) {
        state = state.copyWith(
          pendingAction: FilePreviewAction.none,
          clearDownloadProgress: true,
        );
      }
    }
  }

  Future<void> openExternal() async {
    final rawUrl = _resolveBestUrl();
    if (rawUrl == null || rawUrl.isEmpty) {
      return;
    }

    state = state.copyWith(pendingAction: FilePreviewAction.openingExternal);
    try {
      await _externalOpenerService.open(Uri.parse(rawUrl));
    } finally {
      state = state.copyWith(pendingAction: FilePreviewAction.none);
    }
  }

  Future<Uri?> _resolveDownloadUri() async {
    final descriptor = state.descriptor;
    if (descriptor == null) {
      return null;
    }
    final directUrl =
        descriptor.downloadUrl ??
        descriptor.previewUrl ??
        descriptor.convertedPdfUrl ??
        descriptor.viewerUrl;
    if (directUrl != null && directUrl.isNotEmpty) {
      return Uri.parse(directUrl);
    }
    return _fileRepository.getPresignedGetUrl(fileId: descriptor.fileId);
  }

  String? _resolveBestUrl() {
    final descriptor = state.descriptor;
    return state.openPlan?.resolvedUrl ??
        descriptor?.downloadUrl ??
        descriptor?.previewUrl ??
        descriptor?.convertedPdfUrl ??
        descriptor?.viewerUrl;
  }

  String? _resolveSuggestedFileName() {
    final descriptorName = state.descriptor?.fileName.trim() ?? '';
    if (descriptorName.isNotEmpty) {
      return descriptorName;
    }
    final argsName = state.args?.fileName.trim() ?? '';
    if (argsName.isNotEmpty) {
      return argsName;
    }
    return null;
  }
}

class _CachedDescriptor {
  _CachedDescriptor(this.descriptor);
  final FilePreviewDescriptor descriptor;
  final DateTime cachedAt = DateTime.now();
}
