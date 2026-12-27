# IM 端「工作台」及全量二/三/四级页面 UI 专题调研与重构设计规范

> **设计目标**：彻底清除当前工作台与审批/公告/轻应用 13 个页面中的「AI 生成风味」与无意义展示元素，使其与圣钰 IM 现有三大主界面（消息、通讯录、我）及既有二级页（设置、个人资料、群聊设置等）在**视觉体系、信息密度、组件原子、图标语义、按钮规范、暗黑模式适配、异常态收敛**上达到 100% 原生企业级一致性。

---

## 一、现状诊断：为什么当前界面有强烈“AI 味”且不符合企业 IM 标准

经过对工作台 L1 与全部 12 个二/三/四级页面的逐行审计，总结出 **6 大共性病灶**：

| 编号 | 病灶类型 | 当前具体表现（实锤案例） | 企业级 IM（企微 / 钉钉 / 圣钰 IM）标准 |
| :--- | :--- | :--- | :--- |
| **D1** | **视觉割裂：原生 Material 3 默认皮 vs 圣钰 IM 设计系统** | 二三级页面全线使用裸 `Scaffold`（默认白底/紫调 M3）、裸 `Card`、`ChoiceChip`、`FilterChip`、`SegmentedButton`、`OutlineInputBorder`、`FilledButton`（默认胶囊紫蓝），未接入 `ThemeColors` 与 `AppRadius` | 圣钰 IM 统一采用「浅灰底色 `#F5F6FA` + 纯白分组容器 `ThemeColors.surface` + 0.5px 细分割线 `ThemeColors.divider` + 居中标题返回箭头 `AppBar` + 品牌蓝 `#246BFD`」，严禁裸 M3 胶囊/默认灰卡 |
| **D2** | **无意义文案与技术泄露** | 即时会议写 `会议模式（LiveKit 私有化音视频）`；编辑常用写 `已添加（x/8 · 长按右侧图标可拖拽排序）`、`常用应用已保存并同步`；表单/详情直接打印原始 `Exception` 堆栈或英文 `ApiException(...)`；时间线弹窗直接把 JSON 原文 `monospace` 丢给业务用户看 | 面向业务员工，**零技术词、零废话、零原始异常堆栈**；所有错误统一经 `AppErrorMapper` 转为短中文提示，401 会话失效静默清会话并跳转登录页，绝不闪现乱码报错 |
| **D3** | **过度装饰与“仪表盘/卡片套卡片”** | 工作台与二级页堆砌大面积圆角阴影大卡、多层嵌套 `Card`、低信息密度的占位提示卡、多余的图标背景大圆环、重复统计数字 | 参照圣钰「我 / 设置 / 通讯录」的**极简分组列表 + 平铺宫格**风格：去重阴影、去多余副标题、去空数据区块（无数据直接隐藏模块，绝不占一整块白底写“暂无”） |
| **D4** | **按钮层级混乱** | 顶部 AppBar 动作混用 `TextButton` + `IconButton` + `PrimaryActionButton`；底部操作栏使用高饱和 `OutlinedButton(redAccent)` + 边框 `Container('更多')` + `FilledButton` 混拼，高度与圆角不统一 | 严格定义 3 级按钮原子：**主操作**（实心 `#246BFD` 圆角 `10dp` 高度 `44dp`）、**次操作**（淡灰/淡红底无重描边）、**轻量行内/导航操作**（15sp 文字或 `PrimaryActionButton` `32x32`） |
| **D5** | **图标体系不统一** | 混用实心/线框 Material 图标、不同字重尺寸、高饱和霓虹色底块；部分列表每行带大号图标喧宾夺主 | 统一采用圣钰 `AppIcon` / 圆角 24dp 细线图标规范；应用图标使用克制的**低饱和柔和底色 + 品牌色图标**或统一 40x40 圆角 `10dp` 实心圆角方标（与 `PrimaryMenuTile` / `ContactsPage` 保持一致） |
| **D6** | **异常与空状态粗糙** | 裸 `Center(child: Text('未找到相关内容', style: TextStyle(color: Colors.grey)))`，不同页面写法五花八门，缺统一图标、间距与重试入口 | 抽离共享 `WorkbenchEmptyView` / `WorkbenchErrorView`（兼容亮/暗主题，统一 `ThemeColors.emptyText` + 轻图标 + 单句业务提示 + 克制重试按钮） |

