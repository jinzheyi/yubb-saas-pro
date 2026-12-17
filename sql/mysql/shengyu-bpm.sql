-- ============================================================================
-- 圣钰 SaaS BPM 工作流引擎数据库脚本 (sy_bpm_*)
-- 主键统一采用 ASSIGN_ID；审计字段对齐 TenantBaseDO；无物理外键
-- ============================================================================

SET NAMES utf8mb4;
SET FOREIGN_KEY_CHECKS = 0;

DROP TABLE IF EXISTS `sy_bpm_ext_instance`;
CREATE TABLE `sy_bpm_ext_instance`  (
  `id` bigint NOT NULL COMMENT '主键ID',
  `creator` varchar(64) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci NULL DEFAULT '' COMMENT '创建者',
  `creator_name` varchar(100) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci NULL DEFAULT '' COMMENT '创建者名称',
  `create_time` datetime NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '创建时间',
  `updater` varchar(64) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci NULL DEFAULT '' COMMENT '更新者',
  `updater_name` varchar(100) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci NULL DEFAULT '' COMMENT '更新者名称',
  `update_time` datetime NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP COMMENT '更新时间',
  `deleted` bit(1) NOT NULL DEFAULT b'0' COMMENT '是否删除',
  `tenant_id` bigint NOT NULL DEFAULT 0 COMMENT '租户编号',
  `process_id` bigint NOT NULL COMMENT '流程定义ID',
  `process_name` varchar(5000) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci NULL DEFAULT NULL COMMENT '流程名称',
  `process_type` varchar(100) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci NULL DEFAULT NULL COMMENT '流程类型',
  `task_key` varchar(100) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci NULL DEFAULT NULL COMMENT '模型第一个节点key（发起人）',
  `model_content` longtext CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci NULL COMMENT '流程模型定义JSON内容',
  `process_setting` longtext CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci NULL COMMENT '流程设置',
  `business_id` varchar(200) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci NULL DEFAULT NULL COMMENT '业务主键ID',
  `business_app_id` varchar(200) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci NULL DEFAULT NULL COMMENT '业务系统appId',
  PRIMARY KEY (`id`) USING BTREE,
  INDEX `idx_extinst_business_id`(`business_id` ASC) USING BTREE,
  INDEX `idx_extinst_process_id`(`process_id` ASC) USING BTREE,
  INDEX `idx_extinst_tenant_business`(`tenant_id` ASC, `business_id` ASC) USING BTREE
) ENGINE = InnoDB CHARACTER SET = utf8mb4 COLLATE = utf8mb4_general_ci COMMENT = '扩展流程实例表' ROW_FORMAT = DYNAMIC;


DROP TABLE IF EXISTS `sy_bpm_form_category`;
CREATE TABLE `sy_bpm_form_category`  (
  `id` bigint NOT NULL COMMENT '主键ID',
  `creator` varchar(64) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci NULL DEFAULT '' COMMENT '创建者',
  `creator_name` varchar(100) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci NULL DEFAULT '' COMMENT '创建者名称',
  `create_time` datetime NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '创建时间',
  `updater` varchar(64) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci NULL DEFAULT '' COMMENT '更新者',
  `updater_name` varchar(100) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci NULL DEFAULT '' COMMENT '更新者名称',
  `update_time` datetime NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP COMMENT '更新时间',
  `deleted` bit(1) NOT NULL DEFAULT b'0' COMMENT '是否删除',
  `tenant_id` bigint NOT NULL DEFAULT 0 COMMENT '租户编号',
  `pid` bigint NOT NULL DEFAULT 0 COMMENT '父ID',
  `name` varchar(50) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci NOT NULL COMMENT '名称',
  `remark` varchar(255) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci NULL DEFAULT NULL COMMENT '备注',
  `status` smallint NOT NULL DEFAULT 1 COMMENT '状态 0、禁用 1、正常',
  `sort` smallint NOT NULL DEFAULT 0 COMMENT '排序',
  PRIMARY KEY (`id`) USING BTREE,
  INDEX `idx_formcat_pid`(`pid` ASC) USING BTREE,
  INDEX `idx_formcat_tenant_status`(`tenant_id` ASC, `status` ASC) USING BTREE
) ENGINE = InnoDB CHARACTER SET = utf8mb4 COLLATE = utf8mb4_general_ci COMMENT = '流程表单分类' ROW_FORMAT = DYNAMIC;


DROP TABLE IF EXISTS `sy_bpm_form_template`;
CREATE TABLE `sy_bpm_form_template`  (
  `id` bigint NOT NULL COMMENT '主键ID',
  `creator` varchar(64) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci NULL DEFAULT '' COMMENT '创建者',
  `creator_name` varchar(100) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci NULL DEFAULT '' COMMENT '创建者名称',
  `create_time` datetime NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '创建时间',
  `updater` varchar(64) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci NULL DEFAULT '' COMMENT '更新者',
  `updater_name` varchar(100) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci NULL DEFAULT '' COMMENT '更新者名称',
  `update_time` datetime NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP COMMENT '更新时间',
  `deleted` bit(1) NOT NULL DEFAULT b'0' COMMENT '是否删除',
  `tenant_id` bigint NOT NULL DEFAULT 0 COMMENT '租户编号',
  `form_category_id` bigint NOT NULL COMMENT '表单分类ID',
  `name` varchar(100) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci NOT NULL COMMENT '名称',
  `code` varchar(100) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci NOT NULL COMMENT '唯一编号',
  `type` smallint NOT NULL DEFAULT 0 COMMENT '类型 0，设计表单 1，系统表单',
  `pc_url` varchar(255) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci NULL DEFAULT NULL COMMENT 'PC端地址',
  `app_url` varchar(255) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci NULL DEFAULT NULL COMMENT 'APP端地址',
  `content` longtext CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci NULL COMMENT '内容',
  `remark` varchar(255) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci NULL DEFAULT NULL COMMENT '备注',
  `status` smallint NOT NULL DEFAULT 1 COMMENT '状态 0、禁用 1、正常',
  `sort` smallint NOT NULL DEFAULT 0 COMMENT '排序',
  PRIMARY KEY (`id`) USING BTREE,
  INDEX `idx_formtemp_code_tenant`(`code` ASC, `tenant_id` ASC) USING BTREE,
  INDEX `idx_formtemp_category_id`(`form_category_id` ASC) USING BTREE,
  INDEX `idx_formtemp_tenant_status`(`tenant_id` ASC, `status` ASC) USING BTREE
) ENGINE = InnoDB CHARACTER SET = utf8mb4 COLLATE = utf8mb4_general_ci COMMENT = '流程表单模板' ROW_FORMAT = DYNAMIC;


