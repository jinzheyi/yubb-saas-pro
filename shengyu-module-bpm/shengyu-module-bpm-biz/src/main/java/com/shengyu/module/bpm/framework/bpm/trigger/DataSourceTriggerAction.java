package com.shengyu.module.bpm.framework.bpm.trigger;

import com.shengyu.framework.bpm.core.hook.BpmTriggerActionHandler;

import cn.hutool.core.text.CharSequenceUtil;
import com.shengyu.framework.bpm.core.core.Execution;
import com.shengyu.framework.bpm.core.entity.BpmInstance;
import com.shengyu.framework.bpm.core.model.NodeModel;
import com.shengyu.framework.common.util.json.JsonUtils;
import com.shengyu.framework.security.core.LoginUser;
import com.shengyu.framework.security.core.util.SecurityFrameworkUtils;
import com.shengyu.module.bpm.service.BpmDataSourceService;
import lombok.extern.slf4j.Slf4j;
import org.springframework.stereotype.Component;

import jakarta.annotation.Resource;
import java.util.HashMap;
import java.util.Map;

/**
 * 动态数据源调用动作处理器（复用 sy_bpm_datasource，支持在触发器/前后置/生命周期钩子中执行）
 */
@Slf4j
@Component
public class DataSourceTriggerAction implements BpmTriggerActionHandler {

    @Resource
    private BpmDataSourceService bpmDataSourceService;

    @Override
    public String getActionCode() {
        return "datasource";
    }

    @Override
    public String getActionName() {
        return "动态数据源执行";
    }

    @Override
    public String getDescription() {
        return "按 dsCode 调用数据源注册中心的 SQL / HTTP / Bean 服务并可映射出参回写流程变量";
    }

    @Override
    public void execute(NodeModel nodeModel, Execution execution, Map<String, Object> triggerConfig, Map<String, Object> resolvedParams) {
        executeWithAudit(nodeModel, execution, triggerConfig, resolvedParams);
    }

    @Override
    public Map<String, String> executeWithAudit(NodeModel nodeModel, Execution execution,
                                                Map<String, Object> triggerConfig, Map<String, Object> resolvedParams) {
        String dsCode = triggerConfig != null && triggerConfig.get("dsCode") != null
                ? String.valueOf(triggerConfig.get("dsCode")).trim()
                : "";
        if (CharSequenceUtil.isBlank(dsCode)) {
            throw new IllegalArgumentException("datasource 动作必须配置 dsCode");
        }
        Object res = bpmDataSourceService.executeWithSystemContext(dsCode, resolvedParams,
                buildProcessSystemContext(execution, resolvedParams));
        Map<String, String> audit = new HashMap<>(4);
        audit.put("status", "OK");
        audit.put("body", res != null ? JsonUtils.toJsonString(res) : "");
        return audit;
    }

    /**
     * 触发器执行时已持有流程实例（Execution.bpmInstance），直接取发起人构建流程上下文，
     * 供数据源配置里的 ${sys.startUserId} / ${sys.startUserNickname} / ${sys.processInstanceId} 解析。
     * 实例缺失时兜底为当前登录用户（与发起单语义一致）。键名见 core 的 BpmSystemVars。
     */
    private Map<String, Object> buildProcessSystemContext(Execution execution, Map<String, Object> resolvedParams) {
        Map<String, Object> sys = new HashMap<>(4);
        BpmInstance instance = execution != null ? execution.getBpmInstance() : null;
        if (instance != null) {
            if (instance.getCreateId() != null) {
                sys.put("startUserId", instance.getCreateId());
            }
            if (instance.getCreateBy() != null) {
                sys.put("startUserNickname", instance.getCreateBy());
                // 双命名兼容：${sys.startUserName} 与 ${sys.startUserNickname} 等价
                sys.put("startUserName", instance.getCreateBy());
            }
            sys.put("processInstanceId", String.valueOf(instance.getId()));
        } else {
            // 优先从 resolvedParams 取流程发起人上下文（用于前后置/生命周期钩子等 execution == null 场景）
            if (resolvedParams != null) {
                Object uid = resolvedParams.get("startUserId");
                if (uid != null && CharSequenceUtil.isNotBlank(String.valueOf(uid))) {
                    sys.put("startUserId", String.valueOf(uid));
                }
                Object uname = resolvedParams.get("startUserNickname") != null
                        ? resolvedParams.get("startUserNickname") : resolvedParams.get("startUserName");
                if (uname != null && CharSequenceUtil.isNotBlank(String.valueOf(uname))) {
                    sys.put("startUserNickname", String.valueOf(uname));
                    sys.put("startUserName", String.valueOf(uname));
                }
                Object instId = resolvedParams.get("processInstanceId") != null
                        ? resolvedParams.get("processInstanceId") : resolvedParams.get("instanceId");
                if (instId != null && CharSequenceUtil.isNotBlank(String.valueOf(instId))) {
                    sys.put("processInstanceId", String.valueOf(instId));
                }
            }
            if (!sys.containsKey("startUserId")) {
                LoginUser user = SecurityFrameworkUtils.getLoginUser();
                if (user != null && user.getId() != null) {
                    sys.put("startUserId", String.valueOf(user.getId()));
                    if (user.getNickname() != null) {
                        sys.put("startUserNickname", user.getNickname());
                        sys.put("startUserName", user.getNickname());
                    }
                }
            }
        }
        return sys;
    }
}
