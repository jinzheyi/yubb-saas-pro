import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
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
  int? _selectedTenantId;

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
      final rawTenantId = scanInfo['currentTenantId'] ??
          int.tryParse(ref.read(authSessionProvider).tenantId);
      final parsedTenantId = rawTenantId is int
          ? rawTenantId
          : int.tryParse(rawTenantId?.toString() ?? '');
      if (!mounted) return;
      setState(() {
        _webIp = (scanInfo['webIp'] ?? '').toString();
        _webDeviceDesc =
            (scanInfo['webDeviceDesc'] ?? 'Web 浏览器').toString();
        _tenants = tenants;
        _selectedTenantId = parsedTenantId ??
            (tenants.isNotEmpty ? int.tryParse(tenants.first.id) : null);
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
      appBar: AppBar(
        title: const Text('扫码登录确认'),
        leading: IconButton(
          icon: const Icon(Icons.close),
          onPressed: _cancel,
        ),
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
        Icon(
          Icons.computer_rounded,
          size: 88,
          color: theme.colorScheme.primary,
        ),
        const SizedBox(height: 20),
        Text(
          '即将登录圣钰 SaaS Web 端',
          style: theme.textTheme.titleLarge?.copyWith(
            fontWeight: FontWeight.w600,
          ),
        ),
        const SizedBox(height: 12),
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: theme.colorScheme.surfaceContainerHighest
                .withValues(alpha: 0.5),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (_webIp.isNotEmpty)
                Text('登录 IP：$_webIp', style: theme.textTheme.bodyMedium),
              const SizedBox(height: 4),
              Text(
                '设备信息：$_webDeviceDesc',
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
            ],
          ),
        ),
        if (_tenants.length > 1) ...[
          const SizedBox(height: 16),
          DropdownButtonFormField<int>(
            initialValue: _selectedTenantId,
            decoration: const InputDecoration(
              labelText: '选择登录企业/租户',
              border: OutlineInputBorder(),
            ),
            items: _tenants
                .map((t) => DropdownMenuItem<int>(
                      value: int.tryParse(t.id),
                      child: Text(t.tenantName),
                    ))
                .where((item) => item.value != null)
                .toList(),
            onChanged: _submitting
                ? null
                : (val) => setState(() => _selectedTenantId = val),
          ),
        ],
        const Spacer(flex: 2),
        SizedBox(
          width: double.infinity,
          height: 48,
          child: FilledButton(
            onPressed: _submitting ? null : _confirm,
            child: _submitting
                ? const SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Text('确认登录'),
          ),
        ),
        const SizedBox(height: 12),
        SizedBox(
          width: double.infinity,
          height: 48,
          child: TextButton(
            onPressed: _submitting ? null : _cancel,
            child: const Text('取消登录'),
          ),
        ),
      ],
    );
  }
}
