package com.shengyu.module.bpm.framework.bpm.trigger;

import com.shengyu.framework.bpm.core.hook.BpmTriggerActionHandler;

import cn.hutool.core.text.CharSequenceUtil;
import com.shengyu.framework.bpm.core.core.Execution;
import com.shengyu.framework.bpm.core.model.NodeModel;
import com.shengyu.framework.common.exception.ServiceException;
import com.shengyu.framework.common.util.json.JsonUtils;
import com.shengyu.framework.bpm.core.datasource.BpmActionSecurity;
import lombok.extern.slf4j.Slf4j;
import org.springframework.beans.factory.annotation.Value;
import org.springframework.context.ApplicationContext;
import org.springframework.stereotype.Component;
import org.springframework.util.ReflectionUtils;

import jakarta.annotation.Resource;
import java.lang.reflect.Method;
import java.util.HashMap;
import java.util.Map;

/**
 * Spring Bean 内部服务调用动作处理器（免走 HTTP 回环，共享租户与事务上下文）
 */
@Slf4j
@Component
public class SpringBeanTriggerAction implements BpmTriggerActionHandler {

    @Resource
    private ApplicationContext applicationContext;

    /**
     * 允许被反射调用的 Bean 白名单（逗号分隔）；为空时仅允许 @BpmAction 标注方法或 BpmAction#execute
     */
    @Value("${shengyu.bpm.security.bean-whitelist:}")
    private String beanWhitelist;

    @Override
    public String getActionCode() {
        return "spring_bean";
    }

    @Override
    public String getActionName() {
        return "Spring Bean 内部服务";
    }

    @Override
    public String getDescription() {
        return "直接调用系统内部 Spring Bean 方法（配置 beanName 与 methodName），共享多租户与事务上下文";
    }

    @Override
    public void execute(NodeModel nodeModel, Execution execution, Map<String, Object> triggerConfig, Map<String, Object> resolvedParams) {
        executeWithAudit(nodeModel, execution, triggerConfig, resolvedParams);
    }

    @Override
    public Map<String, String> executeWithAudit(NodeModel nodeModel, Execution execution,
                                                Map<String, Object> triggerConfig, Map<String, Object> resolvedParams) {
        String beanName = triggerConfig != null && triggerConfig.get("beanName") != null
                ? String.valueOf(triggerConfig.get("beanName")).trim()
                : "";
        String methodName = triggerConfig != null && triggerConfig.get("methodName") != null
                ? String.valueOf(triggerConfig.get("methodName")).trim()
                : "";
        if (CharSequenceUtil.isBlank(beanName) || CharSequenceUtil.isBlank(methodName)) {
            throw new IllegalArgumentException("spring_bean 动作必须配置 beanName 与 methodName");
        }
        Object bean;
        try {
            bean = applicationContext.getBean(beanName);
        } catch (Exception e) {
            throw new IllegalStateException("未找到 Bean: " + beanName);
        }
        Method mapMethod = ReflectionUtils.findMethod(bean.getClass(), methodName, Map.class);
        Method noArgMethod = mapMethod == null ? ReflectionUtils.findMethod(bean.getClass(), methodName) : null;
        Method target = mapMethod != null ? mapMethod : noArgMethod;
        if (target == null) {
            throw new IllegalStateException("未找到匹配方法: " + beanName + "#" + methodName);
        }
        if (!BpmActionSecurity.isAllowed(beanName, bean, target, beanWhitelist)) {
            throw new ServiceException(403, BpmActionSecurity.denyMessage(beanName, methodName));
        }
        Object result = mapMethod != null
                ? ReflectionUtils.invokeMethod(mapMethod, bean, resolvedParams)
                : ReflectionUtils.invokeMethod(noArgMethod, bean);
        Map<String, String> audit = new HashMap<>(4);
        audit.put("status", "OK");
        audit.put("body", result != null ? JsonUtils.toJsonString(result) : "");
        return audit;
    }
}
