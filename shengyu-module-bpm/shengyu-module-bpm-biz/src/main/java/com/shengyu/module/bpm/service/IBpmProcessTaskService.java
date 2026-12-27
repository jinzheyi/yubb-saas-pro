package com.shengyu.module.bpm.service;

import com.baomidou.mybatisplus.extension.plugins.pagination.Page;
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
import com.shengyu.module.bpm.controller.admin.vo.vo.BpmInstanceSimpleVO;
import com.shengyu.module.bpm.controller.admin.vo.vo.PendingApprovalTaskVO;
import com.shengyu.module.bpm.controller.admin.vo.vo.PendingClaimTaskVO;
import com.shengyu.module.bpm.controller.admin.vo.vo.ProcessTaskVO;
import com.shengyu.module.bpm.controller.admin.vo.vo.TaskApprovalVO;
import com.shengyu.framework.bpm.core.core.BpmCreator;
import com.shengyu.framework.bpm.core.core.PageParam;
import com.shengyu.framework.bpm.core.entity.BpmTask;
import com.shengyu.framework.bpm.core.entity.BpmTaskActor;
import com.shengyu.module.bpm.dal.dataobject.BpmProcessApproval;
import java.util.List;
import java.util.Map;

/**
 * 流程任务 服务
 *
 * @author 圣钰科技
 * @since 2023-12-11
 */
public interface IBpmProcessTaskService {

    /**
     * 待认领任务分页列
     */
    Page<PendingClaimTaskVO> pagePendingClaim(PageParam<ProcessTaskDTO> pageParam);

    /**
     * 待审批任务分页列
     */
    Page<PendingApprovalTaskVO> pagePendingApproval(PageParam<ProcessTaskDTO> pageParam);

    /**
     * 所在有待审批任务分页列表
     */
    Page<PendingApprovalTaskVO> pageAllPendingApproval(PageParam<ProcessTaskDTO> pageParam);

    /**
     * 我的申请任务分页列表
     */
    Page<ProcessTaskVO> pageMyApplication(PageParam<ProcessTaskDTO> pageParam);

    /**
     * 我收到的任务分页列表
     */
    Page<ProcessTaskVO> pageMyReceived(PageParam<ProcessTaskDTO> pageParam, Integer taskType);

    /**
     * 已审批任务分页列
     */
    Page<ProcessTaskVO> pageApproved(PageParam<ProcessTaskDTO> pageParam);

    /**
     * 所在有已审批任务分页列表
     */
    Page<PendingApprovalTaskVO> pageAllApproved(PageParam<ProcessTaskDTO> pageParam);

    /**
     * 审批信息
     */
    TaskApprovalVO approvalInfo(ProcessInfoDTO dto);

    /**
     * 审批记录
     *
     */
    List<BpmProcessApproval> processApprovals(ProcessInfoDTO dto);

    /**
     * 根据任务ID查询以前的节点Map列表
     *
     * @param taskId 任务ID
     */
    List<Map<String, String>> listPreviousNodes(Long taskId);

    /**
     * 根据流程实例ID查询所有已审批过的节点名称列表（发起人+审批节点）
     *
     * @param instanceId 流程实例ID
     */
    List<Map<String, String>> listApprovedNodes(Long instanceId);

    /**
     * 获取下一个节点列
     *
     * @param dto {@link NextNodesDTO}
     */
    Map<String, Object> listNextNodes(NextNodesDTO dto);

    /**
     * 设置任务为已阅状态?
     *
     * @param taskId 任务ID
     */
    boolean viewed(Long taskId);

    /**
     * 设置抄送已阅
     * @param dto 入参
     * @return  结果
     */
    boolean ccViewed(TaskCirculateViewDTO dto);

    /**
     * 设置传阅已阅
     * @param dto 入参
     * @return  结果
     */
    boolean circulateViewed(TaskCirculateViewDTO dto);

    /**
     * 收回任务
     */
    boolean reclaim(TaskReclaimDTO dto, BpmCreator flowCreator, boolean isMonitor);

    /**
     * 认领任务
     *
     * @param taskId      任务ID
     * @param flowCreator 任务创建人?
     */
    boolean claim(Long taskId, BpmCreator flowCreator, boolean isMonitor);

    /**
     * 流程实例撤销（用于错误发起审批申请，发起人主动撤销
     */
    boolean revoke(ProcessApprovalDTO dto, BpmCreator flowCreator, boolean isMonitor);

