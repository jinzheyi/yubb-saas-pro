package com.shengyu.module.bpm.controller.admin;

import com.baomidou.mybatisplus.extension.plugins.pagination.Page;
import com.shengyu.framework.common.pojo.CommonResult;
import com.shengyu.module.bpm.framework.bpm.BpmHelper;
import com.shengyu.module.bpm.framework.bpm.BpmIdempotencyGuard;
import jakarta.servlet.http.HttpServletRequest;
import com.shengyu.module.bpm.controller.admin.vo.dto.BatchExecuteTaskDTO;
import com.shengyu.module.bpm.controller.admin.vo.dto.ExecuteTaskDTO;
import com.shengyu.module.bpm.controller.admin.vo.dto.ManualCirculateDTO;
import com.shengyu.module.bpm.controller.admin.vo.dto.NextNodesDTO;
import com.shengyu.module.bpm.controller.admin.vo.dto.ProcessApprovalDTO;
import com.shengyu.module.bpm.controller.admin.vo.dto.ProcessInfoDTO;
import com.shengyu.module.bpm.controller.admin.vo.dto.ProcessTaskDTO;
import com.shengyu.module.bpm.controller.admin.vo.dto.RejectTaskDTO;
import com.shengyu.module.bpm.controller.admin.vo.dto.TaskAppendNodeDTO;
import com.shengyu.module.bpm.controller.admin.vo.dto.TaskApprovalDTO;
import com.shengyu.module.bpm.controller.admin.vo.dto.TaskCarbonCopyDTO;
import com.shengyu.module.bpm.controller.admin.vo.dto.TaskCirculateViewDTO;
import com.shengyu.module.bpm.controller.admin.vo.dto.TaskJumpDTO;
import com.shengyu.module.bpm.controller.admin.vo.dto.TaskReclaimDTO;
import com.shengyu.module.bpm.controller.admin.vo.dto.TaskRefuseDTO;
import com.shengyu.module.bpm.controller.admin.vo.dto.TaskRemoveActorDTO;
import com.shengyu.module.bpm.controller.admin.vo.dto.TaskTransferDTO;
import com.shengyu.framework.bpm.core.entity.BpmTaskActor;
import com.shengyu.module.bpm.controller.admin.vo.vo.BatchExecuteResultVO;
import com.shengyu.module.bpm.controller.admin.vo.vo.BpmHisTaskVO;
import com.shengyu.module.bpm.controller.admin.vo.vo.PendingApprovalTaskVO;
import com.shengyu.module.bpm.controller.admin.vo.vo.PendingClaimTaskVO;
import com.shengyu.module.bpm.controller.admin.vo.vo.ProcessTaskVO;
import com.shengyu.module.bpm.controller.admin.vo.vo.TaskApprovalVO;
import com.shengyu.module.bpm.service.IBpmProcessTaskService;
import com.shengyu.framework.bpm.core.core.ApiController;
import com.shengyu.framework.bpm.core.core.PageParam;
import com.shengyu.framework.bpm.common.enums.ApprovalActionType;
import com.shengyu.framework.bpm.common.enums.TaskType;
import com.shengyu.module.bpm.dal.dataobject.BpmProcessApproval;
import io.swagger.v3.oas.annotations.tags.Tag;
import io.swagger.v3.oas.annotations.Operation;
import java.util.List;
import java.util.Map;
import lombok.AllArgsConstructor;
import org.springframework.security.access.prepost.PreAuthorize;
import org.springframework.validation.annotation.Validated;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PathVariable;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.RequestBody;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RestController;

/**
 * 流程任务 前端控制器
 *
 * @author 圣钰科技
 * @since 2023-12-11
 */
