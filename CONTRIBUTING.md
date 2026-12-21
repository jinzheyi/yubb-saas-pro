# 参与贡献 (Contributing Guide)

感谢你关注 **圣钰 SaaS Pro**！欢迎通过提交 Issue、反馈使用场景、改进文档或提交 Pull Request 参与项目共建。

## 提交 Issue 前

1. 先搜索已有 Issue 与官网 [常见问题](https://shengyukj.top/guide/explain/faq)，避免重复提问。
2. 提交 Bug 时请尽量附带：分支/版本号、JDK 与 Node 版本、复现步骤、精简后的异常堆栈。
3. **安全红线**：切勿在 Issue、日志或截图中泄露真实数据库密码、Redis 密码、JWT 密钥、LiveKit Secret、FCM 凭证或客户隐私数据。

## 提交 Pull Request 流程

1. Fork 本仓库并从 `master` 切出特性分支（如 `feat/xxx` 或 `fix/xxx`）。
2. 遵循现有代码分层规范：
   - 平台级业务放 `shengyu-module-platform`（接口前缀 `/platform-api`，权限注解 `@ps.hasPermission`）；
   - 租户级业务放 `shengyu-module-system` 或 `shengyu-module-bpm`（接口前缀 `/admin-api`，权限注解 `@ss.hasPermission`）；
   - 新增租户业务表务必包含 `tenant_id` 与标准审计字段，并同步维护 `sql/mysql/shengyu-saas.sql`。
3. 提交信息建议采用 Conventional Commits 风格：`feat:` / `fix:` / `docs:` / `refactor:` / `chore:`。
4. 本地确认编译与核心单测通过后，向 `master` 发起 PR 并清晰描述改动原因与验证方式。

## 企业与个人使用登记

如果你的团队正在评估或使用圣钰 SaaS Pro，欢迎前往 [Gitee 开源使用登记贴 #IBKEPM](https://gitee.com/jinzheyi/yubb-saas-pro/issues/IBKEPM) 留言登记，我们将在官网「已登记使用单位」中同步展示。
