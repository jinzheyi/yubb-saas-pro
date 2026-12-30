SET NAMES utf8mb4;

-- =============================================================================
-- 02. BPM 演示站虚构组织架构、演示账号、岗位与预置电子签章（幂等可执行）
-- 演示租户: 2038793695253614593
-- 统一演示密码: 123456 (BCrypt: $2a$04$LjMy/ZQjcFeGocK0aiemL.9OemQhLsmGURLrN.vAjigrRCcYDfeda)
-- 账号列表:
--   1) linfeng@xingchen-demo.top  (林峰 - 产品研发部 / 高级研发工程师 - 申请人)
--   2) chenming@xingchen-demo.top (陈明 - 产品研发部 / 部门负责人)
--   3) zhouya@xingchen-demo.top   (周雅 - 人力资源部 / 人事专员)
--   4) zhaokai@xingchen-demo.top  (赵凯 - 公司管理层 / 分管副总裁 - 预置电子签章)
--   5) liwei@xingchen-demo.top    (李伟 - 公司管理层 / 总经理 - 预置电子签章)
--   6) wangtao@xingchen-demo.top  (王涛 - 集团管理层 / 集团总裁 - 抄送/高层审批)
-- =============================================================================

-- 1. 演示部门
INSERT INTO `system_dept` (`id`, `name`, `parent_id`, `sort`, `leader_user_id`, `phone`, `email`, `status`, `creator`, `updater`, `deleted`, `tenant_id`)
VALUES
  (91000101, '产品研发部', 0, 1, 93000102, '13800000102', 'dev@xingchen-demo.top', 0, '1', '1', b'0', 2038793695253614593),
  (91000102, '人力资源部', 0, 2, 93000103, '13800000103', 'hr@xingchen-demo.top', 0, '1', '1', b'0', 2038793695253614593),
  (91000103, '公司管理层', 0, 3, 93000105, '13800000105', 'mgmt@xingchen-demo.top', 0, '1', '1', b'0', 2038793695253614593),
  (91000104, '集团管理层', 0, 4, 93000106, '13800000106', 'group@xingchen-demo.top', 0, '1', '1', b'0', 2038793695253614593)
ON DUPLICATE KEY UPDATE
  `name` = VALUES(`name`),
  `leader_user_id` = VALUES(`leader_user_id`),
  `status` = 0,
  `deleted` = b'0';

-- 2. 演示岗位
INSERT INTO `system_post` (`id`, `code`, `name`, `sort`, `status`, `remark`, `creator`, `updater`, `deleted`, `tenant_id`)
VALUES
  (92000101, 'demo_senior_dev', '高级研发工程师', 1, 0, '演示岗位', '1', '1', b'0', 2038793695253614593),
  (92000102, 'demo_dept_mgr', '部门负责人', 2, 0, '演示岗位', '1', '1', b'0', 2038793695253614593),
  (92000103, 'demo_hr_spec', '人事专员', 3, 0, '演示岗位', '1', '1', b'0', 2038793695253614593),
  (92000104, 'demo_vp', '分管副总裁', 4, 0, '演示岗位', '1', '1', b'0', 2038793695253614593),
  (92000105, 'demo_gm', '总经理', 5, 0, '演示岗位', '1', '1', b'0', 2038793695253614593),
  (92000106, 'demo_group_ceo', '集团总裁', 6, 0, '演示岗位', '1', '1', b'0', 2038793695253614593)
ON DUPLICATE KEY UPDATE
  `name` = VALUES(`name`),
  `status` = 0,
  `deleted` = b'0';

