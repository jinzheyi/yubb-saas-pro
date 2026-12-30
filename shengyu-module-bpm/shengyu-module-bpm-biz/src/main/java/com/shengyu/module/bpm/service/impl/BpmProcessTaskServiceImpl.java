package com.shengyu.module.bpm.service.impl;

import cn.hutool.core.collection.CollUtil;
import cn.hutool.core.text.CharSequenceUtil;
import cn.hutool.core.util.BooleanUtil;
import com.baomidou.mybatisplus.core.toolkit.Wrappers;
import com.baomidou.mybatisplus.extension.plugins.pagination.Page;
import com.shengyu.framework.common.exception.ServiceException;
import com.shengyu.framework.common.util.json.JsonUtils;
import com.shengyu.framework.common.pojo.CommonResult;
import com.shengyu.module.bpm.framework.bpm.UserSession;
import com.shengyu.module.bpm.framework.bpm.BpmFormHelper;
import com.shengyu.module.bpm.framework.bpm.BpmHelper;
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
import com.shengyu.module.bpm.controller.admin.vo.dto.TaskAssigneeDTO;
import com.shengyu.module.bpm.controller.admin.vo.dto.TaskCarbonCopyDTO;
import com.shengyu.module.bpm.controller.admin.vo.dto.TaskCirculateViewDTO;
import com.shengyu.module.bpm.controller.admin.vo.dto.TaskJumpDTO;
import com.shengyu.module.bpm.controller.admin.vo.dto.TaskReclaimDTO;
import com.shengyu.module.bpm.controller.admin.vo.dto.TaskRefuseDTO;
import com.shengyu.module.bpm.controller.admin.vo.dto.TaskRemoveActorDTO;
import com.shengyu.module.bpm.controller.admin.vo.dto.TaskTransferDTO;
import com.shengyu.module.bpm.controller.admin.vo.vo.BatchExecuteResultVO;
import com.shengyu.module.bpm.controller.admin.vo.vo.BpmHisTaskActorVO;
import com.shengyu.module.bpm.controller.admin.vo.vo.BpmPendingTimerTaskVO;
import com.shengyu.module.bpm.controller.admin.vo.vo.BpmHisTaskVO;
import com.shengyu.module.bpm.controller.admin.vo.vo.BpmInstanceSimpleVO;
import com.shengyu.module.bpm.controller.admin.vo.vo.PendingApprovalTaskVO;
import com.shengyu.module.bpm.controller.admin.vo.vo.PendingClaimTaskVO;
import com.shengyu.module.bpm.controller.admin.vo.vo.ProcessTaskVO;
import com.shengyu.module.bpm.controller.admin.vo.vo.TaskApprovalVO;
import com.shengyu.framework.bpm.core.entity.*;
import com.shengyu.module.bpm.dal.mysql.BpmHisInstanceExtMapper;
import com.shengyu.module.bpm.dal.mysql.BpmHisTaskExtMapper;
import com.shengyu.module.bpm.dal.mysql.BpmProcessExtMapper;
import com.shengyu.module.bpm.dal.mysql.BpmTaskExtMapper;
import com.shengyu.module.bpm.dal.mysql.BpmQueryMapper;
import com.shengyu.module.bpm.service.IBpmFormTemplateService;
import com.shengyu.module.bpm.service.IBpmProcessApprovalService;
import com.shengyu.module.bpm.service.IBpmProcessCategoryService;
import com.shengyu.module.bpm.service.IBpmProcessConfigureService;
import com.shengyu.module.bpm.service.IBpmProcessFormService;
import com.shengyu.module.bpm.service.IBpmProcessTaskService;
import com.shengyu.module.bpm.service.IBpmInstanceExtInfoService;
import com.shengyu.framework.bpm.core.BpmDataTransfer;
import com.shengyu.framework.bpm.core.BpmEngine;
import com.shengyu.framework.bpm.core.TaskService;
import com.shengyu.framework.bpm.core.assist.DateUtils;
import com.shengyu.framework.bpm.common.result.BpmApiErrorCode;
import com.shengyu.framework.bpm.common.core.CcArgs;
import com.shengyu.framework.bpm.common.core.CirculateArgs;
import com.shengyu.framework.bpm.core.core.Execution;
import com.shengyu.framework.bpm.common.core.FileArgs;
import com.shengyu.framework.bpm.core.core.BpmCreator;
import com.shengyu.framework.bpm.core.core.BpmContext;
import com.shengyu.framework.bpm.core.core.PageParam;
import com.shengyu.framework.bpm.common.enums.ActorType;
import com.shengyu.framework.bpm.common.enums.InstanceState;
import com.shengyu.framework.bpm.common.enums.PerformType;
import com.shengyu.framework.bpm.common.enums.ProcessType;
import com.shengyu.framework.bpm.common.enums.TaskType;
import com.shengyu.framework.bpm.common.util.BpmAssert;
import com.shengyu.framework.bpm.core.mapper.BpmExtInstanceMapper;
import com.shengyu.framework.bpm.core.mapper.BpmHisTaskActorMapper;
import com.shengyu.framework.bpm.core.mapper.BpmTaskActorMapper;
import com.shengyu.framework.bpm.core.model.ApprovalContent;
import com.shengyu.framework.bpm.core.model.BpmProcessSetting;
import com.shengyu.framework.bpm.core.model.ModelHelper;
import com.shengyu.framework.bpm.core.model.NodeAssignee;
import com.shengyu.framework.bpm.core.model.NodeModel;
import com.shengyu.framework.bpm.core.model.ProcessModel;
import com.shengyu.framework.bpm.common.util.BpmJacksonUtils;
import com.shengyu.module.bpm.dal.dataobject.BpmFormTemplate;
import com.shengyu.module.bpm.dal.dataobject.BpmProcessApproval;

import java.util.*;
import java.util.stream.Collectors;
import jakarta.annotation.Resource;
import jakarta.validation.constraints.NotNull;
import lombok.extern.slf4j.Slf4j;
import cn.hutool.core.collection.CollUtil;
import cn.hutool.core.map.MapUtil;
import cn.hutool.core.util.ObjectUtil;
import cn.hutool.core.util.StrUtil;
import com.shengyu.framework.security.core.LoginUser;
import com.shengyu.module.bpm.framework.bpm.BpmSystemUserHelper;
import com.shengyu.module.bpm.framework.bpm.BpmNodeHandlerExecutor;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.context.annotation.Lazy;
import com.shengyu.module.system.api.notify.NotifyMessageSendApi;
import com.shengyu.module.system.api.notify.dto.NotifySendSingleToUserReqDTO;
import com.shengyu.module.system.api.user.AdminUserApi;
import com.shengyu.module.system.api.user.dto.AdminUserRespDTO;
import org.springframework.data.redis.core.StringRedisTemplate;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

/**
 * 流程任务 服务实现
 *
 * @author 圣钰科技
 * @since 2023-12-11
 */
@Slf4j
@Service
public class BpmProcessTaskServiceImpl implements IBpmProcessTaskService {

    @Resource
    private BpmQueryMapper bpmQueryMapper;
    @Autowired(required = false)
    private NotifyMessageSendApi notifyMessageSendApi;
    @Autowired(required = false)
    private StringRedisTemplate stringRedisTemplate;
    @Resource
    private BpmTaskExtMapper bpmTaskExtMapper;
    @Resource
    private BpmHisInstanceExtMapper bpmHisInstanceExtMapper;
    @Resource
    private IBpmInstanceExtInfoService bpmInstanceExtInfoService;
    @Resource
    private BpmExtInstanceMapper extInstanceMapper;
    @Resource
    private BpmHisTaskExtMapper bpmHisTaskExtMapper;
    @Resource
    private BpmEngine bpmEngine;
    @Resource
    private IBpmProcessApprovalService bpmProcessApprovalService;
    @Resource
    private IBpmProcessFormService bpmProcessFormService;
    @Resource
    private IBpmFormTemplateService bpmFormTemplateService;
    @Resource
    private IBpmProcessConfigureService bpmProcessConfigureService;
    @Resource
    private IBpmProcessCategoryService bpmProcessCategoryService;
    @Resource
    private BpmTaskActorMapper bpmTaskActorMapper;
    @Resource
    private BpmHisTaskActorMapper bpmHisTaskActorMapper;
    @Resource
    private BpmProcessExtMapper bpmProcessExtMapper;
    @Resource
    private BpmSystemUserHelper bpmSystemUserHelper;

    @Lazy
    @Autowired(required = false)
    private BpmNodeHandlerExecutor bpmNodeHandlerExecutor;

    @Autowired(required = false)
    private com.shengyu.module.bpm.framework.bpm.BpmTaskSubmitGuard taskSubmitGuard;
    @Autowired(required = false)
    private com.shengyu.module.bpm.service.IBpmUserSignatureService bpmUserSignatureService;
    @Resource
    private AdminUserApi adminUserApi;

    @Override
    public Page<PendingClaimTaskVO> pagePendingClaim(PageParam<ProcessTaskDTO> pageParam) {
        ProcessTaskDTO dto = this.getProcessTaskDTO(pageParam);
        Page<PendingClaimTaskVO> page = pageParam.page();
        List<String> roleIds = bpmSystemUserHelper.getUserRoleIdStrs(dto.getUserId());
        String deptId = bpmSystemUserHelper.getUserDeptIdStr(dto.getUserId());
        List<Long> bpmTaskActorIdList = new ArrayList<>();
        if (CollUtil.isNotEmpty(roleIds)) {
            bpmTaskActorIdList.addAll(bpmTaskActorMapper.selectListByActorIdListAndActorType(roleIds, ActorType.role.getValue())
              .stream().map(BpmTaskActor::getId).collect(Collectors.toList()));
        }
        // 对应部门所属的待认领任务
        if (StrUtil.isNotBlank(deptId)) {
            bpmTaskActorIdList.addAll(bpmTaskActorMapper.selectListByActorIdListAndActorType(
                Collections.singletonList(deptId), ActorType.department.getValue())
              .stream().map(BpmTaskActor::getId).collect(Collectors.toList()));
        }
        Page<PendingClaimTaskVO> pendingClaimTaskVOPage = bpmTaskExtMapper.selectPagePendingClaim(page, dto, bpmTaskActorIdList);
        
        // 填充processModeName
        fillProcessModeName(pendingClaimTaskVOPage.getRecords(),
            PendingClaimTaskVO::getProcessId,
            PendingClaimTaskVO::getBusinessKey,
            PendingClaimTaskVO::setProcessModeName);

        fillInstanceExtInfo(pendingClaimTaskVOPage.getRecords(),
            PendingClaimTaskVO::getInstanceId,
            PendingClaimTaskVO::setTitle,
            PendingClaimTaskVO::setUrgent);
        
        // 填充任务处理者信息
        if (CollUtil.isNotEmpty(pendingClaimTaskVOPage.getRecords())) {
            List<Long> taskIdList = pendingClaimTaskVOPage.getRecords().stream()
                .map(PendingClaimTaskVO::getTaskId)
                .filter(Objects::nonNull)
                .collect(Collectors.toList());
            if (CollUtil.isNotEmpty(taskIdList)) {
                List<BpmTaskActor> flwTaskActorList = bpmTaskActorMapper.selectListByTaskIds(taskIdList);
                if (CollUtil.isNotEmpty(flwTaskActorList)) {
                    pendingClaimTaskVOPage.getRecords().forEach(item -> {
                        if (Objects.nonNull(item.getTaskId())) {
                            item.setTaskActorList(flwTaskActorList.stream()
                                .filter(bpmTaskActor -> bpmTaskActor.getTaskId().equals(item.getTaskId()))
                                .collect(Collectors.toList()));
                        }
                    });
                }
            }
        }
        return pendingClaimTaskVOPage;
    }

    @Override
    public Page<PendingApprovalTaskVO> pagePendingApproval(PageParam<ProcessTaskDTO> pageParam) {
        ProcessTaskDTO dto = this.getProcessTaskDTO(pageParam);
        Page<PendingApprovalTaskVO> page = pageParam.page();
        dto.setUserRoleIdList(bpmSystemUserHelper.getUserRoleIdStrs(dto.getUserId()));
        dto.setUserDeptId(bpmSystemUserHelper.getUserDeptIdStr(dto.getUserId()));
        List<String> bpmTaskActorIdList = bpmSystemUserHelper.getUserActorIds(dto.getUserId());
        Page<PendingApprovalTaskVO> pendingApprovalTaskVOPage = bpmQueryMapper.selectPagePendingApproval(page, dto, bpmTaskActorIdList);
        
        // 填充processModeName
        fillProcessModeName(pendingApprovalTaskVOPage.getRecords(),
            PendingApprovalTaskVO::getProcessId,
            PendingApprovalTaskVO::getBusinessKey,
            PendingApprovalTaskVO::setProcessModeName);

        fillInstanceExtInfo(pendingApprovalTaskVOPage.getRecords(),
            PendingApprovalTaskVO::getInstanceId,
            PendingApprovalTaskVO::setTitle,
            PendingApprovalTaskVO::setUrgent);
        
        // 填充任务处理者信息
        if (CollUtil.isNotEmpty(pendingApprovalTaskVOPage.getRecords())) {
            List<Long> taskIdList = pendingApprovalTaskVOPage.getRecords().stream()
                .map(PendingApprovalTaskVO::getTaskId)
                .filter(Objects::nonNull)
                .collect(Collectors.toList());
            if (CollUtil.isNotEmpty(taskIdList)) {
                List<BpmTaskActor> flwTaskActorList = bpmTaskActorMapper.selectListByTaskIds(taskIdList);
                if (CollUtil.isNotEmpty(flwTaskActorList)) {
                    pendingApprovalTaskVOPage.getRecords().forEach(item -> {
                        if (Objects.nonNull(item.getTaskId())) {
                            item.setTaskActorList(flwTaskActorList.stream()
                                .filter(bpmTaskActor -> bpmTaskActor.getTaskId().equals(item.getTaskId()))
                                .collect(Collectors.toList()));
                        }
                    });
                }
            }
        }
        return pendingApprovalTaskVOPage;
    }

    @Override
    public Page<PendingApprovalTaskVO> pageAllPendingApproval(PageParam<ProcessTaskDTO> pageParam) {
        ProcessTaskDTO dto = this.getProcessTaskDTO(pageParam);
        Page<PendingApprovalTaskVO> page = pageParam.page();
        Page<PendingApprovalTaskVO> pendingApprovalTaskVOPage = bpmTaskExtMapper.selectPageAllPendingApproval(page, dto);
        
        // 填充processModeName
        fillProcessModeName(pendingApprovalTaskVOPage.getRecords(),
            PendingApprovalTaskVO::getProcessId,
            PendingApprovalTaskVO::getBusinessKey,
            PendingApprovalTaskVO::setProcessModeName);

        fillInstanceExtInfo(pendingApprovalTaskVOPage.getRecords(),
            PendingApprovalTaskVO::getInstanceId,
            PendingApprovalTaskVO::setTitle,
            PendingApprovalTaskVO::setUrgent);
        
        // 填充任务处理者信息
        if (CollUtil.isNotEmpty(pendingApprovalTaskVOPage.getRecords())) {
            List<Long> taskIdList = pendingApprovalTaskVOPage.getRecords().stream()
                .map(PendingApprovalTaskVO::getTaskId)
                .filter(Objects::nonNull)
                .collect(Collectors.toList());
            if (CollUtil.isNotEmpty(taskIdList)) {
                List<BpmTaskActor> flwTaskActorList = bpmTaskActorMapper.selectListByTaskIds(taskIdList);
                if (CollUtil.isNotEmpty(flwTaskActorList)) {
                    pendingApprovalTaskVOPage.getRecords().forEach(item -> {
                        if (Objects.nonNull(item.getTaskId())) {
                            item.setTaskActorList(flwTaskActorList.stream()
                                .filter(bpmTaskActor -> bpmTaskActor.getTaskId().equals(item.getTaskId()))
                                .collect(Collectors.toList()));
                        }
                    });
                }
            }
        }
        return pendingApprovalTaskVOPage;
    }

