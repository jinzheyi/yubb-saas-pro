package com.shengyu.module.bpm.framework.bpm.trigger;

import cn.hutool.core.text.CharSequenceUtil;
import com.shengyu.framework.bpm.core.core.Execution;
import com.shengyu.framework.bpm.core.model.NodeModel;
import com.shengyu.framework.common.util.json.JsonUtils;
import lombok.extern.slf4j.Slf4j;
import org.springframework.context.ApplicationContext;
import org.springframework.stereotype.Component;
import org.springframework.util.ReflectionUtils;

import javax.annotation.Resource;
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
        Object bean = applicationContext.getBean(beanName);
        Object result;
        Method mapMethod = ReflectionUtils.findMethod(bean.getClass(), methodName, Map.class);
        if (mapMethod != null) {
            result = ReflectionUtils.invokeMethod(mapMethod, bean, resolvedParams);
        } else {
            Method noArgMethod = ReflectionUtils.findMethod(bean.getClass(), methodName);
            if (noArgMethod == null) {
                throw new IllegalStateException("未找到匹配方法: " + beanName + "#" + methodName);
            }
            result = ReflectionUtils.invokeMethod(noArgMethod, bean);
        }
        Map<String, String> audit = new HashMap<>(4);
        audit.put("status", "OK");
        audit.put("body", result != null ? JsonUtils.toJsonString(result) : "");
        return audit;
    }
}