DROP TABLE IF EXISTS `sy_bpm_his_instance`;
CREATE TABLE `sy_bpm_his_instance`  (
  `id` bigint NOT NULL COMMENT '主键ID',
  `creator` varchar(64) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci NULL DEFAULT '' COMMENT '创建者',
  `creator_name` varchar(100) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci NULL DEFAULT '' COMMENT '创建者名称',
  `create_time` datetime NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '创建时间',
  `updater` varchar(64) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci NULL DEFAULT '' COMMENT '更新者',
  `updater_name` varchar(100) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci NULL DEFAULT '' COMMENT '更新者名称',
  `update_time` datetime NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP COMMENT '更新时间',
  `deleted` bit(1) NOT NULL DEFAULT b'0' COMMENT '是否删除',
  `tenant_id` bigint NOT NULL DEFAULT 0 COMMENT '租户编号',
  `process_id` bigint NOT NULL COMMENT '流程定义ID',
  `parent_instance_id` bigint NULL DEFAULT NULL COMMENT '父流程实例ID',
  `priority` smallint NULL DEFAULT NULL COMMENT '优先级',
  `instance_no` varchar(50) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci NULL DEFAULT NULL COMMENT '流程实例编号',
  `business_key` varchar(100) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci NULL DEFAULT NULL COMMENT '业务KEY',
  `variable` longtext CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci NULL COMMENT '变量json',
  `current_node_name` varchar(100) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci NOT NULL COMMENT '当前所在节点名称',
  `current_node_key` varchar(100) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci NOT NULL COMMENT '当前所在节点key',
  `expire_time` datetime NULL DEFAULT NULL COMMENT '期望完成时间',
  `last_update_by` varchar(50) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci NULL DEFAULT NULL COMMENT '上次更新人',
  `last_update_time` datetime NULL DEFAULT NULL COMMENT '上次更新时间',
  `instance_state` tinyint(1) NOT NULL DEFAULT 0 COMMENT '状态 -2，已暂停状态 -1，暂存待审 0，审批中 1，审批通过 2，审批拒绝 3，撤销审批 4，超时结束 5，强制终止 6，自动通过 7，自动拒绝',
  `end_time` datetime NULL DEFAULT NULL COMMENT '结束时间',
  `duration` bigint NULL DEFAULT NULL COMMENT '处理耗时',
  PRIMARY KEY (`id`) USING BTREE,
  INDEX `idx_his_instance_process_id`(`process_id` ASC) USING BTREE,
  INDEX `idx_hisinst_business_key`(`business_key` ASC) USING BTREE,
  INDEX `idx_hisinst_instance_no`(`instance_no` ASC) USING BTREE,
  INDEX `idx_hisinst_tenant_state`(`tenant_id` ASC, `instance_state` ASC) USING BTREE,
  INDEX `idx_hisinst_create_time`(`create_time` ASC) USING BTREE,
  INDEX `idx_hisinst_tenant_business`(`tenant_id` ASC, `business_key` ASC) USING BTREE
) ENGINE = InnoDB CHARACTER SET = utf8mb4 COLLATE = utf8mb4_general_ci COMMENT = '历史流程实例表' ROW_FORMAT = DYNAMIC;