    /**
     * 我的申请任务分页列表
     * @param pageParam
     * @return
     */
    @Override
    public Page<ProcessTaskVO> pageMyApplication(PageParam<ProcessTaskDTO> pageParam) {
        ProcessTaskDTO dto = this.getProcessTaskDTO(pageParam);
        Page<ProcessTaskVO> page = pageParam.page();
        Page<ProcessTaskVO> processTaskVOPage = bpmQueryMapper.selectPageMyApplication(
          page, dto);
        if (CollUtil.isEmpty(processTaskVOPage.getRecords())) {
            return processTaskVOPage;
        }
        
        // 填充processModeName
        fillProcessModeName(processTaskVOPage.getRecords(),
            ProcessTaskVO::getProcessId,
            ProcessTaskVO::getBusinessKey,
            ProcessTaskVO::setProcessModeName);

        fillInstanceExtInfo(processTaskVOPage.getRecords(),
            ProcessTaskVO::getInstanceId,
            ProcessTaskVO::setTitle,
            ProcessTaskVO::setUrgent);
        
        List<Long> instanceIdList = processTaskVOPage.getRecords().stream()
          .map(ProcessTaskVO::getInstanceId)
          .filter(Objects::nonNull)
          .collect(Collectors.toList());
        //模型第一个节点key
        List<String> fairstNodeKeyList = processTaskVOPage.getRecords().stream()
          .map(ProcessTaskVO::getFirstNodeKey)
          .filter(Objects::nonNull)
          .collect(Collectors.toList());
        //根据流程实例id和节点key查询最新时间的任务信息
        List<BpmTask> bpmTaskList = bpmTaskExtMapper.selectByInstanceIdAndNodeKeyList(instanceIdList, fairstNodeKeyList);
        processTaskVOPage.getRecords().forEach(processTaskVO -> {
            processTaskVO.setTaskId(bpmTaskList.stream().filter(t ->
                            t.getTaskKey().equals(processTaskVO.getFirstNodeKey()) && t.getInstanceId().equals(processTaskVO.getInstanceId()))
                            .map(BpmTask::getId)
                    .collect(Collectors.toList()));
        });

        // 填充任务处理者信息
        List<Long> taskIdList = processTaskVOPage.getRecords().stream()
            .map(ProcessTaskVO::getTaskId)
            .filter(CollUtil::isNotEmpty)
            .flatMap(java.util.Collection::stream)
            .distinct()
            .collect(Collectors.toList());
        if (CollUtil.isNotEmpty(taskIdList)) {
            List<BpmTaskActor> flwTaskActorList = bpmTaskActorMapper.selectListByTaskIds(taskIdList);
            if (CollUtil.isNotEmpty(flwTaskActorList)) {
                processTaskVOPage.getRecords().forEach(item -> {
                    if (CollUtil.isNotEmpty(item.getTaskId())) {
                        item.setTaskActorList(flwTaskActorList.stream()
                            .filter(bpmTaskActor -> item.getTaskId().contains(bpmTaskActor.getTaskId()))
                            .collect(Collectors.toList()));
                    }
                });
            }
        }
        return processTaskVOPage;
    }

    @Override
    public Page<ProcessTaskVO> pageMyReceived(PageParam<ProcessTaskDTO> pageParam, @NotNull Integer taskType) {
        ProcessTaskDTO dto = this.getProcessTaskDTO(pageParam);
        Page<ProcessTaskVO> page = pageParam.page();
        Page<ProcessTaskVO> processTaskVOPage = bpmQueryMapper.selectPageMyReceived(page,
          dto, taskType);
        if (CollUtil.isEmpty(processTaskVOPage.getRecords())) {
            return processTaskVOPage;
        }
        
        // 填充processModeName
        fillProcessModeName(processTaskVOPage.getRecords(),
            ProcessTaskVO::getProcessId,
            ProcessTaskVO::getBusinessKey,
            ProcessTaskVO::setProcessModeName);

        fillInstanceExtInfo(processTaskVOPage.getRecords(),
            ProcessTaskVO::getInstanceId,
            ProcessTaskVO::setTitle,
            ProcessTaskVO::setUrgent);
        
        processTaskVOPage.getRecords().forEach(processTaskVO -> {
            //获取传阅信息
            if (CharSequenceUtil.isNotBlank(processTaskVO.getExtend()) && Objects.equals(TaskType.circulate.getValue(), processTaskVO.getTaskType())) {
                processTaskVO.setCirculateArgs(BpmContext.fromJson(processTaskVO.getExtend(), CirculateArgs.class));
            }
            //获取抄送信
            if (CharSequenceUtil.isNotBlank(processTaskVO.getExtend()) && Objects.equals(TaskType.cc.getValue(), processTaskVO.getTaskType())) {
                processTaskVO.setCcArgs(BpmContext.fromJson(processTaskVO.getExtend(), CcArgs.class));
            }
        });
        
        // 填充当前任务ID和任务处理者信息
        List<Long> instanceIdList = processTaskVOPage.getRecords().stream()
            .map(ProcessTaskVO::getInstanceId)
            .filter(Objects::nonNull)
            .distinct()
            .collect(Collectors.toList());
        if (CollUtil.isNotEmpty(instanceIdList)) {
            // 查询每个实例的当前任务
            List<BpmTask> currentTaskList = bpmTaskExtMapper.selectList(
                Wrappers.<BpmTask>lambdaQuery()
                    .in(BpmTask::getInstanceId, instanceIdList)
                    .orderByDesc(BpmTask::getCreateTime)
            );
            
            // 为每个记录设置当前任务ID
            processTaskVOPage.getRecords().forEach(item -> {
                item.setTaskId(currentTaskList.stream().filter(task -> task.getInstanceId().equals(item.getInstanceId()))
                        .map(BpmTask::getId)
                        .collect(Collectors.toList()));
            });

            // 查询任务处理者信息
            List<Long> taskIdList = processTaskVOPage.getRecords().stream()
                .map(ProcessTaskVO::getTaskId)
                .filter(CollUtil::isNotEmpty)
                .flatMap(java.util.Collection::stream)
                .distinct()
                .collect(Collectors.toList());
            if (CollUtil.isNotEmpty(taskIdList)) {
                List<BpmTaskActor> flwTaskActorList = bpmTaskActorMapper.selectListByTaskIds(taskIdList);
                if (CollUtil.isNotEmpty(flwTaskActorList)) {
                    processTaskVOPage.getRecords().forEach(item -> {
                        if (CollUtil.isNotEmpty(item.getTaskId())) {
                            item.setTaskActorList(flwTaskActorList.stream()
                                .filter(bpmTaskActor -> item.getTaskId().contains(bpmTaskActor.getTaskId()))
                                .collect(Collectors.toList()));
                        }
                    });
                }
            }
        }
        return processTaskVOPage;
    }

    @Override
    public Page<ProcessTaskVO> pageApproved(PageParam<ProcessTaskDTO> pageParam) {
        ProcessTaskDTO dto = this.getProcessTaskDTO(pageParam);
        Page<ProcessTaskVO> processTaskVOPage = bpmQueryMapper.selectPageApproved(pageParam.page(), dto);
        
        // 填充processModeName
        fillProcessModeName(processTaskVOPage.getRecords(),
            ProcessTaskVO::getProcessId,
            ProcessTaskVO::getBusinessKey,
            ProcessTaskVO::setProcessModeName);

        fillInstanceExtInfo(processTaskVOPage.getRecords(),
            ProcessTaskVO::getInstanceId,
            ProcessTaskVO::setTitle,
            ProcessTaskVO::setUrgent);
        
        // 填充任务ID与处理者信息（使用 MyBatis-Plus 一次批量查询替代 MySQL GROUP_CONCAT 相关子查询）
        if (CollUtil.isNotEmpty(processTaskVOPage.getRecords())) {
            List<Long> instanceIds = processTaskVOPage.getRecords().stream()
                .map(ProcessTaskVO::getInstanceId).filter(Objects::nonNull).distinct().collect(Collectors.toList());
            if (CollUtil.isNotEmpty(instanceIds)) {
                List<BpmTask> activeTasks = bpmTaskExtMapper.selectList(
                    new com.baomidou.mybatisplus.core.conditions.query.LambdaQueryWrapper<BpmTask>()
                        .select(BpmTask::getId, BpmTask::getInstanceId)
                        .in(BpmTask::getInstanceId, instanceIds)
                        .orderByDesc(BpmTask::getCreateTime));
                Map<Long, List<Long>> instanceTaskIdMap = activeTasks.stream()
                    .collect(Collectors.groupingBy(
                        BpmTask::getInstanceId,
                        Collectors.mapping(BpmTask::getId, Collectors.toList())));
                processTaskVOPage.getRecords().forEach(item ->
                    item.setTaskId(instanceTaskIdMap.getOrDefault(item.getInstanceId(), Collections.emptyList())));
            }
            List<Long> taskIdList = processTaskVOPage.getRecords().stream()
                .map(ProcessTaskVO::getTaskId)
                .filter(CollUtil::isNotEmpty)
                .flatMap(java.util.Collection::stream)
                .distinct()
                .collect(Collectors.toList());
            if (CollUtil.isNotEmpty(taskIdList)) {
                List<BpmTaskActor> flwTaskActorList = bpmTaskActorMapper.selectListByTaskIds(taskIdList);
                if (CollUtil.isNotEmpty(flwTaskActorList)) {
                    processTaskVOPage.getRecords().forEach(item -> {
                        if (CollUtil.isNotEmpty(item.getTaskId())) {
                            item.setTaskActorList(flwTaskActorList.stream()
                                .filter(bpmTaskActor -> item.getTaskId().contains(bpmTaskActor.getTaskId()))
                                .collect(Collectors.toList()));
                        }
                    });
                }
            }
        }
        return processTaskVOPage;
    }

    @Override
    public Page<PendingApprovalTaskVO> pageAllApproved(PageParam<ProcessTaskDTO> pageParam) {
        ProcessTaskDTO dto = this.getProcessTaskDTO(pageParam);
        Page<PendingApprovalTaskVO> page = pageParam.page();
        Page<PendingApprovalTaskVO> pendingApprovalTaskVOPage = bpmHisTaskExtMapper.selectPageAllApproved(page, dto);
        
        // 填充processModeName
        fillProcessModeName(pendingApprovalTaskVOPage.getRecords(),
            PendingApprovalTaskVO::getProcessId,
            PendingApprovalTaskVO::getBusinessKey,
            PendingApprovalTaskVO::setProcessModeName);

        fillInstanceExtInfo(pendingApprovalTaskVOPage.getRecords(),
            PendingApprovalTaskVO::getInstanceId,
            PendingApprovalTaskVO::setTitle,
            PendingApprovalTaskVO::setUrgent);
        
        // 填充当前任务ID和任务处理者信息
        if (CollUtil.isNotEmpty(pendingApprovalTaskVOPage.getRecords())) {
            List<Long> instanceIdList = pendingApprovalTaskVOPage.getRecords().stream()
                .map(PendingApprovalTaskVO::getInstanceId)
                .filter(Objects::nonNull)
                .distinct()
                .collect(Collectors.toList());
            
            if (CollUtil.isNotEmpty(instanceIdList)) {
                // 查询每个实例的当前任务
                List<BpmTask> currentTaskList = bpmTaskExtMapper.selectList(
                    Wrappers.<BpmTask>lambdaQuery()
                        .in(BpmTask::getInstanceId, instanceIdList)
                        .orderByDesc(BpmTask::getCreateTime)
                );
                
                // 为每个记录设置当前任务ID
                pendingApprovalTaskVOPage.getRecords().forEach(item -> {
                    currentTaskList.stream()
                        .filter(task -> task.getInstanceId().equals(item.getInstanceId()))
                        .findFirst()
                        .ifPresent(task -> item.setCurrentTaskId(task.getId()));
                });
                
                // 查询任务处理者信息
                List<Long> currentTaskIdList = pendingApprovalTaskVOPage.getRecords().stream()
                    .map(PendingApprovalTaskVO::getCurrentTaskId)
                    .filter(Objects::nonNull)
                    .collect(Collectors.toList());
                if (CollUtil.isNotEmpty(currentTaskIdList)) {
                    List<BpmTaskActor> flwTaskActorList = bpmTaskActorMapper.selectListByTaskIds(currentTaskIdList);
                    if (CollUtil.isNotEmpty(flwTaskActorList)) {
                        pendingApprovalTaskVOPage.getRecords().forEach(item -> {
                            if (Objects.nonNull(item.getCurrentTaskId())) {
                                item.setTaskActorList(flwTaskActorList.stream()
                                    .filter(bpmTaskActor -> bpmTaskActor.getTaskId().equals(item.getCurrentTaskId()))
                                    .collect(Collectors.toList()));
                            }
                        });
                    }
                }
            }
        }
        return pendingApprovalTaskVOPage;
    }

    @Override
    public void assertInstanceReadable(Long instanceId) {
        if (instanceId == null) {
            return;
        }
        LoginUser loginUser = UserSession.getLoginUser();
        if (loginUser == null || loginUser.getId() == null) {
            // 系统内部调用 / 定时任务 / OpenAPI（无 Web 登录态）放行
            return;
        }
        if (UserSession.hasMonitorPermission()) {
            return;
        }
        String userIdStr = String.valueOf(loginUser.getId());
        List<String> roleIdStrs = bpmSystemUserHelper != null ? bpmSystemUserHelper.getUserRoleIdStrs(userIdStr) : Collections.emptyList();
        String deptIdStr = bpmSystemUserHelper != null ? bpmSystemUserHelper.getUserDeptIdStr(userIdStr) : null;

        if (isDirectParticipant(instanceId, userIdStr, roleIdStrs, deptIdStr)) {
            return;
        }
        // 支持父子流程互查：向上追溯祖先流程（最多 5 层）以及检查直接子流程参与关系
        if (bpmEngine != null) {
            BpmHisInstance cur = bpmEngine.queryService().getHistInstance(instanceId);
            Long parentId = cur != null ? cur.getParentInstanceId() : null;
            int depth = 0;
            while (parentId != null && depth < 5) {
                if (isDirectParticipant(parentId, userIdStr, roleIdStrs, deptIdStr)) {
                    return;
                }
                BpmHisInstance parentHis = bpmEngine.queryService().getHistInstance(parentId);
                parentId = parentHis != null ? parentHis.getParentInstanceId() : null;
                depth++;
            }
            if (bpmHisInstanceExtMapper != null) {
                List<BpmHisInstance> children = bpmHisInstanceExtMapper.selectList(
                        Wrappers.<BpmHisInstance>lambdaQuery()
                                .select(BpmHisInstance::getId, BpmHisInstance::getCreateId)
                                .eq(BpmHisInstance::getParentInstanceId, instanceId));
                if (CollUtil.isNotEmpty(children)) {
                    for (BpmHisInstance child : children) {
                        if (Objects.equals(userIdStr, child.getCreateId())
                                || isDirectParticipant(child.getId(), userIdStr, roleIdStrs, deptIdStr)) {
                            return;
                        }
                    }
                }
            }
        }
        throw new ServiceException(403, "无权访问该流程实例");
    }

    private boolean isDirectParticipant(Long instanceId, String userIdStr, List<String> roleIdStrs, String deptIdStr) {
        if (instanceId == null) {
            return false;
        }
        if (bpmEngine != null) {
            BpmHisInstance hisInstance = bpmEngine.queryService().getHistInstance(instanceId);
            if (hisInstance != null && Objects.equals(userIdStr, hisInstance.getCreateId())) {
                return true;
            }
        }
        // 当前待办任务参与者（含用户、角色、部门）
        if (bpmTaskActorMapper != null) {
            List<BpmTaskActor> activeActors = bpmTaskActorMapper.selectList(
                    Wrappers.<BpmTaskActor>lambdaQuery().eq(BpmTaskActor::getInstanceId, instanceId));
            if (CollUtil.isNotEmpty(activeActors)) {
                for (BpmTaskActor actor : activeActors) {
                    if (matchesTypedActor(actor.getActorType(), actor.getActorId(), userIdStr, roleIdStrs, deptIdStr)) {
                        return true;
                    }
                }
            }
        }
        // 历史任务参与者（含历史审批人、抄送接收人、传阅接收人）
        if (bpmHisTaskActorMapper != null) {
            List<BpmHisTaskActor> hisActors = bpmHisTaskActorMapper.selectListByInstanceId(instanceId);
            if (CollUtil.isNotEmpty(hisActors)) {
                for (BpmHisTaskActor actor : hisActors) {
                    if (matchesTypedActor(actor.getActorType(), actor.getActorId(), userIdStr, roleIdStrs, deptIdStr)) {
                        return true;
                    }
                }
            }
        }
        return false;
    }

    private boolean matchesTypedActor(Integer actorType, String actorId, String userIdStr,
                                      List<String> roleIdStrs, String deptIdStr) {
        if (StrUtil.isBlank(actorId)) {
            return false;
        }
        if (actorType == null || ActorType.user.eq(actorType)) {
            return Objects.equals(userIdStr, actorId);
        }
        if (ActorType.role.eq(actorType)) {
            return CollUtil.isNotEmpty(roleIdStrs) && roleIdStrs.contains(actorId);
        }
        if (ActorType.department.eq(actorType)) {
            return StrUtil.isNotBlank(deptIdStr) && Objects.equals(deptIdStr, actorId);
        }
        return Objects.equals(userIdStr, actorId);
    }

