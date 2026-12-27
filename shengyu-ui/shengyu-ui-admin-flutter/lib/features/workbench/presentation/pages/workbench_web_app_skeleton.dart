import 'package:flutter/material.dart';
import 'package:shengyu_ui_admin_im/features/workbench/domain/entities/workbench_entities.dart';

/// [H5 / 第三方微应用扩展骨架预留]
///
/// 本期不做第三方 H5 具体业务处理；后期接入自建 H5 或 ISV 微应用时，
/// 可直接在此页面内嵌 WebView 并绑定 `ShengyuJsBridgeRegistry` 与 `WorkbenchAppSsoTicketSpi`。
class WorkbenchWebAppSkeletonPage extends StatelessWidget {
  const WorkbenchWebAppSkeletonPage({super.key, required this.app});

  final WorkbenchAppItem app;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(app.name)),
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.web_asset_outlined, size: 52, color: Colors.grey),
              const SizedBox(height: 14),
              Text(
                '${app.name}（微应用容器扩展位）',
                style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w600,
                    ),
              ),
              const SizedBox(height: 8),
              const Text(
                '当前版本已预留 H5 微应用与 JSBridge 安全扩展骨架，待业务侧配置免登与域名白名单后即可启用。',
                textAlign: TextAlign.center,
                style: TextStyle(color: Colors.grey),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
