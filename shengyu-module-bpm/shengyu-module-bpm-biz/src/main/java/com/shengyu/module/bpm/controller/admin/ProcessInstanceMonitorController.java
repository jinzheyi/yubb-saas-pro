package com.shengyu.module.bpm.controller.admin;

import org.springframework.security.access.prepost.PreAuthorize;
import com.baomidou.mybatisplus.extension.plugins.pagination.Page;
import com.shengyu.framework.common.pojo.CommonResult;
import com.shengyu.module.bpm.controller.admin.vo.dto.DestroyInstanceDTO;
import com.shengyu.module.bpm.controller.admin.vo.dto.TaskCarbonCopyDTO;
import com.shengyu.module.bpm.controller.admin.vo.dto.TaskJumpDTO;
import com.shengyu.module.bpm.controller.admin.vo.dto.TaskTransferDTO;
import com.shengyu.module.bpm.controller.admin.vo.dto.monitor.BpmProcessInstanceMonitorDTO;
import com.shengyu.module.bpm.controller.admin.vo.dto.monitor.UpdateProcessInfoDTO;
import com.shengyu.module.bpm.controller.admin.vo.dto.monitor.UpdateProcessModelDTO;
import com.shengyu.module.bpm.controller.admin.vo.vo.BpmInstanceVO;
import com.shengyu.module.bpm.controller.admin.vo.vo.MonitorMetricsVO;
import com.shengyu.module.bpm.dal.dataobject.BpmAuditLog;
import com.shengyu.module.bpm.service.IBpmProcessFormService;
import com.shengyu.module.bpm.service.IBpmProcessMonitorService;
import com.shengyu.module.bpm.service.IBpmProcessService;
import com.shengyu.module.bpm.service.IBpmProcessTaskService;
import com.shengyu.framework.bpm.core.core.ApiController;
import com.shengyu.framework.bpm.core.core.PageParam;
import com.shengyu.module.bpm.api.model.dto.ApiUpdateFormDTO;
import io.swagger.v3.oas.annotations.tags.Tag;
import io.swagger.v3.oas.annotations.Operation;
import io.swagger.v3.oas.annotations.Parameter;
import java.util.List;
import java.util.Map;
import jakarta.annotation.Resource;
import jakarta.validation.constraints.NotEmpty;
import org.springframework.validation.annotation.Validated;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PathVariable;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.RequestBody;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RequestParam;
import org.springframework.web.bind.annotation.RestController;

/**
 * 流程实例 前端控制器
 *
 * @author 圣钰科技
 * @since 2023-09-07
 */
@Tag(name = "流程实例监控-gan'yu")
@RestController
@RequestMapping("/bpm/process-instance-monitor")
public class ProcessInstanceMonitorController extends ApiController {