    @Override
    public TaskApprovalVO approvalInfo(ProcessInfoDTO dto) {
        final Long instanceId = dto.getInstanceId();
        boolean effectiveMonitor = BooleanUtil.isTrue(dto.isMonitor()) && UserSession.hasMonitorPermission();
        if (!effectiveMonitor) {
            assertInstanceReadable(instanceId);
        }
        BpmHisInstance hisInstance = bpmEngine.queryService().getHistInstance(instanceId);
        BpmAssert.isTrue(ObjectUtil.isEmpty(hisInstance), BpmApiErrorCode.PROCESS_NOT_FOUND.getMsg());
        TaskApprovalVO vo = new TaskApprovalVO();
        vo.setInstanceId(hisInstance.getId());
        vo.setInstanceState(hisInstance.getInstanceState());
        vo.setCreateId(hisInstance.getCreateId());
        vo.setCreateBy(hisInstance.getCreateBy());
        vo.setCreateTime(DateUtils.toDate(hisInstance.getCreateTime()));
        //扩展字段
        vo.setBusinessKey(hisInstance.getBusinessKey());

        // 获取当前流程模型
        BpmExtInstance extInstance = extInstanceMapper.selectById(instanceId);
        vo.setProcessName(extInstance.getProcessName());
        vo.setBusinessId(extInstance.getBusinessId());
        vo.setBusinessAppId(extInstance.getBusinessAppId());
        vo.setModelContent(extInstance.getModelContent());
        vo.setProcessType(extInstance.getProcessType());
        // 流程标题 / 紧急程度（业务扩展信息）
        com.shengyu.module.bpm.dal.dataobject.BpmInstanceExtInfo extInfo = bpmInstanceExtInfoService.getByInstanceId(instanceId);
        if (extInfo != null) {
            vo.setTitle(extInfo.getTitle());
            vo.setUrgent(extInfo.getUrgent());
        }

        // 流程设置
        vo.setProcessSetting(CharSequenceUtil.isNotBlank(extInstance.getProcessSetting())?
          BpmContext.fromJson(extInstance.getProcessSetting(), BpmProcessSetting.class) : null);
        ProcessModel processModel = extInstance.model();
        LoginUser loginUser = UserSession.getLoginUser();
        //查询当前用户在这个流程实例的任务,计划解决依赖于前端传递任务id的场景，后端自己来拿任务id,监控场景业务跟用户没关系不需要走这个逻辑
        if (Objects.nonNull(loginUser) && !effectiveMonitor) {
            String uidStr = String.valueOf(loginUser.getId());
            List<String> roleIdStrs = bpmSystemUserHelper.getUserRoleIdStrs(uidStr);
            String deptIdStr = bpmSystemUserHelper.getUserDeptIdStr(uidStr);
            List<BpmTask> bpmTaskList = bpmTaskExtMapper.selectBpmTaskPendingByInstanceIdTyped(
              hisInstance.getId(), uidStr, roleIdStrs, deptIdStr);
            //表明当前用户有任务id
            if (CollUtil.isNotEmpty(bpmTaskList)) {
                vo.setTaskId(bpmTaskList.get(0).getId());
            }
        }
        //流程监控的场景，随机取第一个任务id
        if (effectiveMonitor) {
            List<BpmTask> bpmTaskList = bpmTaskExtMapper.selectListByInstanceId(hisInstance.getId());
            //随机取第一个任务id
            if (CollUtil.isNotEmpty(bpmTaskList)) {
                vo.setTaskId(bpmTaskList.get(0).getId());
            }
        }
        // 表单配置权限
        if (null != vo.getTaskId()) {
            BpmTask bpmTask = null;
            try {
                bpmTask = this.getBpmTask(vo.getTaskId());
            } catch (Exception e) {
                log.error("获取任务信息失败", e);
            }
            if (Objects.nonNull(bpmTask)) {
                NodeModel nodeModel = processModel.getNode(bpmTask.getTaskKey());
                Map<String, Object> extendConfig = nodeModel.getExtendConfig();
                if (null != extendConfig) {
                    // 表单配置内容
                    Object formConfig = extendConfig.get("formConfig");
                    if (null != formConfig) {
                        vo.setFormConfig(formConfig);
                    }
                }
                vo.setTaskType(bpmTask.getTaskType());
                vo.setActionUrl(nodeModel.getActionUrl());
                // 节点子表单配置（多挂载 + 字段级权限），详情页据此渲染多张子表单卡片
                List<Map<String, Object>> subFormCfgs = resolveNodeSubFormConfigs(processModel, bpmTask.getTaskKey());
                if (!subFormCfgs.isEmpty()) {
                    try {
                        vo.setSubFormConfigs(BpmJacksonUtils.toJSONString(subFormCfgs));
                    } catch (Exception e) {
                        log.warn("[approvalInfo] 序列化子表单配置失败, taskId={}", bpmTask.getId(), e);
                    }
                }
                vo.setRejectStrategy(nodeModel.getRejectStrategy());
                vo.setRejectStart(nodeModel.getRejectStart());
                //当前任务参与者与登录用户进行比较，如果不包含则即便模型配置了也不会有按钮的返
                List<BpmTaskActor> taskActorList = this.getTaskActorList(bpmTask);
                // actorId 存储为字符串，需统一转字符串比较，避免 String.equals(Long) 恒为 false 导致审批人无操作按钮
                boolean isAllowTask = Objects.nonNull(loginUser) && taskActorList.stream()
                  .anyMatch(t -> Objects.equals(t.getActorId(), String.valueOf(loginUser.getId())));
                vo.setCurrentHandler(isAllowTask);
                // 设置按钮控制参数
                vo.setAllowTransfer(isAllowTask && BooleanUtil.isTrue(nodeModel.getAllowTransfer()));
                vo.setAllowAppendNode(isAllowTask && BooleanUtil.isTrue(nodeModel.getAllowAppendNode()));
                vo.setAllowRollback(isAllowTask && BooleanUtil.isTrue(nodeModel.getAllowRollback()));
                vo.setAllowCc(isAllowTask && BooleanUtil.isTrue(nodeModel.getAllowCc()));
                vo.setAllowCirculate(isAllowTask && BooleanUtil.isTrue(nodeModel.getAllowCirculate()));
                vo.setAllowRejection(isAllowTask && BooleanUtil.isTrue(nodeModel.getAllowRejection()));
                vo.setAllowRefuse(isAllowTask && BooleanUtil.isTrue(nodeModel.getAllowRefuse()));
            }
        }

        // 判断是否允许做收回操
        //用户存在且流程在审批
        if (Objects.nonNull(loginUser) && InstanceState.active.eq(hisInstance.getInstanceState())
          // 扩展配置里面：审批人审批之后在下一个节点未处理，是否允许撤销当前审批（配置前已发起的审批不生效）
          && Objects.nonNull(vo.getProcessSetting()) && BooleanUtil.isTrue(vo.getProcessSetting().getAllowRevocationNextNode())) {
            //该用户参与过审批
            List<BpmHisTask> flwHisTaskList = bpmHisTaskExtMapper.selectApprovedListByInstanceIdAndUserId(
              instanceId, String.valueOf(loginUser.getId()));
            if (CollUtil.isNotEmpty(flwHisTaskList)) {
                List<BpmTask> ftList = bpmEngine.queryService().getTasksByInstanceId(instanceId);
                if (ObjectUtil.isNotEmpty(ftList)) {
                    // 查找可能存在的子节点
                    for (BpmTask ft: ftList) {
                        Long parentTaskId = ft.getParentTaskId();
                        if (null != parentTaskId) {
                            // 当前用户为上一个任务审批人
                            List<BpmHisTaskActor> htaList = bpmEngine.queryService().getHisTaskActorsByTaskId(parentTaskId);
                            if (ObjectUtil.isNotEmpty(htaList)) {
                                LoginUser userSession = UserSession.getLoginUser();
                                if (htaList.stream().anyMatch(t -> Objects.equals(t.getActorId(), String.valueOf(userSession.getId())))) {
                                    vo.setReclaimTaskId(parentTaskId);
                                    break;
                                }
                            }
                        }
                    }
                }
            }
        }

        BpmProcessConfigure configure = bpmProcessConfigureService.getByProcessId(hisInstance.getProcessId());
        if (null != configure) {
            boolean searchFormContent = true;

            // 表单设置
            if (ProcessType.business.eq(extInstance.getProcessType())) {
                // 业务流程，加载表单模板内
                BpmFormTemplate formTemplate = bpmFormTemplateService.getByConfigure(configure.getProcessForm());
                BpmAssert.isTrue(null == formTemplate, "未发现指定业务流程表单模");
                vo.setFormTemplate(formTemplate);
                if (Objects.equals(formTemplate.getType(), 1)) {
                    // 系统表单情况
                    //扩展字段、，系统表单也返回表单内容，表单内容就是业务系统发过来的json内容
                    //searchFormContent = false;
                }
            }

            // 表单内容
            if (searchFormContent) {
                vo.setFormContent(bpmProcessFormService.getFormContentByBpmHisInstance(hisInstance));
            }
        }

        // 渲染节点列表
        Map<String, Object> formArgs = BpmFormHelper.convertArgs(vo.getFormContent());
        processApprovals(dto, vo, processModel, instanceId, hisInstance, formArgs);
        // 填充父子流程穿透关联信息
        if (hisInstance.getParentInstanceId() != null) {
            vo.setParentInstanceId(hisInstance.getParentInstanceId());
            BpmExtInstance parentExt = bpmEngine.queryService().getExtInstance(hisInstance.getParentInstanceId());
            if (parentExt != null) {
                vo.setParentProcessName(parentExt.getProcessName());
            }
        }
        vo.setSubInstances(bpmHisInstanceExtMapper.selectSubInstancesByParentId(instanceId));
        // 待执行的定时/延迟节点任务（详情页展示自动执行倒计时）
        vo.setPendingTimerTasks(buildPendingTimerTasks(instanceId));
        // 当前是否在发起人节点（含被驳回/撤回回到发起人节点，以及草稿态）
        boolean isInitiator = loginUser != null
                && Objects.equals(String.valueOf(loginUser.getId()), hisInstance.getCreateId());
        boolean isActive = InstanceState.active.getValue() == hisInstance.getInstanceState();
        boolean isDraft = Integer.valueOf(-1).equals(hisInstance.getInstanceState());
        if (Boolean.TRUE.equals(vo.getSponsor())) {
            // 发起人节点严禁泄露审批人操作权限（同意/拒绝/驳回/转交/回退/加签/减签/传阅/抄送）
            vo.setCurrentHandler(false);
            vo.setAllowTransfer(false);
            vo.setAllowAppendNode(false);
            vo.setAllowRollback(false);
            vo.setAllowCirculate(false);
            vo.setAllowRejection(false);
            vo.setAllowRefuse(false);
            vo.setAllowCc(false);
            if (isInitiator) {
                List<BpmTask> bpmTaskList = bpmTaskExtMapper.selectByInstanceIdAndNodeKeyList(
                        Collections.singletonList(extInstance.getId()),
                        Collections.singletonList(extInstance.getTaskKey()));
                if (CollUtil.isNotEmpty(bpmTaskList)) {
                    BpmTask bpmTask = bpmTaskList.get(0);
                    vo.setTaskId(bpmTask.getId());
                    vo.setTaskType(bpmTask.getTaskType());
                }
                if (isActive || isDraft) {
                    vo.setAllowReSubmit(true);
                    vo.setAllowDelete(true);
                }
            }
        } else if (isActive) {
            // 审批中且在非发起人节点：判断是否允许发起人撤回
            if (Objects.nonNull(vo.getProcessSetting())
                    && BooleanUtil.isTrue(vo.getProcessSetting().getAllowRevocation())
                    && isInitiator) {
                vo.setAllowReclaim(true);
            }
            // 审批中发起人允许手动抄送
            if (isInitiator) {
                vo.setAllowCc(true);
            }
        } else {
            // 终态或草稿态：兜底清空所有审批与撤回动作，仅当配置 allowCcAfterEnd 且为终态(>0)时允许抄送
            vo.setCurrentHandler(false);
            vo.setAllowTransfer(false);
            vo.setAllowAppendNode(false);
            vo.setAllowRollback(false);
            vo.setAllowCirculate(false);
            vo.setAllowRejection(false);
            vo.setAllowRefuse(false);
            vo.setAllowReclaim(false);
            vo.setReclaimTaskId(null);
            boolean canCcAfterEnd = hisInstance.getInstanceState() != null
                    && hisInstance.getInstanceState() > 0
                    && Objects.nonNull(vo.getProcessSetting())
                    && BooleanUtil.isTrue(vo.getProcessSetting().getAllowCcAfterEnd());
            vo.setAllowCc(canCcAfterEnd);
        }
        return vo;
    }

    /**
     * 查询当前实例待执行的定时/延迟节点任务，供详情页展示倒计时
     */
    @Override
    public boolean earlyReleaseTimerTask(Long taskId) {
        BpmAssert.isNull(taskId, "任务ID不能为空");
        BpmTask task = this.getBpmTask(taskId);
        BpmAssert.isNull(task, "定时任务不存在");
        BpmAssert.isTrue(!TaskType.timer.eq(task.getTaskType()), "仅定时/延迟节点任务支持提前放行");
        // 权限：发起人或管理员
        LoginUser loginUser = UserSession.getLoginUser();
        BpmAssert.isNull(loginUser, "未获取到登录用户");
        boolean isAdmin = UserSession.isAdmin(String.valueOf(loginUser.getId()));
        BpmHisInstance hisInstance = bpmEngine.queryService().getHistInstance(task.getInstanceId());
        // 注意：createId 为 String，需与登录用户 ID 的字符串形式比较（Long.equals(String) 恒为 false）
        boolean isCreator = hisInstance != null
                && String.valueOf(loginUser.getId()).equals(hisInstance.getCreateId());
        BpmAssert.isTrue(!(isAdmin || isCreator), "仅流程发起人或管理员可提前放行延迟节点");
        Map<String, Object> args = new HashMap<>();
        args.put("content", "延迟节点提前放行");
        args.put("earlyRelease", true);
        BpmCreator operatorCreator = BpmHelper.getBpmCreator();
        boolean ok = bpmEngine.autoCompleteTask(taskId, args, operatorCreator, false);
        log.info("[earlyReleaseTimerTask] 定时任务提前放行 taskId={}, operator={}, ok={}", taskId, loginUser.getId(), ok);
        return ok;
    }

    private List<BpmPendingTimerTaskVO> buildPendingTimerTasks(Long instanceId) {
        List<BpmTask> taskList = bpmEngine.queryService().getTasksByInstanceId(instanceId);
        if (CollUtil.isEmpty(taskList)) {
            return Collections.emptyList();
        }
        List<BpmPendingTimerTaskVO> result = new ArrayList<>();
        for (BpmTask task : taskList) {
            if (task.getExpireTime() == null || !PerformType.timer.eq(task.getPerformType())) {
                continue;
            }
            BpmPendingTimerTaskVO item = new BpmPendingTimerTaskVO();
            item.setTaskId(task.getId());
            item.setTaskName(task.getTaskName());
            item.setTaskKey(task.getTaskKey());
            item.setExpireTime(task.getExpireTime());
            result.add(item);
        }
        return result;
    }

    @Override
    public List<BpmProcessApproval> processApprovals(ProcessInfoDTO dto) {
        final Long instanceId = dto.getInstanceId();
        boolean effectiveMonitor = BooleanUtil.isTrue(dto.isMonitor()) && UserSession.hasMonitorPermission();
        if (!effectiveMonitor) {
            assertInstanceReadable(instanceId);
        }
        BpmHisInstance hisInstance = bpmEngine.queryService().getHistInstance(instanceId);
        BpmAssert.isTrue(ObjectUtil.isEmpty(hisInstance), BpmApiErrorCode.PROCESS_NOT_FOUND.getMsg());
        BpmExtInstance extInstance = extInstanceMapper.selectById(instanceId);
        ProcessModel processModel = extInstance.model();
        TaskApprovalVO vo = new TaskApprovalVO();
        vo.setFormContent(bpmProcessFormService.getFormContentByBpmHisInstance(hisInstance));
        // 渲染节点列表
        Map<String, Object> formArgs = null;
        if (null != vo.getFormContent()) {
            Map<String, Object> formMap = BpmJacksonUtils.readMap(vo.getFormContent());
            if (null != formMap) {
                formArgs = (Map<String, Object>) formMap.get("formData");
            }
        }
        processApprovals(dto, vo, processModel, instanceId, hisInstance, formArgs);
        List<BpmProcessApproval> processApprovals = vo.getProcessApprovals();
        Map<String, Integer> renderNodes = vo.getRenderNodes();

        // 分离待处理节点（ApprovalActionType.PENDING）
        List<BpmProcessApproval> pendingNodes = processApprovals.stream()
          .filter(node -> com.shengyu.framework.bpm.common.enums.ApprovalActionType.PENDING.eq(node.getType()))
          .collect(Collectors.toList());

        List<BpmProcessApproval> historyNodes = processApprovals.stream()
          .filter(node -> !com.shengyu.framework.bpm.common.enums.ApprovalActionType.PENDING.eq(node.getType()))
          .collect(Collectors.toList());

        boolean hasPendingNode = !pendingNodes.isEmpty();

        // 如果没有待处理节点，renderNodes 中没有为 1 的，则添加“结束”节点
        if (!hasPendingNode && renderNodes.values().stream().noneMatch(v -> Objects.equals(1, v))) {
            BpmProcessApproval endNode = new BpmProcessApproval();
            endNode.setTaskName("结束");
            endNode.setTaskKey("end");
            Date endDate = hisInstance.getEndTime() != null ? hisInstance.getEndTime() : new Date();
            endNode.setCreateTime(java.time.LocalDateTime.ofInstant(endDate.toInstant(), java.time.ZoneId.systemDefault()).plusSeconds(1));
            historyNodes.add(endNode);
        }
        // 对历史节点按 createTime 倒序排序（注意：确保 createTime 不为 null
        historyNodes.sort(
          Comparator.comparing(BpmProcessApproval::getCreateTime,
              Comparator.nullsLast(Comparator.naturalOrder()))
            .reversed()
        );

        // 合并结果：待处理节点（type=-1）在最前，其余按时间、序
        List<BpmProcessApproval> result = new ArrayList<>();
        result.addAll(pendingNodes);   // type == -1 放最
        result.addAll(historyNodes);   // 其余按时间、序

        return result;
    }

