-- 动态菜单 & 字典企业级多语言扩展（兼容 MySQL 8 / PostgreSQL / 达梦 DM8：纯 JSON 字符串列 + 服务端 I18nFieldResolver 回退链）
-- 幂等执行：仅在列不存在时新增

SET @db := DATABASE();

-- 1. platform_menu.name_i18n
SET @sql := (SELECT IF(
    EXISTS(SELECT 1 FROM information_schema.COLUMNS WHERE TABLE_SCHEMA=@db AND TABLE_NAME='platform_menu' AND COLUMN_NAME='name_i18n'),
    'SELECT 1',
    'ALTER TABLE platform_menu ADD COLUMN name_i18n VARCHAR(1000) DEFAULT NULL COMMENT ''多语言名称JSON，如 {"en":"System"}'' AFTER name'
));
PREPARE stmt FROM @sql; EXECUTE stmt; DEALLOCATE PREPARE stmt;

-- 2. tenant_menu.name_i18n
SET @sql := (SELECT IF(
    EXISTS(SELECT 1 FROM information_schema.COLUMNS WHERE TABLE_SCHEMA=@db AND TABLE_NAME='tenant_menu' AND COLUMN_NAME='name_i18n'),
    'SELECT 1',
    'ALTER TABLE tenant_menu ADD COLUMN name_i18n VARCHAR(1000) DEFAULT NULL COMMENT ''多语言名称JSON，如 {"en":"System"}'' AFTER name'
));
PREPARE stmt FROM @sql; EXECUTE stmt; DEALLOCATE PREPARE stmt;

-- 3. platform_dict_data.label_i18n
SET @sql := (SELECT IF(
    EXISTS(SELECT 1 FROM information_schema.COLUMNS WHERE TABLE_SCHEMA=@db AND TABLE_NAME='platform_dict_data' AND COLUMN_NAME='label_i18n'),
    'SELECT 1',
    'ALTER TABLE platform_dict_data ADD COLUMN label_i18n VARCHAR(1000) DEFAULT NULL COMMENT ''多语言标签JSON，如 {"en":"Enabled"}'' AFTER label'
));
PREPARE stmt FROM @sql; EXECUTE stmt; DEALLOCATE PREPARE stmt;

