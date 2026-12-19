package com.shengyu.module.bpm.framework.bpm;

import lombok.Data;
import org.springframework.boot.context.properties.ConfigurationProperties;
import org.springframework.stereotype.Component;

import java.util.ArrayList;
import java.util.List;

/**
 * BPM 流程监控告警配置：
 * <pre>
 * shengyu:
 *   bpm:
 *     monitor:
 *       alert:
 *         enabled: true
 *         receiver-user-ids: [1, 2]
 *         overdue-threshold: 1
 *         trigger-error-threshold: 5
 *         dead-letter-threshold: 1
 *         interval-minutes: 30
 *         template-code: bpm-monitor-alert
 * </pre>
 * 默认关闭，不影响既有部署；开启后由 {@link com.shengyu.module.bpm.job.BpmMonitorAlertJob} 周期扫描并发送站内信。
 */
@Data
@Component
@ConfigurationProperties(prefix = "shengyu.bpm.monitor.alert")
public class BpmMonitorAlertProperties {

    /**
     * 是否开启监控告警（默认 false）
     */
    private boolean enabled = false;

    /**
     * 告警接收人（Admin 用户编号列表）
     */
    private List<Long> receiverUserIds = new ArrayList<>();

    /**
     * 在途逾期实例数告警阈值（>= 阈值触发，默认 1）
     */
    private int overdueThreshold = 1;

    /**
     * 触发器异常实例数告警阈值（>= 阈值触发，默认 5）
     */
    private int triggerErrorThreshold = 5;

    /**
     * 触发器死信（彻底失败）数告警阈值（>= 阈值触发，默认 1）
     */
    private int deadLetterThreshold = 1;

    /**
     * 告警最小间隔（分钟，避免重复轰炸，默认 30）
     */
    private int intervalMinutes = 30;

    /**
     * 站内信模板编码（需在消息模板中配置，模板参数：alertTitle / alertContent / alertTime）
     */
    private String templateCode = "bpm-monitor-alert";
}
