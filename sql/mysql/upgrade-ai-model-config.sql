-- ----------------------------
-- AI 模型配置（外接大模型，OpenAI 兼容接口）
-- 入口：系统管理 - AI 模型配置（独立于流程引擎）
-- 供流程 AI 审单等能力通过 AiModelApi 调用
-- ----------------------------
CREATE TABLE IF NOT EXISTS `sy_ai_model_config` (
  `id` bigint NOT NULL AUTO_INCREMENT COMMENT '主键',
  `tenant_id` bigint NOT NULL DEFAULT 0 COMMENT '租户编号',
  `name` varchar(100) NOT NULL COMMENT '配置名称',
  `provider` varchar(50) NOT NULL DEFAULT 'openai_compatible' COMMENT '提供方标识',
  `base_url` varchar(500) NOT NULL COMMENT '接口地址（如 https://api.deepseek.com/v1）',
  `api_key` varchar(500) DEFAULT '' COMMENT 'API Key（敏感，响应脱敏）',
  `model` varchar(100) NOT NULL COMMENT '模型名称',
  `temperature` decimal(4,2) DEFAULT 0.20 COMMENT '采样温度 0~2',
  `max_tokens` int DEFAULT 1024 COMMENT '最大输出 token',
  `timeout_seconds` int DEFAULT 30 COMMENT '超时时间（秒）',
  `enabled` bit(1) NOT NULL DEFAULT b'1' COMMENT '是否启用',
  `system_prompt` varchar(4000) DEFAULT NULL COMMENT '自定义系统提示词',
  `remark` varchar(500) DEFAULT NULL COMMENT '备注',
  `creator` varchar(64) DEFAULT '' COMMENT '创建者',
  `create_time` datetime NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '创建时间',
  `updater` varchar(64) DEFAULT '' COMMENT '更新者',
  `update_time` datetime NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP COMMENT '更新时间',
  `deleted` bit(1) NOT NULL DEFAULT b'0' COMMENT '是否删除',
  PRIMARY KEY (`id`),
  KEY `idx_ai_model_config_tenant_enabled` (`tenant_id`, `enabled`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci COMMENT='AI 模型配置表（外接大模型）';

-- 系统管理 - AI 模型配置菜单（如租户不可见，请在角色管理/租户套餐中授权）
INSERT INTO `platform_menu` (`id`, `name`, `permission`, `type`, `sort`, `parent_id`, `path`, `icon`, `component`, `component_name`, `status`, `visible`, `keep_alive`, `always_show`, `creator`, `create_time`, `updater`, `update_time`, `deleted`) VALUES
(2600, 'AI 模型配置', 'system:ai-model-config:query', 2, 20, 1, 'ai-model-config', 'setting', 'system/aiModelConfig/index', 'SystemAiModelConfig', 0, 0x01, 0x01, 0x01, 'admin', '2026-12-18 18:00:00', '1', '2026-12-18 18:00:00', 0x00),
(2601, 'AI 模型配置更新', 'system:ai-model-config:update', 3, 1, 2600, '', '', '', '', 0, 0x01, 0x01, 0x01, 'admin', '2026-12-18 18:00:00', '1', '2026-12-18 18:00:00', 0x00)
ON DUPLICATE KEY UPDATE `name` = VALUES(`name`), `permission` = VALUES(`permission`), `component` = VALUES(`component`);
