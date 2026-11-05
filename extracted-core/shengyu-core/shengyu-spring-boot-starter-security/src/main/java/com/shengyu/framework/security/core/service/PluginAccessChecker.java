package com.shengyu.framework.security.core.service;

/**
 * 插件访问校验端口。
 */
public interface PluginAccessChecker {

    boolean hasAllPlugApps(Long userId, String... plugAppSns);

}