    /**
     * 获取流程审批信息
     * @param dto
     * @param vo
     * @param processModel
     * @param instanceId
     * @param hisInstance
     * @param formArgs
     */
    private void processApprovals(ProcessInfoDTO dto, TaskApprovalVO vo,
      ProcessModel processModel, Long instanceId, BpmHisInstance hisInstance, Map<String, Object> formArgs) {
        final Execution execution = new Execution(BpmHelper.getBpmCreator(), formArgs);
        final BpmContext bpmContext = bpmEngine.getContext();
        final NodeModel nodeModel = processModel.getNodeConfig();
        Map<String, Integer> renderNodes = new HashMap<>();
        List<String> usedNodeKeys = ModelHelper.getAllUsedNodeKeys(bpmContext, execution, nodeModel, hisInstance.getCurrentNodeKey());
        for (String nodeKey : usedNodeKeys) {
            // 已执行节点?
            renderNodes.put(nodeKey, 0);
        }

        // 审批记录列表
        List<BpmProcessApproval> processApprovals = bpmProcessApprovalService.listByInstanceId(instanceId);

        // 待执行节点列
        List<String> pendingNodeKeys = new ArrayList<>();

        // 追加当前正在审核任务记录
        if (null == hisInstance.getEndTime()
          || InstanceState.saveAsDraft.eq(hisInstance.getInstanceState())
          || InstanceState.active.eq(hisInstance.getInstanceState())) {
            List<BpmTask> bpmTaskList = bpmEngine.queryService().getTasksByInstanceId(instanceId);
            if (CollUtil.isNotEmpty(bpmTaskList)) {
                BpmTask bpmTask;
                if (null != vo.getTaskId() && bpmTaskList.size() > 1) {
                    // 并行分支情况，找到指定任务ID
                    Optional<BpmTask> firstTask = bpmTaskList.stream()
                      .filter(t -> Objects.equals(vo.getTaskId(), t.getId())).findFirst();
                  bpmTask = firstTask.orElseGet(() -> bpmTaskList.get(0));
                } else {
                    bpmTask = bpmTaskList.get(0);
                }
                BpmProcessApproval fpa = new BpmProcessApproval();
                fpa.setInstanceId(instanceId);
                fpa.setTaskId(bpmTask.getId());
                fpa.setTaskName(bpmTask.getTaskName());
                fpa.setTaskKey(bpmTask.getTaskKey());
                fpa.setType(com.shengyu.framework.bpm.common.enums.ApprovalActionType.PENDING.getCode());
                Integer performType = bpmTask.getPerformType();
                if (!PerformType.timer.eq(performType) && !PerformType.trigger.eq(performType)) {
                    // 排除 定时& 触发
                    ApprovalContent content = new ApprovalContent();
                    if (PerformType.countersign.eq(performType)) {
                        // 会签情况
                        bpmEngine.queryService().getActiveTaskActorsByInstanceId(bpmTask.getInstanceId())
                          .ifPresent(content::appendNodeAssignee);
                    } else {
                        // 其它
                        bpmEngine.queryService().getActiveTaskActorsByTaskId(bpmTask.getId())
                          .ifPresent(content::appendNodeAssignee);
                    }
                    fpa.setContent(com.shengyu.framework.bpm.core.core.BpmTypeConverter.toFlowApprovalContent(content));
                }
                processApprovals.add(fpa);

                // 正在执行节点
                for (BpmTask ft : bpmTaskList) {
                    renderNodes.put(ft.getTaskKey(), 1);
                    pendingNodeKeys.add(ft.getTaskKey());
                }
            }
        } else {
            // 流程结束，渲染最终完成结束节点?
            renderNodes.put(hisInstance.getCurrentNodeKey(), 0);
        }

        // 找到未记录、执行节点、的办理任务，获取可能在分支中已执行节点【排除包含正在执行节点的历史数据
        processApprovals.stream().filter(t -> com.shengyu.framework.bpm.common.enums.ApprovalActionType.APPROVE.eq(t.getType()) && !usedNodeKeys.contains(t.getTaskKey()))
          .map(t -> ModelHelper.getAllUsedNodeKeys(bpmContext, execution, nodeModel, t.getTaskKey()))
          .filter(nodeKeys -> nodeKeys.stream().noneMatch(pendingNodeKeys::contains))
          .forEach(nodeKeys -> nodeKeys.forEach(nodeKey -> renderNodes.put(nodeKey, 0)));

        // 设置渲染节点信息
        vo.setRenderNodes(renderNodes);
        //扩展字段，获取当前是否是在发起人节点，nodeModel的第一层节点的key是发起人
        if (Objects.equals(1, renderNodes.get(nodeModel.getNodeKey()))) {
            vo.setSponsor(true);
        }
        enrichApprovalOperatorProfiles(processApprovals);
        vo.setProcessApprovals(processApprovals);
    }

    /**
     * 批量补全审批记录中的操作人姓名与部门快照（若落库时为空）
     */
    private void enrichApprovalOperatorProfiles(List<BpmProcessApproval> approvals) {
        if (CollUtil.isEmpty(approvals) || bpmSystemUserHelper == null) {
            return;
        }
        Set<String> needUserIds = approvals.stream()
                .filter(a -> CharSequenceUtil.isNotBlank(a.getCreateId())
                        && (CharSequenceUtil.isBlank(a.getCreateBy())
                        || a.getContent() == null
                        || CharSequenceUtil.isBlank(a.getContent().getOperatorDeptName())))
                .map(BpmProcessApproval::getCreateId)
                .collect(Collectors.toSet());
        if (needUserIds.isEmpty()) {
            return;
        }
        Map<String, com.shengyu.module.system.api.user.dto.AdminUserRespDTO> userMap = bpmSystemUserHelper.getUserMap(needUserIds);
        if (MapUtil.isEmpty(userMap)) {
            return;
        }
        Map<Long, String> deptNameCache = new HashMap<>();
        for (BpmProcessApproval ap : approvals) {
            com.shengyu.module.system.api.user.dto.AdminUserRespDTO u = userMap.get(ap.getCreateId());
            if (u == null) {
                continue;
            }
            if (CharSequenceUtil.isBlank(ap.getCreateBy()) && CharSequenceUtil.isNotBlank(u.getNickname())) {
                ap.setCreateBy(u.getNickname());
            }
            com.shengyu.framework.bpm.common.dto.BpmApprovalContentDTO fc = ap.getContent();
            if (fc == null) {
                fc = new com.shengyu.framework.bpm.common.dto.BpmApprovalContentDTO();
                ap.setContent(fc);
            }
            if (CharSequenceUtil.isBlank(fc.getOperatorDeptName()) && u.getDeptId() != null) {
                String dName = deptNameCache.computeIfAbsent(u.getDeptId(), did -> {
                    com.shengyu.module.system.api.dept.dto.DeptRespDTO d = bpmSystemUserHelper.getDept(did);
                    return d != null ? d.getName() : "";
                });
                if (CharSequenceUtil.isNotBlank(dName)) {
                    fc.setOperatorDeptName(dName);
                }
            }
            if (CharSequenceUtil.isBlank(fc.getOperatorAvatar()) && CharSequenceUtil.isNotBlank(u.getAvatar())) {
                fc.setOperatorAvatar(u.getAvatar());
            }
        }
    }

    @Override
    public List<Map<String, String>> listPreviousNodes(Long taskId) {
        BpmTask bpmTask = this.getBpmTask(taskId);
        assertInstanceReadable(bpmTask.getInstanceId());
        ProcessModel processModel = bpmEngine.runtimeService().getProcessModelByInstanceId(bpmTask.getInstanceId());
        List<String> nodeKeys = ModelHelper.getAllPreviousNodeKeys(processModel.getNode(bpmTask.getTaskKey()));
        List<Map<String, String>> mapList = new ArrayList<>();
        if (CollUtil.isNotEmpty(nodeKeys)) {
            for (String nodeKey : nodeKeys) {
                // 模型中找到可回退历史节点信息
                NodeModel nodeModel = processModel.getNode(nodeKey);
                if (null != nodeModel) {
                    Map<String, String> map = new HashMap<>();
                    map.put("nodeName", nodeModel.getNodeName());
                    map.put("nodeKey", nodeModel.getNodeKey());
                    mapList.add(map);
                }
            }
        }
        return mapList;
    }

    @Override
    public List<Map<String, String>> listApprovedNodes(Long instanceId) {
        // 根据流程实例ID查询已审批过的节点（发起人+审批节点）
        List<BpmHisTask> hisTasks = bpmHisTaskExtMapper.selectApprovedNodesByInstanceId(instanceId);
        if (CollUtil.isEmpty(hisTasks)) {
            return new ArrayList<>();
        }
        // 按 taskKey 去重，保留第一个出现的节点
        Map<String, BpmHisTask> uniqueTasks = new LinkedHashMap<>();
        for (BpmHisTask task : hisTasks) {
            uniqueTasks.putIfAbsent(task.getTaskKey(), task);
        }
        // 转换为返回结构
        List<Map<String, String>> mapList = new ArrayList<>();
        for (BpmHisTask task : uniqueTasks.values()) {
            Map<String, String> map = new HashMap<>();
            map.put("nodeName", task.getTaskName());
            map.put("nodeKey", task.getTaskKey());
            mapList.add(map);
        }
        return mapList;
    }

    @Override
    public Map<String, Object> listNextNodes(NextNodesDTO dto) {
        assertInstanceReadable(dto.getInstanceId());
        BpmInstance instance = bpmEngine.queryService().getInstance(dto.getInstanceId());
        BpmAssert.isTrue(null == instance, "当前流程实例不存");
        BpmExtInstance extInstance = bpmEngine.queryService().getExtInstance(dto.getInstanceId());
        NodeModel rootNodeModel = extInstance.model().getNodeConfig();
        Execution execution = new Execution(BpmHelper.getBpmCreator(), dto.getArgs());
        Map<String, Object> nodeModelsMap = new HashMap<>();
        List<NodeModel> nodeModels = ModelHelper.getNextChildNodes(bpmEngine.getContext(), execution, rootNodeModel, instance.getCurrentNodeKey());
        if (null != nodeModels) {
            nodeModelsMap.put("nodeType", getNodeType(nodeModels));
            nodeModelsMap.put("nodeModels", nodeModels.stream().map(NodeModel::cloneBaseInfo).collect(
              Collectors.toList()));
        }
        return nodeModelsMap;
    }

    private static int getNodeType(List<NodeModel> nodeModels) {
        // 1，普通审
        int nodeType = 1;
        if (nodeModels.size() > 1) {
            // 判断是否为条件分支，根据父节点确定分支类
            NodeModel nextParentNode = nodeModels.get(0).getParentNode();
            if (nextParentNode.conditionNode()) {
                // 4，条件分
                nodeType = 4;
            } else if (nextParentNode.parallelNode()) {
                // 8，并行分
                nodeType = 8;
            } else if (nextParentNode.inclusiveNode()) {
                // 9，包容分
                nodeType = 9;
            }
        }
        return nodeType;
    }

    @Override
    public boolean viewed(Long taskId) {
        return bpmEngine.taskService().viewTask(taskId, BpmHelper.getBpmCreator());
    }

    @Transactional(rollbackFor = Exception.class)
    @Override
    public boolean ccViewed(TaskCirculateViewDTO dto) {
        log.info("[ccViewed] 入参: {}", BpmJacksonUtils.toJSONString(dto));
        BpmHisTaskActor bpmHisTaskActor = Optional.ofNullable(bpmHisTaskActorMapper.selectById(dto.getHisTaskActorId()))
          .orElseThrow(() -> new ServiceException(500, "历史任务参与者信息不存在"));
        LoginUser loginUser = UserSession.getLoginUser();
        if (loginUser != null && loginUser.getId() != null) {
            BpmAssert.isTrue(!Objects.equals(bpmHisTaskActor.getActorId(), String.valueOf(loginUser.getId())),
              "无权操作他人的抄送记录");
        }
        // 设置已阅
        bpmHisTaskActor.setViewed(1);
        int updatedById = bpmHisTaskActorMapper.updateById(bpmHisTaskActor);
        List<BpmHisTaskActor> bpmHisTaskActorList = bpmHisTaskActorMapper.selectListByTaskId(
          bpmHisTaskActor.getTaskId());
        // 传阅生成的流程审批记录
        List<BpmProcessApproval> flwProcessApprovals = bpmProcessApprovalService.listByTaskId(
          bpmHisTaskActor.getTaskId());
        if (CollUtil.isNotEmpty(flwProcessApprovals)) {
            flwProcessApprovals.forEach(flwProcessApproval -> {
                ApprovalContent content = com.shengyu.framework.bpm.core.core.BpmTypeConverter.toApprovalContent(flwProcessApproval.getContent());
                content.setNodeUserList(bpmHisTaskActorList.stream().map(NodeAssignee::of).collect(
                  Collectors.toList()));
                flwProcessApproval.setContent(com.shengyu.framework.bpm.core.core.BpmTypeConverter.toFlowApprovalContent(content));
            });
            bpmProcessApprovalService.updateBatchById(flwProcessApprovals);
        }
        //评论（仅在填写了意见或附件时写入，避免产生空白评论）
        if (CharSequenceUtil.isNotBlank(dto.getContent()) || CollUtil.isNotEmpty(dto.getFileArgs())) {
            ProcessApprovalDTO processApprovalDTO = new ProcessApprovalDTO();
            processApprovalDTO.setInstanceId(bpmHisTaskActor.getInstanceId());
            processApprovalDTO.setContent(dto.getContent());
            processApprovalDTO.setFileArgs(dto.getFileArgs());
            bpmProcessApprovalService.comment(processApprovalDTO, 0);
        }
        return updatedById > 0;
    }

    @Transactional(rollbackFor = Exception.class)
    @Override
    public boolean circulateViewed(TaskCirculateViewDTO dto) {
        log.info("[circulateViewed] 入参: {}", BpmJacksonUtils.toJSONString(dto));
        BpmHisTaskActor bpmHisTaskActor = Optional.ofNullable(bpmHisTaskActorMapper.selectById(dto.getHisTaskActorId()))
          .orElseThrow(() -> new ServiceException(500, "历史任务参与者信息不存在"));
        LoginUser loginUser = UserSession.getLoginUser();
        if (loginUser != null && loginUser.getId() != null) {
            BpmAssert.isTrue(!Objects.equals(bpmHisTaskActor.getActorId(), String.valueOf(loginUser.getId())),
              "无权操作他人的传阅记录");
        }
        // 设置已阅
        bpmHisTaskActor.setViewed(1);
        int updatedById = bpmHisTaskActorMapper.updateById(bpmHisTaskActor);
        List<BpmHisTaskActor> bpmHisTaskActorList = bpmHisTaskActorMapper.selectListByTaskId(
          bpmHisTaskActor.getTaskId());
        // 传阅生成的流程审批记录
        List<BpmProcessApproval> flwProcessApprovals = bpmProcessApprovalService.listByTaskId(
          bpmHisTaskActor.getTaskId());
        if (CollUtil.isNotEmpty(flwProcessApprovals)) {
            flwProcessApprovals.forEach(flwProcessApproval -> {
                ApprovalContent content = com.shengyu.framework.bpm.core.core.BpmTypeConverter.toApprovalContent(flwProcessApproval.getContent());
                content.setNodeUserList(bpmHisTaskActorList.stream().map(NodeAssignee::of).collect(
                  Collectors.toList()));
                flwProcessApproval.setContent(com.shengyu.framework.bpm.core.core.BpmTypeConverter.toFlowApprovalContent(content));
            });
            bpmProcessApprovalService.updateBatchById(flwProcessApprovals);
        }
        //评论
        if (CharSequenceUtil.isNotBlank(dto.getContent())) {
            ProcessApprovalDTO processApprovalDTO = new ProcessApprovalDTO();
            processApprovalDTO.setInstanceId(bpmHisTaskActor.getInstanceId());
            processApprovalDTO.setContent(dto.getContent());
            bpmProcessApprovalService.comment(processApprovalDTO, 0);
        }
        return updatedById >0;
    }

    /**
     * 获取流程任务DTO
     */
    private ProcessTaskDTO getProcessTaskDTO(PageParam<ProcessTaskDTO> pageParam) {
        ProcessTaskDTO dto = pageParam.getData();
        if (null == dto) {
            dto = new ProcessTaskDTO();
        }
        LoginUser userSession = UserSession.getLoginUser();
        dto.setCreateId(String.valueOf(userSession.getId()));
        resolveCategoryProcessIds(dto);
        return dto;
    }

