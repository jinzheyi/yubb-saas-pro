SET NAMES utf8mb4;

-- =============================================================================
-- 01. BPM 个人电子签章表 DDL（幂等可执行）
-- =============================================================================

CREATE TABLE IF NOT EXISTS `sy_bpm_user_signature` (
  `id`            bigint NOT NULL COMMENT '主键ID',
  `tenant_id`     bigint NOT NULL DEFAULT '0' COMMENT '租户编号',
  `user_id`       bigint NOT NULL COMMENT '用户ID',
  `name`          varchar(64) COLLATE utf8mb4_unicode_ci NOT NULL COMMENT '签章名称',
  `sign_type`     tinyint NOT NULL DEFAULT '1' COMMENT '类型: 1-手写签名 2-个人名章',
  `image_url`     varchar(2048) COLLATE utf8mb4_unicode_ci NOT NULL COMMENT '透明底PNG/SVG图片URL或DataURI',
  `is_default`    bit(1) NOT NULL DEFAULT b'0' COMMENT '是否默认签章',
  `status`        tinyint NOT NULL DEFAULT '0' COMMENT '状态: 0-启用 1-停用',
  `creator`       varchar(64) COLLATE utf8mb4_unicode_ci DEFAULT '' COMMENT '创建者',
  `creator_name`  varchar(64) COLLATE utf8mb4_unicode_ci DEFAULT '' COMMENT '创建人名称',
  `create_time`   datetime NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '创建时间',
  `updater`       varchar(64) COLLATE utf8mb4_unicode_ci DEFAULT '' COMMENT '更新者',
  `updater_name`  varchar(64) COLLATE utf8mb4_unicode_ci DEFAULT '' COMMENT '更新人名称',
  `update_time`   datetime NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP COMMENT '更新时间',
  `deleted`       bit(1) NOT NULL DEFAULT b'0' COMMENT '是否删除',
  PRIMARY KEY (`id`),
  KEY `idx_bpm_sig_tenant_user` (`tenant_id`, `user_id`, `deleted`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci COMMENT='BPM 个人电子签章表';