-- 4. 预置平台端菜单英文翻译（100% 覆盖全部目录与菜单）
UPDATE platform_menu SET name_i18n = '{"en":"System"}' WHERE id = 1;
UPDATE platform_menu SET name_i18n = '{"en":"Infrastructure"}' WHERE id = 2;
UPDATE platform_menu SET name_i18n = '{"en":"Users"}' WHERE id = 100;
UPDATE platform_menu SET name_i18n = '{"en":"Roles"}' WHERE id = 101;
UPDATE platform_menu SET name_i18n = '{"en":"Menus"}' WHERE id = 102;
UPDATE platform_menu SET name_i18n = '{"en":"Departments"}' WHERE id = 103;
UPDATE platform_menu SET name_i18n = '{"en":"Posts"}' WHERE id = 104;
UPDATE platform_menu SET name_i18n = '{"en":"Dictionaries"}' WHERE id = 105;
UPDATE platform_menu SET name_i18n = '{"en":"Parameters"}' WHERE id = 106;
UPDATE platform_menu SET name_i18n = '{"en":"Notices"}' WHERE id = 107;
UPDATE platform_menu SET name_i18n = '{"en":"Audit Logs"}' WHERE id = 108;
UPDATE platform_menu SET name_i18n = '{"en":"Tokens"}' WHERE id = 109;
UPDATE platform_menu SET name_i18n = '{"en":"Scheduled Jobs"}' WHERE id = 110;
UPDATE platform_menu SET name_i18n = '{"en":"Redis Monitor"}' WHERE id = 113;
UPDATE platform_menu SET name_i18n = '{"en":"API Docs"}' WHERE id = 116;
UPDATE platform_menu SET name_i18n = '{"en":"Operation Logs"}' WHERE id = 500;
UPDATE platform_menu SET name_i18n = '{"en":"Login Logs"}' WHERE id = 501;
UPDATE platform_menu SET name_i18n = '{"en":"Access Logs"}' WHERE id = 1078;
UPDATE platform_menu SET name_i18n = '{"en":"API Logs"}' WHERE id = 1083;
UPDATE platform_menu SET name_i18n = '{"en":"Error Logs"}' WHERE id = 1084;
UPDATE platform_menu SET name_i18n = '{"en":"Files"}' WHERE id = 1090;
UPDATE platform_menu SET name_i18n = '{"en":"SMS"}' WHERE id = 1093;
UPDATE platform_menu SET name_i18n = '{"en":"SMS Channels"}' WHERE id = 1094;
UPDATE platform_menu SET name_i18n = '{"en":"SMS Templates"}' WHERE id = 1100;
UPDATE platform_menu SET name_i18n = '{"en":"SMS Logs"}' WHERE id = 1107;
UPDATE platform_menu SET name_i18n = '{"en":"Error Codes"}' WHERE id = 1110;
UPDATE platform_menu SET name_i18n = '{"en":"Tenant List"}' WHERE id = 1138;
UPDATE platform_menu SET name_i18n = '{"en":"Tenants"}' WHERE id = 1224;
UPDATE platform_menu SET name_i18n = '{"en":"Tenant Packages"}' WHERE id = 1225;
UPDATE platform_menu SET name_i18n = '{"en":"File Storage"}' WHERE id = 1237;
UPDATE platform_menu SET name_i18n = '{"en":"File Management"}' WHERE id = 1243;
UPDATE platform_menu SET name_i18n = '{"en":"OAuth 2.0"}' WHERE id = 1261;
UPDATE platform_menu SET name_i18n = '{"en":"OAuth Apps"}' WHERE id = 1263;
UPDATE platform_menu SET name_i18n = '{"en":"Email"}' WHERE id = 2130;
UPDATE platform_menu SET name_i18n = '{"en":"Mail Accounts"}' WHERE id = 2131;
UPDATE platform_menu SET name_i18n = '{"en":"Mail Templates"}' WHERE id = 2136;
UPDATE platform_menu SET name_i18n = '{"en":"Mail Logs"}' WHERE id = 2141;
UPDATE platform_menu SET name_i18n = '{"en":"Social Login"}' WHERE id = 2447;
UPDATE platform_menu SET name_i18n = '{"en":"Social Apps"}' WHERE id = 2448;
UPDATE platform_menu SET name_i18n = '{"en":"Social Users"}' WHERE id = 2453;
UPDATE platform_menu SET name_i18n = '{"en":"Tenant Menus"}' WHERE id = 503880382472261;
UPDATE platform_menu SET name_i18n = '{"en":"App Marketplace"}' WHERE id = 503881708249157;
UPDATE platform_menu SET name_i18n = '{"en":"App Management"}' WHERE id = 503882569039941;
UPDATE platform_menu SET name_i18n = '{"en":"App Orders"}' WHERE id = 503883679580229;
UPDATE platform_menu SET name_i18n = '{"en":"App Releases"}' WHERE id = 506900000000001;
UPDATE platform_menu SET name_i18n = '{"en":"Stickers"}' WHERE id = 506900000000010;
UPDATE platform_menu SET name_i18n = '{"en":"Regions"}' WHERE id = 506920000000001;
UPDATE platform_menu SET name_i18n = '{"en":"Sensitive Words"}' WHERE id = 506920000000002;
UPDATE platform_menu SET name_i18n = '{"en":"IM Governance"}' WHERE id = 506930000000001;

