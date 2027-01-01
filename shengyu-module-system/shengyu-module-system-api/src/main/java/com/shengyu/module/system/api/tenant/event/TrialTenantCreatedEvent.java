package com.shengyu.module.system.api.tenant.event;

import lombok.Getter;
import org.springframework.context.ApplicationEvent;

/**
 * 试用企业自助创建成功事件
 *
 * @author 圣钰科技
 */
@Getter
public class TrialTenantCreatedEvent extends ApplicationEvent {

    private final Long tenantId;
    private final Long ownerSaasUserId;

    public TrialTenantCreatedEvent(Object source, Long tenantId, Long ownerSaasUserId) {
        super(source);
        this.tenantId = tenantId;
        this.ownerSaasUserId = ownerSaasUserId;
    }

}
