SET NAMES utf8mb4;

-- =============================================================================
-- 02. BPM 流程监控运维写权限按钮菜单（幂等可执行）
-- 配合 ProcessInstanceMonitorController 权限拆分：
--   - bpm:monitor:query   : 监控查询/KPI/趋势/链路追踪/变量查看
--   - bpm:monitor:operate : 作废/强终/强制归档/唤醒/转交/跳转/手动抄送
--   - bpm:monitor:update  : 在线修改表单/修改运行中流程模型/修改流程基础信息
--   - bpm:monitor:delete  : 删除流程实例
-- =============================================================================

INSERT IGNORE INTO `platform_menu`
  (`id`, `name`, `name_i18n`, `permission`, `type`, `sort`, `parent_id`, `path`, `icon`, `component`, `component_name`, `status`, `visible`, `keep_alive`, `always_show`, `creator`, `create_time`, `updater`, `update_time`, `deleted`)
VALUES
  (506910000000021, '流程监控运维操作', '{"en":"Monitor Operate"}', 'bpm:monitor:operate', 3, 1, 506910000000010, '', '#', NULL, NULL, 0, b'1', b'1', b'1', 'admin', NOW(), 'admin', NOW(), b'0'),
  (506910000000022, '流程监控热修改',   '{"en":"Monitor Update"}',  'bpm:monitor:update',  3, 2, 506910000000010, '', '#', NULL, NULL, 0, b'1', b'1', b'1', 'admin', NOW(), 'admin', NOW(), b'0'),
  (506910000000023, '流程监控删除实例', '{"en":"Monitor Delete"}',  'bpm:monitor:delete',  3, 3, 506910000000010, '', '#', NULL, NULL, 0, b'1', b'1', b'1', 'admin', NOW(), 'admin', NOW(), b'0');

-- 自动同步到普通套餐（若未包含则追加）
UPDATE `tenant_package`
SET `menu_ids` = JSON_ARRAY_APPEND(
  `menu_ids`,
  '$', 506910000000021,
  '$', 506910000000022,
  '$', 506910000000023
)
WHERE `id` = 1790399764110786000
  AND NOT JSON_CONTAINS(`menu_ids`, '506910000000021');