DROP TABLE IF EXISTS `sy_bpm_his_task`;
CREATE TABLE `sy_bpm_his_task`  (
  `id` bigint NOT NULL COMMENT '主键ID',
  `creator` varchar(64) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci NULL DEFAULT '' COMMENT '创建者',
  `creator_name` varchar(100) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci NULL DEFAULT '' COMMENT '创建者名称',
  `create_time` datetime NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '创建时间',
  `updater` varchar(64) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci NULL DEFAULT '' COMMENT '更新者',
  `updater_name` varchar(100) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci NULL DEFAULT '' COMMENT '更新者名称',
  `update_time` datetime NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP COMMENT '更新时间',
  `deleted` bit(1) NOT NULL DEFAULT b'0' COMMENT '是否删除',
  `tenant_id` bigint NOT NULL DEFAULT 0 COMMENT '租户编号',
  `instance_id` bigint NOT NULL COMMENT '流程实例ID',
  `parent_task_id` bigint NULL DEFAULT NULL COMMENT '父任务ID',
  `call_process_id` bigint NULL DEFAULT NULL COMMENT '调用外部流程定义ID',
  `call_instance_id` bigint NULL DEFAULT NULL COMMENT '调用外部流程实例ID',
  `task_name` varchar(100) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci NOT NULL COMMENT '任务名称',
  `task_key` varchar(100) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci NOT NULL COMMENT '任务 key 唯一标识',
  `task_type` tinyint(1) NOT NULL COMMENT '任务类型 -1，结束节点 0，主办 1，审批 2，抄送 3，条件审批 4，条件分支 5，调用外部流程任务 6，定时器任务 7，触发器任务 8，并行分支 9，包容分支 10，转办 11，委派 12，委派归还 13，代理人任务 14，代理人归还 15，代理人协办 16，被代理人自己完成 17，拿回任务 18，待撤回历史任务 19，拒绝任务 20，跳转任务 21，驳回跳转 22，路由跳转 23，路由分支 24，驳回重新审批跳转 25，暂存待审 30，自动通过 31，自动拒绝',
  `perform_type` tinyint(1) NULL DEFAULT NULL COMMENT '参与类型 0，发起 1，按顺序依次审批 2，会签 3，或签 4，票签 6，定时器 7，触发器 9，抄送',
  `action_url` varchar(200) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci NULL DEFAULT NULL COMMENT '任务处理的url',
  `variable` longtext CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci NULL COMMENT '变量json',
  `assignor_id` varchar(100) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci NULL DEFAULT NULL COMMENT '委托人ID',
  `assignor` varchar(255) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci NULL DEFAULT NULL COMMENT '委托人',
  `expire_time` datetime NULL DEFAULT NULL COMMENT '任务期望完成时间',
  `remind_time` datetime NULL DEFAULT NULL COMMENT '提醒时间',
  `remind_repeat` smallint NOT NULL DEFAULT 0 COMMENT '提醒次数',
  `viewed` smallint NOT NULL DEFAULT 0 COMMENT '已阅 0，否 1，是',
  `finish_time` datetime NULL DEFAULT NULL COMMENT '任务完成时间',
  `task_state` tinyint(1) NOT NULL DEFAULT 0 COMMENT '任务状态 0，活动 1，跳转 2，完成 3，拒绝 4，撤销审批 5，超时 6，终止 7，驳回终止 8，自动完成 9，自动驳回 10，自动跳转 11，驳回跳转 12，驳回重新审批跳转 13，路由跳转',
  `duration` bigint NULL DEFAULT NULL COMMENT '处理耗时',
  PRIMARY KEY (`id`) USING BTREE,
  INDEX `idx_his_task_instance_id`(`instance_id` ASC) USING BTREE,
  INDEX `idx_his_task_parent_task_id`(`parent_task_id` ASC) USING BTREE,
  INDEX `idx_histask_task_key_state`(`task_key` ASC, `task_state` ASC) USING BTREE,
  INDEX `idx_histask_create_time`(`create_time` ASC) USING BTREE,
  INDEX `idx_histask_inst_type`(`instance_id` ASC, `task_type` ASC) USING BTREE
) ENGINE = InnoDB CHARACTER SET = utf8mb4 COLLATE = utf8mb4_general_ci COMMENT = '历史任务表' ROW_FORMAT = DYNAMIC;


DROP TABLE IF EXISTS `sy_bpm_his_task_actor`;
CREATE TABLE `sy_bpm_his_task_actor`  (
  `id` bigint NOT NULL COMMENT '主键ID',
  `creator` varchar(64) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci NULL DEFAULT '' COMMENT '创建者',
  `creator_name` varchar(100) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci NULL DEFAULT '' COMMENT '创建者名称',
  `create_time` datetime NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '创建时间',
  `updater` varchar(64) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci NULL DEFAULT '' COMMENT '更新者',
  `updater_name` varchar(100) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci NULL DEFAULT '' COMMENT '更新者名称',
  `update_time` datetime NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP COMMENT '更新时间',
  `deleted` bit(1) NOT NULL DEFAULT b'0' COMMENT '是否删除',
  `tenant_id` bigint NOT NULL DEFAULT 0 COMMENT '租户编号',
  `instance_id` bigint NOT NULL COMMENT '流程实例ID',
  `task_id` bigint NOT NULL COMMENT '任务ID',
  `actor_id` varchar(100) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci NOT NULL COMMENT '参与者ID',
  `actor_name` varchar(100) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci NOT NULL COMMENT '参与者名称',
  `actor_type` int NOT NULL COMMENT '参与者类型 0，用户 1，角色 2，部门',
  `weight` int NULL DEFAULT NULL COMMENT '权重，票签任务时，该值为不同处理人员的分量比例，代理任务时，该值为 1 时为代理人，或签任务时，该值为 1 时为或签处理人',
  `agent_id` varchar(100) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci NULL DEFAULT NULL COMMENT '代理人ID',
  `agent_type` int NULL DEFAULT NULL COMMENT '代理人类型 0，代理 1，被代理 2，认领角色 3，认领部门',
  `extend` longtext CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci NULL COMMENT '扩展json',
  `viewed` smallint NOT NULL DEFAULT 0 COMMENT '已阅 0，否 1，是',
  `resubmit` tinyint(1) NOT NULL DEFAULT 0 COMMENT '是否重新提交 0：否 1：是',
  PRIMARY KEY (`id`) USING BTREE,
  INDEX `idx_his_task_actor_task_id`(`task_id` ASC) USING BTREE,
  INDEX `idx_histactor_instance_id`(`instance_id` ASC) USING BTREE,
  INDEX `idx_histactor_actor_id`(`actor_id` ASC) USING BTREE,
  INDEX `idx_histactor_task_actor`(`task_id` ASC, `actor_id` ASC) USING BTREE
) ENGINE = InnoDB CHARACTER SET = utf8mb4 COLLATE = utf8mb4_general_ci COMMENT = '历史任务参与者表' ROW_FORMAT = DYNAMIC;


