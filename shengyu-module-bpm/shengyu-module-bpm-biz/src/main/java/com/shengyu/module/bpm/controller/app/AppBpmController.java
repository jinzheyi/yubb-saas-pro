package com.shengyu.module.bpm.controller.app;

import cn.hutool.core.text.CharSequenceUtil;
import com.baomidou.mybatisplus.extension.plugins.pagination.Page;
import com.shengyu.framework.bpm.common.base.core.util.BpmBeanUtils;
import com.shengyu.framework.bpm.common.enums.TaskType;
import com.shengyu.framework.bpm.common.util.BpmAssert;
import com.shengyu.framework.bpm.core.ai.BpmAiReviewResult;
import com.shengyu.framework.bpm.core.core.PageParam;
import com.shengyu.framework.bpm.core.entity.BpmTaskActor;
import com.shengyu.framework.common.exception.ServiceException;
import com.shengyu.framework.common.pojo.CommonResult;
import com.shengyu.framework.security.core.LoginUser;
import com.shengyu.framework.tenant.core.context.TenantContextHolder;
import com.shengyu.module.bpm.controller.admin.BpmDataSourceController;
import com.shengyu.module.bpm.controller.admin.vo.dto.BatchExecuteTaskDTO;
import com.shengyu.module.bpm.controller.admin.vo.dto.BpmAiReviewReqVO;
import com.shengyu.module.bpm.controller.admin.vo.dto.BpmProcessDTO;
import com.shengyu.module.bpm.controller.admin.vo.dto.ListCategoryDTO;
import com.shengyu.module.bpm.controller.admin.vo.dto.NextNodesDTO;
import com.shengyu.module.bpm.controller.admin.vo.dto.ProcessApprovalDTO;
import com.shengyu.module.bpm.controller.admin.vo.dto.ProcessInfoDTO;
import com.shengyu.module.bpm.controller.admin.vo.dto.ProcessStartDTO;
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
import com.shengyu.module.bpm.controller.admin.vo.dto.TaskTransferConfigureDTO;
import com.shengyu.module.bpm.controller.admin.vo.dto.TaskTransferDTO;
import com.shengyu.module.bpm.controller.admin.vo.vo.BatchExecuteResultVO;
import com.shengyu.module.bpm.controller.admin.vo.vo.BpmLaunchOverviewVO;
import com.shengyu.module.bpm.controller.admin.vo.vo.BpmProcessCategoryVO;
import com.shengyu.module.bpm.controller.admin.vo.vo.PendingApprovalTaskVO;
import com.shengyu.module.bpm.controller.admin.vo.vo.ProcessTaskVO;
import com.shengyu.module.bpm.controller.admin.vo.vo.TaskApprovalVO;
import com.shengyu.module.bpm.controller.admin.vo.vo.TaskTransferConfigureVO;
import com.shengyu.module.bpm.controller.admin.vo.vo.formtemplate.BpmFormTemplateVO;
import com.shengyu.module.bpm.dal.dataobject.BpmPrintTemplate;
import com.shengyu.module.bpm.framework.bpm.BpmHelper;
import com.shengyu.module.bpm.framework.bpm.UserSession;
import com.shengyu.module.bpm.service.BpmDataSourceService;
import com.shengyu.module.bpm.service.IBpmAiService;
import com.shengyu.module.bpm.service.IBpmFormTemplateService;
import com.shengyu.module.bpm.service.IBpmLaunchFavoriteService;
import com.shengyu.module.bpm.service.IBpmPrintTemplateService;
import com.shengyu.module.bpm.service.IBpmProcessService;
import com.shengyu.module.bpm.service.IBpmProcessTaskService;
import com.shengyu.module.bpm.service.IBpmTransferConfigureService;
import io.swagger.v3.oas.annotations.Operation;
import io.swagger.v3.oas.annotations.Parameter;
import io.swagger.v3.oas.annotations.tags.Tag;
import jakarta.annotation.Resource;
import jakarta.servlet.http.HttpServletRequest;
import jakarta.validation.constraints.NotEmpty;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.data.redis.core.StringRedisTemplate;
import org.springframework.validation.annotation.Validated;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PathVariable;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.RequestBody;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RequestParam;
import org.springframework.web.bind.annotation.RestController;

import java.time.Duration;
import java.util.List;
import java.util.Map;

import static com.shengyu.framework.common.pojo.CommonResult.success;

