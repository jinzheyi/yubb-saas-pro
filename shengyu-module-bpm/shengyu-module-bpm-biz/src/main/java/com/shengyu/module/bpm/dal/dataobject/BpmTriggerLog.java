package com.shengyu.module.bpm.dal.dataobject;

import com.baomidou.mybatisplus.annotation.TableName;
import com.shengyu.framework.bpm.core.entity.BpmBaseDO;
import lombok.Data;
import lombok.EqualsAndHashCode;

import java.util.Date;

/**
 * BPM 触发器执行审计日志
 */
@Data
@EqualsAndHashCode(callSuper = true)
@TableName("sy_bpm_trigger_log")
public class BpmTriggerLog extends BpmBaseDO {

    /**
     * 流程实例 ID
     */
    private Long instanceId;

    /**
     * 触发器任务 ID
     */
    private Long taskId;

    /**
     * 节点标识
     */
    private String nodeKey;

    /**
     * 节点名称
     */
    private String nodeName;

    /**
     * 动作编码（http_webhook / system_log / 自定义 Bean 等）
     */
    private String actionCode;

    /**
     * 请求地址
     */
    private String requestUrl;

    /**
     * 请求参数
     */
    private String requestBody;

    /**
     * 响应状态
     */
    private String responseStatus;

    /**
     * 响应体
     */
    private String responseBody;

    /**
     * 执行状态：0-执行中 1-成功 2-失败待重试 3-彻底失败
     */
    private Integer execStatus;

    /**
     * 已重试次数
     */
    private Integer retryCount;

    /**
     * 下次自动重试时间
     */
    private Date nextRetryTime;

    /**
     * 异常信息摘要
     */
    private String errorMsg;

    /**
     * 执行耗时（毫秒）
     */
    private Integer durationMs;

    /**
     * 触发器节点配置快照（用于补偿重试）
     */
    private String triggerConfigJson;

    /**
     * 解析后的参数快照（用于补偿重试）
     */
    private String resolvedParamsJson;

    /**
     * 幂等键：instanceId:nodeKey:taskId，保证同一节点任务只执行一次外部动作
     */
    private String idempotentKey;

    /**
     * 链路追踪 ID，用于串联实例/任务/触发器/审计
     */
    private String traceId;
}
