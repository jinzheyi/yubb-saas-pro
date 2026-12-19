-- W11/W12 新菜单完整授权（角色管理 + 租户套餐 + 租户菜单目录）
-- 覆盖：2600/2601（系统管理-AI 模型配置）、506910000000013/014（工作流中心-套打模板/OpenAPI 应用）

-- ============ 1. 租户菜单目录（tenant_menu）补录 ============
INSERT INTO `tenant_menu` (`id`, `name`, `permission`, `type`, `sort`, `parent_id`, `path`, `icon`, `component`, `component_name`, `status`, `visible`, `keep_alive`, `always_show`, `creator`, `create_time`, `updater`, `update_time`, `deleted`) VALUES
(2600, 'AI 模型配置', 'system:ai-model-config:query', 2, 20, 1, 'ai-model-config', 'setting', 'system/aiModelConfig/index', 'SystemAiModelConfig', 0, b'1', b'1', b'0', '1', NOW(), '1', NOW(), b'0'),
(2601, 'AI 模型配置更新', 'system:ai-model-config:update', 3, 1, 2600, '', '', '', '', 0, b'1', b'1', b'0', '1', NOW(), '1', NOW(), b'0'),
(506910000000013, '套打模板', 'bpm:print-template:query', 2, 11, 506910000000001, 'print-template', 'ep:printer', 'bpm/flow/printTemplate/index', 'BpmPrintTemplate', 0, b'1', b'1', b'0', '1', NOW(), '1', NOW(), b'0'),
(506910000000014, 'OpenAPI 应用', 'bpm:open-app:query', 2, 12, 506910000000001, 'open-app', 'ep:link', 'bpm/flow/openApp/index', 'BpmOpenApp', 0, b'1', b'1', b'0', '1', NOW(), '1', NOW(), b'0')
ON DUPLICATE KEY UPDATE
  `name` = VALUES(`name`),
  `sort` = VALUES(`sort`),
  `path` = VALUES(`path`),
  `component` = VALUES(`component`),
  `component_name` = VALUES(`component_name`),
  `visible` = VALUES(`visible`),
  `status` = 0,
  `deleted` = b'0';

-- ============ 2. 租户套餐授权（tenant_package.menu_ids）============
-- 系统管理（父 1）下的 AI 模型配置：授权给已包含「系统管理」的套餐
UPDATE `tenant_package`
SET `menu_ids` = JSON_ARRAY_APPEND(`menu_ids`, '$', 2600)
WHERE `deleted` = 0 AND JSON_CONTAINS(`menu_ids`, '1') AND NOT JSON_CONTAINS(`menu_ids`, '2600');

UPDATE `tenant_package`
SET `menu_ids` = JSON_ARRAY_APPEND(`menu_ids`, '$', 2601)
WHERE `deleted` = 0 AND JSON_CONTAINS(`menu_ids`, '1') AND NOT JSON_CONTAINS(`menu_ids`, '2601');

-- 工作流中心（父 506910000000001）下的套打模板 / OpenAPI 应用
UPDATE `tenant_package`
SET `menu_ids` = JSON_ARRAY_APPEND(`menu_ids`, '$', 506910000000013)
WHERE `deleted` = 0 AND JSON_CONTAINS(`menu_ids`, '506910000000001') AND NOT JSON_CONTAINS(`menu_ids`, '506910000000013');

UPDATE `tenant_package`
SET `menu_ids` = JSON_ARRAY_APPEND(`menu_ids`, '$', 506910000000014)
WHERE `deleted` = 0 AND JSON_CONTAINS(`menu_ids`, '506910000000001') AND NOT JSON_CONTAINS(`menu_ids`, '506910000000014');

-- ============ 3. 角色授权（platform_role_menu / system_role_menu）============
-- 规则：凡已拥有父菜单授权的角色，自动补发新菜单（含按钮），不重复插入。