/**
 * 移动端（Flutter APP）- 流程审批中心非运维全流程接口
 * 自动挂载于 /app-api/bpm/**，与 Web 端成熟 BPM 契约 100% 同源对齐
 *
 * @author 圣钰科技
 */
@Tag(name = "用户 APP - BPM 流程审批")
@RestController
@RequestMapping("/bpm")
@Validated
public class AppBpmController {

    private static final String HEADER_IDEMPOTENCY_KEY = "X-Idempotency-Key";
    private static final Duration IDEMPOTENCY_TTL = Duration.ofSeconds(30);

    @Resource
    private IBpmProcessService bpmProcessService;
    @Resource
    private IBpmProcessTaskService bpmProcessTaskService;
    @Resource
    private IBpmTransferConfigureService bpmTransferConfigureService;
    @Resource
    private IBpmLaunchFavoriteService bpmLaunchFavoriteService;
    @Resource
    private IBpmFormTemplateService bpmFormTemplateService;
    @Resource
    private BpmDataSourceService bpmDataSourceService;
    @Resource
    private IBpmAiService bpmAiService;
    @Resource
    private IBpmPrintTemplateService bpmPrintTemplateService;
    @Resource
    private com.shengyu.framework.bpm.core.BpmEngine bpmEngine;
    @Autowired(required = false)
    private StringRedisTemplate stringRedisTemplate;

    // ==================== 1. 发起与门户 ====================

    @Operation(summary = "查询可发起的流程分类列表")
    @PostMapping("/category-launch-list")
    public CommonResult<List<BpmProcessCategoryVO>> listLaunchCategories(@RequestBody(required = false) ListCategoryDTO dto) {
        return success(bpmProcessService.listLaunch(dto != null ? dto : new ListCategoryDTO()));
    }

    @Operation(summary = "普通员工发起流程时获取流程详情（含完整表单 Schema 与发起权限校验）")
    @GetMapping("/launch-detail")
    public CommonResult<BpmProcessDTO> launchDetail(@RequestParam("id") Long id) {
        return success(bpmProcessService.getLaunchDtoById(id));
    }

    @Operation(summary = "获取当前用户的收藏与最近发起流程")
    @GetMapping("/launch-favorite/overview")
    public CommonResult<BpmLaunchOverviewVO> getLaunchFavoriteOverview() {
        return success(bpmLaunchFavoriteService.getOverview(requireUserId()));
    }

    @Operation(summary = "收藏或取消收藏流程")
    @PostMapping("/launch-favorite/toggle")
    public CommonResult<Boolean> toggleLaunchFavorite(@RequestParam("processId") Long processId) {
        return success(bpmLaunchFavoriteService.toggleFavorite(requireUserId(), processId));
    }

    @Operation(summary = "记录最近一次发起（Web 与移动端跨端同步）")
    @PostMapping("/launch-favorite/record-recent")
    public CommonResult<Boolean> recordLaunchRecent(@RequestParam("processId") Long processId) {
        LoginUser loginUser = UserSession.getLoginUser();
        if (loginUser != null && loginUser.getId() != null) {
            bpmLaunchFavoriteService.recordRecent(loginUser.getId(), processId);
        }
        return success(true);
    }

