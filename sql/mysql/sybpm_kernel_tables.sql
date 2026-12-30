-- =====================================================================
-- SyBpm 自主企业级流程引擎内核持久化表（Stage 4）
-- 数据库：MySQL 8.0+
-- =====================================================================

CREATE TABLE IF NOT EXISTS `sy_bpm_execution_token` (
  `token_id`          VARCHAR(64)  NOT NULL COMMENT '执行令牌唯一ID',
  `instance_id`       BIGINT       NOT NULL COMMENT '流程实例ID',
  `parent_token_id`   VARCHAR(64)           DEFAULT NULL COMMENT '父令牌ID',
  `node_key`          VARCHAR(128) NOT NULL COMMENT '当前节点Key',
  `join_group_id`     VARCHAR(64)           DEFAULT NULL COMMENT 'Fork/Join 汇聚组ID',
  `scope_kind`        VARCHAR(32)  NOT NULL COMMENT '作用域类型: ROOT/PARALLEL/INCLUSIVE/SUBPROCESS',
  `status`            VARCHAR(32)  NOT NULL COMMENT '状态: ACTIVE/WAITING/JOINED/COMPLETED/TERMINATED',
  `child_instance_id` BIGINT                DEFAULT NULL COMMENT '关联子流程实例ID',
  `version`           BIGINT       NOT NULL DEFAULT 1 COMMENT '乐观锁版本号',
  `variables_json`    LONGTEXT              COMMENT '令牌作用域变量JSON',
  `tenant_id`         BIGINT       NOT NULL DEFAULT 0 COMMENT '租户ID',
  `create_time`       DATETIME     NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '创建时间',
  `update_time`       DATETIME     NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP COMMENT '更新时间',
  PRIMARY KEY (`token_id`),
  KEY `idx_sybpm_tok_instance` (`instance_id`, `status`),
  KEY `idx_sybpm_tok_join_group` (`join_group_id`, `status`),
  KEY `idx_sybpm_tok_child` (`child_instance_id`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci COMMENT='SyBpm DAG 执行令牌表';

CREATE TABLE IF NOT EXISTS `sy_bpm_outbox_event` (
  `event_id`         VARCHAR(64)  NOT NULL COMMENT '事件唯一ID',
  `tenant_id`        BIGINT       NOT NULL DEFAULT 0 COMMENT '租户ID',
  `instance_id`      BIGINT       NOT NULL COMMENT '流程实例ID',
  `task_id`          BIGINT                DEFAULT NULL COMMENT '关联任务ID',
  `event_type`       VARCHAR(64)  NOT NULL COMMENT '事件类型',
  `idempotent_key`   VARCHAR(128) NOT NULL COMMENT '幂等唯一键',
  `payload_json`     LONGTEXT              COMMENT '事件载荷JSON',
  `status`           TINYINT      NOT NULL DEFAULT 0 COMMENT '状态: 0待投递 1已投递 2失败待重试 3死信',
  `retry_count`      INT          NOT NULL DEFAULT 0 COMMENT '已重试次数',
  `last_error`       VARCHAR(1024)         DEFAULT NULL COMMENT '最近一次错误信息',
  `next_retry_time`  DATETIME              DEFAULT NULL COMMENT '下次重试时间',
  `occurred_at`      DATETIME     NOT NULL COMMENT '事件发生时间',
  `delivered_at`     DATETIME              DEFAULT NULL COMMENT '投递成功时间',
  `create_time`      DATETIME     NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '创建时间',
  PRIMARY KEY (`event_id`),
  UNIQUE KEY `uk_sybpm_outbox_idem` (`idempotent_key`),
  KEY `idx_sybpm_outbox_poll` (`status`, `next_retry_time`, `occurred_at`),
  KEY `idx_sybpm_outbox_inst` (`instance_id`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci COMMENT='SyBpm 事务性 Outbox 事件表';