    /**
     * 执行流程任务
     */
    boolean execute(ExecuteTaskDTO dto, boolean isMonitor);

    /**
     * 查询流程实例ID的审批历
     *
     * @param instanceId 流程实例ID
     * @return 审批历史VO列表
     */
    List<BpmHisTaskVO> listHisTaskByInstanceId(Long instanceId, boolean isMonitor);

    /**
     * 驳回至上一步任务
     */
    boolean reject(RejectTaskDTO dto, boolean isMonitor);

    /**
     * 手动抄送
     */
    boolean carbonCopy(TaskCarbonCopyDTO dto, boolean isMonitor);

    /**
     * 手动传阅
     * @param dto 入参 数据
     * @return  结果
     */
    boolean manualCirculate(ManualCirculateDTO dto, boolean isMonitor);

    /**
     * 转交
     * @param dto 入参 数据
     * @param isMonitor  是否监控场景，true 监控场景，false 非监控场
     * @return  结果
     */
    boolean transfer(TaskTransferDTO dto, boolean isMonitor);

    /**
     * 审批评论
     */
    boolean comment(ProcessApprovalDTO dto);

    /**
     * 审批同意
     * @param dto 入参 数据
     * @param isMonitor 是否监控场景，true 监控场景，false 非监控场
     * @return  结果
     */
    boolean consent(TaskApprovalDTO dto, boolean isMonitor);

    /**
     * 审批拒绝
     */
    boolean rejection(TaskApprovalDTO dto, boolean isMonitor);

    /**
     * 审批拒绝,直接就是终止流程
     * @param dto 入参 数据
     * @return 结果
     */
    boolean refuse(TaskRefuseDTO dto, boolean isMonitor);

    /**
     * 加签
     */
    boolean appendNode(TaskAppendNodeDTO dto, boolean isMonitor);

    /**
     * 查询当前活跃任务的审批参与者列表（用于减签选择）
     */
    List<BpmTaskActor> listTaskActors(Long taskId);

    /**
     * 减签（移除当前任务的部分参与者，至少需保留一位审批人）
     */
    boolean removeTaskActor(TaskRemoveActorDTO dto, boolean isMonitor);

    /**
     * 执行节点跳转任务
     * @param dto 入参 数据
     * @param isMonitor 是否监控场景，true 监控场景，false 非监控场
     * @return  结果
     */
    boolean jump(TaskJumpDTO dto, boolean isMonitor);

    /**
     * 当前用户待办任务数量
     */
    Long countPendingApproval();

    /**
     * 按指定用户ID统计待我审批任务数量（支持异步线程与跨用户角标聚合）
     */
    Long countPendingApproval(Long userId);

    /**
     * 流程任务催办
     */
    boolean urgeByInstanceId(Long instanceId);

    /**
     * 定时/延迟节点提前放行：到期前提前执行该定时器任务（无需等待自动执行）。
     * 权限：流程发起人或管理员。
     *
     * @param taskId 定时器任务ID
     * @return 是否放行成功
     */
    boolean earlyReleaseTimerTask(Long taskId);

    /**
     * 当前节点处理人参与父节点审批
     *
     * @param parentTaskId 父任务ID
     * @param actorId 参与者?
     * @return true 成功 false 失败
     */
    boolean approvedParentNode(Long parentTaskId, String actorId);

    /**
     * 当前节点处理人参与父节点审批通过
     * @param flwTask 当前任务
     * @param actorId 参与者?
     * @return true 成功 false 失败
     */
    boolean approvedCompleteParentNode(BpmTask flwTask, String actorId);

    /**
     * 当前节点处理人参与过历史任务审批
     * @param flwTask 当前任务
     * @param actorId 参与者?
     * @return true 成功 false 失败
     */
    boolean approvedCompleteAllNode(BpmTask flwTask, String actorId);

    /**
     * 流程实例基本信息
     */
    BpmInstanceSimpleVO approvalInstance(Long instanceId);

    /**
     * 获取任务处理
     * @param flwTask 任务
     * @return 处理
     */
    List<BpmTaskActor> getTaskActorList(BpmTask flwTask);

    /**
     * 校验当前登录用户对指定流程实例是否具备读取权限（发起人/当前或历史参与者/抄送传阅接收人/监控管理员）
     */
    void assertInstanceReadable(Long instanceId);

    /**
     * 批量审批（自动跳过含附加子表单或需人工选人的任务）
     */
    BatchExecuteResultVO batchExecuteTasks(BatchExecuteTaskDTO dto);

}

