package com.shengyu.module.bpm.controller.app;

import com.baomidou.mybatisplus.extension.plugins.pagination.Page;
import com.shengyu.framework.bpm.common.enums.TaskType;
import com.shengyu.framework.bpm.core.core.PageParam;
import com.shengyu.framework.common.pojo.CommonResult;
import com.shengyu.module.bpm.controller.admin.vo.dto.ListCategoryDTO;
import com.shengyu.module.bpm.controller.admin.vo.dto.ProcessApprovalDTO;
import com.shengyu.module.bpm.controller.admin.vo.dto.ProcessInfoDTO;
import com.shengyu.module.bpm.controller.admin.vo.dto.ProcessStartDTO;
import com.shengyu.module.bpm.controller.admin.vo.dto.ProcessTaskDTO;
import com.shengyu.module.bpm.controller.admin.vo.dto.RejectTaskDTO;
import com.shengyu.module.bpm.controller.admin.vo.dto.TaskAppendNodeDTO;
import com.shengyu.module.bpm.controller.admin.vo.dto.TaskApprovalDTO;
import com.shengyu.module.bpm.controller.admin.vo.dto.TaskTransferConfigureDTO;
import com.shengyu.module.bpm.controller.admin.vo.dto.TaskTransferDTO;
import com.shengyu.module.bpm.controller.admin.vo.vo.BpmProcessCategoryVO;
import com.shengyu.module.bpm.controller.admin.vo.vo.PendingApprovalTaskVO;
import com.shengyu.module.bpm.controller.admin.vo.vo.ProcessTaskVO;
import com.shengyu.module.bpm.controller.admin.vo.vo.TaskApprovalVO;
import com.shengyu.module.bpm.controller.admin.vo.vo.TaskTransferConfigureVO;
import com.shengyu.module.bpm.framework.bpm.FlowHelper;
import com.shengyu.module.bpm.service.IBpmProcessService;
import com.shengyu.module.bpm.service.IBpmProcessTaskService;
import com.shengyu.module.bpm.service.IBpmTransferConfigureService;
import io.swagger.v3.oas.annotations.Operation;
import io.swagger.v3.oas.annotations.tags.Tag;
import org.springframework.validation.annotation.Validated;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.RequestBody;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RestController;

import jakarta.annotation.Resource;
import java.util.List;

import static com.shengyu.framework.common.pojo.CommonResult.success;

/**
 * 移动端（Flutter APP）- 流程审批中心接口
 * 自动挂载于 /app-api/bpm/**
 *
 * @author 圣钰科技
 */
@Tag(name = "用户 APP - BPM 流程审批")
@RestController
@RequestMapping("/bpm")
@Validated
public class AppBpmController {

    @Resource
    private IBpmProcessService bpmProcessService;
    @Resource
    private IBpmProcessTaskService bpmProcessTaskService;
    @Resource
    private IBpmTransferConfigureService bpmTransferConfigureService;

    @Operation(summary = "查询可发起的流程分类列表")
    @PostMapping("/category-launch-list")
    public CommonResult<List<BpmProcessCategoryVO>> listLaunchCategories(@RequestBody(required = false) ListCategoryDTO dto) {
        return success(bpmProcessService.listLaunch(dto != null ? dto : new ListCategoryDTO()));
    }

    @Operation(summary = "发起流程")
    @PostMapping("/launch")
    public CommonResult<Long> launch(@Validated @RequestBody ProcessStartDTO dto) {
        return success(bpmProcessService.launchProcess(dto, FlowHelper.getBpmCreator(), false));
    }

    @Operation(summary = "我发起的流程分页")
    @PostMapping("/my-application/page")
    public CommonResult<Page<ProcessTaskVO>> myApplicationPage(@RequestBody PageParam<ProcessTaskDTO> pageParam) {
        return success(bpmProcessTaskService.pageMyApplication(pageParam));
    }

    @Operation(summary = "待我审批任务分页")
    @PostMapping("/pending-approval/page")
    public CommonResult<Page<PendingApprovalTaskVO>> pendingApprovalPage(@RequestBody PageParam<ProcessTaskDTO> pageParam) {
        return success(bpmProcessTaskService.pagePendingApproval(pageParam));
    }

    @Operation(summary = "我已审批任务分页")
    @PostMapping("/approved/page")
    public CommonResult<Page<ProcessTaskVO>> approvedPage(@RequestBody PageParam<ProcessTaskDTO> pageParam) {
        return success(bpmProcessTaskService.pageApproved(pageParam));
    }

    @Operation(summary = "抄送我的任务分页")
    @PostMapping("/cc/page")
    public CommonResult<Page<ProcessTaskVO>> ccPage(@RequestBody PageParam<ProcessTaskDTO> pageParam) {
        return success(bpmProcessTaskService.pageMyReceived(pageParam, TaskType.cc.getValue()));
    }

    @Operation(summary = "待办任务数量（用于角标）")
    @GetMapping("/pending-count")
    public CommonResult<Long> pendingCount() {
        return success(bpmProcessTaskService.countPendingApproval());
    }

    @Operation(summary = "获取流程审批详情（含表单与审批记录）")
    @PostMapping("/approval-info")
    public CommonResult<TaskApprovalVO> approvalInfo(@Validated @RequestBody ProcessInfoDTO dto) {
        return success(bpmProcessTaskService.approvalInfo(dto));
    }

    @Operation(summary = "审批通过")
    @PostMapping("/consent")
    public CommonResult<Boolean> consent(@Validated @RequestBody TaskApprovalDTO dto) {
        return success(bpmProcessTaskService.consent(dto, false));
    }

    @Operation(summary = "审批拒绝")
    @PostMapping("/rejection")
    public CommonResult<Boolean> rejection(@Validated @RequestBody TaskApprovalDTO dto) {
        return success(bpmProcessTaskService.rejection(dto, false));
    }

    @Operation(summary = "驳回/退回")
    @PostMapping("/rollback")
    public CommonResult<Boolean> rollback(@Validated @RequestBody RejectTaskDTO dto) {
        return success(bpmProcessTaskService.reject(dto, false));
    }

    @Operation(summary = "转办任务")
    @PostMapping("/transfer")
    public CommonResult<Boolean> transfer(@Validated @RequestBody TaskTransferDTO dto) {
        return success(bpmProcessTaskService.transfer(dto, false));
    }

    @Operation(summary = "加签任务")
    @PostMapping("/add-sign")
    public CommonResult<Boolean> addSign(@Validated @RequestBody TaskAppendNodeDTO dto) {
        return success(bpmProcessTaskService.appendNode(dto, false));
    }

    @Operation(summary = "撤销流程")
    @PostMapping("/revoke")
    public CommonResult<Boolean> revoke(@Validated @RequestBody ProcessApprovalDTO dto) {
        return success(bpmProcessTaskService.revoke(dto, FlowHelper.getBpmCreator(), false));
    }

    @Operation(summary = "获取我的工作委托/转办配置")
    @GetMapping("/transfer-configure/my")
    public CommonResult<TaskTransferConfigureVO> getMyTransferConfigure() {
        return success(bpmTransferConfigureService.getMyConfigure());
    }

    @Operation(summary = "保存我的工作委托/转办配置")
    @PostMapping("/transfer-configure/save-my")
    public CommonResult<Boolean> saveMyTransferConfigure(@Validated @RequestBody TaskTransferConfigureDTO dto) {
        return success(bpmTransferConfigureService.saveMyConfigure(dto));
    }
}
