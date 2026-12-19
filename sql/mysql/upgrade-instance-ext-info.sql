-- ----------------------------
-- BPM 流程实例扩展信息（流程标题 / 紧急程度）
-- ----------------------------
CREATE TABLE IF NOT EXISTS `sy_bpm_instance_ext_info` (
  `id` bigint NOT NULL COMMENT '主键',
  `tenant_id` bigint NOT NULL DEFAULT 0 COMMENT '租户编号',
  `instance_id` bigint NOT NULL COMMENT '流程实例ID',
  `title` varchar(200) DEFAULT NULL COMMENT '流程标题',
  `urgent` tinyint(1) NOT NULL DEFAULT 0 COMMENT '是否加急：0-否 1-是',
  `creator` varchar(64) DEFAULT '' COMMENT '创建者',
  `creator_name` varchar(64) DEFAULT NULL COMMENT '创建人名称',
  `create_time` datetime NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '创建时间',
  `updater` varchar(64) DEFAULT '' COMMENT '更新者',
  `updater_name` varchar(64) DEFAULT NULL COMMENT '更新人名称',
  `update_time` datetime NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP COMMENT '更新时间',
  `deleted` bit(1) NOT NULL DEFAULT b'0' COMMENT '是否删除',
  PRIMARY KEY (`id`),
  UNIQUE KEY `uk_bpm_instance_ext_info_instance` (`instance_id`),
  KEY `idx_bpm_instance_ext_info_tenant` (`tenant_id`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci COMMENT='BPM 流程实例扩展信息表';