    @Resource
    private IBpmProcessMonitorService flwProcessMonitorService;
    @Resource
    private IBpmProcessService flwProcessService;
    @Resource
    private IBpmProcessFormService flwProcessFormService;
    @Resource
    private IBpmProcessTaskService processTaskService;
    @Operation(summary ="流程实例分页列表")
//    @RequiresPermissions("flw:processInstanceMonitor:page")
    @PreAuthorize("@ss.hasPermission('bpm:monitor:query')")
    @PostMapping("/page")
    public CommonResult<Page<BpmInstanceVO>> pageInstance(@RequestBody PageParam<BpmProcessInstanceMonitorDTO> dto) {
        return CommonResult.success(flwProcessMonitorService.pageInstance(dto.page(), dto.getData()));
    }
    @Operation(summary ="获取流程监控SLA与健康度统计")
    @PreAuthorize("@ss.hasPermission('bpm:monitor:query')")
    @PostMapping("/metrics")
    public CommonResult<MonitorMetricsVO> getMetrics() {
        return CommonResult.success(flwProcessMonitorService.getMonitorMetrics());
    }
    @Operation(summary ="获取流程实例运维干预审计日志")
    @PreAuthorize("@ss.hasPermission('bpm:monitor:query')")
    @GetMapping("/audit-log/{instanceId}")
    public CommonResult<List<BpmAuditLog>> listAuditLogs(@PathVariable("instanceId") Long instanceId) {
        return CommonResult.success(flwProcessMonitorService.listAuditLogs(instanceId));
    }
    @Operation(summary ="获取流程发起/办结/拒绝/超时趋势（默认近 7 日）")
    @PreAuthorize("@ss.hasPermission('bpm:monitor:query')")
    @GetMapping("/trend")
    public CommonResult<List<com.shengyu.module.bpm.controller.admin.vo.vo.MonitorTrendVO>> trend(
            @RequestParam(value = "days", required = false, defaultValue = "7") Integer days) {
        return CommonResult.success(flwProcessMonitorService.listTrend(days == null ? 7 : days));
    }
    @Operation(summary ="节点处理耗时/瓶颈分析（默认近 30 日）")
    @PreAuthorize("@ss.hasPermission('bpm:monitor:query')")
    @GetMapping("/node-duration")
    public CommonResult<List<com.shengyu.module.bpm.controller.admin.vo.vo.NodeDurationVO>> nodeDuration(
            @RequestParam(value = "days", required = false, defaultValue = "30") Integer days) {
        return CommonResult.success(flwProcessMonitorService.listNodeDuration(days == null ? 30 : days));
    }
    @Operation(summary ="按 traceId 串联查询审计日志与触发器执行日志")
    @PreAuthorize("@ss.hasPermission('bpm:monitor:query')")
    @GetMapping("/trace/{traceId}")
    public CommonResult<com.shengyu.module.bpm.controller.admin.vo.vo.TraceChainVO> trace(
            @PathVariable("traceId") String traceId) {
        return CommonResult.success(flwProcessMonitorService.getTraceChain(traceId));
    }
    @Operation(summary ="根据流程实例ID获取流程变量")
//    @RequiresPermissions("flw:processInstanceMonitor:variable")
    @PreAuthorize("@ss.hasPermission('bpm:monitor:query')")
    @PostMapping("/variable/{instanceId}")
    public CommonResult<Map<String, Object>> variable(@PathVariable("instanceId") @Parameter(description = "instanceId", name = "流程实例ID") Long instanceId) {
        return CommonResult.success(flwProcessService.getVariableByInstanceId(instanceId));
    }
    @Operation(summary ="作废流程实例：流程信息不会被删除，只是调整为作废状态，此流程也不会进行流转了")
//    @RequiresPermissions("flw:processInstanceMonitor:destroy")
    @PreAuthorize("@ss.hasPermission('bpm:monitor:query')")
    @PostMapping("/destroy")
    public CommonResult<Boolean> destroy(@Validated @RequestBody DestroyInstanceDTO dto) {
        Boolean ok = flwProcessService.destroyProcessByInstanceId(dto);
        if (Boolean.TRUE.equals(ok)) {
            flwProcessMonitorService.recordAuditLog(dto.getInstanceId(), null, "MONITOR_DESTROY",
                dto.getOpinion(), null, null);
        }
        return CommonResult.success(ok);
    }
    @Operation(summary ="根据流程实例ID删除审流程实例")
    //@RequiresPermissions("flw:processInstanceMonitor:remove")
    @PreAuthorize("@ss.hasPermission('bpm:monitor:query')")
    @PostMapping("/remove")
    public CommonResult<Boolean> remove(@NotEmpty @RequestBody List<Long> instanceIds) {
        Boolean ok = flwProcessService.removeProcessByInstanceIds(instanceIds, null, true);
        if (Boolean.TRUE.equals(ok)) {
            for (Long instanceId : instanceIds) {
                flwProcessMonitorService.recordAuditLog(instanceId, null, "MONITOR_REMOVE",
                    "运维删除流程实例", null, null);
            }
        }
        return CommonResult.success(ok);
    }
    @Operation(summary ="根据流程实例ID终止流程实例：强制终止（拒绝）活动实例,并强制完成活动任务")
//    @RequiresPermissions("flw:processInstanceMonitor:terminate")
    @PreAuthorize("@ss.hasPermission('bpm:monitor:query')")
    @PostMapping("/terminate/{instanceId}")
    public CommonResult<Boolean> terminate(
            @PathVariable("instanceId") @Parameter(description = "instanceId", name = "流程实例ID") Long instanceId,
            @RequestParam(value = "reason", required = false) String reason) {
        Boolean ok = flwProcessService.terminateProcessByInstanceId(instanceId, true);
        if (Boolean.TRUE.equals(ok)) {
            flwProcessMonitorService.recordAuditLog(instanceId, null, "MONITOR_TERMINATE",
                reason != null ? reason : "运维强制终止流程实例", null, null);
        }
        return CommonResult.success(ok);
    }
    @Operation(summary ="强制归档：自动完成全部在途任务并正常归档流程实例（运维兜底）")
    @PreAuthorize("@ss.hasPermission('bpm:monitor:query')")
    @PostMapping("/force-archive/{instanceId}")
    public CommonResult<Boolean> forceArchive(
            @PathVariable("instanceId") @Parameter(description = "instanceId", name = "流程实例ID") Long instanceId,
            @RequestParam(value = "reason", required = false) String reason) {
        Boolean ok = flwProcessService.forceArchiveProcessByInstanceId(instanceId, true);
        if (Boolean.TRUE.equals(ok)) {
            flwProcessMonitorService.recordAuditLog(instanceId, null, "MONITOR_FORCE_ARCHIVE",
                reason != null ? reason : "运维强制归档流程实例（自动通过全部在途任务）", null, null);
        }
        return CommonResult.success(ok);
    }
    @Operation(summary ="根据流程实例ID唤醒撤销拒审终止流程实例")
    //@RequiresPermissions("flw:processInstanceMonitor:resume")
    @PreAuthorize("@ss.hasPermission('bpm:monitor:query')")
    @PostMapping("/resume/{instanceId}")
    public CommonResult<Boolean> resume(
            @PathVariable("instanceId") @Parameter(description = "instanceId", name = "流程实例ID") Long instanceId,
            @RequestParam(value = "reason", required = false) String reason) {
        Boolean ok = flwProcessService.resumeProcessByInstanceId(instanceId, true);
        if (Boolean.TRUE.equals(ok)) {
            flwProcessMonitorService.recordAuditLog(instanceId, null, "MONITOR_RESUME",
                reason != null ? reason : "运维唤醒恢复流程实例", null, null);
        }
        return CommonResult.success(ok);
    }
    @Operation(summary ="修改流程表单信息")
    //@RequiresPermissions("flw:processInstanceMonitor:updateProcessForm")
    @PreAuthorize("@ss.hasPermission('bpm:monitor:query')")
    @PostMapping("/updateProcessForm")
    public CommonResult<Boolean> updateProcessForm(@Validated @RequestBody ApiUpdateFormDTO apiUpdateFormDTO) {
        Map<String, Object> beforeVars = flwProcessService.getVariableByInstanceId(apiUpdateFormDTO.getInstanceId());
        Boolean ok = flwProcessFormService.saveForm(apiUpdateFormDTO.getInstanceId(), apiUpdateFormDTO.getProcessForm());
        if (Boolean.TRUE.equals(ok)) {
            flwProcessMonitorService.recordAuditLog(apiUpdateFormDTO.getInstanceId(), null, "MONITOR_EDIT_FORM",
                apiUpdateFormDTO.getReason(), beforeVars, apiUpdateFormDTO.getProcessForm());
        }
        return CommonResult.success(ok);
    }
    @Operation(summary ="转交任务")
    //@RequiresPermissions("flw:processInstanceMonitor:transfer")
    @PreAuthorize("@ss.hasPermission('bpm:monitor:query')")
    @PostMapping("/transfer")
    public CommonResult<Boolean> transfer(@Validated @RequestBody TaskTransferDTO dto) {
        Boolean ok = processTaskService.transfer(dto, true);
        if (Boolean.TRUE.equals(ok)) {
            flwProcessMonitorService.recordAuditLog(null, dto.getTaskId(), "MONITOR_TRANSFER",
                dto.getContent(), null, dto.getAssigneeList());
        }
        return CommonResult.success(ok);
    }
    @Operation(summary ="跳到指定节点任务,配合当前approvedNodes接口一起使用")
    //@RequiresPermissions("flw:processInstanceMonitor:jump")
    @PreAuthorize("@ss.hasPermission('bpm:monitor:query')")
    @PostMapping("/jump")
    public CommonResult<Boolean> jump(@Validated @RequestBody TaskJumpDTO dto) {
        Boolean ok = processTaskService.jump(dto, true);
        if (Boolean.TRUE.equals(ok)) {
            flwProcessMonitorService.recordAuditLog(null, dto.getTaskId(), "MONITOR_JUMP",
                dto.getContent(), null, dto);
        }
        return CommonResult.success(ok);
    }
    @Operation(summary ="所有已审批过的节点名称列表")
    //@RequiresPermissions("flw:processInstanceMonitor:approvedNodes")
    @PreAuthorize("@ss.hasPermission('bpm:monitor:query')")
    @PostMapping("/approved-nodes/{instanceId}")
    public CommonResult<List<Map<String, String>>> approvedNodes(@PathVariable("instanceId") Long instanceId) {
        return CommonResult.success(processTaskService.listApprovedNodes(instanceId));
    }
    @Operation(summary ="修改流程模型配置")
    //@RequiresPermissions("flw:processInstanceMonitor:updateProcessModel")
    @PreAuthorize("@ss.hasPermission('bpm:monitor:query')")
    @PostMapping("/updateProcessModel")
    public CommonResult<Boolean> updateAssigneeMap(@Validated @RequestBody UpdateProcessModelDTO dto) {
        Boolean ok = flwProcessService.updateProcessModel(dto);
        if (Boolean.TRUE.equals(ok)) {
            flwProcessMonitorService.recordAuditLog(dto.getInstanceId(), null, "MONITOR_EDIT_MODEL",
                "运维修改流程模型节点配置", null, dto);
        }
        return CommonResult.success(ok);
    }
    @Operation(summary ="修改流程基础信息（名称/分类，仅影响新发起实例）")
    @PreAuthorize("@ss.hasPermission('bpm:monitor:query')")
    @PostMapping("/updateProcessInfo")
    public CommonResult<Boolean> updateProcessInfo(@Validated @RequestBody UpdateProcessInfoDTO dto) {
        Boolean ok = flwProcessService.updateProcessInfo(dto);
        if (Boolean.TRUE.equals(ok)) {
            flwProcessMonitorService.recordAuditLog(dto.getInstanceId(), null, "MONITOR_EDIT_INFO",
                "运维修改流程基础信息（名称/分类，仅影响新发起实例）", null, dto);
        }
        return CommonResult.success(ok);
    }
    @Operation(summary ="手动抄送任务")
    //@RequiresPermissions("flw:processInstanceMonitor:carbonCopy")
    @PreAuthorize("@ss.hasPermission('bpm:monitor:query')")
    @PostMapping("/carbon-copy")
    public CommonResult<Boolean> carbonCopy(@Validated @RequestBody TaskCarbonCopyDTO dto) {
        Boolean ok = processTaskService.carbonCopy(dto, true);
        if (Boolean.TRUE.equals(ok)) {
            flwProcessMonitorService.recordAuditLog(dto.getInstanceId(), null, "MONITOR_CC",
                "运维手动抄送", null, dto);
        }
        return CommonResult.success(ok);
    }

}
