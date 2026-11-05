package com.shengyu.module.system.framework.security;

import com.shengyu.framework.security.core.service.PluginAccessChecker;
import com.shengyu.module.system.api.plug.PlugTenantApi;
import lombok.RequiredArgsConstructor;
import org.springframework.stereotype.Component;

/**
 * system 模块对插件访问校验端口的适配器。
 */
@Component
@RequiredArgsConstructor
public class SystemPluginAccessChecker implements PluginAccessChecker {

    private final PlugTenantApi plugTenantApi;

    @Override
    public boolean hasAllPlugApps(Long userId, String... plugAppSns) {
        return plugTenantApi.hasAllPlugApp(userId, plugAppSns);
    }

}