DROP TABLE IF EXISTS `sy_bpm_instance`;
CREATE TABLE `sy_bpm_instance`  (
  `id` bigint NOT NULL COMMENT '主键ID',
  `creator` varchar(64) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci NULL DEFAULT '' COMMENT '创建者',
  `creator_name` varchar(100) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci NULL DEFAULT '' COMMENT '创建者名称',
  `create_time` datetime NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '创建时间',
  `updater` varchar(64) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci NULL DEFAULT '' COMMENT '更新者',
  `updater_name` varchar(100) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci NULL DEFAULT '' COMMENT '更新者名称',
  `update_time` datetime NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP COMMENT '更新时间',
  `deleted` bit(1) NOT NULL DEFAULT b'0' COMMENT '是否删除',
  `tenant_id` bigint NOT NULL DEFAULT 0 COMMENT '租户编号',
  `process_id` bigint NOT NULL COMMENT '流程定义ID',
  `parent_instance_id` bigint NULL DEFAULT NULL COMMENT '父流程实例ID',
  `priority` smallint NULL DEFAULT NULL COMMENT '优先级',
  `instance_no` varchar(50) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci NULL DEFAULT NULL COMMENT '流程实例编号',
  `business_key` varchar(100) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci NULL DEFAULT NULL COMMENT '业务KEY',
  `variable` longtext CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci NULL COMMENT '变量json',
  `current_node_name` varchar(100) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci NOT NULL COMMENT '当前所在节点名称',
  `current_node_key` varchar(100) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci NOT NULL COMMENT '当前所在节点key',
  `expire_time` datetime NULL DEFAULT NULL COMMENT '期望完成时间',
  `last_update_by` varchar(50) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci NULL DEFAULT NULL COMMENT '上次更新人',
  `last_update_time` datetime NULL DEFAULT NULL COMMENT '上次更新时间',
  PRIMARY KEY (`id`) USING BTREE,
  INDEX `idx_instance_process_id`(`process_id` ASC) USING BTREE,
  INDEX `idx_inst_business_key`(`business_key` ASC) USING BTREE,
  INDEX `idx_inst_instance_no`(`instance_no` ASC) USING BTREE,
  INDEX `idx_inst_tenant`(`tenant_id` ASC) USING BTREE,
  INDEX `idx_inst_tenant_business`(`tenant_id` ASC, `business_key` ASC) USING BTREE
) ENGINE = InnoDB CHARACTER SET = utf8mb4 COLLATE = utf8mb4_general_ci COMMENT = '流程实例表' ROW_FORMAT = DYNAMIC;


DROP TABLE IF EXISTS `sy_bpm_process`;
CREATE TABLE `sy_bpm_process`  (
  `id` bigint NOT NULL COMMENT '主键ID',
  `creator` varchar(64) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci NULL DEFAULT '' COMMENT '创建者',
  `creator_name` varchar(100) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci NULL DEFAULT '' COMMENT '创建者名称',
  `create_time` datetime NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '创建时间',
  `updater` varchar(64) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci NULL DEFAULT '' COMMENT '更新者',
  `updater_name` varchar(100) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci NULL DEFAULT '' COMMENT '更新者名称',
  `update_time` datetime NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP COMMENT '更新时间',
  `deleted` bit(1) NOT NULL DEFAULT b'0' COMMENT '是否删除',
  `tenant_id` bigint NOT NULL DEFAULT 0 COMMENT '租户编号',
  `process_key` varchar(100) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci NOT NULL COMMENT '流程定义 key 唯一标识',
  `process_name` varchar(100) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci NOT NULL COMMENT '流程定义名称',
  `process_icon` varchar(255) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci NULL DEFAULT NULL COMMENT '流程图标地址',
  `process_type` varchar(100) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci NULL DEFAULT NULL COMMENT '流程类型',
  `process_version` int NOT NULL DEFAULT 1 COMMENT '流程版本，默认 1',
  `instance_url` varchar(200) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci NULL DEFAULT NULL COMMENT '实例地址',
  `remark` varchar(255) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci NULL DEFAULT NULL COMMENT '备注说明',
  `use_scope` smallint NOT NULL DEFAULT 0 COMMENT '使用范围 0，全员 1，指定人员（业务关联） 2，均不可提交',
  `process_state` smallint NOT NULL DEFAULT 0 COMMENT '流程状态 0，不可用 1，可用',
  `model_content` longtext CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci NULL COMMENT '流程模型定义JSON内容',
  `sort` smallint NULL DEFAULT NULL COMMENT '排序',
  PRIMARY KEY (`id`) USING BTREE,
  INDEX `idx_process_name`(`process_name` ASC) USING BTREE,
  INDEX `idx_proc_key_version_tenant`(`process_key` ASC, `process_version` ASC, `tenant_id` ASC) USING BTREE,
  INDEX `idx_proc_tenant_state`(`tenant_id` ASC, `process_state` ASC) USING BTREE
) ENGINE = InnoDB CHARACTER SET = utf8mb4 COLLATE = utf8mb4_general_ci COMMENT = '流程定义表' ROW_FORMAT = DYNAMIC;


DROP TABLE IF EXISTS `sy_bpm_process_actor`;
CREATE TABLE `sy_bpm_process_actor`  (
  `id` bigint NOT NULL COMMENT '主键ID',
  `creator` varchar(64) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci NULL DEFAULT '' COMMENT '创建者',
  `creator_name` varchar(100) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci NULL DEFAULT '' COMMENT '创建者名称',
  `create_time` datetime NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '创建时间',
  `updater` varchar(64) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci NULL DEFAULT '' COMMENT '更新者',
  `updater_name` varchar(100) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci NULL DEFAULT '' COMMENT '更新者名称',
  `update_time` datetime NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP COMMENT '更新时间',
  `deleted` bit(1) NOT NULL DEFAULT b'0' COMMENT '是否删除',
  `tenant_id` bigint NOT NULL DEFAULT 0 COMMENT '租户编号',
  `process_id` bigint NOT NULL COMMENT '流程定义ID',
  `actor_id` bigint NOT NULL COMMENT '参与者ID',
  `actor_name` varchar(255) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci NOT NULL COMMENT '参与者',
  `actor_type` smallint NOT NULL COMMENT '参与者类型 0，角色 1，部门',
  PRIMARY KEY (`id`) USING BTREE,
  INDEX `idx_procactor_process_id`(`process_id` ASC) USING BTREE
) ENGINE = InnoDB CHARACTER SET = utf8mb4 COLLATE = utf8mb4_general_ci COMMENT = '流程定义参与者' ROW_FORMAT = DYNAMIC;


