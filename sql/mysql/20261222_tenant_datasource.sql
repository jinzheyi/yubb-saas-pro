-- =====================================================================
-- 混合多租户动态多数据源 & 远端数据源治理控制面表结构（MySQL 8）
-- 归属平台控制面主库（master），表前缀 platform_ 默认忽略 tenant_id 拦截
-- =====================================================================

CREATE TABLE IF NOT EXISTS `platform_tenant_datasource` (
    `id`                        BIGINT       NOT NULL AUTO_INCREMENT COMMENT '主键编号',
    `tenant_id`                 BIGINT       NOT NULL DEFAULT 0 COMMENT '归属租户编号（每租户专属维护）',
    `ds_key`                    VARCHAR(64)  NOT NULL COMMENT '数据源全局唯一标识（如 tenant_ds_vip01）',
    `name`                      VARCHAR(128) NOT NULL COMMENT '数据源名称',
    `db_type`                   VARCHAR(32)  NOT NULL DEFAULT 'MYSQL' COMMENT '数据库类型（MYSQL / POSTGRESQL / DM8）',
    `jdbc_url`                  VARCHAR(512) NOT NULL COMMENT 'JDBC 连接地址',
    `username`                  VARCHAR(128) NOT NULL COMMENT '数据库用户名',
    `password_cipher`           VARCHAR(512) NOT NULL COMMENT 'AES-256-GCM 加密后的数据库密码',
    `network_mode`              VARCHAR(32)  NOT NULL DEFAULT 'DIRECT' COMMENT '网络接入模式（DIRECT / SSL / SSH_TUNNEL）',
    `ssh_host`                  VARCHAR(128)          DEFAULT NULL COMMENT 'SSH 跳板机地址',
    `ssh_port`                  INT                   DEFAULT 22 COMMENT 'SSH 端口',
    `ssh_username`              VARCHAR(128)          DEFAULT NULL COMMENT 'SSH 用户名',
    `ssh_password_cipher`       VARCHAR(512)          DEFAULT NULL COMMENT 'AES-256-GCM 加密后的 SSH 密码',
    `ssh_private_key_cipher`    TEXT                  DEFAULT NULL COMMENT 'AES-256-GCM 加密后的 SSH 私钥',
    `remote_db_host`            VARCHAR(128)          DEFAULT NULL COMMENT 'SSH 隧道目标远端数据库内网地址',
    `remote_db_port`            INT                   DEFAULT NULL COMMENT 'SSH 隧道目标远端数据库端口',
    `ssl_trust_store_path`      VARCHAR(256)          DEFAULT NULL COMMENT 'SSL TrustStore 路径',
    `ssl_trust_store_pwd_cipher` VARCHAR(512)         DEFAULT NULL COMMENT 'SSL TrustStore 加密密码',
    `max_pool_size`             INT          NOT NULL DEFAULT 10 COMMENT '连接池最大连接数',
    `min_idle`                  INT          NOT NULL DEFAULT 1 COMMENT '连接池最小空闲连接数',
    `connection_timeout_ms`     BIGINT       NOT NULL DEFAULT 3000 COMMENT '获取连接超时（毫秒）',
    `socket_timeout_ms`         INT          NOT NULL DEFAULT 15000 COMMENT 'Socket 读写超时（毫秒）',
    `status`                    TINYINT      NOT NULL DEFAULT 0 COMMENT '状态（0 启用 1 停用）',
    `health_status`             VARCHAR(32)           DEFAULT 'UNKNOWN' COMMENT '健康状态（UNKNOWN / HEALTHY / UNHEALTHY）',
    `last_check_time`           DATETIME              DEFAULT NULL COMMENT '最近探活时间',
    `last_check_message`        VARCHAR(512)          DEFAULT NULL COMMENT '最近探活信息',
    `remark`                    VARCHAR(512)          DEFAULT NULL COMMENT '备注',
    `creator`                   VARCHAR(64)           DEFAULT '' COMMENT '创建者',
    `create_time`               DATETIME     NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '创建时间',
    `updater`                   VARCHAR(64)           DEFAULT '' COMMENT '更新者',
    `update_time`               DATETIME     NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP COMMENT '更新时间',
    `deleted`                   BIT(1)       NOT NULL DEFAULT b'0' COMMENT '是否删除',
    PRIMARY KEY (`id`),
    UNIQUE KEY `uk_ds_key_deleted` (`ds_key`, `deleted`),
    KEY `idx_tenant_id` (`tenant_id`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci COMMENT='平台租户数据源配置表';

CREATE TABLE IF NOT EXISTS `platform_tenant_ds_binding` (
    `id`                    BIGINT       NOT NULL AUTO_INCREMENT COMMENT '主键编号',
    `tenant_id`             BIGINT       NOT NULL COMMENT '租户编号',
    `isolation_mode`        VARCHAR(32)  NOT NULL DEFAULT 'SHARED_POOL' COMMENT '隔离模式（SHARED_POOL / CELL_POOL / DEDICATED_DB / REMOTE_DEDICATED）',
    `primary_ds_key`        VARCHAR(64)  NOT NULL DEFAULT 'master' COMMENT '主数据源 key',
    `readonly_ds_keys`      VARCHAR(512)          DEFAULT NULL COMMENT '只读从库集群数据源 key 列表（逗号分隔，支持多从库负载均衡）',
    `rw_split_enabled`      BIT(1)       NOT NULL DEFAULT b'0' COMMENT '是否开启租户主从读写分离',
    `load_balance_strategy` VARCHAR(32)  NOT NULL DEFAULT 'ROUND_ROBIN' COMMENT '只读从库负载均衡策略（ROUND_ROBIN / RANDOM / LEAST_LATENCY）',
    `master_sticky_ms`      BIGINT       NOT NULL DEFAULT 3000 COMMENT '写后读粘滞窗口（毫秒）',
    `skip_tenant_line`      BIT(1)       NOT NULL DEFAULT b'0' COMMENT '是否跳过 SQL tenant_id 拼接（默认 0 保留校验）',
    `read_only`             BIT(1)       NOT NULL DEFAULT b'0' COMMENT '是否只读保护态（用于在线迁库切流窗口）',
    `remark`                VARCHAR(256)          DEFAULT NULL COMMENT '备注',
    `creator`               VARCHAR(64)           DEFAULT '' COMMENT '创建者',
    `create_time`           DATETIME     NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '创建时间',
    `updater`               VARCHAR(64)           DEFAULT '' COMMENT '更新者',
    `update_time`           DATETIME     NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP COMMENT '更新时间',
    `deleted`               BIT(1)       NOT NULL DEFAULT b'0' COMMENT '是否删除',
    PRIMARY KEY (`id`),
    UNIQUE KEY `uk_tenant_id_deleted` (`tenant_id`, `deleted`),
    KEY `idx_primary_ds_key` (`primary_ds_key`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci COMMENT='租户与数据源集群路由绑定表';

-- 3. 平台端「系统管理 -> 租户管理 -> 租户列表」下的数据源管理按钮权限（不在公共侧边栏独立展示）
INSERT INTO platform_menu (id, name, permission, type, sort, parent_id, path, icon, component, component_name, status, visible, keep_alive, always_show, creator, create_time, updater, update_time, deleted)
VALUES
  (506930000000101, '数据源查询', 'platform:tenant-datasource:query', 3, 10, 1138, '', '', '', '', 0, b'1', b'1', b'1', '1', NOW(), '1', NOW(), b'0'),
  (506930000000102, '数据源新增', 'platform:tenant-datasource:create', 3, 11, 1138, '', '', '', '', 0, b'1', b'1', b'1', '1', NOW(), '1', NOW(), b'0'),
  (506930000000103, '数据源修改', 'platform:tenant-datasource:update', 3, 12, 1138, '', '', '', '', 0, b'1', b'1', b'1', '1', NOW(), '1', NOW(), b'0'),
  (506930000000104, '数据源删除', 'platform:tenant-datasource:delete', 3, 13, 1138, '', '', '', '', 0, b'1', b'1', b'1', '1', NOW(), '1', NOW(), b'0'),
  (506930000000105, '数据源初始化', 'platform:tenant-datasource:init', 3, 14, 1138, '', '', '', '', 0, b'1', b'1', b'1', '1', NOW(), '1', NOW(), b'0'),
  (506930000000106, '数据源反向回迁', 'platform:tenant-datasource:migrate', 3, 15, 1138, '', '', '', '', 0, b'1', b'1', b'1', '1', NOW(), '1', NOW(), b'0'),
  (506930000000107, '清理共享库残留', 'platform:tenant-datasource:purge', 3, 16, 1138, '', '', '', '', 0, b'1', b'1', b'1', '1', NOW(), '1', NOW(), b'0')
ON DUPLICATE KEY UPDATE
  name = VALUES(name),
  permission = VALUES(permission),
  parent_id = VALUES(parent_id),
  deleted = b'0',
  update_time = NOW();
