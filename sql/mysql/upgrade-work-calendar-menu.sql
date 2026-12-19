-- 工作日历独立菜单（租户端）：此前入口藏在「流程模型」页按钮内，运维难发现
-- 位置：工作流中心 → 工作日历；后端接口复用 bpm:model:query/update 权限
-- 平台端不加（流程引擎菜单已下线，仅租户端使用）

INSERT INTO `tenant_menu` (`id`, `name`, `permission`, `type`, `sort`, `parent_id`, `path`, `icon`, `component`, `component_name`, `status`, `visible`, `keep_alive`, `always_show`, `dimension`, `plug_app_sn`, `creator`, `create_time`, `updater`, `update_time`, `deleted`)
VALUES (506910000000015, '工作日历', 'bpm:model:query', 2, 13, 506910000000001, 'work-calendar', 'ep:calendar', 'bpm/flow/workCalendar/index', 'BpmWorkCalendar', 0, b'1', b'1', b'0', 0, NULL, '1', NOW(), '1', NOW(), b'0')
ON DUPLICATE KEY UPDATE `name` = '工作日历', `component` = 'bpm/flow/workCalendar/index', `component_name` = 'BpmWorkCalendar', `deleted` = b'0';

-- 角色授权：已拥有「OpenAPI 应用」或「工作流中心」的角色自动补授（含超管兜底）
INSERT INTO `system_role_menu` (`role_id`, `menu_id`, `creator`, `create_time`, `updater`, `update_time`, `deleted`, `tenant_id`)
SELECT DISTINCT rm.`role_id`, 506910000000015, '1', NOW(), '1', NOW(), b'0', rm.`tenant_id`
FROM `system_role_menu` rm
WHERE rm.`deleted` = 0
  AND rm.`menu_id` IN (506910000000001, 506910000000014)
  AND NOT EXISTS (
    SELECT 1 FROM `system_role_menu` x
    WHERE x.`deleted` = 0 AND x.`role_id` = rm.`role_id` AND x.`menu_id` = 506910000000015
  );

-- 租户套餐补发（已含则跳过）
UPDATE `tenant_package`
SET `menu_ids` = JSON_ARRAY_APPEND(`menu_ids`, '$', 506910000000015)
WHERE `deleted` = 0
  AND NOT JSON_CONTAINS(`menu_ids`, '506910000000015');