DROP TABLE IF EXISTS `sy_bpm_process_approval`;
CREATE TABLE `sy_bpm_process_approval`  (
  `id` bigint NOT NULL COMMENT '主键ID',
  `creator` varchar(64) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci NULL DEFAULT '' COMMENT '创建者',
  `creator_name` varchar(100) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci NULL DEFAULT '' COMMENT '创建者名称',
  `create_time` datetime NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '创建时间',
  `updater` varchar(64) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci NULL DEFAULT '' COMMENT '更新者',
  `updater_name` varchar(100) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci NULL DEFAULT '' COMMENT '更新者名称',
  `update_time` datetime NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP COMMENT '更新时间',
  `deleted` bit(1) NOT NULL DEFAULT b'0' COMMENT '是否删除',
  `tenant_id` bigint NOT NULL DEFAULT 0 COMMENT '租户编号',
  `instance_id` bigint NOT NULL COMMENT '流程实例ID',
  `task_id` bigint NULL DEFAULT NULL COMMENT '流程任务ID',
  `task_name` varchar(100) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci NULL DEFAULT NULL COMMENT '任务名称',
  `task_key` varchar(100) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci NULL DEFAULT NULL COMMENT '任务 key 唯一标识',
  `type` smallint NOT NULL COMMENT '审批类型 0，评论 1，提交 2，抄送 3，办理 4，驳回 5，认领 6，转办 7，委派 8，跳转 9，拿回 10，唤醒 11，前加签 12，并加签 13，后加签 14，减签 15，撤销 16，终止 17，超时',
  `content` longtext CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci NULL COMMENT '操作 json 内容',
  `attachments` longtext CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci NULL COMMENT '附件 json 内容',
  PRIMARY KEY (`id`) USING BTREE,
  INDEX `idx_apprv_instance_id`(`instance_id` ASC) USING BTREE,
  INDEX `idx_apprv_task_id`(`task_id` ASC) USING BTREE,
  INDEX `idx_apprv_inst_time`(`instance_id` ASC, `create_time` ASC) USING BTREE
) ENGINE = InnoDB CHARACTER SET = utf8mb4 COLLATE = utf8mb4_general_ci COMMENT = '流程审批记录' ROW_FORMAT = DYNAMIC;


DROP TABLE IF EXISTS `sy_bpm_process_category`;
CREATE TABLE `sy_bpm_process_category`  (
  `id` bigint NOT NULL COMMENT '主键ID',
  `creator` varchar(64) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci NULL DEFAULT '' COMMENT '创建者',
  `creator_name` varchar(100) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci NULL DEFAULT '' COMMENT '创建者名称',
  `create_time` datetime NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '创建时间',
  `updater` varchar(64) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci NULL DEFAULT '' COMMENT '更新者',
  `updater_name` varchar(100) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci NULL DEFAULT '' COMMENT '更新者名称',
  `update_time` datetime NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP COMMENT '更新时间',
  `deleted` bit(1) NOT NULL DEFAULT b'0' COMMENT '是否删除',
  `tenant_id` bigint NOT NULL DEFAULT 0 COMMENT '租户编号',
  `name` varchar(50) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci NOT NULL COMMENT '名称',
  `remark` varchar(255) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci NULL DEFAULT NULL COMMENT '备注',
  `sort` smallint NOT NULL DEFAULT 0 COMMENT '排序',
  `parent_id` bigint NULL DEFAULT NULL COMMENT '父级分类id',
  PRIMARY KEY (`id`) USING BTREE,
  INDEX `idx_proccat_tenant`(`tenant_id` ASC) USING BTREE
) ENGINE = InnoDB CHARACTER SET = utf8mb4 COLLATE = utf8mb4_general_ci COMMENT = '流程分类' ROW_FORMAT = DYNAMIC;


DROP TABLE IF EXISTS `sy_bpm_process_configure`;
CREATE TABLE `sy_bpm_process_configure`  (
  `id` bigint NOT NULL COMMENT '主键ID',
  `creator` varchar(64) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci NULL DEFAULT '' COMMENT '创建者',
  `creator_name` varchar(100) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci NULL DEFAULT '' COMMENT '创建者名称',
  `create_time` datetime NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '创建时间',
  `updater` varchar(64) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci NULL DEFAULT '' COMMENT '更新者',
  `updater_name` varchar(100) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci NULL DEFAULT '' COMMENT '更新者名称',
  `update_time` datetime NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP COMMENT '更新时间',
  `deleted` bit(1) NOT NULL DEFAULT b'0' COMMENT '是否删除',
  `tenant_id` bigint NOT NULL DEFAULT 0 COMMENT '租户编号',
  `process_id` bigint NOT NULL COMMENT '流程定义ID',
  `category_id` bigint NOT NULL COMMENT '流程分类ID',
  `process_setting` longtext CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci NOT NULL COMMENT '流程设置',
  `process_form` longtext CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci NOT NULL COMMENT '流程表单',
  PRIMARY KEY (`id`) USING BTREE,
  INDEX `idx_procconf_process_id`(`process_id` ASC) USING BTREE
) ENGINE = InnoDB CHARACTER SET = utf8mb4 COLLATE = utf8mb4_general_ci COMMENT = '流程定义配置' ROW_FORMAT = DYNAMIC;


DROP TABLE IF EXISTS `sy_bpm_process_form`;
CREATE TABLE `sy_bpm_process_form`  (
  `id` bigint NOT NULL COMMENT '主键ID',
  `creator` varchar(64) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci NULL DEFAULT '' COMMENT '创建者',
  `creator_name` varchar(100) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci NULL DEFAULT '' COMMENT '创建者名称',
  `create_time` datetime NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '创建时间',
  `updater` varchar(64) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci NULL DEFAULT '' COMMENT '更新者',
  `updater_name` varchar(100) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci NULL DEFAULT '' COMMENT '更新者名称',
  `update_time` datetime NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP COMMENT '更新时间',
  `deleted` bit(1) NOT NULL DEFAULT b'0' COMMENT '是否删除',
  `tenant_id` bigint NOT NULL DEFAULT 0 COMMENT '租户编号',
  `instance_id` bigint NOT NULL COMMENT '流程实例ID',
  `content` longtext CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci NOT NULL COMMENT '表单内容',
  PRIMARY KEY (`id`) USING BTREE,
  INDEX `idx_procform_instance_id`(`instance_id` ASC) USING BTREE
) ENGINE = InnoDB CHARACTER SET = utf8mb4 COLLATE = utf8mb4_general_ci COMMENT = '流程定义表单' ROW_FORMAT = DYNAMIC;