    /**
     * 将流程分类（含子分类）解析为流程定义ID列表，供列表按分类筛选
     */
    private void resolveCategoryProcessIds(ProcessTaskDTO dto) {
        if (dto == null || dto.getProcessCategoryId() == null) {
            return;
        }
        try {
            List<com.shengyu.module.bpm.dal.dataobject.BpmProcessCategory> categories = bpmProcessCategoryService.list();
            java.util.Set<Long> categoryIds = new java.util.HashSet<>();
            categoryIds.add(dto.getProcessCategoryId());
            boolean added = true;
            while (added) {
                added = false;
                for (com.shengyu.module.bpm.dal.dataobject.BpmProcessCategory category : categories) {
                    if (category == null || category.getId() == null || category.getParentId() == null) {
                        continue;
                    }
                    if (categoryIds.contains(category.getParentId()) && categoryIds.add(category.getId())) {
                        added = true;
                    }
                }
            }
            List<com.shengyu.framework.bpm.core.entity.BpmProcessConfigure> configures =
                bpmProcessConfigureService.list(Wrappers.<com.shengyu.framework.bpm.core.entity.BpmProcessConfigure>lambdaQuery()
                    .in(com.shengyu.framework.bpm.core.entity.BpmProcessConfigure::getCategoryId, categoryIds));
            List<Long> processIds = configures.stream()
                .map(com.shengyu.framework.bpm.core.entity.BpmProcessConfigure::getProcessId)
                .filter(Objects::nonNull)
                .distinct()
                .collect(Collectors.toList());
            if (processIds.isEmpty()) {
                // 无流程命中时用不存在的 ID 保证结果为空
                processIds.add(-1L);
            }
            dto.setProcessIdList(processIds);
        } catch (Exception e) {
            log.warn("[resolveCategoryProcessIds] 解析流程分类失败 categoryId={}", dto.getProcessCategoryId(), e);
        }
    }

    @Transactional(rollbackFor = Exception.class)
    @Override
    public boolean reclaim(TaskReclaimDTO dto, BpmCreator bpmCreator, boolean isMonitor) {
        log.info("[reclaim] 入参: {}", BpmJacksonUtils.toJSONString(dto));
        if (StrUtil.isNotBlank(dto.getOpinion())) {
            ApprovalContent approvalContent = new ApprovalContent();
            approvalContent.setOpinion(dto.getOpinion());
            approvalContent.setFileArgs(dto.getFileArgs());
            BpmHelper.setProcessApprovalOpinion(approvalContent);
        }
        TaskService taskService = bpmEngine.taskService();
        return taskService.reclaimTask(dto.getTaskId(), bpmCreator, isMonitor).isPresent();
    }

    @Transactional(rollbackFor = Exception.class)
    @Override
    public boolean claim(Long taskId, BpmCreator bpmCreator, boolean isMonitor) {
        log.info("[claim] 入参: taskId={}, bpmCreator={}", taskId, BpmJacksonUtils.toJSONString(bpmCreator));
        return claimTask(taskId, bpmCreator, isMonitor);
    }

    @Transactional(rollbackFor = Exception.class)
    @Override
    public boolean revoke(ProcessApprovalDTO dto, BpmCreator bpmCreator, boolean isMonitor) {
        log.info("[revoke] 入参: {}", BpmJacksonUtils.toJSONString(dto));
        BpmInstance bpmInstance = bpmEngine.queryService().getInstance(dto.getInstanceId());
        BpmAssert.isTrue(null == bpmInstance, "流程实例未找到或已结");
        BpmExtInstance extInstance = bpmEngine.queryService().getExtInstance(dto.getInstanceId());
        BpmProcessSetting processSetting = CharSequenceUtil.isNotBlank(extInstance.getProcessSetting())?
          BpmContext.fromJson(extInstance.getProcessSetting(), BpmProcessSetting.class) : null;
        if (null != processSetting) {
            BpmAssert.isTrue(!Objects.equals(true, processSetting.getAllowRevocation()), "该审批流程不允许撤回");
        }
        BpmAssert.isTrue(!Objects.equals(bpmCreator.getCreateId(), bpmInstance.getCreateId()), "非发起人不允许撤");
        ApprovalContent approvalContent = new ApprovalContent();
        approvalContent.setOpinion(dto.getContent());
        approvalContent.setFileArgs(dto.getFileArgs());
        BpmHelper.setProcessApprovalOpinion(approvalContent);
        // 发起人撤回任务
        BpmHisTask fht = bpmEngine.queryService().getStartTaskByInstanceId(dto.getInstanceId());
        BpmAssert.isTrue(null == fht, "没有走过发起人节点的流程不允许继续撤");
        TaskService taskService = bpmEngine.taskService();
        BpmAssert.isTrue(bpmInstance.getCurrentNodeKey().equals(extInstance.getTaskKey()), "发起人节点不允许继续撤回");
        String revokeNodeKey = bpmInstance.getCurrentNodeKey();
        boolean result = taskService.withdrawTask(fht.getId(), bpmCreator, isMonitor).isPresent();
        BpmAssert.isTrue(!result, "撤回失败,请联系管理员");
        if (result && bpmNodeHandlerExecutor != null) {
            bpmNodeHandlerExecutor.executePostHandlers(dto.getInstanceId(), revokeNodeKey, fht.getId(), "revoke");
        }
        if (result && dto.isTermination()) {
            // 发起人撤回终
            return bpmEngine.runtimeService().revoke(dto.getInstanceId(), bpmCreator, isMonitor);
        }
        return result;
    }

    /**
     * 同一任务提交并发防护：并发重复提交直接返回明确提示，避免流程被二次推进
     */
    private void guardTaskSubmit(Long taskId) {
        if (taskSubmitGuard != null) {
            taskSubmitGuard.acquire(taskId);
        }
    }

    private void releaseTaskSubmit(Long taskId) {
        if (taskSubmitGuard != null) {
            taskSubmitGuard.releaseIfNoTransaction(taskId);
        }
    }

    @Transactional(rollbackFor = Exception.class)
    @Override
    public boolean execute(ExecuteTaskDTO dto, boolean isMonitor) {
        guardTaskSubmit(dto.getTaskId());
        try {
            BpmTask bpmTask = bpmEngine.queryService().getTask(dto.getTaskId());
            BpmAssert.isEmpty(bpmTask, "此流程已被处理，请勿重复提交");
            assertNotStartNode(bpmTask, "回退");
            assertNodeSwitchEnabled(bpmTask, isMonitor, NodeModel::getAllowRollback, "回退");
            ApprovalContent approvalContent = new ApprovalContent();
            approvalContent.setOpinion(dto.getOpinion());
            approvalContent.setFileArgs(dto.getFileArgs());
            BpmHelper.setProcessApprovalOpinion(approvalContent);
            boolean result = bpmEngine.executeTask(dto.getTaskId(), BpmHelper.getBpmCreator(), dto.getArgs(), isMonitor);
            if (result && bpmTask != null && bpmNodeHandlerExecutor != null) {
                bpmNodeHandlerExecutor.executePostHandlers(bpmTask, "approve");
            }
            return result;
        } finally {
            releaseTaskSubmit(dto.getTaskId());
        }
    }

    @Override
    public List<BpmHisTaskVO> listHisTaskByInstanceId(Long instanceId, boolean isMonitor) {
        if (!isMonitor) {
            assertInstanceReadable(instanceId);
        }
        List<BpmHisTaskVO> voList = bpmHisTaskExtMapper.selectListHisTaskByInstanceId(instanceId);
        if (CollUtil.isNotEmpty(voList)) {
            List<BpmHisTaskActorVO> actorList = bpmQueryMapper.selectListHisTaskActorVOByInstanceId(instanceId);
            if (CollUtil.isNotEmpty(actorList)) {
                // 批量回填审批人头像（替代 MySQL 专属 REGEXP / CAST AS UNSIGNED 相关子查询）
                Set<Long> actorUserIds = actorList.stream()
                    .map(BpmHisTaskActorVO::getActorId)
                    .filter(id -> StrUtil.isNotBlank(id) && id.chars().allMatch(Character::isDigit))
                    .map(Long::valueOf)
                    .collect(Collectors.toSet());
                if (CollUtil.isNotEmpty(actorUserIds)) {
                    Map<Long, AdminUserRespDTO> userMap = adminUserApi.getUserMap(actorUserIds);
                    if (CollUtil.isNotEmpty(userMap)) {
                        actorList.forEach(actor -> {
                            if (StrUtil.isNotBlank(actor.getActorId()) && actor.getActorId().chars().allMatch(Character::isDigit)) {
                                AdminUserRespDTO user = userMap.get(Long.valueOf(actor.getActorId()));
                                if (user != null) {
                                    actor.setAvatar(user.getAvatar());
                                }
                            }
                        });
                    }
                }
                voList.forEach(t -> t.setActorList(actorList.stream().filter(v -> Objects.equals(v.getTaskId(), t.getId()))
                  .collect(Collectors.toList())));
            }
        }
        return voList;
    }

    @Transactional(rollbackFor = Exception.class)
    @Override
    public boolean reject(RejectTaskDTO dto, boolean isMonitor) {
        log.info("[reject] 入参: {}", BpmJacksonUtils.toJSONString(dto));
        guardTaskSubmit(dto.getTaskId());
        try {
            BpmTask bpmTask = this.checkBpmTaskById(dto.getTaskId());
            assertNotStartNode(bpmTask, "驳回");
            ApprovalContent approvalContent = new ApprovalContent();
            approvalContent.setOpinion(dto.getReason());
            approvalContent.setFileArgs(dto.getFileArgs());
            BpmHelper.setProcessApprovalOpinion(approvalContent);
            boolean result = bpmEngine.executeRejectTask(bpmTask, dto.getNodeKey(), BpmHelper.getBpmCreator(), dto.getArgs(), isMonitor).isPresent();
            if (result && bpmNodeHandlerExecutor != null) {
                bpmNodeHandlerExecutor.executePostHandlers(bpmTask, "reject");
            }
            return result;
        } finally {
            releaseTaskSubmit(dto.getTaskId());
        }
    }

    private BpmTask checkBpmTaskById(Long taskId) {
        BpmTask bpmTask = bpmEngine.queryService().getTask(taskId);
        BpmAssert.isEmpty(bpmTask, "当前ID执行任务不存");
        return bpmTask;
    }

    @Override
    @Transactional(rollbackFor = Exception.class)
    public boolean carbonCopy(TaskCarbonCopyDTO dto, boolean isMonitor) {
        log.info("[carbonCopy] 入参: {}", BpmJacksonUtils.toJSONString(dto));
        if (!isMonitor) {
            assertInstanceReadable(dto.getInstanceId());
        }
        BpmTask bpmTask = null;
        if (Objects.nonNull(dto.getTaskId())) {
            bpmTask = this.checkBpmTaskById(dto.getTaskId());
        }
        BpmHisInstance hisInstance = bpmEngine.queryService().getHistInstance(dto.getInstanceId());
        BpmAssert.isTrue(ObjectUtil.isEmpty(hisInstance), BpmApiErrorCode.PROCESS_NOT_FOUND.getMsg());
        return carbon(dto.getUserIds(), dto.getInstanceId(), bpmTask, dto.getContent(), dto.getFileArgs(), dto.getCcSubmit(), isMonitor);
    }

    private boolean carbon(List<String> userIds, Long instanceId, BpmTask bpmTask, String content,
      List<FileArgs> fileArgs, Boolean ccSubmit, boolean isMonitor) {
        List<AdminUserRespDTO> sysUsers = bpmSystemUserHelper.getUserList(userIds);
        BpmAssert.isTrue(CollUtil.isEmpty(sysUsers), "指定用户不存在");
        bpmEngine.queryService().getCcTaskActorsByInstanceId(instanceId)
          .ifPresent(t -> t.forEach(actor -> sysUsers.forEach(user -> {
              if (Objects.equals(actor.getActorId(), String.valueOf(user.getId()))) {
                  BpmAssert.isTrue(true, "用户【" + user.getNickname() + "】已抄送，请勿重复操作");
              }
          })));

        // 传阅抄送意见
        ApprovalContent approvalContent = new ApprovalContent();
        approvalContent.setOpinion(content);
        approvalContent.setFileArgs(fileArgs);
        BpmHelper.setProcessApprovalOpinion(approvalContent);
        //抄送的扩展参数传阅到每个抄送人
        CcArgs args = CcArgs.of(ccSubmit);
        // 创建抄送任务
        return bpmEngine.createCcTask(bpmTask, instanceId, sysUsers.stream().map(t -> {
            NodeAssignee nodeAssignee = new NodeAssignee();
            nodeAssignee.setId(String.valueOf(t.getId()));
            nodeAssignee.setName(t.getNickname());
            nodeAssignee.setExtendConfig(BpmContext.obj2map(args));
            return nodeAssignee;
        }).collect(Collectors.toList()), BpmHelper.getBpmCreator(), isMonitor);
    }

    @Override
    @Transactional(rollbackFor = Exception.class)
    public boolean manualCirculate(ManualCirculateDTO dto, boolean isMonitor) {
        log.info("[manualCirculate] 入参: {}", BpmJacksonUtils.toJSONString(dto));
        if (!isMonitor) {
            assertInstanceReadable(dto.getInstanceId());
        }
        BpmTask bpmTask = null;
        BpmHisTask bpmHisTask = null;
        if (Objects.nonNull(dto.getTaskId())) {
            bpmTask = bpmEngine.queryService().getTask(dto.getTaskId());
            BpmAssert.isEmpty(bpmTask, "当前ID执行任务不存在");
        }
        if (Objects.nonNull(dto.getHisTaskId())) {
            bpmHisTask = bpmEngine.queryService().getHistTask(dto.getHisTaskId());
            BpmAssert.isEmpty(bpmHisTask, "当前ID执行历史任务不存在");
        }
        //查询需要传阅的用户
        List<AdminUserRespDTO> sysUsers = bpmSystemUserHelper.getUserList(dto.getUserIdList());
        BpmAssert.isTrue(CollUtil.isEmpty(sysUsers), "指定用户不存在");
        bpmEngine.queryService().getCirculateTaskActorsByInstanceId(dto.getInstanceId())
          .ifPresent(t -> t.forEach(actor -> sysUsers.forEach(user -> {
              if (Objects.equals(actor.getActorId(), String.valueOf(user.getId()))) {
                  BpmAssert.isTrue(true, "用户【" + user.getNickname() + "】已传阅，请勿重复操作");
              }
          })));

        // 传阅传阅意见
        ApprovalContent approvalContent = new ApprovalContent();
        approvalContent.setOpinion(dto.getContent());
        approvalContent.setFileArgs(dto.getFileArgs());
        BpmHelper.setProcessApprovalOpinion(approvalContent);
        // 传阅的特殊配置
        CirculateArgs args = CirculateArgs.of(dto.getAllowOpinion(), dto.getAllowCirculate(), dto.getNotifyMe());
        // 创建传阅任务
        return bpmEngine.createCirculateTask(bpmTask, bpmHisTask, dto.getInstanceId(), sysUsers.stream().map(t -> {
            NodeAssignee nodeAssignee = new NodeAssignee();
            nodeAssignee.setId(String.valueOf(t.getId()));
            nodeAssignee.setName(t.getNickname());
            nodeAssignee.setExtendConfig(BpmContext.obj2map(args));
            return nodeAssignee;
        }).collect(Collectors.toList()), BpmHelper.getBpmCreator(), isMonitor);
    }

    @Transactional(rollbackFor = Exception.class)
    @Override
    public boolean transfer(TaskTransferDTO dto, boolean isMonitor) {
        log.info("[transfer] 入参: {}", BpmJacksonUtils.toJSONString(dto));
        guardTaskSubmit(dto.getTaskId());
        try {
            BpmTask transferTask = bpmEngine.queryService().getTask(dto.getTaskId());
            BpmAssert.isEmpty(transferTask, "此流程已被处理，请勿重复提交");
            assertNotStartNode(transferTask, "转交");
            assertNodeSwitchEnabled(transferTask, isMonitor, NodeModel::getAllowTransfer, "转交");
            LoginUser userSession = UserSession.getLoginUser();
            // 定时任务/系统调度场景没有登录态（如超时自动升级/自动转办），使用系统身份作为操作人
            BpmCreator bpmCreator = userSession != null
                    ? BpmCreator.of(String.valueOf(userSession.getId()), userSession.getNickname())
                    : BpmCreator.of("0", isMonitor ? "系统任务" : "系统");
            //任务当前处理人
            List<BpmTaskActor> flwTaskActorList = bpmTaskActorMapper.selectListByTaskId(dto.getTaskId());
            // 获取任务当前所有处理人的非空用户ID集合
            Set<String> currentActorUserIds = flwTaskActorList.stream()
              .map(BpmTaskActor::getActorId)
              .filter(Objects::nonNull)
              .collect(Collectors.toSet());

            // 校验：转交人员列表中是否存在当前任务处理者（含空值安全处理）
            boolean hasOverlap = dto.getAssigneeList() != null
              && !dto.getAssigneeList().isEmpty()
              && dto.getAssigneeList().stream()
              .map(TaskAssigneeDTO::getUserId)
              .filter(Objects::nonNull)
              .anyMatch(currentActorUserIds::contains);

            BpmAssert.isTrue(hasOverlap, "转交人员不能设置为任务当前处理人");
            ApprovalContent approvalContent = new ApprovalContent();
            approvalContent.setOpinion(dto.getContent());
            approvalContent.setFileArgs(dto.getFileArgs());
            BpmHelper.setProcessApprovalOpinion(approvalContent);
            TaskService taskService = bpmEngine.taskService();
            List<BpmCreator> flowCreators = dto.toBpmCreators();
            boolean transferred;
            if (Objects.equals(0, dto.getType())) {
                // 转办
                transferred = taskService.transferTask(dto.getTaskId(), bpmCreator, flowCreators.get(0), isMonitor);
            } else if (Objects.equals(1, dto.getType())) {
                // 委派
                transferred = taskService.delegateTask(dto.getTaskId(), bpmCreator, flowCreators.get(0), isMonitor);
            } else {
                // 代理
                transferred = taskService.agentTask(dto.getTaskId(), bpmCreator, flowCreators, isMonitor);
            }
            if (transferred && bpmNodeHandlerExecutor != null) {
                bpmNodeHandlerExecutor.executePostHandlers(transferTask, "transfer");
            }
            return transferred;
        } finally {
            releaseTaskSubmit(dto.getTaskId());
        }
    }

