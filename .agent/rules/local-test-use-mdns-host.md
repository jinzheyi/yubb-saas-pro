# 本地联调与真机打包域名规范

在本地测试、真机自测或打本地联调包时，必须遵守以下规范：

1. **禁止使用硬编码局域网 IP**：
   - 不得通过 `--dart-define=LOCAL_HOST=<IP>`、`--dart-define=API_BASE_URL=http://<IP>...` 或修改代码等方式将后端地址写死为局域网 IP。
2. **统一使用默认 mDNS `.local` 域名**：
   - 本地联调环境必须使用 [app_config.dart](file:///Users/zsy/IdeaProjects/shengyu/yubb-saas-pro/shengyu-ui/shengyu-ui-admin-flutter/lib/app/config/app_config.dart) 中 `AppConfig.localHost` 默认配置的 `MacBook-Pro-3.local`（由客户端 `resolveLocalHost` 运行时自动解析局域网地址）。
3. **本地真机 Release 打包命令规范**：
   - 仅传 `--dart-define=IM_ENV=local` 切换为本地环境，不覆盖 `LOCAL_HOST`：
     `flutter build apk --release --dart-define=IM_ENV=local`