-- 5. 预置租户端菜单英文翻译（100% 覆盖全部目录与菜单）
UPDATE tenant_menu SET name_i18n = '{"en":"System"}' WHERE id = 1;
UPDATE tenant_menu SET name_i18n = '{"en":"Users"}' WHERE id = 100;
UPDATE tenant_menu SET name_i18n = '{"en":"Roles"}' WHERE id = 101;
UPDATE tenant_menu SET name_i18n = '{"en":"Departments"}' WHERE id = 103;
UPDATE tenant_menu SET name_i18n = '{"en":"Posts"}' WHERE id = 104;
UPDATE tenant_menu SET name_i18n = '{"en":"Notices"}' WHERE id = 107;
UPDATE tenant_menu SET name_i18n = '{"en":"Audit Logs"}' WHERE id = 108;
UPDATE tenant_menu SET name_i18n = '{"en":"Tokens"}' WHERE id = 109;
UPDATE tenant_menu SET name_i18n = '{"en":"Operation Logs"}' WHERE id = 500;
UPDATE tenant_menu SET name_i18n = '{"en":"Login Logs"}' WHERE id = 501;
UPDATE tenant_menu SET name_i18n = '{"en":"Sensitive Words"}' WHERE id = 1247;
UPDATE tenant_menu SET name_i18n = '{"en":"OAuth 2.0"}' WHERE id = 1261;
UPDATE tenant_menu SET name_i18n = '{"en":"Inbox Messages"}' WHERE id = 2144;
UPDATE tenant_menu SET name_i18n = '{"en":"Message Templates"}' WHERE id = 2145;
UPDATE tenant_menu SET name_i18n = '{"en":"Message Records"}' WHERE id = 2151;
UPDATE tenant_menu SET name_i18n = '{"en":"AI Models"}' WHERE id = 2600;
UPDATE tenant_menu SET name_i18n = '{"en":"Workflow Center"}' WHERE id = 506910000000001;
UPDATE tenant_menu SET name_i18n = '{"en":"Forms"}' WHERE id = 506910000000002;
UPDATE tenant_menu SET name_i18n = '{"en":"Process Models"}' WHERE id = 506910000000003;
UPDATE tenant_menu SET name_i18n = '{"en":"Process Designer"}' WHERE id = 506910000000004;
UPDATE tenant_menu SET name_i18n = '{"en":"Process Monitor"}' WHERE id = 506910000000010;
UPDATE tenant_menu SET name_i18n = '{"en":"Delegation Rules"}' WHERE id = 506910000000011;
UPDATE tenant_menu SET name_i18n = '{"en":"My Tasks"}' WHERE id = 506910000000012;
UPDATE tenant_menu SET name_i18n = '{"en":"Print Templates"}' WHERE id = 506910000000013;
UPDATE tenant_menu SET name_i18n = '{"en":"OpenAPI Apps"}' WHERE id = 506910000000014;
UPDATE tenant_menu SET name_i18n = '{"en":"Work Calendar"}' WHERE id = 506910000000015;
UPDATE tenant_menu SET name_i18n = '{"en":"Plugin Apps"}' WHERE id = 506910000000100;
UPDATE tenant_menu SET name_i18n = '{"en":"App Marketplace"}' WHERE id = 506910000000101;
UPDATE tenant_menu SET name_i18n = '{"en":"My Plugins"}' WHERE id = 506910000000102;
UPDATE tenant_menu SET name_i18n = '{"en":"Plugin Orders"}' WHERE id = 506910000000103;
UPDATE tenant_menu SET name_i18n = '{"en":"Invitations"}' WHERE id = 1900000000000000001;

