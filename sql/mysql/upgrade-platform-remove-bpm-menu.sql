-- 平台端移除流程引擎菜单：流程引擎只保留在租户端（tenant_menu）
-- 平台端 platform_menu 下线「工作流中心」整棵树，platform_role_menu 同步清理授权引用
-- 回滚：把对应行 deleted 置回 0 即可

UPDATE `platform_menu` SET `deleted` = 1 WHERE `id` IN (
  506910000000001, 506910000000002, 506910000000003, 506910000000004,
  506910000000010, 506910000000011, 506910000000012, 506910000000013, 506910000000014
) AND `deleted` = 0;

UPDATE `platform_role_menu` SET `deleted` = 1 WHERE `menu_id` IN (
  506910000000001, 506910000000002, 506910000000003, 506910000000004,
  506910000000010, 506910000000011, 506910000000012, 506910000000013, 506910000000014
) AND `deleted` = 0;

-- 平台端同时下线「AI 模型配置」（2600 目录 + 2601 按钮），AI 模型配置仅保留在租户端系统管理
UPDATE `platform_menu` SET `deleted` = 1 WHERE `id` IN (2600, 2601) AND `deleted` = 0;
UPDATE `platform_role_menu` SET `deleted` = 1 WHERE `menu_id` IN (2600, 2601) AND `deleted` = 0;
