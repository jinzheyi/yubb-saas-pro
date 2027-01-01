package com.shengyu.module.bpm.dal.dataobject;

import com.baomidou.mybatisplus.annotation.IdType;
import com.baomidou.mybatisplus.annotation.TableId;
import com.baomidou.mybatisplus.annotation.TableName;
import lombok.Data;

import java.time.LocalDateTime;

/**
 * SyBpm 事务性 Outbox 事件表实体（对应 sy_bpm_outbox_event）。
 *
 * @author 圣钰科技
 */
@Data
@TableName("sy_bpm_outbox_event")
public class SyBpmOutboxEventDO {

    @TableId(value = "event_id", type = IdType.INPUT)
    private String eventId;

    private Long tenantId;
    private Long instanceId;
    private Long taskId;
    private String eventType;
    private String idempotentKey;
    private String payloadJson;
    /** 0=PENDING 1=DELIVERED 2=RETRY_WAITING 3=DEAD_LETTER */
    private Integer status;
    private Integer retryCount;
    private String lastError;
    private LocalDateTime nextRetryTime;
    private LocalDateTime occurredAt;
    private LocalDateTime deliveredAt;
    private LocalDateTime createTime;
}