DROP TABLE IF EXISTS `sy_bpm_process_permission`;
CREATE TABLE `sy_bpm_process_permission`  (
  `id` bigint NOT NULL COMMENT '主键ID',
  `creator` varchar(64) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci NULL DEFAULT '' COMMENT '创建者',
  `creator_name` varchar(100) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci NULL DEFAULT '' COMMENT '创建者名称',
  `create_time` datetime NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '创建时间',
  `updater` varchar(64) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci NULL DEFAULT '' COMMENT '更新者',
  `updater_name` varchar(100) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci NULL DEFAULT '' COMMENT '更新者名称',
  `update_time` datetime NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP COMMENT '更新时间',
  `deleted` bit(1) NOT NULL DEFAULT b'0' COMMENT '是否删除',
  `tenant_id` bigint NOT NULL DEFAULT 0 COMMENT '租户编号',
  `process_id` bigint NOT NULL COMMENT '流程定义ID',
  `user_id` varchar(200) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci NOT NULL COMMENT '用户ID',
  `user_name` varchar(50) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci NULL DEFAULT NULL COMMENT '用户名',
  `operate_approval` smallint NOT NULL DEFAULT 0 COMMENT '允许编辑/停用/删除审批 0，否 1，是',
  `operate_owner` smallint NOT NULL DEFAULT 0 COMMENT '允许添加/移除审批负责人 0，否 1，是',
  `operate_data` smallint NOT NULL DEFAULT 0 COMMENT '允许审批数据查询与操作 0，否 1，是',
  PRIMARY KEY (`id`) USING BTREE,
  INDEX `idx_perm_process_id`(`process_id` ASC) USING BTREE,
  INDEX `idx_perm_user_id`(`user_id` ASC) USING BTREE,
  INDEX `idx_perm_proc_user`(`process_id` ASC, `user_id` ASC) USING BTREE
) ENGINE = InnoDB CHARACTER SET = utf8mb4 COLLATE = utf8mb4_general_ci COMMENT = '流程定义权限' ROW_FORMAT = DYNAMIC;


DROP TABLE IF EXISTS `sy_bpm_task`;
CREATE TABLE `sy_bpm_task`  (
  `id` bigint NOT NULL COMMENT '主键ID',
  `creator` varchar(64) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci NULL DEFAULT '' COMMENT '创建者',
  `creator_name` varchar(100) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci NULL DEFAULT '' COMMENT '创建者名称',
  `create_time` datetime NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '创建时间',
  `updater` varchar(64) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci NULL DEFAULT '' COMMENT '更新者',
  `updater_name` varchar(100) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci NULL DEFAULT '' COMMENT '更新者名称',
  `update_time` datetime NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP COMMENT '更新时间',
  `deleted` bit(1) NOT NULL DEFAULT b'0' COMMENT '是否删除',
  `tenant_id` bigint NOT NULL DEFAULT 0 COMMENT '租户编号',
  `instance_id` bigint NOT NULL COMMENT '流程实例ID',
  `parent_task_id` bigint NULL DEFAULT NULL COMMENT '父任务ID',
  `task_name` varchar(100) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci NOT NULL COMMENT '任务名称',
  `task_key` varchar(100) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci NOT NULL COMMENT '任务 key 唯一标识',
  `task_type` tinyint(1) NOT NULL COMMENT '任务类型 -1，结束节点 0，主办 1，审批 2，抄送 3，条件审批 4，条件分支 5，调用外部流程任务 6，定时器任务 7，触发器任务 8，并行分支 9，包容分支 10，转办 11，委派 12，委派归还 13，代理人任务 14，代理人归还 15，代理人协办 16，被代理人自己完成 17，拿回任务 18，待撤回历史任务 19，拒绝任务 20，跳转任务 21，驳回跳转 22，路由跳转 23，路由分支 24，驳回重新审批跳转 25，暂存待审 30，自动通过 31，自动拒绝',
  `perform_type` tinyint(1) NULL DEFAULT NULL COMMENT '参与类型 0，发起 1，按顺序依次审批 2，会签 3，或签 4，票签 6，定时器 7，触发器 9，抄送',
  `action_url` varchar(200) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci NULL DEFAULT NULL COMMENT '任务处理的url',
  `variable` longtext CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci NULL COMMENT '变量json',
  `assignor_id` varchar(100) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci NULL DEFAULT NULL COMMENT '委托人ID',
  `assignor` varchar(255) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci NULL DEFAULT NULL COMMENT '委托人',
  `expire_time` datetime NULL DEFAULT NULL COMMENT '任务期望完成时间',
  `remind_time` datetime NULL DEFAULT NULL COMMENT '提醒时间',
  `remind_repeat` smallint NOT NULL DEFAULT 0 COMMENT '提醒次数',
  `viewed` smallint NOT NULL DEFAULT 0 COMMENT '已阅 0，否 1，是',
  PRIMARY KEY (`id`) USING BTREE,
  INDEX `idx_task_instance_id`(`instance_id` ASC) USING BTREE,
  INDEX `idx_task_task_key`(`task_key` ASC) USING BTREE,
  INDEX `idx_task_assignor_id`(`assignor_id` ASC) USING BTREE,
  INDEX `idx_task_expire_time`(`expire_time` ASC) USING BTREE
) ENGINE = InnoDB CHARACTER SET = utf8mb4 COLLATE = utf8mb4_general_ci COMMENT = '任务表' ROW_FORMAT = DYNAMIC;


