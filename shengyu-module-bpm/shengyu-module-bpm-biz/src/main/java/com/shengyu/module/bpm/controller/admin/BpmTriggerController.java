package com.shengyu.module.bpm.controller.admin;

import org.springframework.security.access.prepost.PreAuthorize;
import com.baomidou.mybatisplus.core.conditions.query.LambdaQueryWrapper;
import com.shengyu.framework.common.exception.ServiceException;
import com.shengyu.framework.common.pojo.CommonResult;
import com.shengyu.framework.security.core.LoginUser;
import com.shengyu.framework.security.core.service.SecurityFrameworkService;
import com.shengyu.framework.security.core.util.SecurityFrameworkUtils;
import com.shengyu.module.bpm.dal.dataobject.BpmTriggerLog;
import com.shengyu.module.bpm.dal.mysql.BpmTriggerLogMapper;
import com.shengyu.module.bpm.framework.bpm.FlowTaskTrigger;
import com.shengyu.framework.bpm.core.hook.BpmAction;
import com.shengyu.framework.bpm.core.hook.BpmTriggerActionHandler;
import io.swagger.v3.oas.annotations.Operation;
import io.swagger.v3.oas.annotations.tags.Tag;
import lombok.extern.slf4j.Slf4j;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.context.ApplicationContext;
import org.springframework.web.bind.annotation.*;

import jakarta.annotation.Resource;
import java.util.Collections;
import java.util.HashMap;
import java.util.List;
import java.util.Map;
import java.util.Objects;
import java.util.concurrent.ConcurrentHashMap;
import java.util.stream.Collectors;

@Slf4j
@Tag(name = "BPM 触发器动作注册中心与审计日志")
@RestController
@RequestMapping("/bpm/trigger")
public class BpmTriggerController {

    private static final int TEST_HOOK_LIMIT_PER_MINUTE = 30;
    private final Map<Long, long[]> testHookWindows = new ConcurrentHashMap<>();

    @Resource(name = "ss")
    private SecurityFrameworkService securityFrameworkService;

    @Autowired(required = false)
    private List<BpmTriggerActionHandler> actionHandlers;

    @Resource
    private BpmTriggerLogMapper bpmTriggerLogMapper;

    @Resource
    private FlowTaskTrigger flowTaskTrigger;

    @Resource
    private ApplicationContext applicationContext;

    @Operation(summary = "获取已注册的 Spring Bean 动作列表")
    @PreAuthorize("@ss.hasAnyPermissions('bpm:model:query','bpm:model:update','bpm:monitor:query')")
    @GetMapping("/beans")
    @SuppressWarnings("unchecked")
    public CommonResult<List<Map<String, Object>>> listBeans() {
        Map<String, Map<String, Object>> merged = new java.util.LinkedHashMap<>();
        // 1）方法级 @BpmAction 动作（推荐，运维可直接选到 Bean + 方法）
        Object dynamic = flowTaskTrigger.listBeanActionMetas();
        if (dynamic instanceof List) {
            for (Map<String, Object> item : (List<Map<String, Object>>) dynamic) {
                Object beanName = item.get("beanName");
                if (beanName != null) {
                    merged.put(String.valueOf(beanName), item);
                }
            }
        }
        // 2）兼容旧版：实现 BpmAction 接口的 Bean（默认方法 execute）
        Map<String, BpmAction> beans = applicationContext.getBeansOfType(BpmAction.class);
        beans.forEach((beanName, bean) -> {
            Map<String, Object> existing = merged.get(beanName);
            if (existing != null) {
                List<String> methods = (List<String>) existing.computeIfAbsent("methods", k -> new java.util.ArrayList<String>());
                if (!methods.contains("execute")) {
                    methods.add("execute");
                }
                return;
            }
            Map<String, Object> item = new HashMap<>(4);
            item.put("beanName", beanName);
            item.put("label", beanName + " (" + bean.getClass().getSimpleName() + ")");
            item.put("methods", new java.util.ArrayList<>(Collections.singletonList("execute")));
            merged.put(beanName, item);
        });
        return CommonResult.success(new java.util.ArrayList<>(merged.values()));
    }

