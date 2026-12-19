-- W9 可观测性升级脚本（OBS-03 审计模型补 hook_type / trace_id，触发器日志补 trace_id）
-- 适用于已初始化过旧版本库的环境；全新初始化直接执行 shengyu-saas.sql / shengyu-bpm.sql 即可（建表语句已含新列）。
-- 注意：MySQL 8.0 不支持 ADD COLUMN IF NOT EXISTS，若列已存在请忽略对应重复列错误。

ALTER TABLE `sy_bpm_audit_log`
  ADD COLUMN `hook_type` varchar(32) DEFAULT 'OPERATION' COMMENT '触发来源: OPERATION-运维干预 TIMEOUT_AUTO-超时自动处理 HOOK-钩子/处理器 ALERT-监控告警' AFTER `after_json`,
  ADD COLUMN `trace_id` varchar(128) DEFAULT NULL COMMENT '链路追踪ID（串联实例/任务/触发器/审计）' AFTER `hook_type`,
  ADD KEY `idx_bpm_audit_log_trace` (`trace_id`);

ALTER TABLE `sy_bpm_trigger_log`
  ADD COLUMN `trace_id` varchar(128) DEFAULT NULL COMMENT '链路追踪ID（串联实例/任务/触发器/审计）' AFTER `idempotent_key`,
  ADD KEY `idx_bpm_trigger_log_trace` (`trace_id`);