DROP TABLE IF EXISTS `sy_bpm_task_actor`;
CREATE TABLE `sy_bpm_task_actor`  (
  `id` bigint NOT NULL COMMENT '主键ID',
  `creator` varchar(64) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci NULL DEFAULT '' COMMENT '创建者',
  `creator_name` varchar(100) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci NULL DEFAULT '' COMMENT '创建者名称',
  `create_time` datetime NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '创建时间',
  `updater` varchar(64) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci NULL DEFAULT '' COMMENT '更新者',
  `updater_name` varchar(100) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci NULL DEFAULT '' COMMENT '更新者名称',
  `update_time` datetime NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP COMMENT '更新时间',
  `deleted` bit(1) NOT NULL DEFAULT b'0' COMMENT '是否删除',
  `tenant_id` bigint NOT NULL DEFAULT 0 COMMENT '租户编号',
  `instance_id` bigint NOT NULL COMMENT '流程实例ID',
  `task_id` bigint NOT NULL COMMENT '任务ID',
  `actor_id` varchar(100) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci NOT NULL COMMENT '参与者ID',
  `actor_name` varchar(100) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci NOT NULL COMMENT '参与者名称',
  `actor_type` int NOT NULL COMMENT '参与者类型 0，用户 1，角色 2，部门',
  `weight` int NULL DEFAULT NULL COMMENT '权重，票签任务时，该值为不同处理人员的分量比例，代理任务时，该值为 1 时为代理人，或签任务时，该值为 1 时为或签处理人',
  `agent_id` varchar(100) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci NULL DEFAULT NULL COMMENT '代理人ID',
  `agent_type` int NULL DEFAULT NULL COMMENT '代理人类型 0，代理 1，被代理 2，认领角色 3，认领部门',
  `extend` longtext CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci NULL COMMENT '扩展json',
  `viewed` smallint NOT NULL DEFAULT 0 COMMENT '已阅 0，否 1，是',
  PRIMARY KEY (`id`) USING BTREE,
  INDEX `idx_task_actor_task_id`(`task_id` ASC) USING BTREE,
  INDEX `idx_taskactor_instance_id`(`instance_id` ASC) USING BTREE,
  INDEX `idx_taskactor_actor_id`(`actor_id` ASC) USING BTREE,
  INDEX `idx_taskactor_actor_viewed`(`actor_id` ASC, `viewed` ASC) USING BTREE
) ENGINE = InnoDB CHARACTER SET = utf8mb4 COLLATE = utf8mb4_general_ci COMMENT = '任务参与者表' ROW_FORMAT = DYNAMIC;


DROP TABLE IF EXISTS `sy_bpm_transfer_configure`;
CREATE TABLE `sy_bpm_transfer_configure`  (
  `id` bigint NOT NULL COMMENT '主键 ID',
  `creator` varchar(64) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci NULL DEFAULT '' COMMENT '创建者',
  `creator_name` varchar(100) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci NULL DEFAULT '' COMMENT '创建者名称',
  `create_time` datetime NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '创建时间',
  `updater` varchar(64) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci NULL DEFAULT '' COMMENT '更新者',
  `updater_name` varchar(100) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci NULL DEFAULT '' COMMENT '更新者名称',
  `update_time` datetime NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP COMMENT '更新时间',
  `deleted` bit(1) NOT NULL DEFAULT b'0' COMMENT '是否删除',
  `tenant_id` bigint NOT NULL DEFAULT 0 COMMENT '租户编号',
  `user_id` varchar(200) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci NOT NULL COMMENT '用户ID',
  `begin_time` datetime NOT NULL COMMENT '转办开始时间',
  `end_time` datetime NOT NULL COMMENT '转办结束时间',
  `transfer_id` varchar(200) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci NOT NULL COMMENT '转办人ID',
  `enable` int NULL DEFAULT 1 COMMENT '是否启用（1=启用 0=禁用）',
  `process_scope` varchar(1024) DEFAULT NULL COMMENT '生效流程范围(processKey列表JSON,为空表示全部流程)',
  `transfer_existing` tinyint(1) NOT NULL DEFAULT 0 COMMENT '是否同步转交当前名下在途待办(1=是 0=否)',
  PRIMARY KEY (`id`) USING BTREE,
  INDEX `idx_transf_user_id`(`user_id` ASC) USING BTREE,
  INDEX `idx_transf_user_time`(`user_id` ASC, `begin_time` ASC, `end_time` ASC) USING BTREE
) ENGINE = InnoDB CHARACTER SET = utf8mb4 COLLATE = utf8mb4_0900_ai_ci COMMENT = '流程转办配置' ROW_FORMAT = DYNAMIC;