-- 3.1 AI 模型配置 → 已拥有「系统管理(1)」的角色（platform）
INSERT INTO `platform_role_menu` (`role_id`, `menu_id`, `creator`, `create_time`, `updater`, `update_time`, `deleted`)
SELECT DISTINCT rm.`role_id`, t.`menu_id`, '1', NOW(), '1', NOW(), b'0'
FROM `platform_role_menu` rm
JOIN (SELECT 2600 AS `menu_id` UNION ALL SELECT 2601) t
WHERE rm.`menu_id` = 1 AND rm.`deleted` = b'0'
  AND NOT EXISTS (
    SELECT 1 FROM `platform_role_menu` x
    WHERE x.`role_id` = rm.`role_id` AND x.`menu_id` = t.`menu_id` AND x.`deleted` = b'0'
  );

-- 3.2 AI 模型配置 → 已拥有「系统管理(1)」的角色（system，租户侧角色）
INSERT INTO `system_role_menu` (`role_id`, `menu_id`, `tenant_id`, `creator`, `create_time`, `updater`, `update_time`, `deleted`)
SELECT DISTINCT rm.`role_id`, t.`menu_id`, rm.`tenant_id`, '1', NOW(), '1', NOW(), b'0'
FROM `system_role_menu` rm
JOIN (SELECT 2600 AS `menu_id` UNION ALL SELECT 2601) t
WHERE rm.`menu_id` = 1 AND rm.`deleted` = b'0'
  AND NOT EXISTS (
    SELECT 1 FROM `system_role_menu` x
    WHERE x.`role_id` = rm.`role_id` AND x.`menu_id` = t.`menu_id` AND x.`deleted` = b'0'
  );

-- 3.3 套打模板 / OpenAPI 应用 → 已拥有「工作流中心(506910000000001)」的角色（platform）
INSERT INTO `platform_role_menu` (`role_id`, `menu_id`, `creator`, `create_time`, `updater`, `update_time`, `deleted`)
SELECT DISTINCT rm.`role_id`, t.`menu_id`, '1', NOW(), '1', NOW(), b'0'
FROM `platform_role_menu` rm
JOIN (SELECT 506910000000013 AS `menu_id` UNION ALL SELECT 506910000000014) t
WHERE rm.`menu_id` = 506910000000001 AND rm.`deleted` = b'0'
  AND NOT EXISTS (
    SELECT 1 FROM `platform_role_menu` x
    WHERE x.`role_id` = rm.`role_id` AND x.`menu_id` = t.`menu_id` AND x.`deleted` = b'0'
  );

-- 3.4 套打模板 / OpenAPI 应用 → 已拥有「工作流中心(506910000000001)」的角色（system）
INSERT INTO `system_role_menu` (`role_id`, `menu_id`, `tenant_id`, `creator`, `create_time`, `updater`, `update_time`, `deleted`)
SELECT DISTINCT rm.`role_id`, t.`menu_id`, rm.`tenant_id`, '1', NOW(), '1', NOW(), b'0'
FROM `system_role_menu` rm
JOIN (SELECT 506910000000013 AS `menu_id` UNION ALL SELECT 506910000000014) t
WHERE rm.`menu_id` = 506910000000001 AND rm.`deleted` = b'0'
  AND NOT EXISTS (
    SELECT 1 FROM `system_role_menu` x
    WHERE x.`role_id` = rm.`role_id` AND x.`menu_id` = t.`menu_id` AND x.`deleted` = b'0'
  );

-- ============ 4. 超级管理员兜底（platform_role id=1 拥有全部菜单，含新菜单）============
INSERT INTO `platform_role_menu` (`role_id`, `menu_id`, `creator`, `create_time`, `updater`, `update_time`, `deleted`)
SELECT 1, t.`menu_id`, '1', NOW(), '1', NOW(), b'0'
FROM (SELECT 2600 AS `menu_id` UNION ALL SELECT 2601 UNION ALL SELECT 506910000000013 UNION ALL SELECT 506910000000014) t
WHERE EXISTS (SELECT 1 FROM `platform_role` r WHERE r.`id` = 1 AND r.`deleted` = b'0')
  AND NOT EXISTS (
    SELECT 1 FROM `platform_role_menu` x
    WHERE x.`role_id` = 1 AND x.`menu_id` = t.`menu_id` AND x.`deleted` = b'0'
  );