    @Operation(summary = "获取已注册的触发器动作列表")
    @PreAuthorize("@ss.hasAnyPermissions('bpm:model:query','bpm:model:update','bpm:monitor:query')")
    @GetMapping("/actions")
    public CommonResult<List<Map<String, Object>>> listActions() {
        List<Map<String, Object>> result = new java.util.ArrayList<>();
        // 免代码内置动作排在最前，方便运维优先使用
        Map<String, Object> setField = new HashMap<>(8);
        setField.put("actionCode", "set_field");
        setField.put("actionName", "表单字段赋值");
        setField.put("description", "免代码将固定值、系统变量或其他表单字段写入当前流程变量");
        setField.put("category", "builtin");
        setField.put("sourceType", "系统内置");
        setField.put("sourceLocation", "系统内置免代码规则引擎 (无需编写代码或映射入参)");
        result.add(setField);

        Map<String, Object> validateRule = new HashMap<>(8);
        validateRule.put("actionCode", "validate_rule");
        validateRule.put("actionName", "规则校验拦截");
        validateRule.put("description", "免代码配置业务规则校验，不满足条件时直接拦截并提示错误文案");
        validateRule.put("category", "builtin");
        validateRule.put("sourceType", "系统内置");
        validateRule.put("sourceLocation", "系统内置免代码规则引擎 (无需编写代码或映射入参)");
        result.add(validateRule);

        if (actionHandlers != null) {
            for (BpmTriggerActionHandler handler : actionHandlers) {
                Map<String, Object> item = new HashMap<>(8);
                item.put("actionCode", handler.getActionCode());
                item.put("actionName", handler.getActionName());
                item.put("description", handler.getDescription());
                item.put("category", "integration");
                item.put("sourceType", "通用集成");
                item.put("sourceLocation", "通用集成处理器: " + handler.getClass().getSimpleName());
                result.add(item);
            }
        }
        result.addAll(flowTaskTrigger.listDynamicActionMetas());
        return CommonResult.success(result);
    }

    @Operation(summary = "在线沙箱试算单条处理器或联动钩子")
    @PreAuthorize("@ss.hasAnyPermissions('bpm:model:query','bpm:model:update','bpm:monitor:query')")
    @PostMapping("/test-hook")
    @SuppressWarnings("unchecked")
    public CommonResult<Map<String, Object>> testHook(@RequestBody Map<String, Object> body) {
        Map<String, Object> hookConfig = body.get("hookConfig") instanceof Map
                ? (Map<String, Object>) body.get("hookConfig")
                : Collections.emptyMap();
        Map<String, Object> variables = body.get("variables") instanceof Map
                ? (Map<String, Object>) body.get("variables")
                : Collections.emptyMap();
        boolean realExecute = Boolean.TRUE.equals(body.get("realExecute"));
        LoginUser loginUser = SecurityFrameworkUtils.getLoginUser();
        Long userId = loginUser != null ? loginUser.getId() : null;
        // 真实执行会真正调用外部接口/写数据，必须额外具备流程模型编辑权限；dryRun 仅校验与试算
        if (realExecute && (securityFrameworkService == null || !securityFrameworkService.hasPermission("bpm:model:update"))) {
            throw new ServiceException(403, "真实执行（realExecute=true）需要流程模型编辑权限 bpm:model:update");
        }
        checkTestHookRateLimit(userId);
        Map<String, Object> result = flowTaskTrigger.testHookItem(hookConfig, variables, realExecute);
        log.info("[BpmTriggerController] test-hook userId={}, actionCode={}, realExecute={}, valid={}",
                userId, hookConfig.get("actionCode"), realExecute, result != null ? result.get("valid") : null);
        return CommonResult.success(result);
    }

    private void checkTestHookRateLimit(Long userId) {
        long now = System.currentTimeMillis();
        long[] window = testHookWindows.computeIfAbsent(userId == null ? 0L : userId, k -> new long[]{now, 0L});
        synchronized (window) {
            if (now - window[0] >= 60_000L) {
                window[0] = now;
                window[1] = 0L;
            }
            window[1]++;
            if (window[1] > TEST_HOOK_LIMIT_PER_MINUTE) {
                throw new ServiceException(429, "试算过于频繁，请稍后再试（每分钟最多 " + TEST_HOOK_LIMIT_PER_MINUTE + " 次）");
            }
        }
    }

    @Operation(summary = "按流程实例查询触发器执行审计日志")
    @PreAuthorize("@ss.hasAnyPermissions('bpm:model:query','bpm:model:update','bpm:monitor:query')")
    @GetMapping("/log/list")
    public CommonResult<List<BpmTriggerLog>> listLogs(@RequestParam("instanceId") Long instanceId) {
        List<BpmTriggerLog> logs = bpmTriggerLogMapper.selectList(new LambdaQueryWrapper<BpmTriggerLog>()
                .eq(BpmTriggerLog::getInstanceId, instanceId)
                .orderByDesc(BpmTriggerLog::getCreateTime));
        return CommonResult.success(logs);
    }

    @Operation(summary = "手动补偿重试触发器")
    @PreAuthorize("@ss.hasPermission('bpm:model:update')")
    @PostMapping("/log/{id}/retry")
    public CommonResult<Boolean> retryLog(@PathVariable("id") Long id) {
        BpmTriggerLog record = bpmTriggerLogMapper.selectById(id);
        if (record == null) {
            return CommonResult.success(false);
        }
        // 死信(3)记录人工重放：重置重试计数，允许再次走完整的自动重试周期
        if (Objects.equals(3, record.getExecStatus())) {
            record.setRetryCount(0);
            record.setErrorMsg(null);
        }
        return CommonResult.success(flowTaskTrigger.retryTriggerLog(record));
    }
}
