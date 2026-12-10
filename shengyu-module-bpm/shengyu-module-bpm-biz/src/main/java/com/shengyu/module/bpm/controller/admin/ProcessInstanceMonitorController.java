package com.shengyu.module.bpm.controller.admin;

import com.baomidou.mybatisplus.extension.plugins.pagination.Page;
import com.shengyu.framework.common.pojo.CommonResult;
import com.shengyu.module.bpm.controller.admin.vo.dto.DestroyInstanceDTO;
import com.shengyu.module.bpm.controller.admin.vo.dto.TaskCarbonCopyDTO;
import com.shengyu.module.bpm.controller.admin.vo.dto.TaskJumpDTO;
import com.shengyu.module.bpm.controller.admin.vo.dto.TaskTransferDTO;
import com.shengyu.module.bpm.controller.admin.vo.dto.monitor.BpmProcessInstanceMonitorDTO;
import com.shengyu.module.bpm.controller.admin.vo.dto.monitor.UpdateProcessModelDTO;
import com.shengyu.module.bpm.controller.admin.vo.vo.BpmInstanceVO;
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
import javax.annotation.Resource;
import javax.validation.constraints.NotEmpty;
import org.springframework.validation.annotation.Validated;
import org.springframework.web.bind.annotation.PathVariable;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.RequestBody;
import org.springframework.web.bind.annotation.RequestMapping;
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
    @PostMapping("/page")
    public CommonResult<Page<BpmInstanceVO>> pageInstance(@RequestBody PageParam<BpmProcessInstanceMonitorDTO> dto) {
        return CommonResult.success(flwProcessMonitorService.pageInstance(dto.page(), dto.getData()));
    }
    @Operation(summary ="根据流程实例ID获取流程变量")
//    @RequiresPermissions("flw:processInstanceMonitor:variable")
    @PostMapping("/variable/{instanceId}")
    public CommonResult<Map<String, Object>> variable(@PathVariable("instanceId") @Parameter(description = "instanceId", name = "流程实例ID") Long instanceId) {
        return CommonResult.success(flwProcessService.getVariableByInstanceId(instanceId));
    }
    @Operation(summary ="作废流程实例：流程信息不会被删除，只是调整为作废状态，此流程也不会进行流转了")
//    @RequiresPermissions("flw:processInstanceMonitor:destroy")
    @PostMapping("/destroy")
    public CommonResult<Boolean> destroy(@Validated @RequestBody DestroyInstanceDTO dto) {
        return CommonResult.success(flwProcessService.destroyProcessByInstanceId(dto));
    }
    @Operation(summary ="根据流程实例ID删除审流程实例")
    //@RequiresPermissions("flw:processInstanceMonitor:remove")
    @PostMapping("/remove")
    public CommonResult<Boolean> remove(@NotEmpty @RequestBody List<Long> instanceIds) {
        return CommonResult.success(flwProcessService.removeProcessByInstanceIds(instanceIds, null, true));
    }
    @Operation(summary ="根据流程实例ID终止流程实例：强制终止（拒绝）活动实例,并强制完成活动任务")
//    @RequiresPermissions("flw:processInstanceMonitor:terminate")
    @PostMapping("/terminate/{instanceId}")
    public CommonResult<Boolean> terminate(@PathVariable("instanceId") @Parameter(description = "instanceId", name = "流程实例ID") Long instanceId) {
        return CommonResult.success(flwProcessService.terminateProcessByInstanceId(instanceId, true));
    }
    @Operation(summary ="根据流程实例ID唤醒撤销拒审终止流程实例")
    //@RequiresPermissions("flw:processInstanceMonitor:resume")
    @PostMapping("/resume/{instanceId}")
    public CommonResult<Boolean> resume(@PathVariable("instanceId") @Parameter(description = "instanceId", name = "流程实例ID") Long instanceId) {
        return CommonResult.success(flwProcessService.resumeProcessByInstanceId(instanceId, true));
    }
    @Operation(summary ="修改流程表单信息")
    //@RequiresPermissions("flw:processInstanceMonitor:updateProcessForm")
    @PostMapping("/updateProcessForm")
    public CommonResult<Boolean> updateProcessForm(@Validated @RequestBody ApiUpdateFormDTO apiUpdateFormDTO) {
        return CommonResult.success(flwProcessFormService.saveForm(apiUpdateFormDTO.getInstanceId(), apiUpdateFormDTO.getProcessForm()));
    }
    @Operation(summary ="转交任务")
    //@RequiresPermissions("flw:processInstanceMonitor:transfer")
    @PostMapping("/transfer")
    public CommonResult<Boolean> transfer(@Validated @RequestBody TaskTransferDTO dto) {
        return CommonResult.success(processTaskService.transfer(dto, true));
    }
    @Operation(summary ="跳到指定节点任务,配合当前approvedNodes接口一起使用")
    //@RequiresPermissions("flw:processInstanceMonitor:jump")
    @PostMapping("/jump")
    public CommonResult<Boolean> jump(@Validated @RequestBody TaskJumpDTO dto) {
        return CommonResult.success(processTaskService.jump(dto, true));
    }
    @Operation(summary ="所有已审批过的节点名称列表")
    //@RequiresPermissions("flw:processInstanceMonitor:approvedNodes")
    @PostMapping("/approved-nodes/{instanceId}")
    public CommonResult<List<Map<String, String>>> approvedNodes(@PathVariable("instanceId") Long instanceId) {
        return CommonResult.success(processTaskService.listApprovedNodes(instanceId));
    }
    @Operation(summary ="修改流程模型配置")
    //@RequiresPermissions("flw:processInstanceMonitor:updateProcessModel")
    @PostMapping("/updateProcessModel")
    public CommonResult<Boolean> updateAssigneeMap(@Validated @RequestBody UpdateProcessModelDTO dto) {
        return CommonResult.success(flwProcessService.updateProcessModel(dto));
    }
    @Operation(summary ="手动抄送任务")
    //@RequiresPermissions("flw:processInstanceMonitor:carbonCopy")
    @PostMapping("/carbon-copy")
    public CommonResult<Boolean> carbonCopy(@Validated @RequestBody TaskCarbonCopyDTO dto) {
        return CommonResult.success(processTaskService.carbonCopy(dto, true));
    }

}
