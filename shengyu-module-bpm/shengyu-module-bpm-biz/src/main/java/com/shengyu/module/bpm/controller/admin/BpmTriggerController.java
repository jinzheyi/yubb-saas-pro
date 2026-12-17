package com.shengyu.module.bpm.controller.admin;

import com.baomidou.mybatisplus.core.conditions.query.LambdaQueryWrapper;
import com.shengyu.framework.common.pojo.CommonResult;
import com.shengyu.module.bpm.dal.dataobject.BpmTriggerLog;
import com.shengyu.module.bpm.dal.mysql.BpmTriggerLogMapper;
import com.shengyu.module.bpm.framework.bpm.FlowTaskTrigger;
import com.shengyu.module.bpm.framework.bpm.trigger.BpmAction;
import com.shengyu.module.bpm.framework.bpm.trigger.BpmTriggerActionHandler;
import io.swagger.v3.oas.annotations.Operation;
import io.swagger.v3.oas.annotations.tags.Tag;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.context.ApplicationContext;
import org.springframework.web.bind.annotation.*;

import javax.annotation.Resource;
import java.util.Collections;
import java.util.HashMap;
import java.util.List;
import java.util.Map;
import java.util.stream.Collectors;

@Tag(name = "BPM 触发器动作注册中心与审计日志")
@RestController
@RequestMapping("/bpm/trigger")
public class BpmTriggerController {

    @Autowired(required = false)
    private List<BpmTriggerActionHandler> actionHandlers;

    @Resource
    private BpmTriggerLogMapper bpmTriggerLogMapper;

    @Resource
    private FlowTaskTrigger flowTaskTrigger;

    @Resource
    private ApplicationContext applicationContext;

    @Operation(summary = "获取已注册的 Spring Bean 动作列表")
    @GetMapping("/beans")
    public CommonResult<List<Map<String, String>>> listBeans() {
        Map<String, BpmAction> beans = applicationContext.getBeansOfType(BpmAction.class);
        List<Map<String, String>> result = beans.entrySet().stream().map(e -> {
            Map<String, String> item = new HashMap<>(4);
            item.put("beanName", e.getKey());
            item.put("label", e.getKey() + " (" + e.getValue().getClass().getSimpleName() + ")");
            return item;
        }).collect(Collectors.toList());
        return CommonResult.success(result);
    }

    @Operation(summary = "获取已注册的触发器动作列表")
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
    @PostMapping("/test-hook")
    @SuppressWarnings("unchecked")
    public CommonResult<Map<String, Object>> testHook(@RequestBody Map<String, Object> body) {
        Map<String, Object> hookConfig = body.get("hookConfig") instanceof Map
                ? (Map<String, Object>) body.get("hookConfig")
                : Collections.emptyMap();
        Map<String, Object> variables = body.get("variables") instanceof Map
                ? (Map<String, Object>) body.get("variables")
                : Collections.emptyMap();
        boolean dryRunExecute = Boolean.TRUE.equals(body.get("realExecute"));
        return CommonResult.success(flowTaskTrigger.testHookItem(hookConfig, variables, dryRunExecute));
    }

    @Operation(summary = "按流程实例查询触发器执行审计日志")
    @GetMapping("/log/list")
    public CommonResult<List<BpmTriggerLog>> listLogs(@RequestParam("instanceId") Long instanceId) {
        List<BpmTriggerLog> logs = bpmTriggerLogMapper.selectList(new LambdaQueryWrapper<BpmTriggerLog>()
                .eq(BpmTriggerLog::getInstanceId, instanceId)
                .orderByDesc(BpmTriggerLog::getCreateTime));
        return CommonResult.success(logs);
    }

    @Operation(summary = "手动补偿重试触发器")
    @PostMapping("/log/{id}/retry")
    public CommonResult<Boolean> retryLog(@PathVariable("id") Long id) {
        BpmTriggerLog record = bpmTriggerLogMapper.selectById(id);
        if (record == null) {
            return CommonResult.success(false);
        }
        return CommonResult.success(flowTaskTrigger.retryTriggerLog(record));
    }
}