    @Operation(summary = "审批路由实时试算与自选节点查询（支持已有实例 instanceId 与发起前 processId）")
    @PostMapping("/next-nodes")
    public CommonResult<Map<String, Object>> nextNodes(@RequestBody Map<String, Object> body) {
        Object instanceIdObj = body != null ? body.get("instanceId") : null;
        if (instanceIdObj != null && !String.valueOf(instanceIdObj).isBlank()) {
            NextNodesDTO dto = new NextNodesDTO();
            dto.setInstanceId(Long.valueOf(String.valueOf(instanceIdObj)));
            Object argsObj = body.get("args");
            if (argsObj instanceof Map<?, ?> argsMap) {
                Map<String, Object> converted = new java.util.HashMap<>();
                argsMap.forEach((k, v) -> converted.put(String.valueOf(k), v));
                dto.setArgs(converted);
            }
            return success(bpmProcessTaskService.listNextNodes(dto));
        }

        Object processIdObj = body != null ? body.get("processId") : null;
        if (processIdObj == null || String.valueOf(processIdObj).isBlank()) {
            return success(Map.of("nodeModels", List.of()));
        }
        Long processId = Long.valueOf(String.valueOf(processIdObj));
        // 强制走发起权限与发布状态校验，防止越权探测未授权或未发布流程的节点结构
        BpmProcessDTO launchDto = bpmProcessService.getLaunchDtoById(processId);
        if (launchDto == null) {
            return success(Map.of("nodeModels", List.of()));
        }
        com.shengyu.framework.bpm.core.entity.BpmProcess proc = bpmProcessService.getById(processId);
        if (proc == null) {
            return success(Map.of("nodeModels", List.of()));
        }
        com.shengyu.framework.bpm.core.model.ProcessModel model = proc.model(true);
        if (model == null || model.getNodeConfig() == null) {
            return success(Map.of("nodeModels", List.of()));
        }
        Map<String, Object> previewArgs = new java.util.HashMap<>();
        Object argsObj = body.get("args");
        if (argsObj instanceof Map<?, ?> argsMap) {
            argsMap.forEach((k, v) -> previewArgs.put(String.valueOf(k), v));
        }
        Object processFormObj = body.get("processForm");
        if (processFormObj instanceof String pf && !pf.isBlank()) {
            try {
                Map<String, Object> parsedForm = com.shengyu.module.bpm.framework.bpm.BpmFormHelper.convertArgs(pf);
                if (parsedForm != null) {
                    previewArgs.putAll(parsedForm);
                }
            } catch (Exception ignored) {
            }
        }
        List<com.shengyu.framework.bpm.core.model.NodeModel> nodes = new java.util.ArrayList<>();
        com.shengyu.framework.bpm.core.core.Execution previewExecution = new com.shengyu.framework.bpm.core.core.Execution(
                bpmEngine, model, BpmHelper.getBpmCreator(), null, previewArgs);
        collectPreviewNodes(model.getNodeConfig().getChildNode(), previewExecution, nodes, new java.util.HashSet<>(), 0);
        return success(Map.of("nodeModels", nodes));
    }

    private void collectPreviewNodes(com.shengyu.framework.bpm.core.model.NodeModel cursor,
                                     com.shengyu.framework.bpm.core.core.Execution previewExecution,
                                     List<com.shengyu.framework.bpm.core.model.NodeModel> collector,
                                     java.util.Set<String> visited,
                                     int depth) {
        if (cursor == null || depth > 30) {
            return;
        }
        if (cursor.getNodeKey() != null && !visited.add(cursor.getNodeKey())) {
            return;
        }
        if (cursor.getType() != null && cursor.getType() == 1) {
            collector.add(cursor.cloneBaseInfo());
        }
        var condHandler = bpmEngine.getContext() != null ? bpmEngine.getContext().getBpmConditionHandler() : null;
        if (cursor.getConditionNodes() != null && !cursor.getConditionNodes().isEmpty()) {
            boolean evaluated = false;
            if (condHandler != null) {
                try {
                    var matched = condHandler.getConditionNode(bpmEngine.getContext(), previewExecution, cursor);
                    if (matched.isPresent()) {
                        evaluated = true;
                        if (matched.get().getChildNode() != null) {
                            collectPreviewNodes(matched.get().getChildNode(), previewExecution, collector, visited, depth + 1);
                        }
                    }
                } catch (Exception ignored) {
                }
            }
            if (!evaluated) {
                for (var branch : cursor.getConditionNodes()) {
                    if (branch != null && branch.getChildNode() != null) {
                        collectPreviewNodes(branch.getChildNode(), previewExecution, collector, visited, depth + 1);
                    }
                }
            }
        }
        if (cursor.getParallelNodes() != null) {
            for (var branch : cursor.getParallelNodes()) {
                if (branch != null && branch.getChildNode() != null) {
                    collectPreviewNodes(branch.getChildNode(), previewExecution, collector, visited, depth + 1);
                }
            }
        }
        if (cursor.getInclusiveNodes() != null && !cursor.getInclusiveNodes().isEmpty()) {
            boolean evaluated = false;
            if (condHandler != null) {
                try {
                    var matchedList = condHandler.getInclusiveNodes(bpmEngine.getContext(), previewExecution, cursor);
                    if (matchedList.isPresent()) {
                        evaluated = true;
                        for (var branch : matchedList.get()) {
                            if (branch != null && branch.getChildNode() != null) {
                                collectPreviewNodes(branch.getChildNode(), previewExecution, collector, visited, depth + 1);
                            }
                        }
                    }
                } catch (Exception ignored) {
                }
            }
            if (!evaluated) {
                for (var branch : cursor.getInclusiveNodes()) {
                    if (branch != null && branch.getChildNode() != null) {
                        collectPreviewNodes(branch.getChildNode(), previewExecution, collector, visited, depth + 1);
                    }
                }
            }
        }
        collectPreviewNodes(cursor.getChildNode(), previewExecution, collector, visited, depth + 1);
    }

