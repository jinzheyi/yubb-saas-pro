-- =====================================================================
-- 多租户高频核心业务表性能联合索引优化脚本（MySQL 8 / PostgreSQL / DM8 通用索引设计）
-- 原则：以 tenant_id 为前导列，兼顾共享池与独立库的索引下推与覆盖扫描，
--      消除鉴权、部门树、日志分页及 BPM 任务查询的全表扫描。
-- =====================================================================

ALTER TABLE system_dept        ADD INDEX idx_tenant_parent_deleted (tenant_id, parent_id, deleted);
ALTER TABLE system_role        ADD INDEX idx_tenant_deleted_status (tenant_id, deleted, status);
ALTER TABLE system_post        ADD INDEX idx_tenant_deleted_status (tenant_id, deleted, status);
ALTER TABLE system_role_menu   ADD INDEX idx_tenant_role_deleted (tenant_id, role_id, deleted);
ALTER TABLE system_user_role   ADD INDEX idx_tenant_user_deleted (tenant_id, user_id, deleted);
ALTER TABLE system_user_dept   ADD INDEX idx_tenant_user_deleted (tenant_id, user_id, deleted),
                               ADD INDEX idx_tenant_dept_deleted (tenant_id, dept_id, deleted);
ALTER TABLE system_user_post   ADD INDEX idx_tenant_user_deleted (tenant_id, user_id, deleted);
ALTER TABLE system_login_log   ADD INDEX idx_tenant_create_time (tenant_id, create_time);
ALTER TABLE system_operate_log ADD INDEX idx_tenant_create_time (tenant_id, create_time);
ALTER TABLE sy_bpm_task        ADD INDEX idx_tenant_instance_deleted (tenant_id, instance_id, deleted);
ALTER TABLE sy_bpm_his_task    ADD INDEX idx_tenant_instance_deleted (tenant_id, instance_id, deleted);