-- 3. 演示 SaaS 主账号 (system_saas_user)
INSERT INTO `system_saas_user` (`id`, `username`, `password`, `open_id`, `default_tenant`, `mobile`, `sex`, `creator`, `updater`, `deleted`)
VALUES
  (94000101, 'linfeng@xingchen-demo.top',  '$2a$04$LjMy/ZQjcFeGocK0aiemL.9OemQhLsmGURLrN.vAjigrRCcYDfeda', 'demo_open_linfeng',  2038793695253614593, '13800000101', 1, '1', '1', b'0'),
  (94000102, 'chenming@xingchen-demo.top', '$2a$04$LjMy/ZQjcFeGocK0aiemL.9OemQhLsmGURLrN.vAjigrRCcYDfeda', 'demo_open_chenming', 2038793695253614593, '13800000102', 1, '1', '1', b'0'),
  (94000103, 'zhouya@xingchen-demo.top',   '$2a$04$LjMy/ZQjcFeGocK0aiemL.9OemQhLsmGURLrN.vAjigrRCcYDfeda', 'demo_open_zhouya',   2038793695253614593, '13800000103', 2, '1', '1', b'0'),
  (94000104, 'zhaokai@xingchen-demo.top',  '$2a$04$LjMy/ZQjcFeGocK0aiemL.9OemQhLsmGURLrN.vAjigrRCcYDfeda', 'demo_open_zhaokai',  2038793695253614593, '13800000104', 1, '1', '1', b'0'),
  (94000105, 'liwei@xingchen-demo.top',    '$2a$04$LjMy/ZQjcFeGocK0aiemL.9OemQhLsmGURLrN.vAjigrRCcYDfeda', 'demo_open_liwei',    2038793695253614593, '13800000105', 1, '1', '1', b'0'),
  (94000106, 'wangtao@xingchen-demo.top',  '$2a$04$LjMy/ZQjcFeGocK0aiemL.9OemQhLsmGURLrN.vAjigrRCcYDfeda', 'demo_open_wangtao',  2038793695253614593, '13800000106', 1, '1', '1', b'0')
ON DUPLICATE KEY UPDATE
  `password` = VALUES(`password`),
  `default_tenant` = VALUES(`default_tenant`),
  `deleted` = b'0';

-- 4. 演示租户用户 (system_users)
INSERT INTO `system_users` (`id`, `saas_user_id`, `nickname`, `remark`, `dept_id`, `avatar`, `status`, `open_account`, `creator`, `updater`, `deleted`, `tenant_id`)
VALUES
  (93000101, 94000101, '林峰', '演示申请人',   91000101, '', 0, 'demo_open_linfeng',  '1', '1', b'0', 2038793695253614593),
  (93000102, 94000102, '陈明', '演示部门主管', 91000101, '', 0, 'demo_open_chenming', '1', '1', b'0', 2038793695253614593),
  (93000103, 94000103, '周雅', '演示人事专员', 91000102, '', 0, 'demo_open_zhouya',   '1', '1', b'0', 2038793695253614593),
  (93000104, 94000104, '赵凯', '演示分管领导', 91000103, '', 0, 'demo_open_zhaokai',  '1', '1', b'0', 2038793695253614593),
  (93000105, 94000105, '李伟', '演示公司领导', 91000103, '', 0, 'demo_open_liwei',    '1', '1', b'0', 2038793695253614593),
  (93000106, 94000106, '王涛', '演示抄送/高层', 91000104, '', 0, 'demo_open_wangtao',  '1', '1', b'0', 2038793695253614593)
ON DUPLICATE KEY UPDATE
  `nickname` = VALUES(`nickname`),
  `dept_id` = VALUES(`dept_id`),
  `status` = 0,
  `deleted` = b'0';

-- 5. 演示用户-岗位绑定 (system_user_post)
INSERT INTO `system_user_post` (`id`, `user_id`, `post_id`, `creator`, `updater`, `deleted`, `tenant_id`)
VALUES
  (95000101, 93000101, 92000101, '1', '1', b'0', 2038793695253614593),
  (95000102, 93000102, 92000102, '1', '1', b'0', 2038793695253614593),
  (95000103, 93000103, 92000103, '1', '1', b'0', 2038793695253614593),
  (95000104, 93000104, 92000104, '1', '1', b'0', 2038793695253614593),
  (95000105, 93000105, 92000105, '1', '1', b'0', 2038793695253614593),
  (95000106, 93000106, 92000106, '1', '1', b'0', 2038793695253614593)
ON DUPLICATE KEY UPDATE
  `post_id` = VALUES(`post_id`),
  `deleted` = b'0';

