# 圣钰 SaaS Pro（B2Bc）IM 端「工作台」需求与高标准技术实现设计方案（V2.2 源码全核查归档版）

> **文档定位**：基于对 `shengyu-core`（企业级通用底座）、`yubb-saas-pro`（多租户服务端 + 30 表自研 BPM 流程引擎 + 插件市场 + Vue 3 租户端）及 `shengyu-ui-admin-flutter`（钰信 Flutter 跨端 IM 客户端）的源码级全链路调研，结合 **泛微（e-cology 10 / e-mobile）、钉钉（DingTalk）、企业微信（WeCom）** 的大厂标杆实践，按**从 0 建设高标准生产级工作台**的定位输出可直接落地的完整需求与技术实现设计。

---

## 目录

1. [建设总纲与产品范围边界（明确“做什么”与“不做什么”）](#一建设总纲与产品范围边界明确做什么与不做什么)
2. [项目底座与既有可复用资产全景盘点](#二项目底座与既有可复用资产全景盘点)
3. [大厂标杆对标（泛微 / 钉钉 / 企业微信）与融合设计原则](#三大厂标杆对标泛微--钉钉--企业微信与融合设计原则)
4. [IM 端「工作台」产品信息架构与核心模块详细设计](#四im-端工作台产品信息架构与核心模块详细设计)
5. [核心专题一：移动 BPM 非运维全流程设计（发起 + 办理 + 动态表单 + 代理）](#五核心专题一移动-bpm-非运维全流程设计发起--办理--动态表单--代理)
6. [核心专题二：IM 审批通知三位一体闭环（办公助手服务号卡片 + 实时角标 + 站内通知）](#六核心专题二im-审批通知三位一体闭环办公助手服务号卡片--实时角标--站内通知)
7. [核心专题三：插件市场零运维自动联动机制](#七核心专题三插件市场零运维自动联动机制)
8. [核心专题四：对标大厂的 H5 / 第三方微应用扩展骨架预留设计](#八核心专题四对标大厂的-h5--第三方微应用扩展骨架预留设计)
9. [后端数据模型（DDL）、`/app-api` 接口契约与 `shengyu-core` 边界规划](#九后端数据模型ddlapp-api-接口契约与-shengyu-core-边界规划)
10. [Flutter 端（Mobile / Web / Desktop）全新工程架构设计](#十flutter-端mobile--web--desktop全新工程架构设计)
11. [安全合规、多租户隔离与性能验收红线](#十一安全合规多租户隔离与性能验收红线)
12. [从 0 到 1 分阶段研发实施排期（W1–W4）](#十二从-0-到-1-分阶段研发实施排期w1w4)

---

## 一、建设总纲与产品范围边界（明确“做什么”与“不做什么”）

### 1.1 总体定位

- **推倒占位、从 0 建设**：现有 Flutter 端 [workbench_page.dart](../../shengyu-ui/shengyu-ui-admin-flutter/lib/features/workbench/presentation/pages/workbench_page.dart) 及早期 `lib/features/bpm/` 均为演示/占位雏形（且存在 4 处与后端真实 VO/DTO 不一致的契约问题）。本次不以修补假占位为思路，而是**从 0 按企业级生产标准重塑工作台与移动审批体系**，同时最大化复用既有 IM、通讯录、音视频、文件预览、插件授权与 BPM 引擎后端能力。
- **职责严格分治（移动办公 vs Web 运维）**：
  - **Web 租户管理端（Vue 3）**：负责模型设计、表单设计、矩阵/日历/数据源配置、监控台运维干预、插件采购下单等**配置与治理能力**；
  - **IM 端工作台（Flutter Android / iOS / Web）**：聚焦**员工与审批人的高频日常协作与移动办公执行闭环**，做到“极简、精准、零假入口、强协同”。

### 1.2 首期范围白名单 vs 明确排除清单

| 业务域 | ✅ 首期全量交付（做深做透） | ❌ 明确不做（不堆砌假入口） | 🔌 仅预留扩展骨架（后期平滑接入） |
| :--- | :--- | :--- | :--- |
| **BPM 流程引擎** | **全部非运维日常业务（100% 对齐 Web 端 `center/index.vue` 成熟架构）**：发起申请（分类/搜索/收藏/最近/草稿/路由预览/自选人）、全组件动态表单渲染、5 大办理列表（待我审批[已含角色/部门候选待办、批量审批与超时筛选]、我发起的、抄送我的、我已审批、草稿箱）、审批详情全动作（同意/拒绝终止/驳回/退回指定节点/转办/加签/减签/手动抄送/评论/催办/撤销/收回/删除草稿/延迟提前放行）、节点字段权限与节点附加子表单（多挂载）、主子流程穿透、AI 审单摘要、套打模板预览导出 PDF、转发审批到聊天、个人工作委托 | 流程模型设计器、在线表单设计器、分类维护、审批矩阵配置、工作日历维护、动态数据源管理、触发器配置与运维日志、流程监控台（全量查询/在途改数/强跳/强终）、打印模板设计、OpenAPI 管理、管理员代配他人转办、独立待认领/传阅 Tab（Web 已合并或未启用） | — |
| **消息与通知协同** | **三位一体闭环**：① 固定「办公助手」服务号会话（承载 `CUSTOM(9)` 交互式审批卡片，支持窗内快捷审批与状态实时同步）；② 工作台实时角标（Netty WS + FCM 离线推送）；③ 站内通知列表（复用 `system_notify_message`，支持分类筛选与一键已读） | — | — |
| **非 BPM 协同套件** | ① **企业公告**（复用 `system_notice` + 新增已读回执 + 置顶轮播）；<br/>② **企业文件**（跨群聚合复用 `im_group_file` + `kkFileView` 在线预览 + 转发聊天）；<br/>③ **即时会议**（复用 LiveKit 群通话底座 + 选人快速拉会 + 历史会议记录）；<br/>④ **扫一扫**（复用 `CameraCapturePage`：Web 扫码登录 + 扫码入群 + 扫描 BPM 打印单据二维码直达详情）；<br/>⑤ **多企业快捷切换**（复用 `system_saas_user` 多租户切换） | ❌ 日程管理<br/>❌ 考勤打卡 / 外勤<br/>❌ 企业邮箱 | — |
| **商业生态与扩展** | **插件市场自动联动（零运维）**：自动读取 `plug_tenant` 有效订阅与 `platform_plug_app` 元数据，租户开通插件自动显现入口，到期/停用自动收口 | ❌ H5 自建应用配置后台与具体三方业务对接 | 🔌 **H5 / 第三方微应用扩展骨架**：统一 `app_type` 元数据、后端 `WorkbenchAppProvider` SPI、SSO 票据接口契约、Flutter 路由分发器与 `ShengyuJsBridge` 协议骨架 |

---

## 二、项目底座与既有可复用资产全景盘点

```mermaid
flowchart TB
    subgraph Clients["四端接入层"]
        PWeb["平台运营端 Vue 3<br/>/platform-api (@ps)"]
        TWeb["租户管理端 Vue 3<br/>/admin-api (@ss)"]
        IM["钰信 IM 客户端 Flutter<br/>Android / iOS / Web<br/>/app-api + Netty WS :9000"]
        Open["第三方业务系统<br/>/open-api/bpm (HMAC-SHA256)"]
    end

    subgraph Server["shengyu-server (:48080)"]
        ModPlatform["shengyu-module-platform<br/>租户/套餐/插件上架/App版本"]
        ModSystem["shengyu-module-system<br/>组织RBAC/IM/LiveKit/插件授权/公告/站内信"]
        ModBpm["shengyu-module-bpm<br/>30张 sy_bpm_* 表 / 自研流程业务层"]
        ModInfra["shengyu-module-infra<br/>文件存储/定时任务/动态配置"]
    end

    subgraph Core["shengyu-core (20个 Starter 独立基座)"]
        CoreTenant["starter-biz-tenant<br/>4档动态多数据源 + Redis隔离"]
        CoreSec["starter-security<br/>RBAC + PluginAccessChecker + 全链路加密"]
        CoreBpm["starter-bpm<br/>BpmEngine / BpmNotifySender SPI / Outbox / AI"]
        CoreWs["starter-websocket<br/>Netty 4.1 + Protobuf + 跨节点MQ"]
    end

    Clients --> Server --> Core
```

### 2.1 可直接复用的成熟资产（避免重复造轮子）

| 能力领域 | 源码实证位置 | 本次复用的精确方式 |
| :--- | :--- | :--- |
| **IM 会话/消息/版本号合并** | `im_chat`、`im_chat_message`（含 `rev` 消息版本号与 `ImMessageTypeEnum.CUSTOM(9)`）、`im_message.proto`（`CUSTOM=106` / `SYSTEM_NOTIFY=200` / `BADGE_UPDATE=204`）、Flutter `conversations_table.dart`（**已预留 `ConversationTypeDb.system`**） | 扩展 `chat_type=3` 服务号，基于 `CUSTOM(9)` 承载审批卡片，利用 `rev+1` + `SYSTEM_NOTIFY(200, action="bpm_card_updated")` 实现多端卡片状态无乱序原位更新，**零改动 `.proto`** |
| **实时角标与离线推送** | `ImBadgeServiceImpl.java`（已预留 `getMenuBadges` 扩展位）、`badge_service.dart`（**已定义 `BadgeMenuIds.workbenchTodo`**）、FCM 离线推送体系 | 直接填充 `workbenchTodo` 等菜单角标并通过现有 `MessageType.BADGE_UPDATE` 实时推送，**无需修改 `.proto`** |
| **BPM 引擎通知 SPI** | `shengyu-core` `BpmNotifyDispatcher` + `BpmNotifySender` SPI | 业务层新增 `ImBpmNotifySender` Bean 自动接管任务流转事件，**零侵入 `shengyu-core`** |
| **组织选人与部门树** | Flutter `OrgBrowserPage`（`ContactPickerArgs`）、`/app-api/system/dept/org-tree`、`/my-dept-tree`、`/dept-members`、`/app-api/system/user/list` | 统一承接 BPM 表单选人、自选下一节点审批人、转办、加签、手动抄送、工作委托受托人选择 |
| **文件上传与在线预览** | `/app-api/infra/file/upload`、`AppImGroupFileController`（`im_group_file`）、Flutter `FilePreviewPage`（`kkFileView 4.4.0`） | 承接 BPM 表单附件/签名上传预览与工作台「企业文件」跨群聚合视图 |
| **LiveKit 音视频会议** | `AppCallController`、`GroupCallMemberSelectPage`、`LiveKitCallPage` | 工作台「即时会议」直接复用多人选人拉起群音视频会议能力 |
| **扫码与 WebView 容器** | `CameraCapturePage`、`QrLoginConfirmPage`、`BrowserPage`（`webview_flutter`） | 「扫一扫」直接兼容 Web 端 `printer.vue` 打印单据二维码（`/bpm/center?instanceId=...`）扫码直达详情；`BrowserPage` 承接套打预览并预留未来 H5 容器升级口 |
| **站内信与公告底层** | `system_notify_message`（`NotifyMessageService`）、`system_notice`（`NoticeService`） | 直接包装 `/app-api` 读/已读接口，零重写核心服务 |
| **插件商业化授权防线** | `platform_plug_app`、`plug_tenant`（状态机 `ACTIVE/EXPIRING/EXPIRED/SUSPENDED` + `expireTime`）、`PlugAuthorizationLocalCache`（30s 本地快照） | 工作台直接复用统一口径查询租户有效插件，实现零运维自动上架/到期收口 |
| **安全传输与跨端底座** | `ApiSecurityInterceptor`（RSA-2048-OAEP + AES-256-GCM）、`AppShell`（Mobile BottomNav + Wide SideRail）、4 语 l10n、暗黑主题 | 全工作台新接口天然继承端到端加密与多端响应 |

---

## 三、大厂标杆对标（泛微 / 钉钉 / 企业微信）与融合设计原则

| 对标维度 | 泛微（e-cology 10 / e-mobile） | 钉钉（DingTalk） | 企业微信（WeCom） | 圣钰 SaaS Pro 落地标准 |
| :--- | :--- | :--- | :--- | :--- |
| **工作台视觉与层级** | 门户组件化（KPI 待办条 + 流程快启 + 公告资讯） | 顶栏多企业切换 + 全局搜索 + 常用区自定义 + 分组应用 | 极简克制 + 权限即视图 + 红点分级（强数字/弱红点） | **5 层紧凑结构**：企业搜索顶栏 → 行动驾驶舱 → 公告轮播 → 高频流程快启 → 我的常用与分组应用（含插件自动挂载） |
| **移动 BPM 深度** | 节点字段级权限、明细表移动端卡片化与汇总、节点子表单、手写签批、父子穿透、AI 预审、套打 PDF | 极速待办流、一键批量审批、流程收藏置顶、审批路由动态预览 | 审批单转发到群聊讨论、直连通讯录选人 | **100% 拉齐租户端非运维 BPM 能力**，彻底杜绝移动审批“只能看不能办” |
| **IM 与办公融合（ChatOps）** | 待办消息直达详情 | **「审批助手」独立服务号 + 窗内互动卡片一键同意/拒绝** + 站内通知中心 | 服务号只读防误发 + 底部快捷菜单栏 + 实时红点 | **服务号交互卡片 + 实时角标 + 站内通知列表**三位一体，聊办无缝闭环 |
| **SaaS 多租户与扩展** | 低代码门户扩展 | 应用市场订购即生效 + 微应用 JS-SDK / 免登规范 | 按部门/角色/人员精准裁切应用可见性 | 首期实现**插件市场零运维自动联动**，并严格按大厂规范**预留 H5/第三方微应用扩展骨架** |

---

## 四、IM 端「工作台」产品信息架构与核心模块详细设计

### 4.1 工作台页面信息架构（Mobile 单栏 + Web/Desktop 宽屏双栏）

```text
┌─────────────────────────────────────────────────────────────────────────┐
│ [企业Logo ▾ 圣钰科技演示企业]      [🔍 搜索应用/流程/单据/公告]  [🔔3] [📷] │
├─────────────────────────────────────────────────────────────────────────┤
│ ① 个人行动驾驶舱（Action Hub · 与 Web 租户端 Home/Index.vue 4 指标 1:1 对齐）│
│   ┌────────────┐  ┌────────────┐  ┌────────────┐  ┌────────────┐        │
│   │ 待我审批 5 │  │ 我发起的 8 │  │ 抄送我的 3 │  │ 草稿箱   2 │        │
│   │ (2条临期)  │  │            │  │            │  │            │        │
│   └────────────┘  └────────────┘  └────────────┘  └────────────┘        │
├─────────────────────────────────────────────────────────────────────────┤
│ ② 企业公告轮播条（复用 system_notice，置顶/最新，未读红点，点击直达详情）   │
│   📢 [置顶] 关于 2026 年节假日值班与审批工作委托的通知              查看 > │
├─────────────────────────────────────────────────────────────────────────┤
│ ③ 快捷发起审批（消费 sy_bpm_launch_favorite + recent，横滑快启）          │
│   [★ 请假申请]  [★ 费用报销]  [★ 用印申请]  [🕒 采购申请]  [+ 全部审批]   │
├─────────────────────────────────────────────────────────────────────────┤
│ ④ 我的常用（个人可编辑置顶区 · 顶栏/区头「编辑」支持增删与长按拖拽排序）    │
│   [审批中心(5)]  [发起审批]  [工作委托]  [企业公告(2)]  [企业文件]        │
├─────────────────────────────────────────────────────────────────────────┤
│ ⑤ 办公协同（内置真实套件 · 零占位假图标）                                 │
│   [审批中心(5)]  [发起审批]  [工作委托]  [企业公告(2)]                    │
│   [企业文件]     [即时会议]  [扫一扫]    [站内通知(3)]   [切换企业]        │
├─────────────────────────────────────────────────────────────────────────┤
│ ⑥ 已购插件应用（自动映射 plug_tenant 有效授权 · 无订阅时自动隐藏该区块）   │
│   [已购插件A]   [已购插件B (即将到期)]     (到期/停用自动收口，零运维)    │
└─────────────────────────────────────────────────────────────────────────┘
```

- **宽屏自适应（Web / Tablet / Desktop ≥ 900px）**：
  - 左栏（66%）：①行动驾驶舱 + ③快捷发起网格 + ④⑤⑥应用分组；
  - 右栏（34%）：**实时待办快处理队列**（置顶展示前 5 条加急/临期待办，点击右侧抽屉快速审批）+ **企业公告与站内通知动态卡**。

### 4.2 非 BPM 协同套件详细设计（全部复用现有底座）

1. **企业公告（`Notice`）**：
   - 数据源：直接复用 `system_notice`（`status=0` 正常态），新增轻量表 `system_notice_read` 记录 `(tenant_id, notice_id, user_id, read_time)`；
   - 功能：工作台置顶轮播条（展示最近 3 条有效公告，带未读红点）→ 公告列表页（支持「全部 / 未读」及「通知 / 公告」类型筛选、关键词搜索）→ 公告详情页（富文本/HTML 安全渲染，进入即幂等标记已读并扣减未读数）。
2. **站内通知列表（`NotifyCenter`）**：
   - 数据源：直接复用 `system_notify_message` 与 `NotifyMessageService`，新增 `/app-api/system/notify-message/*`；
   - 入口：工作台顶栏铃铛图标 `[🔔]`（带未读数）+ 办公协同「站内通知」+「办公助手」服务号底部快捷栏；
   - 功能：支持「全部 / 未读 / 审批通知 / 系统通知」分类筛选、单条点击标已读并按业务类型深链跳转（如 `bpm-task-*` 直接跳转 `BpmDetailPage`）、顶部「全部已读」一键清零。
3. **企业文件（`EnterpriseFiles`）**：
   - 数据源：复用 `im_group_file` + `im_chat_message(type=FILE)`，后端新增聚合分页接口 `/app-api/system/im/file/my-files`（严格限定于当前用户所在有效群及参与会话）；
   - 功能：顶部标签「全部文件 / 群共享文件 / 聊天文件」、文件类型筛选（文档/表格/PDF/图片/音视频/压缩包）、按文件名搜索；点击直接调用现有 `FilePreviewPage`（`kkFileView` 在线预览），支持下载保存与一键转发给 IM 好友/群聊。
4. **即时会议（`InstantMeeting`）**：
   - 复用现有 LiveKit 音视频通话底座与 `GroupCallMemberSelectPage` / `LiveKitCallPage`；
   - 功能：点击进入即时会议页 → 支持「选择已有群聊发起群会议」或「从通讯录选人快速拉起临时多人会议（自动复用/创建会议会话并调用 `AppCallController` 发起语音/视频会议）」+ 下方展示「近期会议/通话记录」（复用 `im_call_record`），支持一键回呼/再次发起。
5. **扫一扫（`UnifiedScanner`）**：
   - 复用现有 `CameraCapturePage`，构建统一二维码协议路由器 `QrPayloadRouter`：
     - `shengyu://qr-login?...` → 跳转 `QrLoginConfirmPage`（Web 租户端扫码登录确认）；
     - `shengyu://group/join?...` → 跳转 `JoinGroupPage`（扫码加群）；
     - `*/bpm/center?instanceId={id}`（**完全兼容 Web 端 `printer.vue` 已生成的单据二维码格式**）→ 解析 `instanceId` 直达 `BpmDetailPage` 查看真伪与最新流转状态（后端 `approvalInfo` 统一校验查看权限）；
     - `http(s)://...` → 跳转 `BrowserPage` 安全浏览。
6. **工作台聚合搜索与个人常用编排**：
   - **聚合搜索（`WorkbenchSearchPage`）**：单框实时防抖检索，结果按 4 组分区呈现：**工作台应用**、**可发起审批流程**、**我的审批单据**、**企业公告**，点击直达；
   - **个人常用编排（`WorkbenchEditPage`）**：支持从当前用户可见应用中勾选/取消勾选至「我的常用」（最多 8 个），支持长按拖拽排序，保存落库 `system_workbench_user_pref` 实现多端漫游。

---

## 五、核心专题一：移动 BPM 非运维全流程设计（发起 + 办理 + 动态表单 + 代理）

### 5.1 前置契约重构清单（从 0 对齐后端真实 DTO/VO）

重构 Flutter BPM 数据层时，**严禁沿用旧原型错误字段**，必须严格对齐后端现有契约：

| 后端真实接口与契约 | 核心字段规范（唯一事实源） |
| :--- | :--- |
| `POST /app-api/bpm/category-launch-list` → `List<BpmProcessCategoryVO>` | 分类字段为 `categoryId` / `categoryName` / `processList`；流程项为 `processId` / `processName` / `processIcon` / `remark` / `processType` |
| `GET /app-api/bpm/launch-detail?id={processId}` → `BpmProcessDTO` | 发起表单 Schema 取 `processForm`（`main` 自主流程）或 `formTemplate.formContent`（`business`）；同时返回 `processSetting`、`modelContent` |
| `POST /app-api/bpm/launch` ← `ProcessStartDTO` | 必填 `processId` + **`processForm`（表单数据 JSON 字符串，非 `formData` Map）**，选填 `title`、`urgent`、`saveAsDraft`、`assigneeMap`，请求头强制携带 `X-Idempotency-Key` |
| `POST /app-api/bpm/pending-approval/page` → `Page<PendingApprovalTaskVO>` | 发起人 `launchBy`、发起时间 `launchTime`、SLA 到期 `expireTime`、提醒 `remindTime`、`urgent`、`title`、`taskName`、`taskType`、`performType`、`assignor`（代理来源） |
| `POST /app-api/bpm/approval-info` → `TaskApprovalVO` | 表单 Schema：`formTemplate.formContent`（或流程定义 `processForm`）；已填数据：`formContent`（JSON 字符串）；字段权限：`formConfig`；节点子表单：`subFormConfigs`；审批历史：`processApprovals`；流程图：`modelContent` + `renderNodes`；办理权限：`currentHandler` + 11 个 `allow*` 布尔位；父子穿透：`parentInstanceId` / `subInstances`；延迟倒计时：`pendingTimerTasks` |
| `POST /app-api/bpm/consent` / `rejection` ← `TaskApprovalDTO` | 传 `taskId`、`content`（意见，非 `opinion`）、`fileArgs`（意见附件）、`processForm`（若当前节点有可编辑主表字段）、`nodeSubFormData`（节点附加子表单数据快照）、`assigneeMap`（动态自选人）、`customRejectStart` |
| `POST /app-api/bpm/transfer-configure/save-my` ← `TaskTransferConfigureDTO` | **Web 端真实字段**为 `transferId`（代理人ID）、`beginTime`、`endTime`、`processScope`（逗号分隔 `processKey`，空表示全部）、`enable`（1启用/0禁用）、`transferExisting`（1/0 是否同步转交当前名下在途待办），而非旧原型瞎写的 `assigneeId`/`startTime`/`status`；**注意后端需去掉 `AppBpmController#saveMyTransferConfigure` 上的 `@Validated`**（对齐 Web `TransferConfigureController#saveMyConfigure`，因 `userId` 由服务端自动注入登录人，否则触发 `userId` 非空校验报错） |

### 5.2 发起申请全流程（`BpmStartListPage` → `BpmStartFormPage`）

```mermaid
sequenceDiagram
    participant U as 员工 (Flutter)
    participant API as AppBpmController (/app-api/bpm)
    participant SVC as BpmProcessService / TaskService

    U->>API: GET /launch-favorite/overview & POST /category-launch-list
    API-->>U: 收藏/最近发起 + 过滤后可发起 main 流程分组树
    U->>API: GET /launch-detail?id={processId}
    API->>SVC: getLaunchDtoById(id) (校验状态/useScope/角色范围)
    SVC-->>U: BpmProcessDTO (processForm Schema + processSetting + modelContent)
    U->>U: 渲染 BpmDynamicFormV2 + 自定义标题/加急开关 + 自动填充系统字段
    U->>API: POST /next-nodes (表单值变更防抖 500ms 试算路由)
    API->>SVC: listNextNodes(dto) (条件分支/审批矩阵动态算人)
    SVC-->>U: 预测审批链 + 发起人自选节点列表
    U->>U: 自选节点调起 OrgBrowserPage 选择人员
    U->>API: POST /launch (processForm JSON串 + title + urgent + saveAsDraft + assigneeMap + X-Idempotency-Key)
    API->>SVC: launchProcess(...) + recordRecent(...)
    SVC-->>U: instanceId → 跳转审批详情或返回列表
```

- **发起门户能力**：顶部实时搜索（支持流程名/备注过滤）、置顶「我的收藏（星标切换云同步）」与「最近发起」、分类 Tab 快速定位、隐藏技术编码 `processKey` 仅展示业务图标+中文名+业务说明。
- **草稿箱完整闭环**：填报页支持「暂存草稿」（`saveAsDraft=true`）；在审批中心「草稿箱」可查看所有草稿，点击直接带回历史已填表单、标题与加急状态续填提交，或滑动删除草稿。

### 5.3 移动端动态表单引擎（`BpmDynamicFormV2`）全组件实现规范

采用 **Schema 解析层 + 逻辑/公式求值层 + 权限裁决层 + 注册表组件渲染层（`BpmFieldWidgetRegistry`）** 四层解耦架构，100% 兼容 Web 端 `erFormEditor` Schema：

| 组件分组 | `erFormEditor` 源码真实组件 `type`（核查自 `componentsConfig.js`） | Flutter 端生产级交互标准 |
| :--- | :--- | :--- |
| **容器布局** | `grid`、`table`、`tabs`、`collapse`、`divider`、`html`、`iframe` | 移动端拍平为清爽分组卡片（`tabs` 渲染分段条，`collapse` 用 `ExpansionTile`）；宽屏保持 `grid` 多列排布 |
| **基础控件** | `input`、`textarea`、`number`、`switch`、`radio`、`checkbox`、`select`、`rate`、`slider`、`date`（由 `options.type` 区分日期/日期时间/区间）、`time` | 支持 `required` / 范围 / 正则校验；数字支持千分位与单位后缀；选项 > 6 项自动启用带搜索框的底部选择器 |
| **组织与主数据** | `selectUser`、`selectDepart`、`selectRole`、`selectDict`、`region`、`cascader` | `selectUser` / `selectDepart` 直接调起现有 `OrgBrowserPage` / 部门树，支持“默认当前人/当前部门”；`selectDict` 调 `/app-api/system/dict-data/type` 并做内存缓存；`region` 调 `/app-api/system/area/tree` 级联选择 |
| **附件与签名** | `uploadfile`（统一承接文件与图片上传）、`signature` | 上传走 `/app-api/infra/file/upload`（支持拍照/相册/本地文档，展示上传进度与大小限制）；查看直接打开 `FilePreviewPage`（`kkFileView`）或大图预览；**`signature` 提供横屏/弹窗手写签名板**，落笔导出 PNG 上传后存 URL |
| **财务与自动化** | `formula`（公式计算）、`moneyCapital`（金额大写）、`serialNo`（流水号）、`systemField`（发起人/部门/时间） | 客户端轻量求值器支持四则运算、`DAYS(end,start)`、`SUM/AVG/COUNT(subform.col)`；金额字段实时联动中文大写；`systemField` 打开即自动注入当前用户与部门并只读展示 |
| **关联审批单** | `relateProcess` | 弹出「选择关联审批单」列表（按配置流程范围筛选已通过单据），选中后渲染为可点击胶囊卡片，点击直接穿透查看关联单据详情 |
| **明细表（子表单）** | `subform`（`Subform Pro`） | **移动端卡片化最佳实践**：每行渲染为独立折叠卡片（`明细 1`、`明细 2` + 删除按钮 + 底部 `+ 添加明细` + 自动列汇总统计栏），严禁挤出横向窄表；完整支持节点列级权限（可增删行/仅编部分列/整表只读/隐藏列） |
| **动态数据源与联动** | `sy_bpm_datasource`（DICT/SQL/HTTP/BEAN）+ 表单 `logic`（显隐/必填/只读/`setValue`） | 绑定 `dsCode` 的控件自动调用 `/app-api/bpm/datasource/execute`（透传 `processInstanceId`）；`FormLogicEvaluator` 响应字段变化实时重算显隐/必填/只读与自动赋值 |
| **节点字段权限** | `TaskApprovalVO.formConfig` | 严格落位四态：`editable`（可编辑，随审批提交回写 `processForm`）、`readonly`（只读）、`hidden`（隐藏不渲染）、`masked`（脱敏展示如 `138****5678`） |

### 5.4 审批中心（100% 对齐 Web 端成熟设计）与审批详情总枢纽（`BpmDetailPageV2`）

> **Web 端源码核查结论（[center/index.vue](../../shengyu-ui/shengyu-ui-admin-vue3/src/views/bpm/approve/center/index.vue) + [BpmProcessTaskServiceImpl.java](../../shengyu-module-bpm/shengyu-module-bpm-biz/src/main/java/com/shengyu/module/bpm/service/impl/BpmProcessTaskServiceImpl.java)）**：
> 1. **为何不设独立的「待我认领」Tab**：`BpmProcessTaskServiceImpl#pagePendingApproval` 已通过 `bpmSystemUserHelper.getUserActorIds(userId)` 同时查出**个人指派 + 角色/部门候选待办**，Web 端 `VALID_TABS` 早已去掉「待我认领」Tab 并注释掉详情页「认领」按钮，直接归入「待我审批」统一办理，避免用户来回切换；
> 2. **为何不设独立的「传阅」Tab**：Web 端「我收到的（`myReceived`）」仅消费 `TaskType.cc`（抄送），详情页「更多」菜单仅开放「手动抄送（`carbon-copy`）」，保持概念极简统一；
> 3. **列表筛选与模型聚合能力直接借鉴 Web 端**：Web 端在列表页支持按「流程名称 / 发起人 / 流程状态（9 态） / 流程分类 / 时间范围 / 仅看超时」筛选，且宽屏侧边栏支持按「流程分类 → 流程模型（带当前 Tab 计数）」聚合过滤。

1. **审批中心 5 大办理列表 + 1 个发起流程目录（与 Web 1:1 映射）**：
   - `待我审批`（`pendingApproval`，默认首页，已归纳个人与角色/部门候选待办）：展示 `title || processName`、加急标（`urgent`）、`performType`（会签/或签/票签徽标）、当前节点、发起人、发起时间、超时标（`isRowTimeout`）；支持右上角切换**批量审批多选模式**（调用 `batch-execute` 一键批量同意/拒绝，并展示跳过含必填子表单的单据明细）；支持**仅看超时**快捷筛选；
   - `我发起的`（`myApplication`）：查看本人提交的全部审批单状态与耗时，审批中单据支持催办与撤销；
   - `抄送我的`（`myReceived`）：查看抄送给我的流程单据（支持已阅同步）；
   - `我已审批`（`approved`）：查看本人已办理历史，满足条件时可在详情页「收回」；
   - `草稿箱`（`draft`，复用 `my-application/page` 传 `instanceState = -1`）：支持点击「继续编辑」（唤起 `BpmStartFormPage` 恢复数据）与「删除草稿」（调用 `/bpm/process-instance/remove`）；
   - 顶栏右侧对齐 Web 端：**「委托设置」** + **「+ 发起流程」**（直接进入发起流程目录页，含收藏/最近发起 + 分类筛选 + 搜索）；
   - **宽屏自适应（Web/Desktop/Pad）**：借鉴 Web `center/index.vue` 左侧提供**可折叠「当前 Tab 模型分类树」**（快速按流程模型筛选）+ 右侧 Master-Detail 列表与详情联动。
2. **审批详情总枢纽（单一容器，严格对齐 Web [approvalDetailItem.vue](../../shengyu-ui/shengyu-ui-admin-vue3/src/views/bpm/approve/components/approvalDetailItem.vue)）**：
   - **头部摘要**：流程标题 + 加急徽标 + 状态印章 + 发起人头像（点击可直接发 IM 消息）+ 单据编号 + 顶部「审批信息 / 流程图 / 审批记录」三 Tab + 右上角「打印/另存 PDF」「转发到 IM 聊天」；
   - **状态预警与穿透横幅**（过滤掉运维向的触发器日志横幅，保留全部业务横幅）：
     - **AI 自动预审横幅**（若流程经过 `callAi` 节点已产出预审结论，顶部展示建议与风险等级）；
     - **定时/延迟节点倒计时横幅**（消费 `pendingTimerTasks`）：展示预计执行时间与倒计时，发起人可点击「提前放行（`early-release`）」；
     - **父子流程关联穿透条**（消费 `parentInstanceId` / `subInstances`）：点击**主子流程双向穿透查看**；
   - **✨ AI 审单助手按钮**（对齐 Web `openAiReview`）：按需调用 `/app-api/bpm/ai/review-summary`，弹窗/抽屉展示单据摘要、风险等级、风险点与推荐意见（一键填入意见框）；
   - **主表单 + 节点附加子表单区**：主表单按 `formConfig` 渲染；当 `currentHandler == true` 且 `subFormConfigs` 非空时，通过 `GET /app-api/bpm/form-template/get` 加载对应子表单模板 Schema，在下方独立卡片分区渲染（多挂载数据域隔离 + 字段级权限），点击「同意」时依次校验主表与全部必填子表单并打包 `nodeSubFormData` 提交；
   - **审批记录与流程图**：时间轴展示节点办理人、**代理审批标注（`张三（代 李四 审批）`）**、耗时、意见与附件、**历史节点子表单只读快照查看**；流程图 Tab 基于 `modelContent` + `renderNodes` 高亮已执行/进行中/未执行节点；
   - **权限矩阵驱动吸底栏（`BpmActionBarV2`）**：严格按 Web `approvalDetailItem.vue` 权限位渲染：
     - 办理态主操作：`同意`（`currentHandler`）、`拒绝`（`allowRefuse`，终止流程）、`驳回`（`allowRejection`，按节点驳回策略调用 `/rejection`）；
     - 更多操作面板：`转办`（`allowTransfer`）、`退回指定节点`（`allowRollback`，先拉取 `previous-nodes/{taskId}` 选目标节点再调 `/jump`）、`加签`（`allowAppendNode`，前加签 `type=9` / 后加签 `type=11`，调 `/add-sign`）、`减签`（`allowAppendNode`，先调 `GET /actors/{taskId}` 拉取当前节点真实参与者列表，多选移除并强制至少保留 1 人，调 `POST /remove-actor`，**已与 Web 端 `loseSignDialog.vue` 及后端全链路对齐**）、`手动抄送`（`allowCc`，调 `/carbon-copy`）、`评论`（调 `/comment`）、`转发到聊天`（全部选人直连 `OrgBrowserPage`）；
     - 发起人/已办/草稿动作：`重新提交`（`allowReSubmit`）、`催办`（审批中且本人发起/可撤回，60 分钟冷却）、`撤销`（`allowReclaim`）、`收回`（`!!reclaimTaskId`）、`删除`（`allowDelete` 或草稿 `instanceState === -1`，调 `/process-instance/remove`）；
   - **套打与 PDF 导出（对齐 Web `printer.vue`）**：调用 `GET /app-api/bpm/print-template/list-by-form` 获取该表单可用套打模板，移动端替换 `${fieldKey}` 及系统变量生成标准 HTML，支持系统打印/另存 PDF（含单据二维码与校验码）。
3. **个人工作委托（`BpmDelegationPageV2`，100% 对齐 Web `proxyForm`）**：
   - 复用 `/app-api/bpm/transfer-configure/my` 与 `/save-my`：
     - **受托人（`transferId`）**：通过 `OrgBrowserPage` 通讯录单选；
     - **代理起止时间（`beginTime` / `endTime`）**：日期时间区间选择；
     - **生效流程范围（`processScope`）**：多选可发起流程列表（为空代表全部流程）；
     - **启用状态（`enable`: 1/0）** 与 **同步转交当前名下在途待办（`transferExisting`: 1/0）**（Web 端关键实用开关！）。

---

## 六、核心专题二：IM 审批通知三位一体闭环（办公助手服务号卡片 + 实时角标 + 站内通知）

严格按照**「固定服务号交互卡片 + 工作台实时角标 + 站内通知列表」三位一体**的高标准落地：

### 6.1 固定「办公助手」服务号会话架构设计

对标钉钉「审批助手」与企业微信「企业通知/审批」，在 IM 会话列表中提供固定官方服务号会话 **`办公助手`**（英文：`Office Assistant`）：

1. **会话模型扩展（与现有 IM 表及 Drift 高度契合）**：
   - `ImConversationTypeEnum` 新增 `SERVICE_ACCOUNT(3, "服务号")`（与 Flutter Drift [conversations_table.dart](../../shengyu-ui/shengyu-ui-admin-flutter/lib/infrastructure/database/tables/conversations_table.dart) 中已存在的 `ConversationTypeDb.system` 天然对齐！）；
   - `im_chat` 新增 2 列：`service_code VARCHAR(64) DEFAULT NULL`（如 `office_assistant`）、`service_owner_user_id BIGINT DEFAULT NULL`（归属员工 ID），建唯一索引 `uk_tenant_service_chat (tenant_id, chat_type, service_code, service_owner_user_id, deleted)`；
   - **按需懒创建（Lazy Provisioning）**：向某员工推送第一条办公助手卡片时自动 `getOrCreateServiceChat(tenantId, "office_assistant", userId)`，避免全量初始化空会话。
2. **服务号聊天页专属体验（区别于普通单聊/群聊）**：
   - 头像为统一官方蓝色徽标 + 「官方」标签；支持置顶与免打扰，**不可被群聊操作或拉人**；
   - **单向只读底部栏**：隐藏普通文字/语音/表情输入框，底部替换为大厂标杆式的 **3 键服务菜单条**：`[ 待我审批 (N) ]` · `[ 发起审批 ]` · `[ 站内通知 ]`，点击直接进入对应工作台子页！

### 6.2 `CUSTOM(9)` 交互式卡片协议与原位状态同步机制

完全复用现有 `ImMessageTypeEnum.CUSTOM(9)` 与 Flutter `MessageType.custom`，定义 3 种标准办公卡片载荷（写入 `im_chat_message.content`）：

#### 类型 1：待办交互式审批卡片（`bpm_approval_card`）
```json
{
  "customType": "bpm_approval_card",
  "schemaVersion": 1,
  "instanceId": "1872345678901234567",
  "taskId": "1872345678909876543",
  "processName": "差旅费用报销",
  "title": "张三的差旅费用报销",
  "urgent": true,
  "applicantId": "10086",
  "applicantName": "张三",
  "applicantDept": "产品研发部",
  "nodeName": "部门主管审批",
  "summaryFields": [
    { "label": "报销金额", "value": "¥3,280.00" },
    { "label": "出差事由", "value": "华南区客户私有化交付" },
    { "label": "提交时间", "value": "2026-12-25 14:20" }
  ],
  "cardState": "PENDING",
  "cardStateText": "待审批",
  "processedBy": null,
  "processedTime": null,
  "allowQuickApprove": true,
  "hasRequiredSubForm": false,
  "hasRequiredEditableField": false,
  "expireTime": "2026-12-26 18:00"
}
```

#### 类型 2：流程结果 / 抄送 / 催办通知卡片（`bpm_notice_card`）
用于通知发起人「审批通过 / 被驳回 / 被拒绝 / 被撤销」、通知抄送人「收到抄送」、通知审批人「收到催办 / 即将超时预警」，底部提供单按钮 `[ 查看审批详情 ]`。

#### 类型 3：审批单群聊分享卡片（`bpm_share_card`）
员工在审批详情页转发单据到单聊/群聊时发送，展示脱敏摘要与「查看单据」按钮（点击时服务端按当前点击人做权限校验，无权查看则友好提示）。

#### 交互式卡片「窗内微审批 + 多端状态原位刷新」完整时序

```mermaid
sequenceDiagram
    participant Core as shengyu-core BPM引擎
    participant Sender as ImBpmNotifySender (SPI)
    participant IM as ImServiceAccountService
    participant WS as Netty WebSocket
    participant App as Flutter 办公助手聊天页

    Core->>Sender: 任务创建事件 (afterCommit 异步)
    Sender->>IM: 发送 bpm_approval_card 至审批人办公助手会话
    IM->>WS: 推送新消息 + BADGE_UPDATE (workbenchTodo+1)
    WS-->>App: 聊天列表弹出办公助手消息 + 工作台红点实时+1
    Note over App: 若 allowQuickApprove=true 且无必填子表单/可编必填主字段<br/>卡片底部渲染 [拒绝] [同意] [详情]

    App->>Core: 点击「同意」→ POST /app-api/bpm/consent (携带 X-Idempotency-Key)
    Core-->>App: 审批成功
    Core->>IM: 任务完成回调：更新该 taskId 对应的所有审批人卡片<br/>cardState="APPROVED" + rev = rev + 1
    IM->>WS: 推送 SYSTEM_NOTIFY(200, action="bpm_card_updated", rev+1)<br/>+ BADGE_UPDATE(204, workbenchTodo-1)
    WS-->>App: 所有在线设备(手机+Web)按 rev 合并，卡片原地盖章「已同意」并置灰按钮
```

> **并发/或签防呆保证**：若某节点为「或签（A 或 B 任一人审过即可）」，A 在 Web 端或手机端审过后，服务端同步将 B 办公助手里的对应卡片 `cardState` 置为 `PROCESSED_BY_OTHER`（显示 `已由 张三 处理`）并 `rev + 1` 推送刷新，彻底杜绝“点完同意报任务不存在”的糟糕体验。

### 6.3 三位一体同步触发规则（零遗漏）

| BPM 业务事件 | ① 办公助手 IM 卡片 | ② 工作台实时角标（WS） | ③ 站内通知列表（`system_notify_message`） | ④ 离线推送（FCM） |
| :--- | :--- | :--- | :--- | :--- |
| **新待办产生（含个人指派与角色/部门候选）** | 推送 `bpm_approval_card`（待审批） | `workbenchBpmPending +1`、`workbenchTodo +1` | 已有 `StationMessageNotifySender` 写入 | 推送待办提醒，点击直达详情 |
| **审批通过/拒绝/驳回/撤销** | 原待办卡片刷新终态；向发起人推 `bpm_notice_card` | 办理人 `workbenchTodo -1` | 写入结果站内信 | 通知发起人结果 |
| **抄送** | 推送 `bpm_notice_card`（抄送通知） | `workbenchBpmCcUnread +1`、`workbenchTodo +1` | 写入抄送站内信 | 推送抄送提醒 |
| **人工催办 / SLA 临期预警** | 推送加急 `bpm_notice_card`（高亮橙红头部） | 保持待办数并刷新会话置顶时间戳 | 写入催办/预警站内信 | 高优先级推送 |
| **企业重要公告发布** | 可选推送 `notice_card`（重要公告） | `workbenchNoticeUnread +1`（弱红点，不计入数字角标） | — | 重要公告推送 |

---

## 七、核心专题三：插件市场零运维自动联动机制

充分复用项目已落地的插件商业化闭环（`platform_plug_app`、`plug_tenant`、`PlugSubscribeStatusEnum`、`PlugAuthorizationLocalCache`），实现**租户订购插件后移动端工作台零配置自动生效**：

```mermaid
flowchart LR
    P1["平台端 platform_plug_app<br/>上架插件 (appSn / name / mainPic / category)"] --> P2["租户订购/赠送/试用<br/>plug_tenant (status=0, enable=0,<br/>sub_status∈{0,1}, expire_time有效)"]
    P2 --> P3["PluginWorkbenchAppProvider<br/>自动读取当前租户有效插件快照 (30s本地缓存)"]
    P3 --> P4{"移动端能力映射注册表<br/>PlugMobileEntryRegistry"}
    P4 -->|"已注册移动端原生入口<br/>(如 BPM / 未来行业插件)"| P5["自动装配为工作台应用卡片<br/>携带角标与路由"]
    P4 -->|"纯 Web 后台插件<br/>(未注册移动端入口)"| P6["自动忽略不展示<br/>保持工作台干净"]
    P2 -->|"到期 EXPIRED / 平台停用"| P7["普通员工自动隐藏<br/>租户管理员显示灰色「已到期」标签"]
```

- **统一授权口径（防前后端割裂）**：`PluginWorkbenchAppProvider` 直接调用现有 `PlugTenantService` 统一有效判定逻辑（`status == 0 && enable == 0 && sub_status ∈ {ACTIVE, EXPIRING} && (expire_time == null || expire_time > now)`），与后端 `SystemPermissionCheckerAdapter` 权限拦截 100% 同源；
- **到期无缝治理**：若插件处于 `EXPIRING`（即将到期），仅对租户管理员在应用角标展示轻量「即将到期」提示，普通员工无打扰；一旦 `EXPIRED` 或平台停用，30 秒内工作台入口与接口双双收口，做到**真正的零运维商业闭环**。

---

## 八、核心专题四：对标大厂的 H5 / 第三方微应用扩展骨架预留设计

> **设计目标**：本期**不做 H5 自建应用配置后台，也不对接任何具体第三方业务**；但按 **钉钉微应用 / 企业微信自建应用 / 飞书开放平台** 的大厂架构标准，在**数据契约、后端 SPI、安全免登协议、Flutter 容器与 JSBridge** 五个层面预留零返工扩展骨架，未来开放第三方应用时只需“插件式新增实现类”，主链路代码一行不改。

### 8.1 统一应用元数据契约预留

工作台下发的每个应用 DTO（`AppWorkbenchItemVO`）采用统一多态结构：

| 字段 | 首期使用值 | 后期 H5 / 第三方微应用扩展预留 |
| :--- | :--- | :--- |
| `appType` | `NATIVE`（内置原生套件）、`BPM_PROCESS`（高频流程直达） | `H5_INTERNAL`（租户自建 H5）、`H5_THIRD_PARTY`（第三方 ISV）、`EXTERNAL_LINK`（外链跳转） |
| `targetUri` | 原生路由 `shengyu://bpm/center` 或 `processId` | H5 入口 URL（支持模板占位符） |
| `sourceType` | `BUILTIN`（内置）、`PLUGIN`（插件市场自动映射） | `TENANT_CUSTOM`（租户自建）、`ISV_MARKET`（第三方市场） |
| `extConfig`（JSON） | 首期为 `null` | 预留标准结构：`{ "authMode": "NONE\|OAUTH_CODE", "oauthClientId": "...", "domainWhitelist": [...], "jsApiList": [...], "immersiveNav": false }` |

### 8.2 后端 SPI 扩展骨架（Strategy Chain Pattern）

在 `shengyu-module-system` 中建立清晰的 SPI 接口层（本期只落地接口定义 + 首期内置/插件 Provider）：

```java
// 1. 工作台应用提供者 SPI（Spring 自动注入 List<WorkbenchAppProvider>，按 @Order 聚合）
public interface WorkbenchAppProvider {
    int getOrder();
    List<WorkbenchAppItem> loadVisibleApps(WorkbenchContext ctx);
}
// 首期实现：
//   - BuiltinWorkbenchAppProvider       (Order=10：审批/公告/通知/文件/会议/扫一扫/切企业)
//   - PluginWorkbenchAppProvider        (Order=20：自动映射 plug_tenant 有效插件，零运维)
// 预留实现位（后期增量添加，不改聚合器）：
//   - TenantCustomH5AppProvider         (Order=30：租户自建 H5 / 第三方微应用)

// 2. 第三方微应用免登票据 SPI（预留标准 OAuth2 Auth-Code 协议，绝不直传主 AccessToken）
public interface WorkbenchAppSsoTicketSpi {
    /**
     * 签发 60 秒一次性免登票据 code（未来对接现有 OAuth2 体系，由第三方服务端凭 code + secret 换取身份）
     */
    String issueOneTimeAuthCode(Long tenantId, Long userId, String appCode);
}
// 首期注册 NoopWorkbenchAppSsoTicketSpi（默认返回 UnsupportedOperationException / 功能未开启码）
```

### 8.3 Flutter 端分发器与 JSBridge 容器骨架预留

1. **统一应用启动分发器（`WorkbenchAppLauncher`）**：
   ```text
   WorkbenchAppLauncher.launch(context, ref, app)
     ├── NativeAppLaunchStrategy        [首期已实现] 解析 shengyu://... 映射至 GoRouter
     ├── BpmProcessLaunchStrategy       [首期已实现] 直达 BpmStartFormPage
     ├── ExternalLinkLaunchStrategy     [首期已实现] 安全确认后外链打开
     └── WebAppLaunchStrategy           [骨架预留] 路由指向 RoutePaths.workbenchWebApp (待启用)
   ```
2. **标准 `ShengyuJsBridge` 协议骨架（预留于 `lib/features/workbench/infrastructure/bridge/`）**：
   - 定义标准 JS ↔ Flutter 双向消息通道契约（基于 `webview_flutter` `JavaScriptChannel('ShengyuBridge')`）：
     - 请求封包：`{ "callId": "uuid", "method": "biz.contact.pick", "params": { "maxCount": 5 } }`
     - 响应回调：`window.__shengyuBridgeCallback({ "callId": "uuid", "code": 0, "data": {...}, "msg": "ok" })`
   - 预留安全守卫接口 `JsBridgeSecurityGuard`（校验当前 WebView `origin` 是否在应用 `domainWhitelist` 内、校验 `method` 是否在 `jsApiList` 授权清单内）；
   - 预留标准能力方法注册表接口 `JsBridgeMethodHandler`（未来仅需逐个挂载到现有能力：`auth.getAuthCode`、`biz.contact.pick`、`device.scanQrCode`、`biz.file.preview`、`biz.chat.open`、`ui.setTitle`、`ui.close`）。

---

## 九、后端数据模型（DDL）、`/app-api` 接口契约与 `shengyu-core` 边界规划

### 9.1 最小增量 DDL（兼容 MySQL 8 / PostgreSQL / 达梦 DM8）

严格遵循**最小侵入原则**：BPM 30 张表、插件 4 张表、公告表、站内信表、群文件表、通话记录表**全部零改造复用**，全库仅需 **2 张新增小表 + `im_chat` 2 个增量字段**：

```sql
-- 1. 扩展 im_chat 表支持固定「办公助手」等官方服务号会话（chat_type=3）
ALTER TABLE `im_chat`
  ADD COLUMN `service_code`          VARCHAR(64) DEFAULT NULL COMMENT '服务号编码(chat_type=3时有效，如 office_assistant)' AFTER `group_id`,
  ADD COLUMN `service_owner_user_id` BIGINT      DEFAULT NULL COMMENT '服务号归属员工ID(chat_type=3时有效)' AFTER `service_code`,
  ADD UNIQUE KEY `uk_tenant_service_chat` (`tenant_id`, `chat_type`, `service_code`, `service_owner_user_id`, `deleted`);

-- 2. 员工工作台个性化偏好表（我的常用排序、视图模式，多端漫游）
CREATE TABLE `system_workbench_user_pref` (
  `id`                BIGINT      NOT NULL AUTO_INCREMENT COMMENT '主键ID',
  `tenant_id`         BIGINT      NOT NULL DEFAULT 0 COMMENT '租户ID',
  `user_id`           BIGINT      NOT NULL COMMENT '用户ID',
  `common_app_codes`  TEXT        DEFAULT NULL COMMENT '用户自定义常用应用编码有序JSON数组',
  `layout_mode`       VARCHAR(16) NOT NULL DEFAULT 'GRID' COMMENT '视图模式(GRID/LIST)',
  `collapsed_groups`  TEXT        DEFAULT NULL COMMENT '折叠的分组编码JSON数组',
  `creator`           VARCHAR(64) DEFAULT '',
  `create_time`       DATETIME    NOT NULL DEFAULT CURRENT_TIMESTAMP,
  `updater`           VARCHAR(64) DEFAULT '',
  `update_time`       DATETIME    NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
  `deleted`           BIT(1)      NOT NULL DEFAULT b'0',
  PRIMARY KEY (`id`),
  UNIQUE KEY `uk_tenant_user` (`tenant_id`, `user_id`, `deleted`)
) COMMENT='员工工作台个性化配置';

-- 3. 企业公告已读回执表（补齐 system_notice 的移动端未读角标与已读状态）
CREATE TABLE `system_notice_read` (
  `id`          BIGINT   NOT NULL AUTO_INCREMENT COMMENT '主键ID',
  `tenant_id`   BIGINT   NOT NULL DEFAULT 0 COMMENT '租户ID',
  `notice_id`   BIGINT   NOT NULL COMMENT '公告ID(system_notice.id)',
  `user_id`     BIGINT   NOT NULL COMMENT '阅读人ID',
  `read_time`   DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '首次阅读时间',
  PRIMARY KEY (`id`),
  UNIQUE KEY `uk_tenant_notice_user` (`tenant_id`, `notice_id`, `user_id`),
  KEY `idx_tenant_user` (`tenant_id`, `user_id`)
) COMMENT='企业公告已读回执';
```

> **为何首期不建 `system_workbench_app` 租户自定义配置表？**
> 因为首期已明确不做租户自建 H5 与应用运维后台，应用目录全部由 `BuiltinWorkbenchAppProvider`（内置 7 大真实套件）+ `PluginWorkbenchAppProvider`（零运维读取 `plug_tenant`）动态合成。待未来启动 H5 自建应用管理后台时，再平滑新增 `system_workbench_app` 表并注册 `TenantCustomH5AppProvider` 即可，首期零冗余表、零空转配置页！

### 9.2 后端 `/app-api` 全量接口契约清单

#### A. 工作台、公告、站内通知与企业文件接口（`shengyu-module-system`）

| Controller | 方法与路径 | 说明 |
| :--- | :--- | :--- |
| **`AppWorkbenchController`** | `GET /app-api/system/workbench/home` | **工作台首屏聚合（1 次请求秒开）**：返回 `summary`（待我审批[含候选]/临期数/我发起的/抄送我的/草稿数/未读站内信/未读公告）、`recentNotices`（前 3 条有效公告）、`favoriteProcesses`（收藏与最近发起流程）、`commonAppCodes`（个人常用）、`groups`（经插件授权与权限过滤后的应用分组树） |
| `AppWorkbenchController` | `PUT /app-api/system/workbench/preference` | 保存个人「我的常用」排序与折叠偏好 |
| `AppWorkbenchController` | `GET /app-api/system/workbench/search` | 工作台全局聚合搜索（应用 + 可发起流程 + 我的单据 + 公告） |
| **`AppNoticeController`** | `GET /app-api/system/notice/page` | 移动端企业公告分页（支持 `onlyUnread`、`type`、`title` 过滤，返回 `readFlag`） |
| `AppNoticeController` | `GET /app-api/system/notice/get` | 公告详情并幂等写入 `system_notice_read` 标记已读 |
| **`AppNotifyMessageController`** | `GET /app-api/system/notify-message/my-page` | 我的站内通知分页（复用 `NotifyMessageService`，支持 `readStatus` / 分类过滤） |
| `AppNotifyMessageController` | `PUT /app-api/system/notify-message/update-read` | 批量标记站内通知已读（并同步刷新角标） |
| `AppNotifyMessageController` | `PUT /app-api/system/notify-message/update-all-read` | 一键全部标记已读 |
| `AppNotifyMessageController` | `GET /app-api/system/notify-message/unread-count` | 获取未读站内通知数 |
| **`AppImGroupFileController`** | `GET /app-api/system/im/group/file/my-enterprise-files` | 聚合查询当前用户所在有效群与会话的「企业文件」分页（支持文件类型/文件名筛选） |
| **`AppImConversationController`** | （复用现有接口，兼容 `chat_type=3`） | 会话列表与消息拉取透传 `chatType=3`、`serviceCode`、`readOnly=true`、`quickMenus` 元数据 |

#### B. 移动 BPM 非运维全流程接口（`AppBpmController` 完整清单 · 已基于 Web 端源码 100% 核查校准）

> **Web 端源码核查校准说明**：
> - **剔除冗余/未启用接口**：移除 `pending-claim/page`、`claim/{taskId}`（角色/部门候选待办已纳入 `pagePendingApproval`）、`circulate/page`、`manual-circulate`、`circulate-viewed`（Web 端未启用传阅流，仅用抄送）；移除 Web 不存在的 `print-template/render` 与 `verify-qr`；
> - **补齐 Web 真实运行态必填接口**：补全 **`form-template/get`**（渲染节点附加子表单必需）、**`process-instance/remove`**（删除草稿/删除驳回实例必需）、**`jump`**（Web `rollbackDialog` 退回指定历史节点实际调用接口）、**`launch-favorite/record-recent`**（跨端同步最近发起）、**`print-template/list-by-form`**（套打模板列表，客户端替换 `${fieldKey}` 渲染）；
> - **修正现有 `AppBpmController` 隐藏缺陷**：移除 `saveMyTransferConfigure` 参数上的 `@Validated`（对齐 Web `TransferConfigureController#saveMyConfigure`，因 `userId` 由服务端自动填充，否则触发 `Default` 组校验失败）。

| 分组 | 方法与路径（`/app-api/bpm/...`） | 现有状态 | 对应 Web 接口 / 复用后端 Service | 核心用途与契约要点 |
| :--- | :--- | :---: | :--- | :--- |
| **发起与门户** | `POST /category-launch-list` | 已有 | `/bpm/process/list-launch` → `bpmProcessService.listLaunch` | 可发起的 `main` 流程分类树（按 `useScope`/角色过滤） |
| | `GET /launch-detail` | **新增** | `/bpm/process/launch-detail` → `bpmProcessService.getLaunchDtoById` | 获取流程完整 `processForm` Schema、权限与模型 |
| | `GET /launch-favorite/overview` | **新增** | `/bpm/launch-favorite/overview` → `bpmLaunchFavoriteService.getOverview` | 常用收藏与最近发起流程 ID 列表 |
| | `POST /launch-favorite/toggle` | **新增** | `/bpm/launch-favorite/toggle` → `bpmLaunchFavoriteService.toggleFavorite` | 收藏 / 取消收藏流程 |
| | `POST /launch-favorite/record-recent` | **新增** | `/bpm/launch-favorite/record-recent` → `bpmLaunchFavoriteService.recordRecent` | 发起后记录最近使用（Web 与 IM 跨端同步） |
| | `POST /next-nodes` | **新增** | `/bpm/process-task/next-nodes` → `bpmProcessTaskService.listNextNodes` | 表单变更时实时试算路由与发起人/审批人自选节点 |
| | `POST /launch` | 已有 | `/bpm/process/launch` → `bpmProcessService.launchProcess` | 发起流程 / 暂存草稿（`ProcessStartDTO`，支持 `X-Idempotency-Key`） |
| **审批列表** | `POST /pending-approval/page` | 已有 | `/bpm/process-task/page-pending-approval` → `pagePendingApproval` | **待我审批**（已含角色/部门候选待办、支持 `timeout` 筛选与 `urgent`/`expireTime`/`performType`） |
| | `POST /my-application/page` | 已有 | `/bpm/process-task/page-my-application` → `pageMyApplication` | **我发起的**（传 `data.instanceState = -1` 即查**草稿箱**） |
| | `POST /cc/page` | 已有 | `/bpm/process-task/page-my-received` → `pageMyReceived(cc)` | **抄送我的**（对齐 Web `myReceived`） |
| | `POST /approved/page` | 已有 | `/bpm/process-task/page-approved` → `pageApproved` | **我已审批** |
| | `GET /pending-count` | 已有 | `/bpm/process-task/count-pending-approval` → `countPendingApproval` | 待我审批数量（含候选待办） |
| **详情与办理** | `POST /approval-info` | 已有 | `/bpm/process-task/approval-info` → `approvalInfo` | 详情总聚合（含权限位/主表单/`subFormConfigs`/`subInstances`/`pendingTimerTasks`/`processApprovals`） |
| | `GET /form-template/get` | **新增** | `/bpm/form-template/get` → `bpmFormTemplateService.getById` | **加载节点附加子表单 Schema**（Web `approvalDetailItem.vue` 必需接口） |
| | `POST /previous-nodes/{taskId}` | **新增** | `/bpm/process-task/previous-nodes/{taskId}` → `listPreviousNodes` | 驳回/退回时查询可选历史节点列表 |
| | `POST /consent` | 已有 | `/bpm/process-task/consent` → `consent(dto, false)` | 同意（支持主表可编字段 + `nodeSubFormData` + 自选人 + 卡片快捷审批） |
| | `POST /rejection` | 已有 | `/bpm/process-task/rejection` → `rejection(dto, false)` | 驳回（按节点驳回策略，支持 `customRejectStart`） |
| | `POST /refuse` | **新增** | `/bpm/process-task/refuse` → `refuse(dto, false)` | 拒绝并直接终止流程 |
| | `POST /jump` | **新增** | `/bpm/process-task/jump` → `jump(dto, false)` | **退回至指定历史节点**（对齐 Web `rollbackDialog.vue` 真实调用） |
| | `POST /rollback` | 已有 | `/bpm/process-task/reject` → `reject(dto, false)` | 驳回至上一步任务（保留兼容） |
| | `POST /transfer` | 已有 | `/bpm/process-task/transfer` → `transfer(dto, false)` | 转办任务 |
| | `POST /add-sign` | 已有 | `/bpm/process-task/append-node` → `appendNode(dto, false)` | 前加签（`type=9`）/ 后加签（`type=11`） |
| | `GET /actors/{taskId}` | **已落地** | `/bpm/process-task/actors/{taskId}` → `listTaskActors` | 查询当前任务可减签审批人列表（对齐 Web `loseSignDialog.vue`） |
| | `POST /remove-actor` | **已落地** | `/bpm/process-task/remove-actor` → `removeTaskActor(dto, false)` | 审批减签（复用 `shengyu-core` `removeTaskActor`，至少保留 1 位审批人，审计 `type=508`） |
| | `POST /carbon-copy` | **新增** | `/bpm/process-task/carbon-copy` → `carbonCopy(dto, false)` | 手动抄送任务 |
| | `POST /cc-viewed` | **新增** | `/bpm/process-task/ccViewed` → `ccViewed(dto)` | 抄送单据进入详情标已阅（驱动红点消减） |
| | `POST /comment` | **新增** | `/bpm/process-task/comment` → `comment(dto)` | 审批评论互动 |
| | `POST /urge/{instanceId}` | **新增** | `/bpm/process-task/urge/{instanceId}` → `urgeByInstanceId` | 发起人催办（60 分钟防刷冷却） |
| | `POST /revoke` | 已有 | `/bpm/process-task/revoke` → `revoke(dto, creator, false)` | 发起人撤销流程 |
| | `POST /reclaim` | **新增** | `/bpm/process-task/reclaim` → `reclaim(dto, creator, false)` | 已办任务收回（`reclaimTaskId != null`） |
| | `POST /process-instance/remove` | **新增** | `/bpm/process-instance/remove` → `removeProcessByInstanceIds` | **删除草稿 / 删除允许删除的流程实例** |
| | `POST /timer/early-release/{taskId}` | **新增** | `/bpm/process-task/timer/early-release/{taskId}` → `earlyReleaseTimerTask` | 发起人延迟等待节点提前放行 |
| | `POST /batch-execute` | **新增** | `/bpm/process-task/batch-execute` → `batchExecuteTasks` | 待办批量同意 / 拒绝（自动跳过含必填子表单单据） |
| **表单与高阶** | `POST /datasource/execute` | **新增** | `/bpm/datasource/execute` → `bpmDataSourceService.execute` | 动态表单运行态数据源查询（DICT/SQL/HTTP/BEAN） |
| | `POST /ai/review-summary` | **新增** | `/bpm/ai/review-summary` → `bpmAiService.reviewSummary` | AI 审单摘要与风险点提示 |
| | `GET /print-template/list-by-form` | **新增** | `/bpm/print-template/list-by-form` → `printTemplateService.listByFormTemplate` | 获取可用套打模板（客户端按 `${fieldKey}` 渲染预览/导出 PDF，与 Web `printer.vue` 一致） |
| **个人代理** | `GET /transfer-configure/my` | 已有 | `/bpm/transfer-configure/my` → `getMyConfigure` | 查询我的个人工作委托配置 |
| | `POST /transfer-configure/save-my` | **修正** | `/bpm/transfer-configure/save` → `saveMyConfigure` | 保存个人委托（**去掉 `@Validated`**，对齐 Web DTO 字段：`transferId`/`beginTime`/`endTime`/`processScope`/`enable`/`transferExisting`） |

### 9.3 `shengyu-core` 与 `yubb-saas-pro` 架构边界保障

- **`shengyu-core` 保持 100% 零改动**：
  - 审批推 IM 卡片通过业务层新增 `ImBpmNotifySender implements BpmNotifySender` 完成；
  - 实时角标通过现有 `NettyMessageSender` + `BadgeUpdateMessage.menuBadges` 完成（无需修改 `.proto`）；
  - 插件零运维联动复用现有 `PluginAccessChecker` 与 `PlugAuthorizationLocalCache`；
  - 写接口幂等防重复用现有 `shengyu-spring-boot-starter-protection` `@Idempotent`（或 Redis `SETNX` 拦截器）。
- **模块间解耦（防循环依赖）**：
  - `shengyu-module-system-api` 新增轻量接口 `ImServiceAccountApi`（发办公助手卡片、按业务键原地更新卡片并递增 `rev`）与 `ImBadgePushApi`（触发实时角标推送）；
  - `shengyu-module-bpm-api` 新增轻量接口 `BpmWorkbenchSummaryApi`（向 `system` 提供当前用户待我审批[含候选]/临期数/我发起的/抄送未读/草稿数及收藏流程，供 `/workbench/home` 与 `ImBadgeServiceImpl` 消费）。

---

## 十、Flutter 端（Mobile / Web / Desktop）全新工程架构设计

### 10.1 模块化目录结构（推倒重建，遵循 Clean Architecture + Riverpod）

```text
lib/features/
├── workbench/                                 # 全新从 0 建设的工作台模块
│   ├── domain/
│   │   ├── entities/                          # WorkbenchHomeSnapshot, WorkbenchAppItem, WorkbenchGroup, WorkbenchSummary
│   │   ├── launchers/                         # WorkbenchAppLauncher + LaunchStrategy (Native/Bpm/External/WebAppSkeleton)
│   │   └── repositories/                      # WorkbenchRepository
│   ├── infrastructure/
│   │   ├── bridge/                            # [骨架预留] ShengyuJsBridgeProtocol, JsBridgeSecurityGuard, JsBridgeRegistry
│   │   ├── datasources/                       # WorkbenchRemoteDataSource, WorkbenchLocalCacheDataSource (按 tenantId+userId 隔离)
│   │   ├── dtos/                              # 严格对齐 /app-api/system/workbench/*
│   │   └── repositories/                      # WorkbenchRepositoryImpl (Stale-While-Revalidate 秒开)
│   └── presentation/
│       ├── providers/                         # workbenchHomeProvider, workbenchEditProvider, workbenchSearchProvider
│       ├── pages/
│       │   ├── workbench_page.dart            # 响应式主页（Mobile 单栏 / Wide 双栏）
│       │   ├── workbench_edit_page.dart       # 我的常用拖拽编排页
│       │   ├── workbench_search_page.dart     # 全局聚合搜索页
│       │   ├── enterprise_files_page.dart     # 企业文件聚合页（复用 kkFileView 预览）
│       │   ├── instant_meeting_page.dart      # 即时会议页（复用 LiveKit 呼叫与通话记录）
│       │   └── workbench_web_app_skeleton.dart# [骨架预留] 未来 H5 微应用容器占位
│       └── widgets/                           # TenantSwitcherHeader, ActionHubCard, NoticeTickerBar, QuickLaunchStrip, AppGridSection
├── notice/                                    # 企业公告 + 站内通知中心独立模块
│   ├── data/                                  # NoticeApiClient, NotifyMessageApiClient, Models
│   └── presentation/pages/                    # NoticeListPage, NoticeDetailPage, NotifyCenterPage
├── bpm/                                       # 彻底重构的非运维移动 BPM 全链路模块
│   ├── data/                                  # BpmApiClientV2 (严格对齐真实DTO/VO + X-Idempotency-Key), BpmModelsV2
│   ├── domain/                                # FormFieldPermissionResolver, FormLogicEvaluator, FormulaEvaluator
│   └── presentation/
│       ├── providers/                         # 分页 StateNotifier、筛选器、详情与草稿状态管理
│       ├── pages/                             # BpmCenterPage (5办理列表+发起目录+批量+宽屏模型树&Master-Detail),
│       │                                      # BpmStartListPage, BpmStartFormPage, BpmDetailPage, BpmDelegationPage
│       └── widgets/
│           ├── form/                          # BpmDynamicFormV2 + FieldWidgetRegistry + SubformCardList + SignaturePad + OrgPickerField
│           ├── flow/                          # BpmFlowGraphView + BpmTimelineV2 + SubInstanceBar + TimerBanner + AiReviewCard
│           └── action/                        # BpmActionBarV2 + RollbackSheet + AddSignSheet + BatchActionBar + ShareToChatSheet
└── im/chat/presentation/widgets/
    ├── service_account_bottom_bar.dart        # 「办公助手」只读服务号底部 3 键快捷菜单栏
    └── cards/
        ├── bpm_approval_card_bubble.dart      # 交互式审批卡片气泡（窗内同意/拒绝 + 状态实时盖章）
        └── bpm_notice_card_bubble.dart        # 流程结果/抄送/催办/群分享/重要公告卡片气泡
```

### 10.2 关键前端工程标准

1. **多租户状态绝对隔离**：监听 `authSessionProvider` 的 `tenantId` 变化，切企业瞬间自动 `invalidate` 全部 `workbench*`、`notice*`、`bpm*` Provider 并按 `tenantId:userId` 命名空间读取本地缓存，杜绝跨企业串数据。
2. **首屏秒开与弱网韧性**：工作台采用 `Stale-While-Revalidate`（先渲染本地快照，后台静默拉取最新聚合数据无缝刷新）；所有 BPM 写操作生成 UUID `X-Idempotency-Key` 并在按钮态加防连点锁。
3. **主题与多语言一致性**：全面使用 `ThemeColors` 与 `Theme.of(context).colorScheme`（彻底消除硬编码颜色），新增文案同步补齐 `app_zh.arb` / `app_en.arb` / `app_ja.arb` / `app_ko.arb`。
4. **复用选人组件闭环**：扩展 `OrgBrowserPage` 支持「单选/多选返回已选用户列表」与「部门选择模式」，成为全应用唯一的通讯录选人组件。

---

## 十一、安全合规、多租户隔离与性能验收红线

1. **权限与租户隔离红线**：
   - 新增表 `system_workbench_user_pref`、`system_notice_read` 及 `im_chat` 服务号会话全部强制携带 `tenant_id` 并受 MyBatis-Plus 租户拦截器保护；
   - IM 审批卡片的快捷「同意/拒绝」、审批单群聊分享查看、套打防伪码核验、公告与企业文件查看**均由后端严格校验当前登录用户的租户、插件授权与数据可见权限**，绝不信任客户端参数。
2. **数据一致性与防重红线**：
   - BPM 发起、同意、拒绝、退回、转办、加签、批量审批与卡片微审批全量启用 `X-Idempotency-Key` 30s 防重锁；
   - `ImBpmNotifySender` 严格注册在 `TransactionSynchronization.afterCommit` 之后异步执行，确保 BPM 核心审批事务回滚时**绝不发出“幽灵审批卡片”**。
3. **性能与可靠性大厂对标红线（基于现有底座能力量化）**：

| 性能/体验指标 | 钉钉 / 企微 / 泛微标杆 | 本项目目标红线 | 基于现有底座的技术保障方案 |
| :--- | :---: | :---: | :--- |
| **工作台首屏渲染（缓存命中）** | < 50ms（秒开） | **< 30ms** | 按 `tenantId:userId` 本地持久化 `WorkbenchHomeSnapshot`，`Stale-While-Revalidate` 0ms 先渲染后静默刷新 |
| **工作台首屏聚合接口（`/workbench/home`）** | P95 < 200ms | **P95 < 150ms** | 服务端 `CompletableFuture` 并行汇总 BPM 统计/公告/收藏/插件；插件鉴权走已有 `PlugAuthorizationLocalCache`（30s 本地快照，0 DB IO） |
| **IM 卡片与红点实时触达** | < 1s | **在线端 < 500ms** | `ImBpmNotifySender` 在事务 `afterCommit` 后异步推 Netty WS（`CUSTOM=106` / `BADGE_UPDATE=204` / `SYSTEM_NOTIFY=200`）；断线重连走 Drift + `sequence`/`rev` 增量补偿 |
| **复杂动态表单流畅度** | ≥ 55 FPS | **50+ 字段 + 20 行明细表 ≥ 55 FPS** | `BpmDynamicFormV2` 基于 `CustomScrollView` + `SliverList` 惰性构建字段卡片；公式/联动按字段依赖图局部重算，避免整表全量 `setState` |
| **写操作防重与一致性** | 0 重复单据 / 0 幽灵卡片 | **100% 幂等与事务一致** | 发起/审批/批量/卡片微审批统一携带 `X-Idempotency-Key`（Redis 30s 防重锁）+ 后端 `guardTaskSubmit` 并发锁 + `afterCommit` 投递 |

---

## 十二、从 0 到 1 分阶段研发实施排期（W1–W4）

| 迭代阶段 | 周期 | 阶段目标 | 核心交付项（前后端联调闭环） | 真机 & Web 验收里程碑 |
| :--- | :---: | :--- | :--- | :--- |
| **Stage 1：工作台基础架构 + 非 BPM 协同套件 + 插件联动** | 1.5 周 | **从 0 搭起真实可用的工作台骨架与非 BPM 能力，清零全部假占位** | 1. 落地 2 张小表 DDL（`system_workbench_user_pref` / `system_notice_read`）；<br/>2. 实现 `WorkbenchAppProvider` SPI（内置套件 + 插件市场零运维自动联动）与 `AppWorkbenchController`、`AppNoticeController`、`AppNotifyMessageController`、企业文件聚合接口；<br/>3. 预留 H5/第三方微应用扩展骨架（后端 SPI + Flutter `WorkbenchAppLauncher` + `ShengyuJsBridge` 协议文件）；<br/>4. 重建 Flutter `WorkbenchPage`（Mobile 单栏 + Wide 双栏）、`WorkbenchEditPage`、`WorkbenchSearchPage`、`Notice`、`NotifyCenter`、`EnterpriseFiles`、`InstantMeeting`、`UnifiedScanner`。 | 打开工作台 0 占位提示；多企业切换自动刷新；公告与站内通知已读同步；群文件在线预览与即时拉会可用；租户开通/到期插件自动驱动入口显隐。 |
| **Stage 2：移动 BPM 非运维全流程重构与动态表单引擎** | 1.5 周 | **彻底对齐 Web 端成熟 BPM 契约，实现泛微级移动端发流程 + 审批全流程** | 1. 按 Web 端核查校准后的清单补齐 `AppBpmController` 非运维接口（含 `form-template/get`、`process-instance/remove`、`jump`、`record-recent`、`print-template/list-by-form` 等，减签 `actors`/`remove-actor` 已落地）+ 修正 `save-my` 校验 + `X-Idempotency-Key` 防重；<br/>2. 从 0 重构 Flutter `bpm` 数据层与 `BpmDynamicFormV2`（全组件 + 明细表卡片化汇总 + 选人/部门/字典/省市区/附件/手写签名 + 节点字段权限 + 节点附加子表单多挂载 + 动态数据源 + 公式/金额大写/联动逻辑）；<br/>3. 实现发起门户（收藏/最近/搜索/草稿/路由预览/自选人）、对齐 Web 的 5 大办理列表（待我审批[含候选/批量/超时筛选]、我发起的、抄送我的、我已审批、草稿箱 + 宽屏模型树与双栏）、审批详情总枢纽（全权限动作含加签/减签、主子穿透、延迟放行、AI 审单、套打预览）与个人工作委托（含在途待办同步转交）。 | 真机完整跑通复杂审批（含明细表、附件、签名、节点子表单、条件分支、自选人、批量审批、转办/加签/减签/退回指定节点、草稿恢复与删除、AI 摘要、套打预览与扫码直达），无一处契约报错。 |
| **Stage 3：IM「办公助手」服务号交互卡片与实时角标闭环** | 1 周 | **打通大厂级 ChatOps 闭环，让 IM 与工作台合二为一** | 1. `im_chat` 扩展 `chat_type=3` 服务号与 `service_code`，适配后端会话/消息接口及 Flutter Drift `ConversationTypeDb.system` 与只读服务号底部菜单栏；<br/>2. 业务层实现 `ImBpmNotifySender`（`BpmNotifySender` SPI）+ `ImServiceAccountApi` + `ImBadgeServiceImpl`（接入 `workbenchTodo` 等角标）；<br/>3. 实现 Flutter `BpmApprovalCardBubble`（窗内快捷同意/拒绝 + `rev+1` 多端原位状态同步 + 或签防呆）与 `BpmNoticeCardBubble`（审批单转发群聊讨论）+ FCM 点击深链直达。 | 发起审批 1 秒内收到「办公助手」交互卡片与工作台红点；聊天窗一键同意后手机/Web 双端卡片原地盖章「已同意」且红点扣减；离线点击通知直达审批详情；站内通知列表同步可查。 |
| **Stage 4：多端真机联调、暗黑/多语打磨与灰度验收** | 0.5 周 | **全链路质量门禁与上线交付** | 1. Android / iOS / Web 三端真机 + `adb logcat` 与后端日志全链路时间轴核验；<br/>2. 暗黑模式与 4 语国际化（zh/en/ja/ko）全覆盖核查；<br/>3. 性能压测（首屏 < 150ms、大表单 ≥ 55 FPS）与越权/并发幂等专项测试。 | 全量用例通过，满足 B2Bc SaaS 生产与私有化交付标准。 |
