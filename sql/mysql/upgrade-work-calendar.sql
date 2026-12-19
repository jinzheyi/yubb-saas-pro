-- ----------------------------
-- BPM 工作日历（法定节假日 / 调休补班），供 WorkCalendarService 业务扩展读取
-- ----------------------------
CREATE TABLE IF NOT EXISTS `sy_bpm_work_calendar` (
  `id` bigint NOT NULL COMMENT '主键',
  `tenant_id` bigint NOT NULL DEFAULT 0 COMMENT '租户编号',
  `calendar_date` date NOT NULL COMMENT '日历日期',
  `day_type` tinyint NOT NULL DEFAULT 1 COMMENT '日期类型: 0-工作日 1-法定节假日 2-调休补班',
  `name` varchar(64) DEFAULT NULL COMMENT '名称（如国庆节、春节调休补班）',
  `remark` varchar(255) DEFAULT NULL COMMENT '备注',
  `creator` varchar(64) DEFAULT '' COMMENT '创建者',
  `creator_name` varchar(64) DEFAULT NULL COMMENT '创建人名称',
  `create_time` datetime NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '创建时间',
  `updater` varchar(64) DEFAULT '' COMMENT '更新者',
  `updater_name` varchar(64) DEFAULT NULL COMMENT '更新人名称',
  `update_time` datetime NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP COMMENT '更新时间',
  `deleted` bit(1) NOT NULL DEFAULT b'0' COMMENT '是否删除',
  PRIMARY KEY (`id`),
  KEY `idx_bpm_work_calendar_tenant_date` (`tenant_id`, `calendar_date`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci COMMENT='BPM 工作日历配置表';
