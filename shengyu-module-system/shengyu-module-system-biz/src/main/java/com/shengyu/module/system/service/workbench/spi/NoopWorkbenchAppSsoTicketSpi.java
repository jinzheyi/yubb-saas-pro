package com.shengyu.module.system.service.workbench.spi;

import org.springframework.boot.autoconfigure.condition.ConditionalOnMissingBean;
import org.springframework.stereotype.Component;

/**
 * 默认空实现：首期不处理 H5 自建免登业务，后期接入 OAuth2 免登时直接注册业务 Bean 覆盖即可。
 *
 * @author 圣钰科技
 */
@Component
@ConditionalOnMissingBean(WorkbenchAppSsoTicketSpi.class)
public class NoopWorkbenchAppSsoTicketSpi implements WorkbenchAppSsoTicketSpi {

    @Override
    public String issueOneTimeAuthCode(Long tenantId, Long userId, String appCode) {
        throw new UnsupportedOperationException("H5 微应用免登能力尚未启用（扩展骨架预留）");
    }

}