    @Operation(summary = "发起流程 / 暂存草稿（支持 X-Idempotency-Key 30s 防重）")
    @PostMapping("/launch")
    public CommonResult<Long> launch(@Validated @RequestBody ProcessStartDTO dto, HttpServletRequest request) {
        guardIdempotency(request, "launch");
        Long instanceId = bpmProcessService.launchProcess(dto, BpmHelper.getBpmCreator(), false);
        if (instanceId != null && !dto.isSaveAsDraft() && dto.getProcessId() != null) {
            LoginUser loginUser = UserSession.getLoginUser();
            if (loginUser != null && loginUser.getId() != null) {
                bpmLaunchFavoriteService.recordRecent(loginUser.getId(), dto.getProcessId());
            }
        }
        return success(instanceId);
    }

    // ==================== 2. 审批列表（对齐 Web 5 大办理列表） ====================

    @Operation(summary = "待我审批任务分页（已含角色/部门候选待办）")
    @PostMapping("/pending-approval/page")
    public CommonResult<Page<PendingApprovalTaskVO>> pendingApprovalPage(@RequestBody PageParam<ProcessTaskDTO> pageParam) {
        return success(bpmProcessTaskService.pagePendingApproval(pageParam));
    }

    @Operation(summary = "我发起的流程分页（传 data.instanceState=-1 即查草稿箱）")
    @PostMapping("/my-application/page")
    public CommonResult<Page<ProcessTaskVO>> myApplicationPage(@RequestBody PageParam<ProcessTaskDTO> pageParam) {
        return success(bpmProcessTaskService.pageMyApplication(pageParam));
    }

    @Operation(summary = "抄送我的任务分页")
    @PostMapping("/cc/page")
    public CommonResult<Page<ProcessTaskVO>> ccPage(@RequestBody PageParam<ProcessTaskDTO> pageParam) {
        return success(bpmProcessTaskService.pageMyReceived(pageParam, TaskType.cc.getValue()));
    }

    @Operation(summary = "我已审批任务分页")
    @PostMapping("/approved/page")
    public CommonResult<Page<ProcessTaskVO>> approvedPage(@RequestBody PageParam<ProcessTaskDTO> pageParam) {
        return success(bpmProcessTaskService.pageApproved(pageParam));
    }

    @Operation(summary = "待办任务数量（用于角标）")
    @GetMapping("/pending-count")
    public CommonResult<Long> pendingCount() {
        return success(bpmProcessTaskService.countPendingApproval());
    }

    // ==================== 3. 审批详情与办理动作 ====================

    @Operation(summary = "获取流程审批详情（含表单、字段权限、子表单、父子实例与审批记录）")
    @PostMapping("/approval-info")
    public CommonResult<TaskApprovalVO> approvalInfo(@Validated @RequestBody ProcessInfoDTO dto) {
        return success(bpmProcessTaskService.approvalInfo(dto));
    }

    @Operation(summary = "查询表单模板详情（加载节点附加子表单 Schema 必需）")
    @GetMapping("/form-template/get")
    public CommonResult<BpmFormTemplateVO> getFormTemplate(@RequestParam("id") Long id) {
        return success(BpmBeanUtils.toBean(bpmFormTemplateService.getById(id), BpmFormTemplateVO.class));
    }

    @Operation(summary = "查询可选退回的历史节点列表")
    @PostMapping("/previous-nodes/{taskId}")
    public CommonResult<List<Map<String, String>>> previousNodes(@PathVariable("taskId") Long taskId) {
        return success(bpmProcessTaskService.listPreviousNodes(taskId));
    }

    @Operation(summary = "审批同意")
    @PostMapping("/consent")
    public CommonResult<Boolean> consent(@Validated @RequestBody TaskApprovalDTO dto, HttpServletRequest request) {
        guardIdempotency(request, "consent");
        return success(bpmProcessTaskService.consent(dto, false));
    }

    @Operation(summary = "审批驳回（按节点驳回策略）")
    @PostMapping("/rejection")
    public CommonResult<Boolean> rejection(@Validated @RequestBody TaskApprovalDTO dto, HttpServletRequest request) {
        guardIdempotency(request, "rejection");
        return success(bpmProcessTaskService.rejection(dto, false));
    }