    private BpmTask getBpmTask(Long taskId) {
        BpmTask bpmTask = bpmEngine.queryService().getTask(taskId);
        BpmAssert.isEmpty(bpmTask, "此流程已被处理");
        return bpmTask;
    }

    @Transactional(rollbackFor = Exception.class)
    @Override
    public boolean comment(ProcessApprovalDTO dto) {
        log.info("[comment] 入参: {}", BpmJacksonUtils.toJSONString(dto));
        assertInstanceReadable(dto.getInstanceId());
        return bpmProcessApprovalService.comment(dto, 0);
    }

    @Transactional(rollbackFor = Exception.class)
    @Override
    public boolean consent(TaskApprovalDTO dto, boolean isMonitor) {
        log.info("[consent] 入参: {}", BpmJacksonUtils.toJSONString(dto));
        guardTaskSubmit(dto.getTaskId());
        try {
            BpmCreator bpmCreator = Objects.nonNull(dto.getBpmCreator()) ? dto.getBpmCreator() : BpmHelper.getBpmCreator();
            //当前任务处理人员为角色或者部门时，进行任务认领操作
            this.claimTask(dto.getTaskId(), bpmCreator, isMonitor);

            // 判断是否修改模型
            if (MapUtil.isNotEmpty(dto.getAssigneeMap())) {

                // 传阅动态分配处理人员
                BpmDataTransfer.dynamicAssignee(Collections.unmodifiableMap(dto.getAssigneeMap()));
            }

            // 获取任务，保存表单
            BpmTask bpmTask = this.getBpmTask(dto.getTaskId());
            // 节点附加子表单必填校验（同意时强制填写，后端兜底防绕过）
            validateNodeSubFormRequired(bpmTask, dto.getNodeSubFormData());
            String resolvedSignatureUrl = resolveAndValidateSignature(bpmTask, dto.getSignatureUrl(), bpmCreator);
            ApprovalContent approvalContent = new ApprovalContent();
            approvalContent.setOpinion(dto.getContent());
            approvalContent.setFileArgs(dto.getFileArgs());
            if (CharSequenceUtil.isNotBlank(resolvedSignatureUrl)) {
                approvalContent.setSignatureUrl(resolvedSignatureUrl);
            }
            if (CharSequenceUtil.isNotBlank(dto.getNodeSubFormData())) {
                approvalContent.setSubFormSnapshot(dto.getNodeSubFormData());
            }
            BpmHelper.setProcessApprovalOpinion(approvalContent);
            if (CharSequenceUtil.isNotBlank(dto.getProcessForm())) {
                String sanitizedForm = sanitizeProcessFormForNode(bpmTask, dto.getProcessForm(), dto.isResubmit());
                if (CharSequenceUtil.isNotBlank(sanitizedForm)) {
                    BpmAssert.isTrue(!bpmProcessFormService.saveForm(bpmTask.getInstanceId(), sanitizedForm), "保存表单内容失败");
                    BpmFormHelper.argsTransfer(sanitizedForm);
                }
            }

            // 委派审批
            if (TaskType.delegate.eq(bpmTask.getTaskType())) {
                boolean resolved = bpmEngine.taskService().resolveTask(bpmTask.getId(), bpmCreator, isMonitor);
                if (resolved && bpmNodeHandlerExecutor != null) {
                    bpmNodeHandlerExecutor.executePostHandlers(bpmTask, "approve");
                }
                return resolved;
            }
            // 重新提交
            if (dto.isResubmit()) {
                List<BpmHisTaskActor> bpmHisTaskActorList = bpmHisTaskActorMapper.selectListByInstanceId(
                  bpmTask.getInstanceId());
                bpmHisTaskActorList.forEach(t -> {
                    t.setResubmit(1);
                    bpmHisTaskActorMapper.updateById(t);
                });
            }
            // 普通审批：合并 OpenAPI/调用方 args 与节点子表单回写映射变量
            Map<String, Object> mergedArgs = new HashMap<>();
            if (MapUtil.isNotEmpty(dto.getArgs())) {
                mergedArgs.putAll(dto.getArgs());
            }
            Map<String, Object> writeBackArgs = extractSubFormWriteBackArgs(bpmTask, dto.getNodeSubFormData());
            if (CollUtil.isNotEmpty(writeBackArgs)) {
                mergedArgs.putAll(writeBackArgs);
            }
            boolean result = CollUtil.isNotEmpty(mergedArgs)
                    ? bpmEngine.executeTask(dto.getTaskId(), bpmCreator, mergedArgs, isMonitor)
                    : bpmEngine.executeTask(dto.getTaskId(), bpmCreator, isMonitor);
            if (result && bpmNodeHandlerExecutor != null) {
                bpmNodeHandlerExecutor.executePostHandlers(bpmTask, "approve");
            }
            return result;
        } finally {
            releaseTaskSubmit(dto.getTaskId());
        }
    }

    /**
     * 解析并校验节点签章策略（extendConfig.signatureMode: none | optional | required）
     */
    private String resolveAndValidateSignature(BpmTask bpmTask, String rawSignatureUrl, BpmCreator creator) {
        if (CharSequenceUtil.isNotBlank(rawSignatureUrl)) {
            return rawSignatureUrl.trim();
        }
        if (bpmTask == null) {
            return null;
        }
        ProcessModel processModel = bpmEngine.runtimeService().getProcessModelByInstanceId(bpmTask.getInstanceId());
        NodeModel nodeModel = processModel != null ? processModel.getNode(bpmTask.getTaskKey()) : null;
        Map<String, Object> ext = nodeModel != null ? nodeModel.getExtendConfig() : null;
        if (ext == null) {
            return null;
        }
        String sigMode = ext.get("signatureMode") != null ? String.valueOf(ext.get("signatureMode")) : "none";
        boolean autoUseDefault = Boolean.TRUE.equals(ext.get("autoUseDefaultSignature"))
                || "true".equalsIgnoreCase(String.valueOf(ext.get("autoUseDefaultSignature")));
        if ("none".equalsIgnoreCase(sigMode)) {
            return null;
        }
        String resolved = null;
        if ((autoUseDefault || "required".equalsIgnoreCase(sigMode)) && bpmUserSignatureService != null && creator != null) {
            try {
                Long userId = Long.valueOf(creator.getCreateId());
                com.shengyu.module.bpm.dal.dataobject.BpmUserSignatureDO defSig = bpmUserSignatureService.getDefaultSignature(userId);
                if (defSig != null && CharSequenceUtil.isNotBlank(defSig.getImageUrl())) {
                    resolved = defSig.getImageUrl().trim();
                }
            } catch (Exception ignored) {
            }
        }
        if ("required".equalsIgnoreCase(sigMode) && CharSequenceUtil.isBlank(resolved)) {
            BpmAssert.isTrue(true, "当前节点要求手写电子签章，请先签章后再提交");
        }
        return resolved;
    }

    @SuppressWarnings("unchecked")
    /**
     * 校验节点附加子表单是否必填（配置 subFormConfig.requiredOnAgree=true 时，同意必须携带子表单数据）
     */
    private void validateNodeSubFormRequired(BpmTask bpmTask, String nodeSubFormData) {
        if (bpmTask == null) {
            return;
        }
        List<Map<String, Object>> configs = resolveNodeSubFormConfigs(bpmEngine.runtimeService()
                .getProcessModelByInstanceId(bpmTask.getInstanceId()), bpmTask.getTaskKey());
        if (configs.isEmpty()) {
            return;
        }
        // 解析已填写的子表单数据（新格式 subForms 数组 / 旧格式顶层 formData）
        java.util.Set<String> filledTemplateIds = new java.util.HashSet<>();
        Map<String, Object> snapshot = parseSubFormSnapshot(nodeSubFormData);
        if (snapshot != null) {
            Object subForms = snapshot.get("subForms");
            if (subForms instanceof List) {
                for (Object sf : (List<?>) subForms) {
                    if (sf instanceof Map && ((Map<?, ?>) sf).get("templateId") != null) {
                        filledTemplateIds.add(String.valueOf(((Map<?, ?>) sf).get("templateId")));
                    }
                }
            } else if (snapshot.get("templateId") != null) {
                filledTemplateIds.add(String.valueOf(snapshot.get("templateId")));
            }
        }
        for (Map<String, Object> cfg : configs) {
            Object required = cfg.get("requiredOnAgree");
            if (!(Boolean.TRUE.equals(required) || "true".equalsIgnoreCase(String.valueOf(required)))) {
                continue;
            }
            String tplId = cfg.get("templateId") != null ? String.valueOf(cfg.get("templateId")) : "";
            String tplName = cfg.get("templateName") != null ? String.valueOf(cfg.get("templateName")) : tplId;
            if (CharSequenceUtil.isBlank(nodeSubFormData) || !filledTemplateIds.contains(tplId)) {
                BpmAssert.isTrue(true, "当前节点配置了必填子表单「" + tplName + "」，请填写后再提交");
            }
        }
    }

    /**
     * 解析节点挂载的子表单配置列表：优先 subFormConfigs（多挂载），兼容 subFormConfig（单挂载）与历史 subFormTemplateId。
     */
    @SuppressWarnings("unchecked")
    private List<Map<String, Object>> resolveNodeSubFormConfigs(ProcessModel processModel, String taskKey) {
        List<Map<String, Object>> configs = new java.util.ArrayList<>();
        NodeModel nodeModel = processModel != null ? processModel.getNode(taskKey) : null;
        if (nodeModel == null || nodeModel.getExtendConfig() == null) {
            return configs;
        }
        Object multi = nodeModel.getExtendConfig().get("subFormConfigs");
        if (multi instanceof List) {
            for (Object o : (List<?>) multi) {
                if (o instanceof Map) {
                    configs.add((Map<String, Object>) o);
                }
            }
        }
        if (configs.isEmpty()) {
            Object single = nodeModel.getExtendConfig().get("subFormConfig");
            if (single instanceof Map) {
                configs.add((Map<String, Object>) single);
            }
        }
        return configs;
    }

    /**
     * 解析子表单快照 JSON：新格式 {subForms:[{templateId,formData}...]} 或旧格式 {templateId,formData}。
     */
    @SuppressWarnings("unchecked")
    private Map<String, Object> parseSubFormSnapshot(String nodeSubFormData) {
        if (CharSequenceUtil.isBlank(nodeSubFormData)) {
            return null;
        }
        try {
            return com.shengyu.framework.common.util.json.JsonUtils.parseObject(nodeSubFormData, Map.class);
        } catch (Exception e) {
            log.warn("[parseSubFormSnapshot] 解析子表单快照失败", e);
            return null;
        }
    }

    /**
     * 判断节点是否挂载了附加子表单（兼容 subFormConfig.templateId 与历史 subFormTemplateId）
     */
    private boolean hasNodeSubFormConfig(NodeModel nodeModel) {
        if (nodeModel == null || nodeModel.getExtendConfig() == null) {
            return false;
        }
        Object multi = nodeModel.getExtendConfig().get("subFormConfigs");
        if (multi instanceof List) {
            for (Object o : (List<?>) multi) {
                if (o instanceof Map) {
                    Object templateId = ((Map<?, ?>) o).get("templateId");
                    if (templateId != null && CharSequenceUtil.isNotBlank(String.valueOf(templateId))) {
                        return true;
                    }
                }
            }
        }
        Object cfgObj = nodeModel.getExtendConfig().get("subFormConfig");
        if (cfgObj instanceof Map) {
            Object templateId = ((Map<?, ?>) cfgObj).get("templateId");
            if (templateId != null && CharSequenceUtil.isNotBlank(String.valueOf(templateId))) {
                return true;
            }
        }
        Object legacy = nodeModel.getExtendConfig().get("subFormTemplateId");
        return legacy != null && CharSequenceUtil.isNotBlank(String.valueOf(legacy));
    }

    @SuppressWarnings("unchecked")
    private Map<String, Object> extractSubFormWriteBackArgs(BpmTask bpmTask, String nodeSubFormData) {
        if (bpmTask == null || CharSequenceUtil.isBlank(nodeSubFormData)) {
            return Collections.emptyMap();
        }
        try {
            BpmExtInstance extInstance = bpmEngine.queryService().getExtInstance(bpmTask.getInstanceId());
            if (extInstance == null) {
                return Collections.emptyMap();
            }
            NodeModel nodeModel = extInstance.model().getNode(bpmTask.getTaskKey());
            if (nodeModel == null || nodeModel.getExtendConfig() == null) {
                return Collections.emptyMap();
            }
            List<Map<String, Object>> configs = resolveNodeSubFormConfigs(
                    extInstance.model(), bpmTask.getTaskKey());
            if (configs.isEmpty()) {
                return Collections.emptyMap();
            }
            Map<String, Object> snapshotMap = parseSubFormSnapshot(nodeSubFormData);
            if (snapshotMap == null) {
                return Collections.emptyMap();
            }
            // 收集各子表单数据域（按 templateId 隔离，绝不合并，防字段互相覆盖）
            Map<String, Map<String, Object>> formDataByTemplate = new HashMap<>();
            Object subForms = snapshotMap.get("subForms");
            if (subForms instanceof List) {
                for (Object sf : (List<?>) subForms) {
                    if (!(sf instanceof Map)) {
                        continue;
                    }
                    Map<String, Object> item = (Map<String, Object>) sf;
                    String tplId = item.get("templateId") != null ? String.valueOf(item.get("templateId")) : "";
                    Object rawFormData = item.get("formData");
                    if (rawFormData instanceof Map) {
                        formDataByTemplate.put(tplId, (Map<String, Object>) rawFormData);
                    }
                }
            } else if (snapshotMap.get("formData") instanceof Map) {
                String tplId = snapshotMap.get("templateId") != null ? String.valueOf(snapshotMap.get("templateId")) : "";
                formDataByTemplate.put(tplId, (Map<String, Object>) snapshotMap.get("formData"));
            }
            Map<String, Object> writeBackArgs = new HashMap<>();
            for (Map<String, Object> cfg : configs) {
                Object mappingsObj = cfg.get("writeBackMappings");
                if (!(mappingsObj instanceof List)) {
                    continue;
                }
                String tplId = cfg.get("templateId") != null ? String.valueOf(cfg.get("templateId")) : "";
                Map<String, Object> subFormValues = formDataByTemplate.get(tplId);
                if (subFormValues == null && formDataByTemplate.size() == 1 && configs.size() == 1) {
                    subFormValues = formDataByTemplate.values().iterator().next();
                }
                if (subFormValues == null) {
                    continue;
                }
                for (Object rowObj : (List<?>) mappingsObj) {
                    if (!(rowObj instanceof Map)) {
                        continue;
                    }
                    Map<String, Object> row = (Map<String, Object>) rowObj;
                    Object subKey = row.get("subFieldKey");
                    Object targetKey = row.get("targetVarKey");
                    if (subKey != null && targetKey != null && subFormValues.containsKey(String.valueOf(subKey))) {
                        String target = String.valueOf(targetKey);
                        if (writeBackArgs.containsKey(target)) {
                            log.warn("[extractSubFormWriteBackArgs] 回写目标变量 {} 被多个子表单映射，保留先到值（配置期应已阻断）", target);
                            continue;
                        }
                        writeBackArgs.put(target, subFormValues.get(String.valueOf(subKey)));
                    }
                }
            }
            return writeBackArgs;
        } catch (Exception e) {
            log.warn("[extractSubFormWriteBackArgs] 解析节点子表单回写失败, taskId={}", bpmTask.getId(), e);
            return Collections.emptyMap();
        }
    }

