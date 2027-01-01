# 生产环境上线与环境维护强制规范

每次更新生产环境（`aliyun-saas-prod`，`121.43.108.200`）或同步测试/生产制品时，必须严格遵守以下规范：

## 1. SSH 与 VPN / 白名单注意
- `aliyun-saas-prod`（`121.43.108.200`）为国内阿里云服务器。若本机开启 Clash TUN / VPN：
  - 国内流量（含阿里云 22 端口）通常走本机直连出口 IP，而非国外代理节点出口 IP。
  - 若 SSH 超时，先用 `curl -s https://ipinfo.io/ip` 或 `curl -s http://members.3322.org/dyndns/getip` 核对直连公网 IP，确保安全组放行的是直连公网 IP。

## 2. 数据库与备份
- 更新生产环境前，**必须先在生产机备份数据库与当前 Jar 包**到 `/opt/shengyu/backups/`（含时间戳）。
- 生产数据库凭据位于服务器 `/opt/shengyu/saas-deploy/docker.prod.env`（`MASTER_DATASOURCE_USERNAME`、`MASTER_DATASOURCE_PASSWORD`、`MYSQL_DATABASE`），严禁在对话或日志中打印密码。
- 生产数据库已开启 `is_preset` 只读保护机制（仅在演示站环境变量 `SHENGYU_DEMO_PROTECTION_ENABLED=true` 且 `SHENGYU_DEMO_AUTO_SEED_ENABLED=true` 时生效；商业交付默认 `false`，不干扰付费客户）：
  - 演示租户 `2038793695253614593`（`圣钰科技演示企业`）的基线用户、部门、示例流程（`demo_leave_approval`）、表单（`demo_leave_paper_form`）、数据源、工作日历均标记 `is_preset = b'1'`，禁止试用客户修改/删除，仅允许克隆使用。
  - 同步或新增基线数据时，注意同步维护 `is_preset` 标记，且不得将本地测试产生的流程实例/任务/日志等运行时业务数据同步到生产库。

## 3. SQL 与 APK 产物同步
- 测试环境基准 SQL 仅保留 `/Users/zsy/IdeaProjects/shengyu/yubb-saas-pro/sql/mysql/shengyu-saas.sql`（去除多余临时备份脚本），每次结构或基础数据变更后必须同步更新该文件。
- 每次生产端更新或移动端发布，必须打包最新的生产 Release APK 并替换 `/Users/zsy/IdeaProjects/shengyu/yubb-saas-pro/sql/apk/app-release.apk`。

## 4. Cloudflare Pages、Flutter Web 与容器部署（macOS -> Linux）
- **前端双端同步发布（Production 分支必须为 `master`）**：`saas.shengyukj.top`（`shengyu-admin-vue3`）与 `saasadmin.shengyukj.top`（`shengyu-platform-vue3`）DNS 均 CNAME 指向 **Cloudflare Pages**，且两个项目的 Cloudflare Production 分支均为 **`master`**（`main` 只是 Preview，不会更新正式域名！）。发布前端时，除更新阿里云 Nginx 容器外，**必须**加载本机 `~/.cloudflare.env` 并使用 `--branch=master` 发布到 Cloudflare Pages，并在发布后核对 `curl -s https://saas.shengyukj.top/` 与 `dist-admin/index.html` 的入口 JS hash 完全一致：
  - 租户端（`shengyu-ui/shengyu-ui-admin-vue3`）：`pnpm build:prod`（产物 `dist-admin`）→ `source "$HOME/.cloudflare.env" && wrangler pages deploy dist-admin --project-name=shengyu-admin-vue3 --branch=master --commit-dirty=true`
  - 平台端（`shengyu-ui/shengyu-ui-platform-vue3`）：`pnpm build:prod`（产物 `dist-platform`）→ `source "$HOME/.cloudflare.env" && wrangler pages deploy dist-platform --project-name=shengyu-platform-vue3 --branch=master --commit-dirty=true`
- `shengyu-ui-admin-flutter` 已配置本地 `web/flutter_bootstrap.js`（`canvasKitBaseUrl: '/canvaskit/'`），构建生产 Web 包时**禁止使用外网 gstatic CDN 加载 CanvasKit**，上线后需验证 `https://im.shengyukj.top/canvaskit/canvaskit.wasm` 返回 `HTTP 200`。
- 打包静态资源或制品上传到 Linux Docker 容器前，必须使用 `COPYFILE_DISABLE=1 tar --no-xattrs -czf ...` 避免 macOS `._*` AppleDouble 隐藏文件污染容器。

## 5. 上线后必验项
- 后端：`curl -fsS http://127.0.0.1:48080/actuator/health` 返回 `UP`，`ss -tlnp | grep -E '48080|9000'` 端口监听正常。
- 前端与 App Web：`https://saas.shengyukj.top`、`https://saasadmin.shengyukj.top`、`https://im.shengyukj.top`、`https://im.shengyukj.top/canvaskit/canvaskit.wasm` 均返回 `200`。
