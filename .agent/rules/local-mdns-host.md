# 本地联调主机名规范（mDNS 固定域名）

在本地开发与真机/局域网联调时，必须遵守以下规范（**严禁修改生产环境配置**）：

1. **统一使用 `MacBook-Pro-3.local` 作为本地联调主机名**：
   - 本地 Flutter 构建/真机安装必须使用 `--dart-define=IM_ENV=local --dart-define=LOCAL_HOST=MacBook-Pro-3.local`，禁止写死 `127.0.0.1`、`localhost` 或临时局域网 IP（如 `192.168.x.x`），确保切换 Wi-Fi 或 DHCP 更换 IP 后依然可用。
   - 本地前端（`shengyu-ui-admin-vue3` / `shengyu-ui-platform-vue3` 的 `.env.front` 等本地配置）与本地联调地址统一指向 `MacBook-Pro-3.local`。
2. **严禁改动生产环境配置**：
   - 任何 `application-prod.yaml`、`.env.prod`、`IM_ENV=prod` 或生产部署脚本均保持原样，不得将 `MacBook-Pro-3.local` 写入生产配置。