---

## 二、圣钰 IM 统一 UI 设计规范（全量 L1–L4 必须遵守的铁律）

严格对齐现有 [theme_colors.dart](file:///Users/zsy/IdeaProjects/shengyu/yubb-saas-pro/shengyu-ui/shengyu-ui-admin-flutter/lib/app/theme/theme_colors.dart)、[app_design_tokens.dart](file:///Users/zsy/IdeaProjects/shengyu/yubb-saas-pro/shengyu-ui/shengyu-ui-admin-flutter/lib/app/theme/app_design_tokens.dart)、[primary_page_scaffold.dart](file:///Users/zsy/IdeaProjects/shengyu/yubb-saas-pro/shengyu-ui/shengyu-ui-admin-flutter/lib/shared/widgets/primary_page_scaffold.dart) 与 [settings_page.dart](file:///Users/zsy/IdeaProjects/shengyu/yubb-saas-pro/shengyu-ui/shengyu-ui-admin-flutter/lib/features/profile/presentation/pages/settings_page.dart)：

### 2.1 色彩与表面层次（严禁硬编码 `Colors.grey` / `Colors.white` / `Colors.redAccent`）
- **页面底色**：`ThemeColors.scaffoldBg(context)`（浅色 `#F5F6FA`，深色 `#111214`）
- **内容承载面**：`ThemeColors.surface(context)`（浅色 `#FFFFFF`，深色 `#1B1C20`），采用**通栏白底分组区块**（间隔 `10dp` 灰底，同 `SettingsPage` / `ProfilePage`）或**轻边圆角卡片**（`radius: 12dp`，`0.5dp` `ThemeColors.divider` 边框，**无重阴影**）
- **搜索栏**：统一 `ThemeColors.searchBarBg(context)`，高度 `36~38dp`，圆角 `10dp`，无边框
- **主色与语义色**：
  - 品牌主色：`#246BFD`（仅用于主按钮、选中态指示条、关键链接）
  - 审批通过 / 正常：`#07C160`（微信/企微级沉稳绿）
  - 审批拒绝 / 紧急 / 红点：`#E5484D`
  - 待办提醒 / 超时 / 退回：`#F59E0B`
  - 文字三级：`ThemeColors.textPrimary` / `ThemeColors.textSecondary` / `ThemeColors.emptyText`

### 2.2 共享公共组件（本次重构先沉淀为 `lib/features/workbench/presentation/widgets/workbench_ui_kit.dart`）
1. **`ImSubPageAppBar`**：统一所有 L2–L4 页面顶栏 — 左侧 `Icons.chevron_left_rounded (24)` 返回按钮、居中 `17sp w600` 标题、右侧最多 1–2 个轻量文字/图标操作、底部分割线 `0.5dp ThemeColors.divider`，纯 `ThemeColors.surface` 底色无滚动变色（`scrolledUnderElevation: 0`）。
2. **`ImSearchField`**：统一 L2 列表页内嵌搜索栏（`height: 36`，`ThemeColors.searchBarBg`，`radius: 10`，无 `OutlineInputBorder`）。
3. **`ImSegmentFilterBar`**：替换所有裸 `ChoiceChip` / `FilterChip` / `SegmentedButton` — 企微/钉钉风格的轻胶囊/下划线筛选条（选中态浅蓝底 `#246BFD` 10% + 蓝字 `w600`，未选态 `ThemeColors.surfaceDim` + `textSecondary`，高度 `30dp`，圆角 `8dp`，无边框勾号）。
4. **`ImGroupedSection` & `ImListRow`**：通栏白底分组容器 + `0.5dp` 缩进分割线（与 `SettingsPage` / `PrimaryMenuSection` 完全同源）。
5. **`ImBottomActionBar`**：统一表单提交栏与审批底栏 — `SafeArea(top: false)` + 顶部 `0.5dp` 分割线 + 固定高度 `56dp` 内容区 + `44dp` 高圆角 `10dp` 按钮组。
6. **`ImStatusBadge`**：极简状态标签（`11sp w500`，水平 `6dp` / 垂直 `2dp`，圆角 `4dp`，低饱和 10% 底色 + 语义文字，绝不使用粗描边大胶囊）。
7. **`ImPageStateView`**：统一空态与错误态（内部接入 `AppErrorMapper.map(err).message`，若为 401 则静默不渲染报错）。

---

## 三、全量 13 个页面（L1–L4）逐页重构设计蓝图

### L1：工作台首页
#### 1. `WorkbenchPage`（[workbench_page.dart](file:///Users/zsy/IdeaProjects/shengyu/yubb-saas-pro/shengyu-ui/shengyu-ui-admin-flutter/lib/features/workbench/presentation/pages/workbench_page.dart)）
- **移除的无意义内容**：
  - 去掉右上角臃肿的 4 个混合按钮（把「管理常用」移入「常用应用」分组右侧小字 `编辑`，顶栏只留 2 个 `PrimaryActionButton`：扫一扫 + 站内通知，与消息/通讯录页右上角 2 图标严格对称；企业名称本身点击即可切换企业，带轻量向下小三角 `▾`）。
  - 去掉冗余的「快捷发起」独立重复大块或当无可发起流程时**整块隐藏**（严禁出现假流程或空占位）。
  - 去掉所有卡片装饰性副标题、冗余数字角标与多层嵌套卡片。
- **新布局结构（从上到下，严格参照企微/圣钰 IM 视觉节奏）**：
  1. **顶栏 (`PrimaryPageScaffold`)**：左「当前企业名 ▾」（点击切企业），右「扫一扫」「通知（带小红点）」。
  2. **搜索框 (`PrimarySearchBar`)**：`搜索应用、审批、公告`。
  3. **审批待办轻条（单行 4 格统计，通栏白底 / 轻圆角块）**：`待我审批`、`我发起的`、`抄送我的`、`已审批` — 数字大字号 `20sp w600`（待办 > 0 时用 `#246BFD`，其余 `textPrimary`），下方 `12sp` 标签；**仅 4 项、一屏扫清、点击直达对应 Tab**。
  4. **企业公告单行通知条**（仅当存在最新公告时显示，无公告则隐藏）：单行 `44dp` 白底条，左「公告」小标签 + 标题单行省略 + 右箭头，点击直达详情/列表。
  5. **常用应用（4 列宫格，右上角轻量「编辑」）**：图标 `42x42` 圆角 `10dp`（统一视觉规范，与 `PrimaryMenuTile` 图标体系一致）+ 单行 `12sp` 名称。
  6. **全部分组应用（按业务分类平铺，4 列宫格）**：简洁分组标题 `13sp w600 textSecondary` + 4 列宫格，无多余边框嵌套。

---

### L2：工作台协同与管理子页（5 个）

#### 2. `WorkbenchSearchPage`（[workbench_search_page.dart](file:///Users/zsy/IdeaProjects/shengyu/yubb-saas-pro/shengyu-ui/shengyu-ui-admin-flutter/lib/features/workbench/presentation/pages/workbench_search_page.dart)）
- **痛点**：AppBar 裸 `TextField` 无取消按钮；裸 `Card` 堆砌；报错直接显示 `搜索失败：$_error`。
- **重构方案**：
  - 顶栏改为标准 IM 搜索栏（灰色圆角输入框 `ImSearchField` + 右侧「取消」文字按钮，去掉左侧冗余返回箭头）。
  - 搜索结果按「应用 / 审批单 / 企业公告」使用 `ImGroupedSection` 通栏白底分组展示，每组最多展示 5 条，关键词高亮。
  - 空态/未输入态仅展示极简居中提示，不堆砌假热词。

#### 3. `WorkbenchEditPage`（[workbench_edit_page.dart](file:///Users/zsy/IdeaProjects/shengyu/yubb-saas-pro/shengyu-ui/shengyu-ui-admin-flutter/lib/features/workbench/presentation/pages/workbench_edit_page.dart)）
- **痛点**：标题说明冗长（`已添加（x/8 · 长按右侧图标可拖拽排序）`）；列表用裸 `Card` + 刺眼 `redAccent` 图标；保存失败弹 raw `$e`。
- **重构方案**：
  - `ImSubPageAppBar`（标题「管理常用应用」，右侧主色文字按钮「完成」）。
  - 上半区「我的常用（x/8）」：通栏白底可拖拽列表，行内左 `-` 淡红移除图标 + `32x32` 应用圆角图标 + 名称 + 右侧柔和拖拽手柄 `Icons.drag_handle_rounded`。
  - 下半区「可添加应用」：同构通栏白底列表，行内左 `+` 品牌蓝添加图标 + `32x32` 应用图标 + 名称。

#### 4. `EnterpriseFilesPage`（[enterprise_files_page.dart](file:///Users/zsy/IdeaProjects/shengyu/yubb-saas-pro/shengyu-ui/shengyu-ui-admin-flutter/lib/features/workbench/presentation/pages/enterprise_files_page.dart)）
- **痛点**：裸 `OutlineInputBorder` + `ChoiceChip` + 默认 `ListTile`；错误显示 raw `$e`。
- **重构方案**：
  - `ImSubPageAppBar`（标题「企业文件」）。
  - 顶吸白色筛选区：`ImSearchField`（「搜索文件名」）+ `ImSegmentFilterBar`（全部 / 文档 / 图片 / 视频 / 其他）。
  - 列表区：通栏白底 `ImGroupedSection` 风格文件行 — 左侧 `40x40` 文件类型色块图标（PDF 红 / Word 蓝 / Excel 绿 / 图片青 / 通用灰），中间两行（文件名 `15sp w500` + `大小 · 来源群 · 时间` `12sp textSecondary`），右侧轻箭头，点击直达预览。

#### 5. `InstantMeetingPage`（[instant_meeting_page.dart](file:///Users/zsy/IdeaProjects/shengyu/yubb-saas-pro/shengyu-ui/shengyu-ui-admin-flutter/lib/features/workbench/presentation/pages/instant_meeting_page.dart)）
- **痛点**：出现技术黑话 `会议模式（LiveKit 私有化音视频）`；使用 M3 `SegmentedButton` 和嵌套 `Card`；错误显示 raw `$err`。
- **重构方案**：
  - `ImSubPageAppBar`（标题「发起会议」）。
  - 顶部双模式轻切换条（通栏白底内嵌两等分滑块：`视频会议` / `语音会议`，**彻底删掉 LiveKit 技术字样**）。
  - 下方直接为「选择群聊」通栏白底列表（复用 IM `GroupAvatar` 真实群头像 + 群名称 + 成员数 + 右侧轻蓝「发起」按钮），无群聊时提供简洁空态 + 「新建群聊」主按钮。

#### 6. `NotifyCenterPage`（[notify_center_page.dart](file:///Users/zsy/IdeaProjects/shengyu/yubb-saas-pro/shengyu-ui/shengyu-ui-admin-flutter/lib/features/notice/presentation/pages/notify_center_page.dart)）
- **痛点**：`ChoiceChip` 筛选、裸 `Card` 堆砌、报错显示 raw `$e`。
- **重构方案**：
  - `ImSubPageAppBar`（标题「站内通知」，右侧「全部已读」轻文字按钮）。
  - 顶吸 `ImSegmentFilterBar`（全部 / 未读 / 已读）。
  - 列表采用类似 IM 消息列表的通栏白底列表（未读项左侧 `6dp` 蓝点，标题 `15sp w600`，摘要 2 行 `13sp textSecondary`，右上角简洁时间，已读态文字降饱和度）。

---

### L2/L3：企业公告（2 个）

#### 7. `NoticeListPage`（[notice_list_page.dart](file:///Users/zsy/IdeaProjects/shengyu/yubb-saas-pro/shengyu-ui/shengyu-ui-admin-flutter/lib/features/notice/presentation/pages/notice_list_page.dart)）
- **痛点**：`OutlineInputBorder` + `FilterChip` + `ChoiceChip` 混搭；卡片边距杂乱。
- **重构方案**：
  - `ImSubPageAppBar`（标题「企业公告」）。
  - 顶吸白底区：`ImSearchField`（「搜索公告」）+ `ImSegmentFilterBar`（全部 / 未读 / 公告 / 通知，单行统一风格）。
  - 列表采用简洁白底卡片（无阴影、`0.5dp` 轻边框或通栏分割线）：左未读蓝点 + 标题 `15sp w600` + `ImStatusBadge`（公告/通知）+ 底部发布时间，干净利落。

#### 8. `NoticeDetailPage`（[notice_detail_page.dart](file:///Users/zsy/IdeaProjects/shengyu/yubb-saas-pro/shengyu-ui/shengyu-ui-admin-flutter/lib/features/notice/presentation/pages/notice_detail_page.dart)）
- **痛点**：全文贴在默认灰/白底上无文章阅读层次，错误显示 raw `$_error`。
- **重构方案**：
  - `ImSubPageAppBar`（标题「公告详情」）。
  - 纯白阅读画布（`ThemeColors.surface`）：大标题 `20sp w600`（行高 `1.35`）+ 轻量元信息行（`ImStatusBadge` + 发布时间）+ `0.5dp` 分割线 + 舒适正文排版（`15.5sp`，行高 `1.75`，段间距清晰）。

---

### L2/L3/L4：移动审批全链路（5 个核心业务页）

#### 9. `BpmCenterPage`（[bpm_center_page.dart](file:///Users/zsy/IdeaProjects/shengyu/yubb-saas-pro/shengyu-ui/shengyu-ui-admin-flutter/lib/features/bpm/presentation/pages/bpm_center_page.dart)）
- **痛点**：TabBar + 搜索框 + 筛选 Chip + 批量条多层堆叠导致首屏被压缩；审批单卡片信息层级平庸；报错显示 raw `$e`。
- **重构方案**：
  - `ImSubPageAppBar`（标题「审批」，右侧轻量入口：`发起` 主色文字 + `委托` 图标或菜单）。
  - 紧贴顶栏的**纯白 5-Tab 栏**（待审批 / 我发起 / 抄送我 / 已审批 / 草稿），品牌蓝细下划线指示器（`2.5dp` 圆角线），待审批 Tab 带简洁数字计数。
  - 搜索与轻筛选收合为紧凑单行（`ImSearchField` + 待办页右侧仅保留「仅超时」与「批量」两个轻切换按钮）。
  - **审批单卡片重设计（对标企微/钉钉审批单）**：
    - 顶行：单据标题（`15sp w600`，左对齐）+ 右上角 `ImStatusBadge`（审批中 / 已通过 / 已拒绝 / 草稿 / 超时）。
    - 中间：**2–3 行关键字段摘要**（左 `76dp` 固定宽灰字标签 + 右值，如 `发起人`、`当前节点`、`提交时间`，消除乱七八糟的拼接字符串与多余图标）。
    - 批量模式底栏：采用 `ImBottomActionBar`（左全选计数 + 右「批量拒绝」「批量同意」）。

#### 10. `BpmStartListPage`（[bpm_start_list_page.dart](file:///Users/zsy/IdeaProjects/shengyu/yubb-saas-pro/shengyu-ui/shengyu-ui-admin-flutter/lib/features/bpm/presentation/pages/bpm_start_list_page.dart)）
- **痛点**：顶栏多余刷新图标；`ChoiceChip` 分类条；收藏星标和流程项排版粗糙；报错显示 raw `$err`。
- **重构方案**：
  - `ImSubPageAppBar`（标题「发起审批」，支持下拉刷新，**去掉顶栏多余刷新图标**）。
  - 顶吸白底区：`ImSearchField`（「搜索审批流程」）+ 横向滚动 `ImSegmentFilterBar`（全部分类 / 各业务分类）。
  - 「常用收藏 / 最近发起」仅在有真实数据时展示，采用紧凑 4 列圆角宫格或轻芯片，无数据不占位。
  - 分类流程区：采用 `ImGroupedSection` 分组白底列表（每行：`36x36` 柔和圆角方标 + 流程名 `15sp w500` + 可选单行简短说明 + 右侧轻量收藏星标），点击直达填单。

#### 11. `BpmStartFormPage`（[bpm_start_form_page.dart](file:///Users/zsy/IdeaProjects/shengyu/yubb-saas-pro/shengyu-ui/shengyu-ui-admin-flutter/lib/features/bpm/presentation/pages/bpm_start_form_page.dart)）
- **痛点**：表单字段直接裸铺、加急开关与标题和动态表单缺乏视觉分组；审批路线预览块样式生硬；底部提交按钮高度与样式不统一。
- **重构方案**：
  - `ImSubPageAppBar`（标题为流程名称）。
  - 表单主体分 3 个清晰 `ImGroupedSection` 区块（间距 `10dp`）：
    1. **基础信息组**：审批标题输入 + 加急开关（精简成标准表单行，无废话）。
    2. **业务表单组**：`BpmDynamicForm` 统一样式重构（所有输入框/选择器/明细表/附件区统一采用 `ThemeColors.surface`、无厚重边框、必填项用红色 `*` 标识）。
    3. **审批流程预览组**：竖向极简时间轴样式预览下一节点与审批人，自选人节点提供清晰 `+ 选择审批人` 轻按钮与已选人头像标签。
  - 吸底 `ImBottomActionBar`：左次按钮「存草稿」（占 1/3）+ 右主按钮「提交审批」（占 2/3，实心 `#246BFD`）。

#### 12. `BpmDetailPage`（[bpm_detail_page.dart](file:///Users/zsy/IdeaProjects/shengyu/yubb-saas-pro/shengyu-ui/shengyu-ui-admin-flutter/lib/features/bpm/presentation/pages/bpm_detail_page.dart)）+ `BpmActionBar` + `BpmTimeline`
- **痛点**：详情页头部堆砌状态标签与按钮；3-Tab 与表单/时间线风格不统一；`BpmActionBar` 用 `PopupMenuButton` 套边框容器 + 高饱和 `redAccent` 描边按钮；`BpmTimeline` 点/线用硬编码 `Colors.grey.shade300`，子表单快照直接弹窗吐出 raw JSON 代码；所有操作失败弹 raw `$e`。
- **重构方案**：
  - **顶部单据抬头卡（纯白通栏区）**：发起人真实头像（`AppAvatar`）+ 标题 `17sp w600` + 右上角 `ImStatusBadge` + 单行副信息（`发起人 · 部门 · 编号`）。
  - **清爽 3-Tab**：`审批详情` / `流转记录` / `流程图`（纯白底 + 品牌蓝指示条）。
  - **只读表单区**：键值对对齐排版（左侧灰字字段名，右侧深色字段值），明细表使用简洁卡片表格，附件直接显示文件名/大小并可一键预览。
  - **`BpmTimeline` 重设计**：节点头像/状态小圆点 + 节点名 `14sp w600` + 动作轻标签 + 操作人/时间 + 审批意见采用 `ThemeColors.surfaceDim` 轻气泡承载；节点附加子表单快照改为**键值对美化列表**展示（彻底告别 raw JSON `monospace` 弹窗！）。
  - **`BpmActionBar` 重设计（对标企微/钉钉审批底栏）**：
    - 左侧轻图标文字按钮「更多」（弹出规范化的 `showModalBottomSheet` 动作面板，而非简陋的悬浮 `PopupMenuButton`），收敛转办、退回、加签、减签、抄送、催办、撤销、收回、评论、删除等次级动作。
    - 右侧主动作区：拒绝/驳回采用柔和淡红底 + 红字（`#E5484D` 10% 底色，无刺眼红框），同意/重新提交采用实心品牌蓝 `#246BFD`，高度统一 `42dp` 圆角 `10dp`。

#### 13. `BpmDelegationPage`（[bpm_delegation_page.dart](file:///Users/zsy/IdeaProjects/shengyu/yubb-saas-pro/shengyu-ui/shengyu-ui-admin-flutter/lib/features/bpm/presentation/pages/bpm_delegation_page.dart)）
- **痛点**：裸表单卡、杂乱间距、`FilledButton` 保存按钮。
- **重构方案**：
  - `ImSubPageAppBar`（标题「工作委托」，右侧主色文字按钮「保存」）。
  - 完全复用 `SettingsPage` 的通栏白底分组列表风格：
    - 第 1 组：启用委托开关（`Switch.adaptive`）。
    - 第 2 组：受托人选择、开始时间、结束时间、委托流程范围（全部/指定流程）、是否同步转交现有待办 — 全部采用统一的 `ImListRow`（左标签 + 右值 + 轻右箭头）。

---

## 四、全链路安全与异常处理联动（已同步落地修复）

本次专题同步根治了 App 端登录会话失效导致页面乱码/原始报错的安全链路问题：
1. **根因定位**：`dio_client.dart` 中 `AuthInterceptor` 注册在 `ApiSecurityInterceptor`（AES-256-GCM 加解密拦截器）之前。Dio 的 `onResponse` 按**正序**执行，导致 `AuthInterceptor.onResponse` 收到的是**尚未解密的密文信封**，完全漏判业务 `code == 401`，既未刷新 Token 也未清理失效会话，最终原始异常被页面直接 `e.toString()` 渲染成乱码报错。
2. **修复落地**：
   - 将响应侧 401 处理拆分为 `AuthResponseInterceptor`（`authInterceptor.createResponseInterceptor()`），严格注册在 `ApiSecurityInterceptor` **之后**（`dio_client.dart` 与 `upload_dio_client.dart` 均已同步接入）。
   - 支持解密后 `code == 401` 与 HTTP 401 统一触发单飞刷新（`RefreshTokenCoordinator`），重放前自动还原 `_secPlainData` 以重新加密签名；当无 RefreshToken（`StateError`）、刷新返回 400/401 或重试后仍 401 时，统一挂断通话、断开 IM 长连、清理会话并由 `GoRouter` 自动跳转登录页。
   - 后续 13 页 UI 重构将统一接入 `AppErrorMapper` 与 `ImPageStateView`，杜绝任何页面直接拼接 `$e` / `$err`。

---

## 五、重构实施计划（待确认后执行）

1. **Step 1**：沉淀共享原子组件库 `lib/features/workbench/presentation/widgets/workbench_ui_kit.dart`。
2. **Step 2**：重构工作台首页（L1）及 5 个协同管理子页（搜索、编辑常用、企业文件、即时会议、站内通知）。
3. **Step 3**：重构企业公告列表与详情（2 页）及移动审批全链路 5 页 + `BpmActionBar` / `BpmTimeline` / `BpmDynamicForm` 视觉统一。
4. **Step 4**：运行 `flutter analyze` + `flutter test` + 调用内置 `flutter_a11y_agent` 做无障碍与对比度审计，重新打包安装到无线真机（`MacBook-Pro-3.local`）实机验收。