-- 6. 演示用户角色绑定（复用租户现有角色，保障所有演示账号均可正常进入审批中心）
INSERT IGNORE INTO `system_user_role` (`id`, `user_id`, `role_id`, `creator`, `updater`, `deleted`, `tenant_id`)
SELECT 96000100 + u.idx, u.uid, r.id, '1', '1', b'0', 2038793695253614593
FROM (
  SELECT 1 AS idx, 93000101 AS uid UNION ALL
  SELECT 2, 93000102 UNION ALL
  SELECT 3, 93000103 UNION ALL
  SELECT 4, 93000104 UNION ALL
  SELECT 5, 93000105 UNION ALL
  SELECT 6, 93000106
) u
JOIN (
  SELECT id FROM `system_role` WHERE `tenant_id` = 2038793695253614593 AND `deleted` = b'0' ORDER BY `id` ASC LIMIT 1
) r;

-- 7. 演示员工假期余额（2026 年年休假额度）
INSERT INTO `system_user_leave_balance` (`id`, `tenant_id`, `user_id`, `leave_year`, `leave_type`, `total_days`, `used_days`, `frozen_days`, `creator`, `updater`, `deleted`)
VALUES
  (97000101, 2038793695253614593, 93000101, 2026, 'annual', 10.00, 2.00, 0.00, '1', '1', b'0'),
  (97000102, 2038793695253614593, 93000101, 2026, 'parental', 10.00, 1.00, 0.00, '1', '1', b'0')
ON DUPLICATE KEY UPDATE
  `total_days` = VALUES(`total_days`),
  `used_days` = VALUES(`used_days`),
  `frozen_days` = VALUES(`frozen_days`),
  `deleted` = b'0';

-- 8. 预置领导透明底手写风格电子签章（SVG DataURI，免外部 OSS 依赖开箱即显）
INSERT INTO `sy_bpm_user_signature` (`id`, `tenant_id`, `user_id`, `name`, `sign_type`, `image_url`, `is_default`, `status`, `creator`, `creator_name`, `updater`, `updater_name`, `deleted`)
VALUES
  (98000104, 2038793695253614593, 93000104, '赵凯手写签名', 1, 'data:image/svg+xml;utf8,%3Csvg%20xmlns%3D%22http%3A%2F%2Fwww.w3.org%2F2000%2Fsvg%22%20width%3D%22180%22%20height%3D%2264%22%20viewBox%3D%220%200%20180%2064%22%3E%3Ctext%20x%3D%2224%22%20y%3D%2244%22%20font-family%3D%22KaiTi%2C%20STKaiti%2C%20cursive%2C%20serif%22%20font-size%3D%2234%22%20font-style%3D%22italic%22%20fill%3D%22%231e293b%22%20transform%3D%22rotate(-3%2090%2032)%22%3E%E8%B5%B5%E5%87%AF%3C%2Ftext%3E%3Cpath%20d%3D%22M20%2052%20Q85%2045%20145%2050%22%20stroke%3D%22%231e293b%22%20stroke-width%3D%221.8%22%20fill%3D%22none%22%20stroke-linecap%3D%22round%22%2F%3E%3C%2Fsvg%3E', b'1', 0, '1', '系统初始化', '1', '系统初始化', b'0'),
  (98000105, 2038793695253614593, 93000105, '李伟手写签名', 1, 'data:image/svg+xml;utf8,%3Csvg%20xmlns%3D%22http%3A%2F%2Fwww.w3.org%2F2000%2Fsvg%22%20width%3D%22180%22%20height%3D%2264%22%20viewBox%3D%220%200%20180%2064%22%3E%3Ctext%20x%3D%2226%22%20y%3D%2244%22%20font-family%3D%22KaiTi%2C%20STKaiti%2C%20cursive%2C%20serif%22%20font-size%3D%2234%22%20font-style%3D%22italic%22%20fill%3D%22%231e293b%22%20transform%3D%22rotate(-2%2090%2032)%22%3E%E6%9D%8E%E4%BC%9F%3C%2Ftext%3E%3Cpath%20d%3D%22M22%2051%20Q90%2046%20148%2049%22%20stroke%3D%22%231e293b%22%20stroke-width%3D%221.8%22%20fill%3D%22none%22%20stroke-linecap%3D%22round%22%2F%3E%3C%2Fsvg%3E', b'1', 0, '1', '系统初始化', '1', '系统初始化', b'0')
ON DUPLICATE KEY UPDATE
  `image_url` = VALUES(`image_url`),
  `is_default` = b'1',
  `status` = 0,
  `deleted` = b'0';
