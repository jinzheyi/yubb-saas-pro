-- W12：套打模板表（表单数据套打到固定版式，浏览器打印/另存 PDF）
CREATE TABLE IF NOT EXISTS `sy_bpm_print_template` (
  `id`               BIGINT       NOT NULL AUTO_INCREMENT COMMENT '编号',
  `tenant_id`        BIGINT       NOT NULL DEFAULT 0 COMMENT '租户编号',
  `form_template_id` BIGINT       DEFAULT NULL COMMENT '关联表单模板ID（NULL 表示通用模板）',
  `name`             VARCHAR(100) NOT NULL COMMENT '模板名称',
  `content`          MEDIUMTEXT   NOT NULL COMMENT '套打 HTML 模板（支持 ${fieldKey} 占位符与 ${processName}/${createBy}/${createTime} 系统变量）',
  `paper`            VARCHAR(20)  DEFAULT 'A4' COMMENT '纸张：A4/A5/letter',
  `is_default`       BIT(1)       NOT NULL DEFAULT b'0' COMMENT '是否该表单默认套打模板',
  `status`           TINYINT      NOT NULL DEFAULT 0 COMMENT '状态：0 开启 1 禁用',
  `remark`           VARCHAR(500) DEFAULT NULL COMMENT '备注',
  `creator`          VARCHAR(64)  DEFAULT '' COMMENT '创建者',
  `creator_name`     VARCHAR(64)  DEFAULT '' COMMENT '创建者名称',
  `create_time`      DATETIME     NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '创建时间',
  `updater`          VARCHAR(64)  DEFAULT '' COMMENT '更新者',
  `updater_name`     VARCHAR(64)  DEFAULT '' COMMENT '更新者名称',
  `update_time`      DATETIME     NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP COMMENT '更新时间',
  `deleted`          BIT(1)       NOT NULL DEFAULT b'0' COMMENT '是否删除',
  PRIMARY KEY (`id`),
  KEY `idx_form_template` (`form_template_id`)
) ENGINE = InnoDB COMMENT = '流程套打模板';

-- W12：OpenAPI 第三方应用表（HMAC-SHA256 签名鉴权）
CREATE TABLE IF NOT EXISTS `sy_bpm_open_app` (
  `id`          BIGINT       NOT NULL AUTO_INCREMENT COMMENT '编号',
  `tenant_id`   BIGINT       NOT NULL DEFAULT 0 COMMENT '租户编号',
  `app_key`     VARCHAR(64)  NOT NULL COMMENT '应用 AppKey',
  `app_secret`  VARCHAR(128) NOT NULL COMMENT '应用 AppSecret（HMAC-SHA256 签名密钥）',
  `name`        VARCHAR(100) NOT NULL COMMENT '应用名称',
  `status`      TINYINT      NOT NULL DEFAULT 0 COMMENT '状态：0 开启 1 禁用',
  `scopes`      VARCHAR(255) DEFAULT '*' COMMENT '授权范围：process:start,process:query,task:approve 等，逗号分隔，* 为全部',
  `allowed_ips` VARCHAR(500) DEFAULT NULL COMMENT 'IP 白名单，逗号分隔，空表示不限制',
  `expire_time` DATETIME     DEFAULT NULL COMMENT '密钥过期时间，NULL 表示长期有效',
  `remark`      VARCHAR(500) DEFAULT NULL COMMENT '备注',
  `creator`     VARCHAR(64)  DEFAULT '' COMMENT '创建者',
  `creator_name`     VARCHAR(64)  DEFAULT '' COMMENT '创建者名称',
  `create_time` DATETIME     NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '创建时间',
  `updater`     VARCHAR(64)  DEFAULT '' COMMENT '更新者',
  `updater_name`     VARCHAR(64)  DEFAULT '' COMMENT '更新者名称',
  `update_time` DATETIME     NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP COMMENT '更新时间',
  `deleted`     BIT(1)       NOT NULL DEFAULT b'0' COMMENT '是否删除',
  PRIMARY KEY (`id`),
  UNIQUE KEY `uk_app_key` (`app_key`)
) ENGINE = InnoDB COMMENT = '流程 OpenAPI 第三方应用';

-- 菜单：套打模板 / OpenAPI 应用（工作流中心下；如租户不可见，请在角色管理/租户套餐中授权）
INSERT INTO `platform_menu` (`id`, `name`, `permission`, `type`, `sort`, `parent_id`, `path`, `icon`, `component`, `component_name`, `status`, `visible`, `keep_alive`, `always_show`, `creator`, `create_time`, `updater`, `update_time`, `deleted`) VALUES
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

UPDATE `tenant_package`
SET `menu_ids` = JSON_ARRAY_APPEND(`menu_ids`, '$', 506910000000013)
WHERE `deleted` = 0
  AND JSON_CONTAINS(`menu_ids`, '506910000000001')
  AND NOT JSON_CONTAINS(`menu_ids`, '506910000000013');

UPDATE `tenant_package`
SET `menu_ids` = JSON_ARRAY_APPEND(`menu_ids`, '$', 506910000000014)
WHERE `deleted` = 0
  AND JSON_CONTAINS(`menu_ids`, '506910000000001')
  AND NOT JSON_CONTAINS(`menu_ids`, '506910000000014');
