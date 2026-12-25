package com.shengyu.module.bpm.framework.bpm;

import com.shengyu.framework.bpm.common.enums.InstanceEventType;
import com.shengyu.framework.bpm.core.BpmEngine;
import com.shengyu.framework.bpm.core.core.BpmCreator;
import com.shengyu.framework.bpm.core.entity.BpmExtInstance;
import com.shengyu.framework.bpm.core.entity.BpmHisInstance;
import com.shengyu.framework.bpm.core.listener.InstanceListener;
import com.shengyu.framework.bpm.core.model.NodeModel;
import com.shengyu.framework.bpm.core.spring.event.FlowEvent;
import com.shengyu.framework.bpm.core.spring.event.InstanceEvent;
import com.shengyu.framework.common.util.json.JsonUtils;
import com.shengyu.framework.tenant.core.util.TenantUtils;
import lombok.extern.slf4j.Slf4j;
import org.springframework.context.ApplicationEventPublisher;
import org.springframework.stereotype.Component;
import org.springframework.transaction.support.TransactionSynchronization;
import org.springframework.transaction.support.TransactionSynchronizationManager;

import jakarta.annotation.Resource;
import java.util.Objects;
import java.util.concurrent.ExecutorService;
import java.util.concurrent.LinkedBlockingQueue;
import java.util.concurrent.ThreadPoolExecutor;
import java.util.concurrent.TimeUnit;
import java.util.function.Supplier;

/**
 * 流程实例事件监听（事务提交后发布 Spring ApplicationEvent，供业务模块订阅）
 *
 * @author 圣钰科技
 */
@Slf4j
@Component
public class FlowEventInstanceListener implements InstanceListener {

    @Resource
    private ApplicationEventPublisher eventPublisher;
    @Resource
    private BpmEngine bpmEngine;

    private static final ExecutorService EXECUTOR = new ThreadPoolExecutor(
            4, 32, 60L, TimeUnit.SECONDS, new LinkedBlockingQueue<>(1000),
            new ThreadPoolExecutor.CallerRunsPolicy());

    @Override
    public boolean notify(InstanceEventType eventType, Supplier<BpmHisInstance> supplier,
                          NodeModel nodeModel, BpmCreator bpmCreator) {
        try {
            if (TransactionSynchronizationManager.isSynchronizationActive()) {
                TransactionSynchronizationManager.registerSynchronization(new TransactionSynchronization() {
                    @Override
                    public void afterCompletion(int status) {
                        if (status == STATUS_COMMITTED) {
                            EXECUTOR.execute(() -> publishEvent(supplier.get(), eventType, bpmCreator));
                        }
                    }
                });
            } else {
                EXECUTOR.execute(() -> publishEvent(supplier.get(), eventType, bpmCreator));
            }
        } catch (Exception e) {
            log.error("[FlowEventInstanceListener] 注册异步回调失败", e);
            EXECUTOR.execute(() -> publishEvent(supplier.get(), eventType, bpmCreator));
        }
        return true;
    }

    private void publishEvent(BpmHisInstance hisInstance, InstanceEventType eventType, BpmCreator bpmCreator) {
        try {
            if (Objects.isNull(hisInstance)) {
                return;
            }
            Runnable task = () -> {
                BpmHisInstance latestHis = bpmEngine.queryService().getHistInstance(hisInstance.getId());
                BpmExtInstance extInstance = bpmEngine.queryService().getExtInstance(hisInstance.getId());
                InstanceEvent instanceEvent = new InstanceEvent();
                instanceEvent.setEventType(eventType);
                instanceEvent.setBpmInstance(latestHis != null ? latestHis : hisInstance);
                instanceEvent.setBpmCreator(bpmCreator);
                log.debug("[FlowEventInstanceListener] 发布实例事件: {}", JsonUtils.toJsonString(instanceEvent));
                eventPublisher.publishEvent(instanceEvent);

                FlowEvent flowEvent = new FlowEvent();
                BpmHisInstance targetHis = latestHis != null ? latestHis : hisInstance;
                flowEvent.setInstanceId(targetHis.getId());
                flowEvent.setBusinessKey(targetHis.getBusinessKey());
                if (Objects.nonNull(extInstance)) {
                    flowEvent.setBusinessId(extInstance.getBusinessId());
                    flowEvent.setBusinessAppId(extInstance.getBusinessAppId());
                }
                flowEvent.setType(eventType.name());
                eventPublisher.publishEvent(flowEvent);
            };
            if (hisInstance.getTenantId() != null) {
                TenantUtils.execute(hisInstance.getTenantId(), task);
            } else {
                task.run();
            }
        } catch (Exception e) {
            log.error("[FlowEventInstanceListener] 发布实例事件异常", e);
        }
    }
}