-- 6. 预置高频通用字典英文翻译（按标签幂等批量更新）
UPDATE platform_dict_data SET label_i18n = '{"en":"Enabled"}' WHERE label IN ('开启', '启用') AND label_i18n IS NULL;
UPDATE platform_dict_data SET label_i18n = '{"en":"Disabled"}' WHERE label IN ('关闭', '停用', '禁用') AND label_i18n IS NULL;
UPDATE platform_dict_data SET label_i18n = '{"en":"Normal"}' WHERE label = '正常' AND label_i18n IS NULL;
UPDATE platform_dict_data SET label_i18n = '{"en":"Yes"}' WHERE label = '是' AND label_i18n IS NULL;
UPDATE platform_dict_data SET label_i18n = '{"en":"No"}' WHERE label = '否' AND label_i18n IS NULL;
UPDATE platform_dict_data SET label_i18n = '{"en":"Male"}' WHERE label = '男' AND label_i18n IS NULL;
UPDATE platform_dict_data SET label_i18n = '{"en":"Female"}' WHERE label = '女' AND label_i18n IS NULL;
UPDATE platform_dict_data SET label_i18n = '{"en":"Unknown"}' WHERE label = '未知' AND label_i18n IS NULL;
UPDATE platform_dict_data SET label_i18n = '{"en":"Success"}' WHERE label = '成功' AND label_i18n IS NULL;
UPDATE platform_dict_data SET label_i18n = '{"en":"Failed"}' WHERE label = '失败' AND label_i18n IS NULL;
UPDATE platform_dict_data SET label_i18n = '{"en":"Directory"}' WHERE label = '目录' AND label_i18n IS NULL;
UPDATE platform_dict_data SET label_i18n = '{"en":"Menu"}' WHERE label = '菜单' AND label_i18n IS NULL;
UPDATE platform_dict_data SET label_i18n = '{"en":"Button"}' WHERE label = '按钮' AND label_i18n IS NULL;
UPDATE platform_dict_data SET label_i18n = '{"en":"Create"}' WHERE label = '新增' AND label_i18n IS NULL;
UPDATE platform_dict_data SET label_i18n = '{"en":"Update"}' WHERE label = '修改' AND label_i18n IS NULL;
UPDATE platform_dict_data SET label_i18n = '{"en":"Delete"}' WHERE label = '删除' AND label_i18n IS NULL;
UPDATE platform_dict_data SET label_i18n = '{"en":"Export"}' WHERE label = '导出' AND label_i18n IS NULL;
UPDATE platform_dict_data SET label_i18n = '{"en":"Import"}' WHERE label = '导入' AND label_i18n IS NULL;
UPDATE platform_dict_data SET label_i18n = '{"en":"Query"}' WHERE label = '查询' AND label_i18n IS NULL;
UPDATE platform_dict_data SET label_i18n = '{"en":"Other"}' WHERE label = '其它' AND label_i18n IS NULL;
UPDATE platform_dict_data SET label_i18n = '{"en":"Notice"}' WHERE label = '通知' AND label_i18n IS NULL;
UPDATE platform_dict_data SET label_i18n = '{"en":"Announcement"}' WHERE label = '公告' AND label_i18n IS NULL;
UPDATE platform_dict_data SET label_i18n = '{"en":"Built-in"}' WHERE label = '内置' AND label_i18n IS NULL;
UPDATE platform_dict_data SET label_i18n = '{"en":"Custom"}' WHERE label = '自定义' AND label_i18n IS NULL;
UPDATE platform_dict_data SET label_i18n = '{"en":"Pending"}' WHERE label IN ('待处理', '未处理', '待审核', '初始化中') AND label_i18n IS NULL;
UPDATE platform_dict_data SET label_i18n = '{"en":"Processed"}' WHERE label = '已处理' AND label_i18n IS NULL;
UPDATE platform_dict_data SET label_i18n = '{"en":"Ignored"}' WHERE label = '已忽略' AND label_i18n IS NULL;
UPDATE platform_dict_data SET label_i18n = '{"en":"Running"}' WHERE label = '运行中' AND label_i18n IS NULL;
UPDATE platform_dict_data SET label_i18n = '{"en":"Paused"}' WHERE label = '暂停' AND label_i18n IS NULL;
UPDATE platform_dict_data SET label_i18n = '{"en":"Platform Admin"}' WHERE label = '平台管理员' AND label_i18n IS NULL;
UPDATE platform_dict_data SET label_i18n = '{"en":"Tenant Admin"}' WHERE label = '租户管理员' AND label_i18n IS NULL;
UPDATE platform_dict_data SET label_i18n = '{"en":"Member"}' WHERE label = '会员' AND label_i18n IS NULL;
UPDATE platform_dict_data SET label_i18n = '{"en":"All Data"}' WHERE label = '全部数据权限' AND label_i18n IS NULL;
UPDATE platform_dict_data SET label_i18n = '{"en":"Custom Dept Data"}' WHERE label = '指定部门数据权限' AND label_i18n IS NULL;
UPDATE platform_dict_data SET label_i18n = '{"en":"Own Dept Data"}' WHERE label = '本部门数据权限' AND label_i18n IS NULL;
UPDATE platform_dict_data SET label_i18n = '{"en":"Dept & Sub-dept Data"}' WHERE label = '本部门及以下数据权限' AND label_i18n IS NULL;
UPDATE platform_dict_data SET label_i18n = '{"en":"Self Only"}' WHERE label = '仅本人数据权限' AND label_i18n IS NULL;
