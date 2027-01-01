package com.shengyu.module.bpm.framework.bpm.kernel;

import com.shengyu.framework.bpm.kernel.SyBpmOutboxDispatcher;
import com.shengyu.framework.bpm.kernel.SyBpmOutboxEvent;
import lombok.extern.slf4j.Slf4j;
import org.springframework.stereotype.Component;

/**
 * SyBpm 内核 Outbox 事件业务消费者（Stage C）。
 *
 * <p>消费 {@code sy_bpm_outbox_event} 中由事务性 Outbox 写入的内核生命周期事件，
 * 保证与核心流程状态推进的最终一致性。</p>
 *
 * @author 圣钰科技
 */
@Slf4j
@Component
public class SyBpmKernelOutboxEventHandler implements SyBpmOutboxDispatcher.EventHandler {

    @Override
    public void handle(SyBpmOutboxEvent event) {
        if (event == null) {
            return;
        }
        log.debug("[SyBpmKernelOutbox] 消费内核事件 eventId={}, tenantId={}, instanceId={}, type={}, idemKey={}",
                event.getEventId(), event.getTenantId(), event.getInstanceId(),
                event.getEventType(), event.getIdempotentKey());
    }
}
