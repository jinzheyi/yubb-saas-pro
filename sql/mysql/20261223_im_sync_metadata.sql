-- IM 租户数据同步纪元表（归属租户业务数据面，独立库初始化自动创建）
-- 清库、独立库重建、回迁或运维轮换纪元后，data_epoch 自动变化，触发客户端自动清理旧缓存并全量重建同步
CREATE TABLE IF NOT EXISTS im_sync_metadata (
    id BIGINT NOT NULL AUTO_INCREMENT COMMENT '主键编号',
    tenant_id BIGINT NOT NULL DEFAULT 0 COMMENT '租户编号',
    data_epoch VARCHAR(64) NOT NULL COMMENT '租户数据纪元标识',
    reset_reason VARCHAR(128) DEFAULT NULL COMMENT '最近一次纪元变更原因',
    creator VARCHAR(64) DEFAULT '' COMMENT '创建者',
    create_time DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '创建时间',
    updater VARCHAR(64) DEFAULT '' COMMENT '更新者',
    update_time DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP COMMENT '更新时间',
    deleted BIT(1) NOT NULL DEFAULT b'0' COMMENT '是否删除',
    PRIMARY KEY (id),
    UNIQUE KEY uk_im_sync_metadata_tenant (tenant_id)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci COMMENT='IM 租户数据同步纪元表';
