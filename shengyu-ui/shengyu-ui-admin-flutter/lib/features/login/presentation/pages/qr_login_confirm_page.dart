import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:shengyu_ui_admin_im/app/theme/theme_colors.dart';
import 'package:shengyu_ui_admin_im/shared/widgets/sy_ui_kit.dart';
import 'package:shengyu_ui_admin_im/core/auth/auth_remote_data_source.dart';
import 'package:shengyu_ui_admin_im/core/auth/auth_session_provider.dart';
import 'package:shengyu_ui_admin_im/core/auth/tenant_list_item_dto.dart';

/// App 端扫码登录 Web 端确认页（仿微信扫码确认）
class QrLoginConfirmPage extends ConsumerStatefulWidget {
  const QrLoginConfirmPage({
    super.key,
    required this.qrId,
  });

  final String qrId;

  @override
  ConsumerState<QrLoginConfirmPage> createState() => _QrLoginConfirmPageState();
}

class _QrLoginConfirmPageState extends ConsumerState<QrLoginConfirmPage> {
  bool _loading = true;
  bool _submitting = false;
  String? _errorMessage;
  String _webIp = '';
  String _webDeviceDesc = 'Web 浏览器';
  List<TenantListItemDto> _tenants = const [];
  String? _selectedTenantId;

  @override
  void initState() {
    super.initState();
    _initScan();
  }

  Future<void> _initScan() async {
    setState(() {
      _loading = true;
      _errorMessage = null;
    });
    final api = ref.read(authRemoteDataSourceProvider);
    try {
      final scanInfo = await api.scanQrCode(qrId: widget.qrId);
      List<TenantListItemDto> tenants = const [];
      try {
        tenants = await api.getMyTenantList();
      } catch (_) {
        // 租户列表加载失败时回退使用当前会话租户
      }
      final rawTenantId =
          scanInfo['currentTenantId']?.toString() ??
          ref.read(authSessionProvider).tenantId;
      final normalizedTenantId =
          rawTenantId.trim().isNotEmpty ? rawTenantId.trim() : null;
      if (!mounted) return;
      setState(() {
        _webIp = (scanInfo['webIp'] ?? '').toString();
        _webDeviceDesc =
            (scanInfo['webDeviceDesc'] ?? 'Web 浏览器').toString();
        _tenants = tenants;
        final matched = normalizedTenantId != null &&
            (tenants.isEmpty || tenants.any((t) => t.id == normalizedTenantId));
        _selectedTenantId = matched
            ? normalizedTenantId
            : (tenants.isNotEmpty ? tenants.first.id : normalizedTenantId);
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _errorMessage = e.toString();
        _loading = false;
      });
    }
  }

  Future<void> _confirm() async {
    if (_submitting) return;
    setState(() => _submitting = true);
    try {
      await ref.read(authRemoteDataSourceProvider).confirmQrLogin(
            qrId: widget.qrId,
            tenantId: _selectedTenantId,
          );
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('已确认登录 Web 端')),
      );
      context.pop(true);
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _submitting = false;
        _errorMessage = e.toString();
      });
    }
  }

  Future<void> _cancel() async {
    if (_submitting) return;
    setState(() => _submitting = true);
    try {
      await ref
          .read(authRemoteDataSourceProvider)
          .cancelQrLogin(qrId: widget.qrId);
    } catch (_) {
      // 取消失败不阻断返回
    }
    if (mounted) {
      context.pop(false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      backgroundColor: ThemeColors.scaffoldBg(context),
      appBar: ImSubPageAppBar(
        title: '扫码登录确认',
        onBack: _cancel,
      ),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 32),
          child: _buildBody(theme),
        ),
      ),
    );
  }

  Widget _buildBody(ThemeData theme) {
    if (_loading) {
      return const Center(child: CircularProgressIndicator());
    }
    if (_errorMessage != null) {
      return Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.error_outline, size: 64, color: theme.colorScheme.error),
          const SizedBox(height: 16),
          Text(
            '二维码无效或已过期',
            style: theme.textTheme.titleLarge,
          ),
          const SizedBox(height: 8),
          Text(
            _errorMessage!,
            textAlign: TextAlign.center,
            style: theme.textTheme.bodyMedium
                ?.copyWith(color: theme.colorScheme.onSurfaceVariant),
          ),
          const SizedBox(height: 24),
          SizedBox(
            width: double.infinity,
            child: FilledButton(
              onPressed: () => context.pop(false),
              child: const Text('返回重扫'),
            ),
          ),
        ],
      );
    }

    return Column(
      children: [
        const Spacer(),
        Container(
          width: 60,
          height: 60,
          decoration: BoxDecoration(
            color: ThemeColors.noticeBg(context),
            borderRadius: BorderRadius.circular(10),
          ),
          alignment: Alignment.center,
          child: const Icon(
            Icons.computer_rounded,
            size: 32,
            color: ImBrandColors.primary,
          ),
        ),
        const SizedBox(height: 16),
        Text(
          '即将登录圣钰 SaaS Web 端',
          style: TextStyle(
            fontSize: 17,
            fontWeight: FontWeight.w600,
            color: ThemeColors.textPrimary(context),
          ),
        ),
        const SizedBox(height: 14),
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: ThemeColors.surface(context),
            borderRadius: BorderRadius.circular(10),
            border: Border.all(
              color: ThemeColors.divider(context).withValues(alpha: 0.85),
              width: 0.8,
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (_webIp.isNotEmpty)
                Text(
                  '登录 IP：$_webIp',
                  style: TextStyle(
                    fontSize: 13.5,
                    color: ThemeColors.textPrimary(context),
                  ),
                ),
              const SizedBox(height: 4),
              Text(
                '设备信息：$_webDeviceDesc',
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 12.5,
                  color: ThemeColors.textSecondary(context),
                ),
              ),
            ],
          ),
        ),
        if (_tenants.length > 1) ...[
          const SizedBox(height: 14),
          DropdownButtonFormField<String>(
            initialValue: _selectedTenantId,
            decoration: const InputDecoration(
              labelText: '选择登录企业/租户',
            ),
            items: _tenants
                .where((t) => t.id.isNotEmpty)
                .map((t) => DropdownMenuItem<String>(
                      value: t.id,
                      child: Text(t.tenantName),
                    ))
                .toList(),
            onChanged: _submitting
                ? null
                : (val) => setState(() => _selectedTenantId = val),
          ),
        ],
        const Spacer(flex: 2),
        SizedBox(
          width: double.infinity,
          height: 44,
          child: FilledButton(
            onPressed: _submitting ? null : _confirm,
            child: _submitting
                ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: Colors.white,
                    ),
                  )
                : const Text('确认登录'),
          ),
        ),
        const SizedBox(height: 10),
        SizedBox(
          width: double.infinity,
          height: 44,
          child: OutlinedButton(
            onPressed: _submitting ? null : _cancel,
            child: const Text('取消登录'),
          ),
        ),
      ],
    );
  }
}
