package com.shengyu.module.system.dal.dataobject.im;

import com.baomidou.mybatisplus.annotation.KeySequence;
import com.baomidou.mybatisplus.annotation.TableId;
import com.baomidou.mybatisplus.annotation.TableName;
import com.shengyu.framework.tenant.core.db.TenantBaseDO;
import lombok.Data;
import lombok.EqualsAndHashCode;

/**
 * IM 租户数据同步纪元 DO
 *
 * 归属租户业务数据面：每个租户业务库各自维护本库的 data_epoch。
 * 一旦发生清库、独立库重建或回档，本表为空或纪元改变，客户端据此自动触发全量重置。
 *
 * @author 圣钰科技
 */
@TableName("im_sync_metadata")
@KeySequence("im_sync_metadata_seq")
@Data
@EqualsAndHashCode(callSuper = true)
public class ImSyncMetadataDO extends TenantBaseDO {

    @TableId
    private Long id;

    /**
     * 数据纪元标识（UUID / 时间戳）
     */
    private String dataEpoch;

    /**
     * 最近一次纪元变更原因
     */
    private String resetReason;

}