-- ============ 5. 兜底：存量租户套餐未含工作流菜单目录时，补发完整 BPM 菜单集 ============
-- （老库升级兼容：若套餐 menu_ids 尚无 506910000000001，则一次性补发 001~014 全套 + AI 配置菜单）
UPDATE `tenant_package` SET `menu_ids` = JSON_ARRAY_APPEND(`menu_ids`, '$', 506910000000001) WHERE `deleted` = 0 AND NOT JSON_CONTAINS(`menu_ids`, '506910000000001');
UPDATE `tenant_package` SET `menu_ids` = JSON_ARRAY_APPEND(`menu_ids`, '$', 506910000000002) WHERE `deleted` = 0 AND JSON_CONTAINS(`menu_ids`, '506910000000001') AND NOT JSON_CONTAINS(`menu_ids`, '506910000000002');
UPDATE `tenant_package` SET `menu_ids` = JSON_ARRAY_APPEND(`menu_ids`, '$', 506910000000003) WHERE `deleted` = 0 AND JSON_CONTAINS(`menu_ids`, '506910000000001') AND NOT JSON_CONTAINS(`menu_ids`, '506910000000003');
UPDATE `tenant_package` SET `menu_ids` = JSON_ARRAY_APPEND(`menu_ids`, '$', 506910000000004) WHERE `deleted` = 0 AND JSON_CONTAINS(`menu_ids`, '506910000000001') AND NOT JSON_CONTAINS(`menu_ids`, '506910000000004');
UPDATE `tenant_package` SET `menu_ids` = JSON_ARRAY_APPEND(`menu_ids`, '$', 506910000000005) WHERE `deleted` = 0 AND JSON_CONTAINS(`menu_ids`, '506910000000001') AND NOT JSON_CONTAINS(`menu_ids`, '506910000000005');
UPDATE `tenant_package` SET `menu_ids` = JSON_ARRAY_APPEND(`menu_ids`, '$', 506910000000010) WHERE `deleted` = 0 AND JSON_CONTAINS(`menu_ids`, '506910000000001') AND NOT JSON_CONTAINS(`menu_ids`, '506910000000010');
UPDATE `tenant_package` SET `menu_ids` = JSON_ARRAY_APPEND(`menu_ids`, '$', 506910000000011) WHERE `deleted` = 0 AND JSON_CONTAINS(`menu_ids`, '506910000000001') AND NOT JSON_CONTAINS(`menu_ids`, '506910000000011');
UPDATE `tenant_package` SET `menu_ids` = JSON_ARRAY_APPEND(`menu_ids`, '$', 506910000000012) WHERE `deleted` = 0 AND JSON_CONTAINS(`menu_ids`, '506910000000001') AND NOT JSON_CONTAINS(`menu_ids`, '506910000000012');
UPDATE `tenant_package` SET `menu_ids` = JSON_ARRAY_APPEND(`menu_ids`, '$', 506910000000013) WHERE `deleted` = 0 AND JSON_CONTAINS(`menu_ids`, '506910000000001') AND NOT JSON_CONTAINS(`menu_ids`, '506910000000013');
UPDATE `tenant_package` SET `menu_ids` = JSON_ARRAY_APPEND(`menu_ids`, '$', 506910000000014) WHERE `deleted` = 0 AND JSON_CONTAINS(`menu_ids`, '506910000000001') AND NOT JSON_CONTAINS(`menu_ids`, '506910000000014');
UPDATE `tenant_package` SET `menu_ids` = JSON_ARRAY_APPEND(`menu_ids`, '$', 2600) WHERE `deleted` = 0 AND JSON_CONTAINS(`menu_ids`, '1') AND NOT JSON_CONTAINS(`menu_ids`, '2600');
UPDATE `tenant_package` SET `menu_ids` = JSON_ARRAY_APPEND(`menu_ids`, '$', 2601) WHERE `deleted` = 0 AND JSON_CONTAINS(`menu_ids`, '2600') AND NOT JSON_CONTAINS(`menu_ids`, '2601');