    @Operation(summary = "审批拒绝（直接终止流程）")
    @PostMapping("/refuse")
    public CommonResult<Boolean> refuse(@Validated @RequestBody TaskRefuseDTO dto, HttpServletRequest request) {
        guardIdempotency(request, "refuse");
        return success(bpmProcessTaskService.refuse(dto, false));
    }

    @Operation(summary = "退回至指定历史节点（对齐 Web rollbackDialog）")
    @PostMapping("/jump")
    public CommonResult<Boolean> jump(@Validated @RequestBody TaskJumpDTO dto, HttpServletRequest request) {
        guardIdempotency(request, "jump");
        return success(bpmProcessTaskService.jump(dto, false));
    }

    @Operation(summary = "驳回至上一步任务")
    @PostMapping("/rollback")
    public CommonResult<Boolean> rollback(@Validated @RequestBody RejectTaskDTO dto, HttpServletRequest request) {
        guardIdempotency(request, "rollback");
        return success(bpmProcessTaskService.reject(dto, false));
    }

    @Operation(summary = "转办任务")
    @PostMapping("/transfer")
    public CommonResult<Boolean> transfer(@Validated @RequestBody TaskTransferDTO dto, HttpServletRequest request) {
        guardIdempotency(request, "transfer");
        return success(bpmProcessTaskService.transfer(dto, false));
    }

    @Operation(summary = "加签任务（前加签 type=9 / 后加签 type=11）")
    @PostMapping("/add-sign")
    public CommonResult<Boolean> addSign(@Validated @RequestBody TaskAppendNodeDTO dto, HttpServletRequest request) {
        guardIdempotency(request, "add-sign");
        return success(bpmProcessTaskService.appendNode(dto, false));
    }

    @Operation(summary = "查询当前任务可减签审批人列表")
    @GetMapping("/actors/{taskId}")
    public CommonResult<List<BpmTaskActor>> listTaskActors(@PathVariable("taskId") Long taskId) {
        return success(bpmProcessTaskService.listTaskActors(taskId));
    }

    @Operation(summary = "减签任务（移除部分审批人，至少保留一位）")
    @PostMapping("/remove-actor")
    public CommonResult<Boolean> removeActor(@Validated @RequestBody TaskRemoveActorDTO dto, HttpServletRequest request) {
        guardIdempotency(request, "remove-actor");
        return success(bpmProcessTaskService.removeTaskActor(dto, false));
    }

    @Operation(summary = "手动抄送任务")
    @PostMapping("/carbon-copy")
    public CommonResult<Boolean> carbonCopy(@Validated @RequestBody TaskCarbonCopyDTO dto) {
        return success(bpmProcessTaskService.carbonCopy(dto, false));
    }

    @Operation(summary = "抄送单据标记已阅")
    @PostMapping("/cc-viewed")
    public CommonResult<Boolean> ccViewed(@Validated @RequestBody TaskCirculateViewDTO dto) {
        return success(bpmProcessTaskService.ccViewed(dto));
    }

    @Operation(summary = "审批评论互动")
    @PostMapping("/comment")
    public CommonResult<Boolean> comment(@Validated @RequestBody ProcessApprovalDTO dto) {
        return success(bpmProcessTaskService.comment(dto));
    }

    @Operation(summary = "发起人催办（60 分钟防刷冷却）")
    @PostMapping("/urge/{instanceId}")
    public CommonResult<Boolean> urge(@PathVariable("instanceId") Long instanceId) {
        return success(bpmProcessTaskService.urgeByInstanceId(instanceId));
    }

    @Operation(summary = "撤销流程")
    @PostMapping("/revoke")
    public CommonResult<Boolean> revoke(@Validated @RequestBody ProcessApprovalDTO dto) {
        return success(bpmProcessTaskService.revoke(dto, BpmHelper.getBpmCreator(), false));
    }

    @Operation(summary = "已办任务收回")
    @PostMapping("/reclaim")
    public CommonResult<Boolean> reclaim(@Validated @RequestBody TaskReclaimDTO dto) {
        return success(bpmProcessTaskService.reclaim(dto, BpmHelper.getBpmCreator(), false));
    }

