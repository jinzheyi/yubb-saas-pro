package com.shengyu.module.bpm.controller.admin;

import com.baomidou.mybatisplus.core.conditions.query.LambdaQueryWrapper;
import com.shengyu.framework.common.pojo.CommonResult;
import com.shengyu.module.bpm.dal.dataobject.BpmTriggerLog;
import com.shengyu.module.bpm.dal.mysql.BpmTriggerLogMapper;
import com.shengyu.module.bpm.framework.bpm.FlowTaskTrigger;
import com.shengyu.module.bpm.framework.bpm.trigger.BpmTriggerActionHandler;
import io.swagger.v3.oas.annotations.Operation;
import io.swagger.v3.oas.annotations.tags.Tag;
import org.springframework.beans.factory.annotation.Autowired;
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

    @Operation(summary = "获取已注册的触发器动作列表")
    @GetMapping("/actions")
    public CommonResult<List<Map<String, String>>> listActions() {
        if (actionHandlers == null) {
            return CommonResult.success(Collections.emptyList());
        }
        List<Map<String, String>> result = actionHandlers.stream().map(handler -> {
            Map<String, String> item = new HashMap<>(4);
            item.put("actionCode", handler.getActionCode());
            item.put("actionName", handler.getActionName());
            item.put("description", handler.getDescription());
            return item;
        }).collect(Collectors.toList());
        return CommonResult.success(result);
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