    @Transactional(rollbackFor = Exception.class)
    @Override
    public boolean rejection(TaskApprovalDTO dto, boolean isMonitor) {
        log.info("[rejection] 入参: {}", BpmJacksonUtils.toJSONString(dto));
        guardTaskSubmit(dto.getTaskId());
        try {
            BpmCreator creator = Objects.nonNull(dto.getBpmCreator()) ? dto.getBpmCreator() : BpmHelper.getBpmCreator();
            //当前任务处理人员为角色或者部门时，进行任务认领操作
            this.claimTask(dto.getTaskId(), creator, isMonitor);
            BpmTask bpmTask = this.getBpmTask(dto.getTaskId());
            assertNotStartNode(bpmTask, "驳回");
            assertTaskAssignee(bpmTask, isMonitor);
            assertNodeSwitchEnabled(bpmTask, isMonitor, NodeModel::getAllowRejection, "驳回");
            String resolvedSignatureUrl = resolveAndValidateSignature(bpmTask, dto.getSignatureUrl(), creator);
            ApprovalContent approvalContent = new ApprovalContent();
            approvalContent.setOpinion(dto.getContent());
            approvalContent.setFileArgs(dto.getFileArgs());
            if (CharSequenceUtil.isNotBlank(resolvedSignatureUrl)) {
                approvalContent.setSignatureUrl(resolvedSignatureUrl);
            }
            BpmHelper.setProcessApprovalOpinion(approvalContent);

            // 处理操作人员自定义驳回策略：当 rejectStart=3 时，基于数据库副本更新模型节点，避免污染本地缓存对象
            if (Objects.nonNull(dto.getCustomRejectStart())) {
                BpmExtInstance extInstance = bpmEngine.queryService().getExtInstance(bpmTask.getInstanceId());
                if (extInstance != null) {
                    ProcessModel freshModel = extInstance.model(true);
                    NodeModel nodeModel = freshModel != null ? freshModel.getNode(bpmTask.getTaskKey()) : null;
                    if (nodeModel != null && Objects.equals(3, nodeModel.getRejectStart())) {
                        nodeModel.setCustomRejectStart(dto.getCustomRejectStart());
                        bpmEngine.runtimeService().updateInstanceModelById(bpmTask.getInstanceId(), freshModel);
                    }
                }
            }

            boolean result = bpmEngine.executeRejectTask(bpmTask, dto.getNodeKey(), creator, dto.getArgs(), dto.isTermination(), isMonitor).isPresent();
            if (result && bpmNodeHandlerExecutor != null) {
                bpmNodeHandlerExecutor.executePostHandlers(bpmTask, "reject");
            }
            return result;
        } finally {
            releaseTaskSubmit(dto.getTaskId());
        }
    }

    @Override
    @Transactional(rollbackFor = Exception.class)
    public boolean refuse(TaskRefuseDTO dto, boolean isMonitor) {
        log.info("[refuse] 入参: {}", BpmJacksonUtils.toJSONString(dto));
        guardTaskSubmit(dto.getTaskId());
        try {
            BpmCreator creator = Objects.nonNull(dto.getBpmCreator()) ? dto.getBpmCreator() : BpmHelper.getBpmCreator();
            //当前任务处理人员为角色或者部门时，进行任务认领操作
            this.claimTask(dto.getTaskId(), creator, isMonitor);
            BpmTask bpmTask = this.getBpmTask(dto.getTaskId());
            assertNotStartNode(bpmTask, "拒绝（终止）");
            assertTaskAssignee(bpmTask, isMonitor);
            assertNodeSwitchEnabled(bpmTask, isMonitor, NodeModel::getAllowRefuse, "拒绝（终止）");
            String resolvedSignatureUrl = resolveAndValidateSignature(bpmTask, dto.getSignatureUrl(), creator);
            ApprovalContent approvalContent = new ApprovalContent();
            approvalContent.setOpinion(dto.getContent());
            approvalContent.setFileArgs(dto.getFileArgs());
            if (CharSequenceUtil.isNotBlank(resolvedSignatureUrl)) {
                approvalContent.setSignatureUrl(resolvedSignatureUrl);
            }
            BpmHelper.setProcessApprovalOpinion(approvalContent);
            boolean result = bpmEngine.rejectTerminate(bpmTask, creator, dto.getArgs(), isMonitor).isPresent();
            if (result && bpmNodeHandlerExecutor != null) {
                bpmNodeHandlerExecutor.executePostHandlers(bpmTask, "reject");
            }
            return result;
        } finally {
            releaseTaskSubmit(dto.getTaskId());
        }
    }

    /**
     * 认领
     * @param taskId 任务ID
     * @param bpmCreator 创建人
     * @param isMonitor 是否是监控
     */
    private boolean claimTask(Long taskId, BpmCreator bpmCreator, boolean isMonitor) {
        // 判断当前任务处理人员为角色或者部门时，进行任务认领操作
        Optional<BpmTaskActor> ftaOpt = bpmTaskActorMapper.selectListByTaskId(taskId).stream().filter(t ->
          Objects.equals(ActorType.role.getValue(), t.getActorType()) || Objects.equals(ActorType.department.getValue(), t.getActorType())).findFirst();
        if (!ftaOpt.isPresent()) {
            return true;
        }
        BpmTaskActor bpmTaskActor = ftaOpt.get();
        ProcessModel processModel = bpmEngine.runtimeService().getProcessModelByInstanceId(bpmTaskActor.getInstanceId());
        BpmTask bpmTask = this.getBpmTask(taskId);
        NodeModel nodeModel = processModel.getNode(bpmTask.getTaskKey());
        // 判断节点是否为1，全部人员参与审批，这种情况下不需要进行任务认领
        if (nodeModel.allJoinGroupStrategy()) {
            return true;
        }
        // 进行任务认领操作
        TaskService taskService = bpmEngine.taskService();
        if (ActorType.role.eq(bpmTaskActor.getActorType())) {
            return null != taskService.claimRole(taskId, bpmCreator, isMonitor);
        } else if (ActorType.department.eq(bpmTaskActor.getActorType())) {
            return null != taskService.claimDepartment(taskId, bpmCreator, isMonitor);
        }
        return false;
    }

    @Transactional(rollbackFor = Exception.class)
    @Override
    public boolean appendNode(TaskAppendNodeDTO dto, boolean isMonitor) {
        guardTaskSubmit(dto.getTaskId());
        try {
            BpmTask bpmTask = this.getBpmTask(dto.getTaskId());
            assertNotStartNode(bpmTask, "加签");
            assertTaskAssignee(bpmTask, isMonitor);
            assertNodeSwitchEnabled(bpmTask, isMonitor, NodeModel::getAllowAppendNode, "加签");
            ApprovalContent approvalContent = new ApprovalContent();
            approvalContent.setOpinion(dto.getContent());
            approvalContent.setFileArgs(dto.getFileArgs());
            BpmHelper.setProcessApprovalOpinion(approvalContent);
            boolean result = bpmEngine.executeAppendNodeModel(bpmTask.getId(), dto.toNodeModel(),
              BpmHelper.getBpmCreator(), dto.getType() == 9, isMonitor);
            if (result && bpmNodeHandlerExecutor != null) {
                bpmNodeHandlerExecutor.executePostHandlers(bpmTask, "appendNode");
            }
            return result;
        } finally {
            releaseTaskSubmit(dto.getTaskId());
        }
    }

    @Override
    public List<BpmTaskActor> listTaskActors(Long taskId) {
        if (taskId == null) {
            return Collections.emptyList();
        }
        BpmTask bpmTask = bpmEngine.queryService().getTask(taskId);
        if (bpmTask == null) {
            return Collections.emptyList();
        }
        List<BpmTaskActor> actors = bpmTaskActorMapper.selectListByTaskId(taskId);
        return actors != null ? actors : Collections.emptyList();
    }

    @Transactional(rollbackFor = Exception.class)
    @Override
    public boolean removeTaskActor(TaskRemoveActorDTO dto, boolean isMonitor) {
        log.info("[removeTaskActor] 入参: {}", BpmJacksonUtils.toJSONString(dto));
        guardTaskSubmit(dto.getTaskId());
        try {
            BpmTask bpmTask = this.getBpmTask(dto.getTaskId());
            List<BpmTaskActor> taskActorList = bpmTaskActorMapper.selectListByTaskId(bpmTask.getId());
            BpmAssert.isTrue(CollUtil.isEmpty(taskActorList), "当前任务无有效审批参与者");
            if (!isMonitor) {
                LoginUser loginUser = UserSession.getLoginUser();
                String currentUserId = loginUser != null && loginUser.getId() != null
                        ? String.valueOf(loginUser.getId()) : null;
                boolean isCurrentHandler = currentUserId != null && taskActorList.stream()
                        .anyMatch(t -> Objects.equals(t.getActorId(), currentUserId));
                BpmAssert.isTrue(!isCurrentHandler, "仅当前任务审批人可执行减签操作");
                ProcessModel processModel = bpmEngine.runtimeService().getProcessModelByInstanceId(bpmTask.getInstanceId());
                NodeModel nodeModel = processModel != null ? processModel.getNode(bpmTask.getTaskKey()) : null;
                BpmAssert.isTrue(nodeModel != null && !BooleanUtil.isTrue(nodeModel.getAllowAppendNode()),
                        "当前审批节点未开启加签/减签权限");
            }
            List<String> distinctActorIds = dto.getActorIds().stream()
                    .filter(Objects::nonNull)
                    .map(String::trim)
                    .filter(CharSequenceUtil::isNotBlank)
                    .distinct()
                    .collect(Collectors.toList());
            BpmAssert.isTrue(CollUtil.isEmpty(distinctActorIds), "请选择需要减签的审批人");
            long matchedCount = taskActorList.stream()
                    .filter(t -> distinctActorIds.contains(t.getActorId()))
                    .count();
            BpmAssert.isTrue(matchedCount == 0, "所选审批人不在当前任务参与者列表中");
            BpmAssert.isTrue(taskActorList.size() - matchedCount < 1,
                    "至少需保留一位审批人，不允许减签全部参与者");

            ApprovalContent approvalContent = new ApprovalContent();
            approvalContent.setOpinion(dto.getContent());
            approvalContent.setFileArgs(dto.getFileArgs());
            BpmHelper.setProcessApprovalOpinion(approvalContent);

            boolean result = bpmEngine.taskService().removeTaskActor(
                    bpmTask.getId(), distinctActorIds, BpmHelper.getBpmCreator(), isMonitor);
            BpmAssert.isTrue(!result, "减签失败，请刷新任务状态后重试");
            if (bpmNodeHandlerExecutor != null) {
                bpmNodeHandlerExecutor.executePostHandlers(bpmTask, "removeTaskActor");
            }
            return true;
        } finally {
            releaseTaskSubmit(dto.getTaskId());
        }
    }

    @Transactional(rollbackFor = Exception.class)
    @Override
    public boolean jump(TaskJumpDTO dto, boolean isMonitor) {
        log.info("[jump] 入参: {}", BpmJacksonUtils.toJSONString(dto));
        guardTaskSubmit(dto.getTaskId());
        try {
            BpmTask bpmTask = bpmEngine.queryService().getTask(dto.getTaskId());
            BpmAssert.isEmpty(bpmTask, "此流程已被处理，请勿重复提交");
            assertNotStartNode(bpmTask, "回退");
            assertNodeSwitchEnabled(bpmTask, isMonitor, NodeModel::getAllowRollback, "回退");
            ApprovalContent approvalContent = new ApprovalContent();
            approvalContent.setOpinion(dto.getContent());
            approvalContent.setFileArgs(dto.getFileArgs());
            BpmHelper.setProcessApprovalOpinion(approvalContent);
            boolean result = bpmEngine.executeJumpTask(dto.getTaskId(), dto.getNodeKey(), BpmHelper.getBpmCreator(), isMonitor);
            if (result && bpmNodeHandlerExecutor != null) {
                bpmNodeHandlerExecutor.executePostHandlers(bpmTask, "jump");
            }
            return result;
        } finally {
            releaseTaskSubmit(dto.getTaskId());
        }
    }

    @Override
    public Long countPendingApproval() {
        LoginUser userSession = UserSession.getLoginUser();
        if (userSession == null || userSession.getId() == null) {
            return 0L;
        }
        return countPendingApproval(userSession.getId());
    }

    @Override
    public Long countPendingApproval(Long userId) {
        if (userId == null) {
            return 0L;
        }
        String userIdStr = String.valueOf(userId);
        List<String> roleIds = bpmSystemUserHelper.getUserRoleIdStrs(userIdStr);
        String deptId = bpmSystemUserHelper.getUserDeptIdStr(userIdStr);
        Long count = bpmQueryMapper.selectCountPendingApprovalTyped(userIdStr, roleIds, deptId);
        return count != null ? count : 0L;
    }

    @Autowired(required = false)
    private com.shengyu.module.bpm.framework.bpm.ImBpmNotifySender imBpmNotifySender;

    private boolean isStartNodeTask(BpmTask bpmTask) {
        if (bpmTask == null) {
            return false;
        }
        if (bpmTask.startNode() || PerformType.start.eq(bpmTask.getPerformType())) {
            return true;
        }
        BpmExtInstance extInstance = bpmEngine.queryService().getExtInstance(bpmTask.getInstanceId());
        return extInstance != null && Objects.equals(bpmTask.getTaskKey(), extInstance.getTaskKey());
    }

    private void assertNotStartNode(BpmTask bpmTask, String actionLabel) {
        if (isStartNodeTask(bpmTask)) {
            BpmAssert.isTrue(true, "当前处于发起人节点，不支持「" + actionLabel + "」操作，请重新提交或删除申请");
        }
    }

    private void assertTaskAssignee(BpmTask bpmTask, boolean isMonitor) {
        if (isMonitor || bpmTask == null) {
            return;
        }
        LoginUser loginUser = UserSession.getLoginUser();
        List<BpmTaskActor> taskActorList = this.getTaskActorList(bpmTask);
        boolean isCurrentHandler = loginUser != null && taskActorList.stream()
                .anyMatch(t -> Objects.equals(t.getActorId(), String.valueOf(loginUser.getId())));
        BpmAssert.isTrue(!isCurrentHandler, "仅当前节点审批人可执行该操作");
    }

    private void assertNodeSwitchEnabled(BpmTask bpmTask, boolean isMonitor,
                                         java.util.function.Function<NodeModel, Boolean> switchGetter,
                                         String actionLabel) {
        if (isMonitor || bpmTask == null || switchGetter == null) {
            return;
        }
        ProcessModel processModel = bpmEngine.runtimeService().getProcessModelByInstanceId(bpmTask.getInstanceId());
        NodeModel nodeModel = processModel != null ? processModel.getNode(bpmTask.getTaskKey()) : null;
        if (nodeModel != null) {
            BpmAssert.isTrue(!BooleanUtil.isTrue(switchGetter.apply(nodeModel)),
                    "当前审批节点未开启「" + actionLabel + "」权限");
        }
    }

    @Override
    public boolean urgeByInstanceId(Long instanceId) {
        BpmAssert.isNull(instanceId, "流程实例ID不能为空");
        assertInstanceReadable(instanceId);
        BpmInstance bpmInstance = bpmEngine.queryService().getInstance(instanceId);
        BpmAssert.isTrue(bpmInstance == null, "流程已结束，无法催办");
        BpmExtInstance urgeExtInstance = bpmEngine.queryService().getExtInstance(instanceId);
        BpmAssert.isTrue(urgeExtInstance != null && Objects.equals(bpmInstance.getCurrentNodeKey(), urgeExtInstance.getTaskKey()),
                "当前处于发起人节点，请重新提交申请而非催办");
        LoginUser userSession = UserSession.getLoginUser();
        BpmAssert.isTrue(userSession == null || !Objects.equals(String.valueOf(userSession.getId()), bpmInstance.getCreateId()),
                "仅流程发起人可发起催办");
        String urgerId = String.valueOf(userSession.getId());
        String urgerName = userSession != null && StrUtil.isNotBlank(userSession.getNickname())
                ? userSession.getNickname() : "发起人";
        String cooldownKey = "bpm:urge:" + instanceId + ":" + urgerId;
        if (stringRedisTemplate != null && Boolean.TRUE.equals(stringRedisTemplate.hasKey(cooldownKey))) {
            BpmAssert.isTrue(true, "60分钟内已催办过该流程，请勿重复催办");
        }

        BpmExtInstance extInstance = extInstanceMapper.selectById(instanceId);
        String processName = extInstance != null && StrUtil.isNotBlank(extInstance.getProcessName())
                ? extInstance.getProcessName() : "审批流程#" + instanceId;
        List<BpmTask> activeTasks = bpmTaskExtMapper.selectByInstanceIds(Collections.singletonList(instanceId));
        String nodeName = CollUtil.isNotEmpty(activeTasks) && StrUtil.isNotBlank(activeTasks.get(0).getTaskName())
                ? activeTasks.get(0).getTaskName() : "当前审批节点";

        bpmEngine.queryService().getActiveTaskActorsByInstanceId(instanceId)
                .ifPresent(taskActors -> {
                    Set<Long> targetUserIds = bpmSystemUserHelper.resolveTaskActorUserIds(taskActors);
                    if (imBpmNotifySender != null && CollUtil.isNotEmpty(targetUserIds)) {
                        imBpmNotifySender.sendUrgeCard(instanceId, new ArrayList<>(targetUserIds), urgerName);
                    }
                    if (notifyMessageSendApi == null) {
                        return;
                    }
                    for (Long targetUserId : targetUserIds) {
                        try {
                            NotifySendSingleToUserReqDTO reqDTO = new NotifySendSingleToUserReqDTO();
                            reqDTO.setUserId(targetUserId);
                            reqDTO.setTemplateCode("bpm-task-urge");
                            Map<String, Object> params = new HashMap<>();
                            params.put("processName", processName);
                            params.put("urgerName", urgerName);
                            params.put("nodeName", nodeName);
                            reqDTO.setTemplateParams(params);
                            notifyMessageSendApi.sendSingleMessageToAdmin(reqDTO);
                        } catch (Exception e) {
                            log.warn("[urgeByInstanceId] 发送催办站内信失败, instanceId={}, userId={}",
                                    instanceId, targetUserId, e);
                        }
                    }
                });
        if (stringRedisTemplate != null) {
            stringRedisTemplate.opsForValue().set(cooldownKey, "1", 60, java.util.concurrent.TimeUnit.MINUTES);
        }
        return true;
    }