CREATE TABLE IF NOT EXISTS `sy_bpm_audit_log` (
  `id` bigint NOT NULL COMMENT '主键',
  `tenant_id` bigint NOT NULL DEFAULT 0 COMMENT '租户编号',
  `instance_id` bigint DEFAULT NULL COMMENT '流程实例ID',
  `task_id` bigint DEFAULT NULL COMMENT '关联任务ID',
  `action_type` varchar(64) NOT NULL COMMENT '干预动作类型',
  `operator_id` varchar(64) DEFAULT NULL COMMENT '操作人ID',
  `operator_name` varchar(128) DEFAULT NULL COMMENT '操作人名称',
  `reason` varchar(500) DEFAULT NULL COMMENT '操作原因',
  `before_json` longtext COMMENT '变更前数据快照JSON',
  `after_json` longtext COMMENT '变更后数据快照JSON',
  `creator` varchar(64) DEFAULT '' COMMENT '创建者',
  `creator_name` varchar(64) DEFAULT NULL COMMENT '创建人名称',
  `create_time` datetime NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '创建时间',
  `updater` varchar(64) DEFAULT '' COMMENT '更新者',
  `updater_name` varchar(64) DEFAULT NULL COMMENT '更新人名称',
  `update_time` datetime NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP COMMENT '更新时间',
  `deleted` bit(1) NOT NULL DEFAULT b'0' COMMENT '是否删除',
  PRIMARY KEY (`id`),
  KEY `idx_bpm_audit_log_instance` (`instance_id`),
  KEY `idx_bpm_audit_log_action` (`action_type`, `create_time`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci COMMENT='BPM 运维干预审计日志表';

CREATE TABLE IF NOT EXISTS `sy_bpm_matrix` (
  `id` bigint NOT NULL COMMENT '主键',
  `tenant_id` bigint NOT NULL DEFAULT 0 COMMENT '租户编号',
  `matrix_code` varchar(128) NOT NULL COMMENT '矩阵唯一编码',
  `matrix_name` varchar(255) NOT NULL COMMENT '矩阵名称',
  `dimensions_json` text COMMENT '输入维度定义JSON(如 startDeptId, amount)',
  `outputs_json` text COMMENT '输出结果列定义JSON(如 [{"key":"deptManager","label":"部门经理","type":"user"}])',
  `status` tinyint NOT NULL DEFAULT 0 COMMENT '状态: 0启用 1停用',
  `remark` varchar(500) DEFAULT NULL COMMENT '备注',
  `creator` varchar(64) DEFAULT '' COMMENT '创建者',
  `creator_name` varchar(64) DEFAULT NULL COMMENT '创建人名称',
  `create_time` datetime NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '创建时间',
  `updater` varchar(64) DEFAULT '' COMMENT '更新者',
  `updater_name` varchar(64) DEFAULT NULL COMMENT '更新人名称',
  `update_time` datetime NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP COMMENT '更新时间',
  `deleted` bit(1) NOT NULL DEFAULT b'0' COMMENT '是否删除',
  PRIMARY KEY (`id`),
  KEY `idx_bpm_matrix_code` (`matrix_code`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci COMMENT='BPM 多维审批矩阵表';

CREATE TABLE IF NOT EXISTS `sy_bpm_matrix_row` (
  `id` bigint NOT NULL COMMENT '主键',
  `tenant_id` bigint NOT NULL DEFAULT 0 COMMENT '租户编号',
  `matrix_id` bigint NOT NULL COMMENT '所属矩阵ID',
  `condition_json` text COMMENT '维度匹配条件JSON',
  `actors_json` text COMMENT '命中后审批人ID列表JSON(兼容单结果列)',
  `outputs_json` text COMMENT '多结果列审批人JSON(如 {"deptManager":["1001"]})',
  `priority` int NOT NULL DEFAULT 100 COMMENT '匹配优先级(越小越优先)',
  `creator` varchar(64) DEFAULT '' COMMENT '创建者',
  `creator_name` varchar(64) DEFAULT NULL COMMENT '创建人名称',
  `create_time` datetime NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '创建时间',
  `updater` varchar(64) DEFAULT '' COMMENT '更新者',
  `updater_name` varchar(64) DEFAULT NULL COMMENT '更新人名称',
  `update_time` datetime NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP COMMENT '更新时间',
  `deleted` bit(1) NOT NULL DEFAULT b'0' COMMENT '是否删除',
  PRIMARY KEY (`id`),
  KEY `idx_bpm_matrix_row_mid` (`matrix_id`, `priority`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci COMMENT='BPM 多维审批矩阵规则行表';




SET FOREIGN_KEY_CHECKS = 1;


-- ----------------------------
-- 工作流中心（BPM）租户端菜单初始化（tenant_menu & tenant_package）
-- ----------------------------
INSERT INTO `tenant_menu` (`id`, `name`, `permission`, `type`, `sort`, `parent_id`, `path`, `icon`, `component`, `component_name`, `status`, `visible`, `keep_alive`, `always_show`, `dimension`, `plug_app_sn`, `creator`, `create_time`, `updater`, `update_time`, `deleted`) VALUES
(506910000000001, '工作流中心', '', 1, 50, 0, '/bpm', 'ep:connection', NULL, 'Bpm', 0, b'1', b'1', b'1', 0, NULL, '1', NOW(), '1', NOW(), b'0'),
(506910000000002, '表单管理', 'bpm:form:query', 2, 1, 506910000000001, 'form', 'ep:document', 'bpm/flow/form/index', 'BpmForm', 0, b'1', b'1', b'0', 0, NULL, '1', NOW(), '1', NOW(), b'0'),
(506910000000003, '流程模型', 'bpm:model:query', 2, 2, 506910000000001, 'group', 'ep:share', 'bpm/flow/group/index', 'BpmGroup', 0, b'1', b'1', b'0', 0, NULL, '1', NOW(), '1', NOW(), b'0'),
(506910000000004, '流程设计', 'bpm:model:update', 2, 3, 506910000000001, 'create', 'ep:edit', 'bpm/flow/create/index', 'BpmCreate', 0, b'0', b'0', b'0', 0, NULL, '1', NOW(), '1', NOW(), b'0'),
(506910000000012, '流程办理', '', 2, 4, 506910000000001, 'center', 'ep:tickets', 'bpm/approve/center/index', 'BpmCenter', 0, b'1', b'1', b'1', 0, NULL, '1', NOW(), '1', NOW(), b'0'),
(506910000000010, '流程监控', 'bpm:monitor:query', 2, 9, 506910000000001, 'monitor', 'ep:monitor', 'bpm/flow/processMonitor/index', 'BpmMonitor', 0, b'1', b'1', b'0', 0, NULL, '1', NOW(), '1', NOW(), b'0'),
(506910000000011, '转办配置', 'bpm:transfer:config', 2, 10, 506910000000001, 'transfer-configure', 'ep:switch', 'bpm/flow/transferConfigure/index', 'BpmTransferConfigure', 0, b'1', b'1', b'0', 0, NULL, '1', NOW(), '1', NOW(), b'0');

UPDATE `tenant_package`
SET `menu_ids` = JSON_MERGE_PRESERVE(`menu_ids`, '[506910000000001,506910000000002,506910000000003,506910000000004,506910000000012,506910000000010,506910000000011]')
WHERE NOT JSON_CONTAINS(`menu_ids`, '506910000000001');
