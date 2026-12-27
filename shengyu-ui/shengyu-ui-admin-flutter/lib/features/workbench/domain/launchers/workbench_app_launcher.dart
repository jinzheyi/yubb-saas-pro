import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:shengyu_ui_admin_im/app/router/route_args/camera_capture_route_args.dart';
import 'package:shengyu_ui_admin_im/app/router/route_paths.dart';
import 'package:shengyu_ui_admin_im/features/bpm/data/bpm_models.dart';
import 'package:shengyu_ui_admin_im/features/workbench/domain/entities/workbench_entities.dart';

/// 工作台统一应用启动分发器（策略模式，预留 H5 / 第三方微应用扩展位）
abstract final class WorkbenchAppLauncher {
  static Future<void> launch(
    BuildContext context,
    WorkbenchAppItem app,
  ) async {
    if (app.plugStatusTag == 'EXPIRED') {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('该插件授权已到期，请前往租户管理端插件市场续订')),
      );
      return;
    }

    switch (app.appType.toUpperCase()) {
      case 'NATIVE':
        await _launchNative(context, app.targetUri);
        return;
      case 'BPM_PROCESS':
        await context.push(
          RoutePaths.bpmStartForm,
          extra: BpmProcessItem(
            id: app.targetUri,
            name: app.name,
            icon: app.iconKey,
            remark: app.description,
          ),
        );
        return;
      case 'EXTERNAL_LINK':
        final uri = Uri.tryParse(app.targetUri);
        if (uri != null) {
          await launchUrl(uri, mode: LaunchMode.externalApplication);
        }
        return;
      case 'H5_INTERNAL':
      case 'H5_THIRD_PARTY':
        // [扩展骨架预留] 后期接入自建 H5 / 第三方微应用时由此进入带 JSBridge 的微应用容器
        await context.push(
          RoutePaths.workbenchWebApp,
          extra: app,
        );
        return;
      default:
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('暂不支持的应用类型：${app.appType}')),
        );
    }
  }

  static Future<void> _launchNative(BuildContext context, String uri) async {
    switch (uri.trim()) {
      case 'shengyu://bpm/center':
        await context.push(RoutePaths.bpmCenter, extra: BpmTabKind.pending);
        return;
      case 'shengyu://bpm/start':
        await context.push(RoutePaths.bpmStart);
        return;
      case 'shengyu://bpm/delegation':
        await context.push(RoutePaths.bpmDelegation);
        return;
      case 'shengyu://notice/list':
        await context.push(RoutePaths.noticeList);
        return;
      case 'shengyu://notify/list':
        await context.push(RoutePaths.notifyCenter);
        return;
      case 'shengyu://files/center':
        await context.push(RoutePaths.enterpriseFiles);
        return;
      case 'shengyu://meeting/home':
        await context.push(RoutePaths.instantMeeting);
        return;
      case 'shengyu://scanner':
        await context.push(
          RoutePaths.chatCameraCapture,
          extra: const CameraCaptureRouteArgs(
            initialMode: CameraCaptureMode.qrScan,
          ),
        );
        return;
      default:
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('未注册的原生路由：$uri')),
        );
    }
  }
}