    @Override
    public boolean approvedParentNode(Long parentTaskId, String actorId) {
        return bpmQueryMapper.selectCountByParentTaskIdAndActorId(parentTaskId, actorId) > 0;
    }

    @Override
    public boolean approvedCompleteParentNode(BpmTask bpmTask, String actorId) {
        //只查询审批节点已通过的任务
        BpmHisTask current = bpmHisTaskExtMapper.selectOneApprovedTaskById(bpmTask.getParentTaskId());
        //没有父任务
        if (Objects.isNull(current)) {
            return false;
        }
        List<BpmHisTask> result = new ArrayList<>();
        // 防止循环引用
        Set<Long> visited = new HashSet<>();
        final String baseTaskKey = current.getTaskKey();
        // 开始递归向上查找
        result.add(current);
        traverseParentChain(current.getParentTaskId(), baseTaskKey, result, visited);
        if (CollUtil.isEmpty(result)) {
            return false;
        }
        //通过任务ID获取参与者列表
        List<BpmHisTaskActor> bpmHisTaskActorList = bpmHisTaskActorMapper.selectListByTaskIdsAndResubmit(
          result.stream().map(BpmHisTask::getId).collect(
            Collectors.toList()));
        return bpmHisTaskActorList.stream().anyMatch(t -> Objects.equals(actorId, t.getActorId()));
    }

    @Override
    public boolean approvedCompleteAllNode(BpmTask bpmTask, String actorId) {
        return !bpmHisTaskActorMapper.selectListByTaskAndActorIdApprovalAndComplete(bpmTask, actorId).isEmpty();
    }

    private void traverseParentChain(Long taskId, String baseTaskKey,
      List<BpmHisTask> result, Set<Long> visited) {
        if (taskId == null || visited.contains(taskId)) {
            return;
        }
        // 防止脏数据循环引
        visited.add(taskId);
        BpmHisTask task = bpmHisTaskExtMapper.selectOneApprovedTaskById(taskId);
        if (task == null) {
            return;
        }
        // 如果 task_key 不一致，停止递归（不加入结果
        if (!baseTaskKey.equals(task.getTaskKey())) {
            return;
        }

        // 符合条件，加入结
        result.add(task);

        // 继续向上递归
        if (task.getParentTaskId() != null) {
            traverseParentChain(task.getParentTaskId(), baseTaskKey, result, visited);
        }
    }

    @Override
    public BpmInstanceSimpleVO approvalInstance(Long instanceId) {
        assertInstanceReadable(instanceId);
        BpmInstanceSimpleVO flwInstanceVO = bpmHisInstanceExtMapper.approvalInstance(instanceId);
        if (flwInstanceVO == null) {
            return null;
        }
        if (Objects.isNull(flwInstanceVO.getDuration())) {
            flwInstanceVO.setDuration(
              DateUtils.calculateDateDifference(flwInstanceVO.getCreateTime(), DateUtils.getCurrentDate()));
        }
        return flwInstanceVO;
    }

    @Override
    public List<BpmTaskActor> getTaskActorList(BpmTask bpmTask) {
        Optional<List<BpmTaskActor>> taskActorsOptional = bpmEngine.queryService().getActiveTaskActorsByTaskId(bpmTask.getId());
        if (!taskActorsOptional.isPresent() || CollUtil.isEmpty(taskActorsOptional.get())) {
            //没有处理人，这种情况不需要发通知，返回空数组
            return Collections.emptyList();
        }
        List<BpmTaskActor> taskActorList = taskActorsOptional.get();
        BpmTaskActor fta = taskActorList.get(0);
        //根据节点的设计，一个任务的处理人只会有一种人员的情况，比如是人员或只能是角色或、部门?
        List<String> actorIds = taskActorList.stream().map(BpmTaskActor::getActorId).collect(Collectors.toList());
        if (ActorType.role.eq(fta.getActorType())) {
            List<String> roleUserIds = bpmSystemUserHelper.getUserIdsByRoleIds(actorIds);
            taskActorList = bpmSystemUserHelper.getUserList(roleUserIds).stream()
              .map(user -> BpmTaskActor.ofUser(String.valueOf(String.valueOf(bpmTask.getTenantId())), String.valueOf(user.getId()), user.getNickname()))
              .collect(Collectors.toList());
        }
        if (ActorType.department.eq(fta.getActorType())) {
            List<BpmTaskActor> flwTaskActorUserList = new ArrayList<>();
            taskActorList.forEach(bpmTaskActor -> {
                Long deptId = bpmSystemUserHelper.parseLong(bpmTaskActor.getActorId());
                if (deptId != null) {
                    List<AdminUserRespDTO> users = adminUserApi.getUserListByDeptIds(Collections.singletonList(deptId));
                    if (CollUtil.isNotEmpty(users)) {
                        users.forEach(u -> flwTaskActorUserList.add(
                            BpmTaskActor.ofUser(String.valueOf(bpmTaskActor.getTenantId()), String.valueOf(u.getId()), u.getNickname())));
                    }
                }
            });
            taskActorList = flwTaskActorUserList;
        }
        return taskActorList;
    }

    /**
     * 填充processModeName字段（优先按 processId 匹配流程模型定义名称，兜底按 businessKey 匹配）
     */
    private <T> void fillProcessModeName(List<T> records,
                                         java.util.function.Function<T, Long> processIdGetter,
                                         java.util.function.Function<T, String> businessKeyGetter,
                                         java.util.function.BiConsumer<T, String> processModeNameSetter) {
        if (CollUtil.isEmpty(records)) {
            return;
        }
        List<BpmProcess> processList = bpmProcessExtMapper.selectList(
                Wrappers.<BpmProcess>lambdaQuery()
                        .select(BpmProcess::getId, BpmProcess::getProcessKey, BpmProcess::getProcessName));
        if (CollUtil.isEmpty(processList)) {
            return;
        }
        Map<Long, String> processIdNameMap = new HashMap<>(processList.size());
        Map<String, String> processKeyNameMap = new HashMap<>(processList.size());
        for (BpmProcess p : processList) {
            if (p.getId() != null && CharSequenceUtil.isNotBlank(p.getProcessName())) {
                processIdNameMap.putIfAbsent(p.getId(), p.getProcessName());
            }
            if (CharSequenceUtil.isNotBlank(p.getProcessKey()) && CharSequenceUtil.isNotBlank(p.getProcessName())) {
                processKeyNameMap.putIfAbsent(p.getProcessKey(), p.getProcessName());
            }
        }
        records.forEach(record -> {
            String processModeName = null;
            Long pid = processIdGetter != null ? processIdGetter.apply(record) : null;
            if (pid != null) {
                processModeName = processIdNameMap.get(pid);
            }
            if (CharSequenceUtil.isBlank(processModeName) && businessKeyGetter != null) {
                String businessKey = businessKeyGetter.apply(record);
                if (CharSequenceUtil.isNotBlank(businessKey)) {
                    processModeName = processKeyNameMap.get(businessKey);
                }
            }
            if (CharSequenceUtil.isNotBlank(processModeName)) {
                    processModeNameSetter.accept(record, processModeName);
                }
            });
    }

    /**
     * 填充流程标题 / 紧急程度（来自业务扩展表 sy_bpm_instance_ext_info）
     */
    private <T> void fillInstanceExtInfo(List<T> records,
                                         java.util.function.Function<T, Long> instanceIdGetter,
                                         java.util.function.BiConsumer<T, String> titleSetter,
                                         java.util.function.BiConsumer<T, Boolean> urgentSetter) {
        if (CollUtil.isEmpty(records)) {
            return;
        }
        List<Long> instanceIds = records.stream()
                .map(instanceIdGetter)
                .filter(Objects::nonNull)
                .distinct()
                .collect(Collectors.toList());
        if (CollUtil.isEmpty(instanceIds)) {
            return;
        }
        Map<Long, com.shengyu.module.bpm.dal.dataobject.BpmInstanceExtInfo> infoMap =
                bpmInstanceExtInfoService.getMapByInstanceIds(instanceIds);
        if (CollUtil.isEmpty(infoMap)) {
            return;
        }
        records.forEach(record -> {
            com.shengyu.module.bpm.dal.dataobject.BpmInstanceExtInfo info = infoMap.get(instanceIdGetter.apply(record));
            if (info == null) {
                return;
            }
            if (CharSequenceUtil.isNotBlank(info.getTitle())) {
                titleSetter.accept(record, info.getTitle());
            }
            if (BooleanUtil.isTrue(info.getUrgent())) {
                urgentSetter.accept(record, true);
            }
        });
    }

    @Override
    public BatchExecuteResultVO batchExecuteTasks(BatchExecuteTaskDTO dto) {
        BatchExecuteResultVO result = new BatchExecuteResultVO();
        if (dto == null || CollUtil.isEmpty(dto.getTaskIds())) {
            return result;
        }
        String rawAction = dto.getAction() != null ? dto.getAction().trim().toLowerCase() : "agree";
        boolean isReject;
        if ("reject".equals(rawAction) || "refuse".equals(rawAction)) {
            isReject = true;
        } else if ("agree".equals(rawAction) || "consent".equals(rawAction) || rawAction.isEmpty()) {
            isReject = false;
        } else {
            throw new ServiceException(400, "不支持的批量操作类型: " + dto.getAction());
        }
        String opinion = StrUtil.blankToDefault(dto.getOpinion(), isReject ? "批量拒绝" : "批量同意");
        for (Long taskId : dto.getTaskIds()) {
            if (taskId == null) {
                continue;
            }
            BpmTask task = bpmTaskExtMapper.selectById(taskId);
            if (task == null) {
                Map<String, Object> skip = new HashMap<>();
                skip.put("taskId", taskId);
                skip.put("taskName", "未知任务");
                skip.put("reason", "任务不存在或已被处理");
                result.getSkippedDetails().add(skip);
                result.setSkippedCount(result.getSkippedCount() + 1);
                continue;
            }
            try {
                ProcessModel processModel = bpmEngine.runtimeService().getProcessModelByInstanceId(task.getInstanceId());
                NodeModel nodeModel = processModel != null ? processModel.getNode(task.getTaskKey()) : null;
                boolean hasSubForm = StrUtil.isNotBlank(task.getActionUrl()) || hasNodeSubFormConfig(nodeModel);
                if (!isReject && hasSubForm) {
                    Map<String, Object> skip = new HashMap<>();
                    skip.put("taskId", taskId);
                    skip.put("instanceId", task.getInstanceId());
                    skip.put("taskName", task.getTaskName());
                    skip.put("reason", "该节点挂载了附加子表单，需进入详情填写后提交");
                    result.getSkippedDetails().add(skip);
                    result.setSkippedCount(result.getSkippedCount() + 1);
                    continue;
                }
                IBpmProcessTaskService self = getSelfProxy();
                if (isReject) {
                    TaskRefuseDTO refuseDTO = new TaskRefuseDTO();
                    refuseDTO.setTaskId(taskId);
                    refuseDTO.setContent(opinion);
                    self.refuse(refuseDTO, false);
                } else {
                    // 批量同意同样必须校验节点签章策略，防止绕过必填手写签章
                    BpmCreator creator = BpmHelper.getBpmCreator();
                    resolveAndValidateSignature(task, null, creator);
                    self.claim(taskId, creator, false);
                    ExecuteTaskDTO execDTO = new ExecuteTaskDTO();
                    execDTO.setTaskId(taskId);
                    execDTO.setOpinion(opinion);
                    self.execute(execDTO, false);
                }
                result.setSuccessCount(result.getSuccessCount() + 1);
            } catch (Exception e) {
                Map<String, Object> skip = new HashMap<>();
                skip.put("taskId", taskId);
                skip.put("instanceId", task.getInstanceId());
                skip.put("taskName", task.getTaskName());
                skip.put("reason", StrUtil.blankToDefault(e.getMessage(), "执行失败"));
                result.getSkippedDetails().add(skip);
                result.setSkippedCount(result.getSkippedCount() + 1);
            }
        }
        return result;
    }

    /**
     * 按当前节点表单字段权限清洗 incoming processForm JSON：
     * 1. 始终保留数据库原 formStructure，禁止审批人篡改表单结构；
     * 2. 发起节点/重新提交允许更新 formData；
     * 3. 普通审批节点仅允许合并 extendConfig.formConfig 中明确标记为可编辑（opera='1'）的字段，
     *    未配置可编辑权限的只读/隐藏字段一律忽略。
     */
    @SuppressWarnings("unchecked")
    private String sanitizeProcessFormForNode(BpmTask bpmTask, String incomingContent, boolean isResubmit) {
        if (bpmTask == null || CharSequenceUtil.isBlank(incomingContent)) {
            return null;
        }
        BpmHisInstance hisInstance = bpmEngine.queryService().getHistInstance(bpmTask.getInstanceId());
        String existingContent = hisInstance != null ? bpmProcessFormService.getFormContentByBpmHisInstance(hisInstance) : null;
        if (CharSequenceUtil.isBlank(existingContent)) {
            // 兼容极端无历史表单记录场景
            return incomingContent;
        }
        Map<String, Object> existingMap = parseJsonToMap(existingContent);
        Map<String, Object> incomingMap = parseJsonToMap(incomingContent);
        if (existingMap == null || incomingMap == null) {
            return null;
        }
        Object incomingDataObj = incomingMap.get("formData");
        if (!(incomingDataObj instanceof Map)) {
            return null;
        }
        Map<String, Object> incomingData = (Map<String, Object>) incomingDataObj;
        Map<String, Object> mergedData = new HashMap<>();
        Object existingDataObj = existingMap.get("formData");
        if (existingDataObj instanceof Map) {
            mergedData.putAll((Map<String, Object>) existingDataObj);
        }
        if (bpmTask.startNode() || isResubmit) {
            mergedData.putAll(incomingData);
            existingMap.put("formData", mergedData);
            return BpmJacksonUtils.toJSONString(existingMap);
        }
        Set<String> editableFieldKeys = resolveEditableFieldKeys(bpmTask);
        if (editableFieldKeys.isEmpty()) {
            // 普通审批节点无任何可编辑字段，忽略客户端提交的表单覆盖
            return null;
        }
        boolean changed = false;
        for (String fieldKey : editableFieldKeys) {
            if (incomingData.containsKey(fieldKey)) {
                mergedData.put(fieldKey, incomingData.get(fieldKey));
                changed = true;
            }
        }
        if (!changed) {
            return null;
        }
        existingMap.put("formData", mergedData);
        return BpmJacksonUtils.toJSONString(existingMap);
    }

    @SuppressWarnings("unchecked")
    private Set<String> resolveEditableFieldKeys(BpmTask bpmTask) {
        Set<String> keys = new HashSet<>();
        ProcessModel processModel = bpmEngine.runtimeService().getProcessModelByInstanceId(bpmTask.getInstanceId());
        NodeModel nodeModel = processModel != null ? processModel.getNode(bpmTask.getTaskKey()) : null;
        Map<String, Object> ext = nodeModel != null ? nodeModel.getExtendConfig() : null;
        if (ext == null) {
            return keys;
        }
        Object formConfigObj = ext.get("formConfig");
        if (formConfigObj instanceof List) {
            for (Object itemObj : (List<?>) formConfigObj) {
                if (!(itemObj instanceof Map)) {
                    continue;
                }
                Map<String, Object> item = (Map<String, Object>) itemObj;
                if ("1".equals(String.valueOf(item.get("opera")))) {
                    Object key = item.get("key") != null ? item.get("key") : item.get("fieldKey");
                    if (key != null && CharSequenceUtil.isNotBlank(String.valueOf(key))) {
                        keys.add(String.valueOf(key).trim());
                    }
                    Object id = item.get("id");
                    if (id != null && CharSequenceUtil.isNotBlank(String.valueOf(id))) {
                        keys.add(String.valueOf(id).trim());
                    }
                }
            }
        } else if (formConfigObj instanceof Map) {
            ((Map<Object, Object>) formConfigObj).forEach((k, v) -> {
                if (k == null) {
                    return;
                }
                if (v instanceof Map) {
                    if ("1".equals(String.valueOf(((Map<?, ?>) v).get("opera")))) {
                        keys.add(String.valueOf(k).trim());
                    }
                } else if ("1".equals(String.valueOf(v))) {
                    keys.add(String.valueOf(k).trim());
                }
            });
        }
        return keys;
    }

    @SuppressWarnings("unchecked")
    private Map<String, Object> parseJsonToMap(String json) {
        try {
            Object parsed = JsonUtils.parseObject(json, Map.class);
            return parsed instanceof Map ? (Map<String, Object>) parsed : null;
        } catch (Exception e) {
            return null;
        }
    }

    private IBpmProcessTaskService getSelfProxy() {
        try {
            if (cn.hutool.extra.spring.SpringUtil.getApplicationContext() != null) {
                return cn.hutool.extra.spring.SpringUtil.getBean(IBpmProcessTaskService.class);
            }
        } catch (Exception ignored) {
            // 非 Spring 容器单测场景降级为 this
        }
        return this;
    }

}

