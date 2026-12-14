-- 新增「流程中心」聚合菜单，并隐藏分散的「待我审批/我已审批/我发起的/抄送我的」菜单展示
INSERT INTO `tenant_menu` (
  `id`, `name`, `permission`, `type`, `sort`, `parent_id`, `path`, `icon`, `component`, `component_name`, `status`, `visible`, `keep_alive`, `always_show`, `creator`, `create_time`, `updater`, `update_time`, `deleted`
) VALUES (
  506910000000012, '流程中心', '', 2, 5, 506910000000001, 'center', 'ep:tickets', 'bpm/approve/center/index', 'BpmCenter', 0, b'1', b'1', b'1', '1', NOW(), '1', NOW(), b'0'
) ON DUPLICATE KEY UPDATE
  `name` = VALUES(`name`),
  `path` = VALUES(`path`),
  `component` = VALUES(`component`),
  `component_name` = VALUES(`component_name`),
  `visible` = b'1',
  `status` = 0,
  `deleted` = b'0';

UPDATE `tenant_menu`
SET `visible` = b'0'
WHERE `id` IN (506910000000006, 506910000000007, 506910000000008, 506910000000009);

UPDATE `tenant_package`
SET `menu_ids` = JSON_ARRAY_APPEND(`menu_ids`, '$', 506910000000012)
WHERE `deleted` = 0
  AND JSON_CONTAINS(`menu_ids`, '506910000000001')
  AND NOT JSON_CONTAINS(`menu_ids`, '506910000000012');