@Tag(name = "流程任务")
@RestController
@AllArgsConstructor
@RequestMapping("/bpm/process-task")
public class ProcessTaskController extends ApiController {
    private IBpmProcessTaskService processTaskService;
    private BpmIdempotencyGuard bpmIdempotencyGuard;
    @Operation(summary ="待认领任务分页列表（表示审核者是具备某个角色或属于某个部门的情况，待认领这个审批任务）")
    //@RequiresPermissions("flw:processTask:pagePendingClaim")
    @PostMapping("/page-pending-claim")
    public CommonResult<Page<PendingClaimTaskVO>> pagePendingClaim(@RequestBody PageParam<ProcessTaskDTO> pageParam) {
        return CommonResult.success(processTaskService.pagePendingClaim(pageParam));
    }
    @Operation(summary ="待审批任务分页列表")
    //@RequiresPermissions("flw:processTask:pagePendingApproval")
    @PostMapping("/page-pending-approval")
    public CommonResult<Page<PendingApprovalTaskVO>> pagePendingApproval(@RequestBody PageParam<ProcessTaskDTO> pageParam) {
        return CommonResult.success(processTaskService.pagePendingApproval(pageParam));
    }
    @Operation(summary ="所有待审批任务分页列表")
//    @RequiresPermissions("flw:processTask:pageAllPendingApproval")
    @PreAuthorize("@ss.hasPermission('bpm:monitor:query')")
    @PostMapping("/page-all-pending-approval")
    public CommonResult<Page<PendingApprovalTaskVO>> pageAllPendingApproval(@RequestBody PageParam<ProcessTaskDTO> pageParam) {
        return CommonResult.success(processTaskService.pageAllPendingApproval(pageParam));
    }
    @Operation(summary ="我收到的任务分页列表-抄送给我的")
    //@RequiresPermissions("flw:processTask:pageMyReceived")
    @PostMapping("/page-my-received")
    public CommonResult<Page<ProcessTaskVO>> pageMyReceived(@RequestBody PageParam<ProcessTaskDTO> pageParam) {
        return CommonResult.success(processTaskService.pageMyReceived(pageParam, TaskType.cc.getValue()));
    }
    @Operation(summary ="我收到的传阅任务分页列表")
    //@RequiresPermissions("flw:processTask:pageMyCirculate")
    @PostMapping("/page-my-circulate")
    public CommonResult<Page<ProcessTaskVO>> pageMyCirculate(@RequestBody PageParam<ProcessTaskDTO> pageParam) {
        return CommonResult.success(processTaskService.pageMyReceived(pageParam, TaskType.circulate.getValue()));
    }
    @Operation(summary ="我的申请任务分页列表")
    //@RequiresPermissions("flw:processTask:pageMyApplication")
    @PostMapping("/page-my-application")
    public CommonResult<Page<ProcessTaskVO>> pageMyApplication(@RequestBody PageParam<ProcessTaskDTO> pageParam) {
        return CommonResult.success(processTaskService.pageMyApplication(pageParam));
    }
    @Operation(summary ="已审批任务分页列表")
    //@RequiresPermissions("flw:processTask:pageApproved")
    @PostMapping("/page-approved")
    public CommonResult<Page<ProcessTaskVO>> pageApproved(@RequestBody PageParam<ProcessTaskDTO> pageParam) {
        return CommonResult.success(processTaskService.pageApproved(pageParam));
    }
    @Operation(summary ="所有已审批任务分页列表")
//    @RequiresPermissions("flw:processTask:pageAllApproved")
    @PreAuthorize("@ss.hasPermission('bpm:monitor:query')")
    @PostMapping("/page-all-approved")
    public CommonResult<Page<PendingApprovalTaskVO>> pageAllApproved(@RequestBody PageParam<ProcessTaskDTO> pageParam) {
        return CommonResult.success(processTaskService.pageAllApproved(pageParam));
    }
    @Operation(summary ="审批信息")
    //@RequiresPermissions("flw:processTask:approvalInfo")
    @PostMapping("/approval-info")
    public CommonResult<TaskApprovalVO> approvalInfo(@Validated @RequestBody ProcessInfoDTO dto) {
        return CommonResult.success(processTaskService.approvalInfo(dto));
    }
    @Operation(summary ="流程审批记录")
    @PostMapping("/process/approvals")
    public CommonResult<List<BpmProcessApproval>> processApprovals(@Validated @RequestBody ProcessInfoDTO dto) {
        return CommonResult.success(processTaskService.processApprovals(dto));
    }
    @Operation(summary ="审批动作类型字典元数据（全链路权威枚举）")
    @GetMapping("/approval-action-types")
    public CommonResult<List<ApprovalActionType.Meta>> approvalActionTypes() {
        return CommonResult.success(ApprovalActionType.toMetaList());
    }
    @Operation(summary ="以前的节点名称列表")
    //@RequiresPermissions("flw:processTask:previousNodes")
    @PostMapping("/previous-nodes/{taskId}")
    public CommonResult<List<Map<String, String>>> previousNodes(@PathVariable("taskId") Long taskId) {
        return CommonResult.success(processTaskService.listPreviousNodes(taskId));
    }
    @Operation(summary ="获取下一个节点列表")
    //@RequiresPermissions("flw:processTask:nextNodes")
    @PostMapping("/next-nodes")
    public CommonResult<Map<String, Object>> nextNodes(@Validated @RequestBody NextNodesDTO dto) {
        return CommonResult.success(processTaskService.listNextNodes(dto));
    }
    @Operation(summary ="审批评论")
    //@RequiresPermissions("flw:processTask:approval")
    @PostMapping("/comment")
    public CommonResult<Boolean> comment(@Validated @RequestBody ProcessApprovalDTO dto) {
        return CommonResult.success(processTaskService.comment(dto));
    }
    @Operation(summary ="审批同意")
    //@RequiresPermissions("flw:processTask:approval")
    @PostMapping("/consent")
    public CommonResult<Boolean> consent(@Validated @RequestBody TaskApprovalDTO dto, HttpServletRequest request) {
        if (bpmIdempotencyGuard != null) {
            bpmIdempotencyGuard.guard(request, "consent");
        }
        return CommonResult.success(processTaskService.consent(dto, false));
    }
    @Operation(summary ="审批驳回")
    //@RequiresPermissions("flw:processTask:approval")
    @PostMapping("/rejection")
    public CommonResult<Boolean> rejection(@Validated @RequestBody TaskApprovalDTO dto, HttpServletRequest request) {
        if (bpmIdempotencyGuard != null) {
            bpmIdempotencyGuard.guard(request, "rejection");
        }
        return CommonResult.success(processTaskService.rejection(dto, false));
    }
    @Operation(summary ="审批拒绝,直接就是终止流程")
    //@RequiresPermissions("flw:processTask:refuse")
    @PostMapping("/refuse")
    public CommonResult<Boolean> refuse(@Validated @RequestBody TaskRefuseDTO dto, HttpServletRequest request) {
        if (bpmIdempotencyGuard != null) {
            bpmIdempotencyGuard.guard(request, "refuse");
        }
        return CommonResult.success(processTaskService.refuse(dto, false));
    }
    @Operation(summary ="设置已阅读-任务本身的已读未读")
    //@RequiresPermissions("flw:processTask:viewed")
    @PostMapping("/viewed-{taskId}")
    public CommonResult<Boolean> viewed(@PathVariable("taskId") Long taskId) {
        return CommonResult.success(processTaskService.viewed(taskId));
    }
    @Operation(summary ="设置抄送已阅, 前端根据返回的抄送配置来确定是提交后调用此接口还是进入详情就调用此接口")
    //@RequiresPermissions("flw:processTask:ccViewed")
    @PostMapping("/ccViewed")
    public CommonResult<Boolean> ccViewed(@Validated @RequestBody TaskCirculateViewDTO dto) {
        return CommonResult.success(processTaskService.ccViewed(dto));
    }
    @Operation(summary ="设置传阅已阅")
    //@RequiresPermissions("flw:processTask:circulateViewed")
    @PostMapping("/circulateViewed")
    public CommonResult<Boolean> circulateViewed(@Validated @RequestBody TaskCirculateViewDTO dto) {
        return CommonResult.success(processTaskService.circulateViewed(dto));
    }
    @Operation(summary ="收回任务")
    //@RequiresPermissions("flw:processTask:reclaim")
    @PostMapping("/reclaim")
    public CommonResult<Boolean> reclaim(@Validated @RequestBody TaskReclaimDTO dto, HttpServletRequest request) {
        if (bpmIdempotencyGuard != null) {
            bpmIdempotencyGuard.guard(request, "reclaim");
        }
        return CommonResult.success(processTaskService.reclaim(dto, BpmHelper.getBpmCreator(), false));
    }
    @Operation(summary ="认领任务")
    //@RequiresPermissions("flw:processTask:resume")
    @PostMapping("/claim-{taskId}")
    public CommonResult<Boolean> claim(@PathVariable("taskId") Long taskId) {
        return CommonResult.success(processTaskService.claim(taskId, BpmHelper.getBpmCreator(), false));
    }
    @Operation(summary ="流程实例撤销（用于错误发起审批申请，发起人主动撤销）")
    //@RequiresPermissions("flw:processTask:revoke")
    @PostMapping("/revoke")
    public CommonResult<Boolean> revoke(@Validated @RequestBody ProcessApprovalDTO dto, HttpServletRequest request) {
        if (bpmIdempotencyGuard != null) {
            bpmIdempotencyGuard.guard(request, "revoke");
        }
        return CommonResult.success(processTaskService.revoke(dto, BpmHelper.getBpmCreator(), false));
    }
    @Operation(summary ="转交任务")
    //@RequiresPermissions("flw:processTask:transfer")
    @PostMapping("/transfer")
    public CommonResult<Boolean> transfer(@Validated @RequestBody TaskTransferDTO dto, HttpServletRequest request) {
        if (bpmIdempotencyGuard != null) {
            bpmIdempotencyGuard.guard(request, "transfer");
        }
        return CommonResult.success(processTaskService.transfer(dto, false));
    }
    @Operation(summary ="执行任务")
    //@RequiresPermissions("flw:processTask:execute")
    @PostMapping("/execute")
    public CommonResult<Boolean> execute(@Validated @RequestBody ExecuteTaskDTO dto, HttpServletRequest request) {
        if (bpmIdempotencyGuard != null) {
            bpmIdempotencyGuard.guard(request, "execute");
        }
        return CommonResult.success(processTaskService.execute(dto, false));
    }
    @Operation(summary ="驳回至上一步任务")
    //@RequiresPermissions("flw:processTask:reject")
    @PostMapping("/reject")
    public CommonResult<Boolean> reject(@Validated @RequestBody RejectTaskDTO dto, HttpServletRequest request) {
        if (bpmIdempotencyGuard != null) {
            bpmIdempotencyGuard.guard(request, "reject");
        }
        return CommonResult.success(processTaskService.reject(dto, false));
    }
    @Operation(summary ="手动抄送任务")
    //@RequiresPermissions("flw:processTask:carbonCopy")
    @PostMapping("/carbon-copy")
    public CommonResult<Boolean> carbonCopy(@Validated @RequestBody TaskCarbonCopyDTO dto) {
        return CommonResult.success(processTaskService.carbonCopy(dto, false));
    }
    @Operation(summary ="手动传阅任务")
    //@RequiresPermissions("flw:processTask:manualCirculate")
    @PostMapping("/manual-circulate")
    public CommonResult<Boolean> manualCirculate(@Validated @RequestBody ManualCirculateDTO dto) {
        return CommonResult.success(processTaskService.manualCirculate(dto, false));
    }
    @Operation(summary ="审批加签")
    //@RequiresPermissions("flw:processTask:appendNode")
    @PostMapping("/append-node")
    public CommonResult<Boolean> appendNode(@Validated @RequestBody TaskAppendNodeDTO dto, HttpServletRequest request) {
        if (bpmIdempotencyGuard != null) {
            bpmIdempotencyGuard.guard(request, "append-node");
        }
        return CommonResult.success(processTaskService.appendNode(dto, false));
    }
    @Operation(summary ="查询当前任务可减签审批人列表")
    @GetMapping("/actors/{taskId}")
    public CommonResult<List<BpmTaskActor>> listTaskActors(@PathVariable("taskId") Long taskId) {
        return CommonResult.success(processTaskService.listTaskActors(taskId));
    }
    @Operation(summary ="审批减签（移除部分审批人，至少保留一位）")
    @PostMapping("/remove-actor")
    public CommonResult<Boolean> removeTaskActor(@Validated @RequestBody TaskRemoveActorDTO dto, HttpServletRequest request) {
        if (bpmIdempotencyGuard != null) {
            bpmIdempotencyGuard.guard(request, "remove-actor");
        }
        return CommonResult.success(processTaskService.removeTaskActor(dto, false));
    }
    @Operation(summary ="跳到指定节点任务")
    //@RequiresPermissions("flw:processTask:jump")
    @PostMapping("/jump")
    public CommonResult<Boolean> jump(@Validated @RequestBody TaskJumpDTO dto, HttpServletRequest request) {
        if (bpmIdempotencyGuard != null) {
            bpmIdempotencyGuard.guard(request, "jump");
        }
        return CommonResult.success(processTaskService.jump(dto, false));
    }
    @Operation(summary ="当前用户待办任务数量")
    //@RequiresPermissions("flw:processTask:countPendingApproval")
    @PostMapping("/count-pending-approval")
    public CommonResult<Long> countPendingApproval() {
        return CommonResult.success(processTaskService.countPendingApproval());
    }
    @Operation(summary ="查询流程实例ID的审批历史")
    //@RequiresPermissions("flw:processTask:reject")
    @PostMapping("/list-his-task/{instanceId}")
    public CommonResult<List<BpmHisTaskVO>> listHisTask(@PathVariable("instanceId") Long instanceId) {
        return CommonResult.success(processTaskService.listHisTaskByInstanceId(instanceId, false));
    }
    @Operation(summary ="任务催办")
    //@RequiresPermissions("flw:processTask:urge")
    @PostMapping("/urge/{instanceId}")
    public CommonResult<Boolean> urge(@PathVariable("instanceId") Long instanceId) {
        return CommonResult.success(processTaskService.urgeByInstanceId(instanceId));
    }

    @Operation(summary = "定时/延迟节点提前放行（发起人或管理员，到期前提前执行）")
    @PostMapping("/timer/early-release/{taskId}")
    public CommonResult<Boolean> earlyReleaseTimer(@PathVariable("taskId") Long taskId) {
        return CommonResult.success(processTaskService.earlyReleaseTimerTask(taskId));
    }

    @Operation(summary ="批量审批任务")
    @PostMapping("/batch-execute")
    public CommonResult<BatchExecuteResultVO> batchExecute(@Validated @RequestBody BatchExecuteTaskDTO dto,
                                                           HttpServletRequest request) {
        if (bpmIdempotencyGuard != null) {
            bpmIdempotencyGuard.guard(request, "batch-execute");
        }
        return CommonResult.success(processTaskService.batchExecuteTasks(dto));
    }

}