    @Operation(summary = "删除草稿或允许删除的流程实例")
    @PostMapping("/process-instance/remove")
    public CommonResult<Boolean> removeProcessInstances(@NotEmpty @RequestBody List<Long> instanceIds) {
        Long userId = requireUserId();
        return success(bpmProcessService.removeProcessByInstanceIds(instanceIds, String.valueOf(userId), false));
    }

    @Operation(summary = "定时/延迟节点提前放行")
    @PostMapping("/timer/early-release/{taskId}")
    public CommonResult<Boolean> earlyReleaseTimer(@PathVariable("taskId") Long taskId) {
        return success(bpmProcessTaskService.earlyReleaseTimerTask(taskId));
    }

    @Operation(summary = "待办批量审批（自动跳过含必填子表单单据）")
    @PostMapping("/batch-execute")
    public CommonResult<BatchExecuteResultVO> batchExecute(@Validated @RequestBody BatchExecuteTaskDTO dto,
                                                           HttpServletRequest request) {
        guardIdempotency(request, "batch-execute");
        return success(bpmProcessTaskService.batchExecuteTasks(dto));
    }

    // ==================== 4. 动态数据源、AI 审单与套打 ====================

    @Operation(summary = "运行态执行动态表单数据源查询")
    @PostMapping("/datasource/execute")
    public CommonResult<Object> executeDataSource(@RequestBody BpmDataSourceController.ExecuteReq req) {
        Long processInstanceId = req.getProcessInstanceId() == null
                || String.valueOf(req.getProcessInstanceId()).trim().isEmpty()
                ? null : Long.valueOf(String.valueOf(req.getProcessInstanceId()).trim());
        return success(bpmDataSourceService.execute(req.getDsCode(), req.getParams(), processInstanceId));
    }

    @Operation(summary = "AI 审单助手：生成单据摘要、风险点与审批建议")
    @PostMapping("/ai/review-summary")
    public CommonResult<BpmAiReviewResult> aiReviewSummary(@Validated @RequestBody BpmAiReviewReqVO reqVO) {
        return success(bpmAiService.reviewSummary(reqVO));
    }

    @Operation(summary = "按表单模板获取可用套打模板")
    @GetMapping("/print-template/list-by-form")
    @Parameter(name = "formTemplateId", description = "表单模板ID", required = false)
    public CommonResult<List<BpmPrintTemplate>> listPrintTemplates(
            @RequestParam(value = "formTemplateId", required = false) Long formTemplateId) {
        return success(bpmPrintTemplateService.listByFormTemplate(formTemplateId));
    }

    // ==================== 5. 个人工作委托 ====================

    @Operation(summary = "获取我的工作委托/转办配置")
    @GetMapping("/transfer-configure/my")
    public CommonResult<TaskTransferConfigureVO> getMyTransferConfigure() {
        return success(bpmTransferConfigureService.getMyConfigure());
    }

    @Operation(summary = "保存我的工作委托/转办配置（对齐 Web，userId 由服务端自动注入）")
    @PostMapping("/transfer-configure/save-my")
    public CommonResult<Boolean> saveMyTransferConfigure(@RequestBody TaskTransferConfigureDTO dto) {
        return success(bpmTransferConfigureService.saveMyConfigure(dto));
    }

    // ==================== 内部工具 ====================

    private Long requireUserId() {
        LoginUser loginUser = UserSession.getLoginUser();
        BpmAssert.isTrue(loginUser == null || loginUser.getId() == null, "请先登录");
        return loginUser.getId();
    }

    private void guardIdempotency(HttpServletRequest request, String action) {
        if (request == null || stringRedisTemplate == null) {
            return;
        }
        String key = request.getHeader(HEADER_IDEMPOTENCY_KEY);
        if (CharSequenceUtil.isBlank(key)) {
            return;
        }
        LoginUser loginUser = UserSession.getLoginUser();
        String uid = loginUser != null && loginUser.getId() != null ? String.valueOf(loginUser.getId()) : "0";
        String tid = TenantContextHolder.getTenantId() != null ? String.valueOf(TenantContextHolder.getTenantId()) : "0";
        String redisKey = "bpm:idem:" + tid + ":" + uid + ":" + action + ":" + key.trim();
        Boolean acquired = stringRedisTemplate.opsForValue().setIfAbsent(redisKey, "1", IDEMPOTENCY_TTL);
        if (Boolean.FALSE.equals(acquired)) {
            throw new ServiceException(429, "请勿重复提交，请求正在处理中");
        }
    }
}
