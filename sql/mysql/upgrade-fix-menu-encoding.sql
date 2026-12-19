-- 修复菜单 name 双重编码（mojibake）：upgrade SQL 执行时客户端编码错误导致 UTF-8 被二次解读入库
-- 执行方式：mysql --default-character-set=utf8mb4

UPDATE `platform_menu` SET `name` = 'AI 模型配置'     WHERE `id` = 2600;
UPDATE `platform_menu` SET `name` = 'AI 模型配置更新' WHERE `id` = 2601;
UPDATE `platform_menu` SET `name` = '工作流中心'      WHERE `id` = 506910000000001;
UPDATE `platform_menu` SET `name` = '表单管理'        WHERE `id` = 506910000000002;
UPDATE `platform_menu` SET `name` = '流程模型'        WHERE `id` = 506910000000003;
UPDATE `platform_menu` SET `name` = '流程设计'        WHERE `id` = 506910000000004;
UPDATE `platform_menu` SET `name` = '流程监控'        WHERE `id` = 506910000000010;
UPDATE `platform_menu` SET `name` = '转办配置'        WHERE `id` = 506910000000011;
UPDATE `platform_menu` SET `name` = '流程办理'        WHERE `id` = 506910000000012;
UPDATE `platform_menu` SET `name` = '套打模板'        WHERE `id` = 506910000000013;
UPDATE `platform_menu` SET `name` = 'OpenAPI 应用'    WHERE `id` = 506910000000014;
UPDATE `platform_menu` SET `name` = '应用版本查询'    WHERE `id` = 506900000000002;
UPDATE `platform_menu` SET `name` = '应用版本创建'    WHERE `id` = 506900000000003;
UPDATE `platform_menu` SET `name` = '应用版本更新'    WHERE `id` = 506900000000004;
UPDATE `platform_menu` SET `name` = '应用版本删除'    WHERE `id` = 506900000000005;
UPDATE `platform_menu` SET `name` = '应用版本发布'    WHERE `id` = 506900000000006;
UPDATE `platform_menu` SET `name` = '应用版本暂停'    WHERE `id` = 506900000000007;

UPDATE `tenant_menu` SET `name` = 'AI 模型配置'     WHERE `id` = 2600;
UPDATE `tenant_menu` SET `name` = 'AI 模型配置更新' WHERE `id` = 2601;
UPDATE `tenant_menu` SET `name` = '工作流中心'      WHERE `id` = 506910000000001;
UPDATE `tenant_menu` SET `name` = '表单管理'        WHERE `id` = 506910000000002;
UPDATE `tenant_menu` SET `name` = '流程模型'        WHERE `id` = 506910000000003;
UPDATE `tenant_menu` SET `name` = '流程设计'        WHERE `id` = 506910000000004;
UPDATE `tenant_menu` SET `name` = '流程监控'        WHERE `id` = 506910000000010;
UPDATE `tenant_menu` SET `name` = '转办配置'        WHERE `id` = 506910000000011;
UPDATE `tenant_menu` SET `name` = '流程办理'        WHERE `id` = 506910000000012;
UPDATE `tenant_menu` SET `name` = '套打模板'        WHERE `id` = 506910000000013;
UPDATE `tenant_menu` SET `name` = 'OpenAPI 应用'    WHERE `id` = 506910000000014;
