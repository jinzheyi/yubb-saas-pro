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
import com.shengyu.module.bpm.framework.bpm.FlowForm;
import com.shengyu.module.bpm.framework.bpm.FlowHelper;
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
import com.shengyu.module.bpm.controller.admin.vo.dto.TaskTransferDTO;
import com.shengyu.module.bpm.controller.admin.vo.vo.BatchExecuteResultVO;
import com.shengyu.module.bpm.controller.admin.vo.vo.BpmHisTaskActorVO;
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
import com.shengyu.module.bpm.service.IBpmProcessConfigureService;
import com.shengyu.module.bpm.service.IBpmProcessFormService;
import com.shengyu.module.bpm.service.IBpmProcessTaskService;
import com.shengyu.framework.bpm.core.FlowDataTransfer;
import com.shengyu.framework.bpm.core.BpmEngine;
import com.shengyu.framework.bpm.core.TaskService;
import com.shengyu.framework.bpm.core.assist.DateUtils;
import com.shengyu.framework.bpm.common.result.FlowApiErrorCodeFlow;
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
import com.shengyu.framework.bpm.common.util.FlowJacksonUtils;
import com.shengyu.module.bpm.dal.dataobject.BpmFormTemplate;
import com.shengyu.module.bpm.dal.dataobject.BpmProcessApproval;

import java.util.*;
import java.util.stream.Collectors;
import javax.annotation.Resource;
import javax.validation.constraints.NotNull;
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
    private BpmQueryMapper flowlongMapper;
    @Autowired(required = false)
    private NotifyMessageSendApi notifyMessageSendApi;
    @Autowired(required = false)
    private StringRedisTemplate stringRedisTemplate;
    @Resource
    private BpmTaskExtMapper bpmTaskExtMapper;
    @Resource
    private BpmHisInstanceExtMapper bpmHisInstanceExtMapper;
    @Resource
    private BpmExtInstanceMapper extInstanceMapper;
    @Resource
    private BpmHisTaskExtMapper bpmHisTaskExtMapper;
    @Resource
    private BpmEngine flowLongEngine;
    @Resource
    private IBpmProcessApprovalService flwProcessApprovalService;
    @Resource
    private IBpmProcessFormService flwProcessFormService;
    @Resource
    private IBpmFormTemplateService flwFormTemplateService;
    @Resource
    private IBpmProcessConfigureService flwProcessConfigureService;
    @Resource
    private BpmTaskActorMapper flwTaskActorMapper;
    @Resource
    private BpmHisTaskActorMapper flwHisTaskActorMapper;
    @Resource
    private BpmProcessExtMapper bpmProcessExtMapper;
    @Resource
    private BpmSystemUserHelper bpmSystemUserHelper;

    @Lazy
    @Autowired(required = false)
    private BpmNodeHandlerExecutor bpmNodeHandlerExecutor;
    @Resource
    private AdminUserApi adminUserApi;

    @Override
    public Page<PendingClaimTaskVO> pagePendingClaim(PageParam<ProcessTaskDTO> pageParam) {
        ProcessTaskDTO dto = this.getProcessTaskDTO(pageParam);
        Page<PendingClaimTaskVO> page = pageParam.page();
        List<String> actorIds = bpmSystemUserHelper.getUserActorIds(dto.getUserId());
        List<Long> flwTaskActorIdList = flwTaskActorMapper.selectListByActorIdListAndActorType(actorIds, ActorType.role.getValue())
          .stream().map(
            BpmTaskActor::getId).collect(Collectors.toList());
        //对应部门所在属的待认领任务
        flwTaskActorIdList.addAll(flwTaskActorMapper.selectListByActorIdListAndActorType(
            actorIds, ActorType.department.getValue())
          .stream().map(
            BpmTaskActor::getId).collect(Collectors.toList()));
        Page<PendingClaimTaskVO> pendingClaimTaskVOPage = bpmTaskExtMapper.selectPagePendingClaim(page, dto, flwTaskActorIdList);
        
        // 填充processModeName
        fillProcessModeName(pendingClaimTaskVOPage.getRecords(),
            PendingClaimTaskVO::getProcessId,
            PendingClaimTaskVO::getBusinessKey,
            PendingClaimTaskVO::setProcessModeName);
        
        // 填充任务处理者信息
        if (CollUtil.isNotEmpty(pendingClaimTaskVOPage.getRecords())) {
            List<Long> taskIdList = pendingClaimTaskVOPage.getRecords().stream()
                .map(PendingClaimTaskVO::getTaskId)
                .filter(Objects::nonNull)
                .collect(Collectors.toList());
            if (CollUtil.isNotEmpty(taskIdList)) {
                List<BpmTaskActor> flwTaskActorList = flwTaskActorMapper.selectListByTaskIds(taskIdList);
                if (CollUtil.isNotEmpty(flwTaskActorList)) {
                    pendingClaimTaskVOPage.getRecords().forEach(item -> {
                        if (Objects.nonNull(item.getTaskId())) {
                            item.setTaskActorList(flwTaskActorList.stream()
                                .filter(flwTaskActor -> flwTaskActor.getTaskId().equals(item.getTaskId()))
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
        List<String> flwTaskActorIdList = bpmSystemUserHelper.getUserActorIds(dto.getUserId());
        Page<PendingApprovalTaskVO> pendingApprovalTaskVOPage = flowlongMapper.selectPagePendingApproval(page, dto, flwTaskActorIdList);
        
        // 填充processModeName
        fillProcessModeName(pendingApprovalTaskVOPage.getRecords(),
            PendingApprovalTaskVO::getProcessId,
            PendingApprovalTaskVO::getBusinessKey,
            PendingApprovalTaskVO::setProcessModeName);
        
        // 填充任务处理者信息
        if (CollUtil.isNotEmpty(pendingApprovalTaskVOPage.getRecords())) {
            List<Long> taskIdList = pendingApprovalTaskVOPage.getRecords().stream()
                .map(PendingApprovalTaskVO::getTaskId)
                .filter(Objects::nonNull)
                .collect(Collectors.toList());
            if (CollUtil.isNotEmpty(taskIdList)) {
                List<BpmTaskActor> flwTaskActorList = flwTaskActorMapper.selectListByTaskIds(taskIdList);
                if (CollUtil.isNotEmpty(flwTaskActorList)) {
                    pendingApprovalTaskVOPage.getRecords().forEach(item -> {
                        if (Objects.nonNull(item.getTaskId())) {
                            item.setTaskActorList(flwTaskActorList.stream()
                                .filter(flwTaskActor -> flwTaskActor.getTaskId().equals(item.getTaskId()))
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
        
        // 填充任务处理者信息
        if (CollUtil.isNotEmpty(pendingApprovalTaskVOPage.getRecords())) {
            List<Long> taskIdList = pendingApprovalTaskVOPage.getRecords().stream()
                .map(PendingApprovalTaskVO::getTaskId)
                .filter(Objects::nonNull)
                .collect(Collectors.toList());
            if (CollUtil.isNotEmpty(taskIdList)) {
                List<BpmTaskActor> flwTaskActorList = flwTaskActorMapper.selectListByTaskIds(taskIdList);
                if (CollUtil.isNotEmpty(flwTaskActorList)) {
                    pendingApprovalTaskVOPage.getRecords().forEach(item -> {
                        if (Objects.nonNull(item.getTaskId())) {
                            item.setTaskActorList(flwTaskActorList.stream()
                                .filter(flwTaskActor -> flwTaskActor.getTaskId().equals(item.getTaskId()))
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
        Page<ProcessTaskVO> processTaskVOPage = flowlongMapper.selectPageMyApplication(
          page, dto);
        if (CollUtil.isEmpty(processTaskVOPage.getRecords())) {
            return processTaskVOPage;
        }
        
        // 填充processModeName
        fillProcessModeName(processTaskVOPage.getRecords(),
            ProcessTaskVO::getProcessId,
            ProcessTaskVO::getBusinessKey,
            ProcessTaskVO::setProcessModeName);
        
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
        List<BpmTask> flwTaskList = bpmTaskExtMapper.selectByInstanceIdAndNodeKeyList(instanceIdList, fairstNodeKeyList);
        processTaskVOPage.getRecords().forEach(processTaskVO -> {
            processTaskVO.setTaskId(flwTaskList.stream().filter(t ->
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
            List<BpmTaskActor> flwTaskActorList = flwTaskActorMapper.selectListByTaskIds(taskIdList);
            if (CollUtil.isNotEmpty(flwTaskActorList)) {
                processTaskVOPage.getRecords().forEach(item -> {
                    if (CollUtil.isNotEmpty(item.getTaskId())) {
                        item.setTaskActorList(flwTaskActorList.stream()
                            .filter(flwTaskActor -> item.getTaskId().contains(flwTaskActor.getTaskId()))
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
        Page<ProcessTaskVO> processTaskVOPage = flowlongMapper.selectPageMyReceived(page,
          dto, taskType);
        if (CollUtil.isEmpty(processTaskVOPage.getRecords())) {
            return processTaskVOPage;
        }
        
        // 填充processModeName
        fillProcessModeName(processTaskVOPage.getRecords(),
            ProcessTaskVO::getProcessId,
            ProcessTaskVO::getBusinessKey,
            ProcessTaskVO::setProcessModeName);
        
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
                List<BpmTaskActor> flwTaskActorList = flwTaskActorMapper.selectListByTaskIds(taskIdList);
                if (CollUtil.isNotEmpty(flwTaskActorList)) {
                    processTaskVOPage.getRecords().forEach(item -> {
                        if (CollUtil.isNotEmpty(item.getTaskId())) {
                            item.setTaskActorList(flwTaskActorList.stream()
                                .filter(flwTaskActor -> item.getTaskId().contains(flwTaskActor.getTaskId()))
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
        Page<ProcessTaskVO> processTaskVOPage = flowlongMapper.selectPageApproved(pageParam.page(), dto);
        
        // 填充processModeName
        fillProcessModeName(processTaskVOPage.getRecords(),
            ProcessTaskVO::getProcessId,
            ProcessTaskVO::getBusinessKey,
            ProcessTaskVO::setProcessModeName);
        
        // 填充任务处理者信息
        if (CollUtil.isNotEmpty(processTaskVOPage.getRecords())) {
            List<Long> taskIdList = processTaskVOPage.getRecords().stream()
                .map(ProcessTaskVO::getTaskId)
                .filter(CollUtil::isNotEmpty)
                .flatMap(java.util.Collection::stream)
                .distinct()
                .collect(Collectors.toList());
            if (CollUtil.isNotEmpty(taskIdList)) {
                List<BpmTaskActor> flwTaskActorList = flwTaskActorMapper.selectListByTaskIds(taskIdList);
                if (CollUtil.isNotEmpty(flwTaskActorList)) {
                    processTaskVOPage.getRecords().forEach(item -> {
                        if (CollUtil.isNotEmpty(item.getTaskId())) {
                            item.setTaskActorList(flwTaskActorList.stream()
                                .filter(flwTaskActor -> item.getTaskId().contains(flwTaskActor.getTaskId()))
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
                    List<BpmTaskActor> flwTaskActorList = flwTaskActorMapper.selectListByTaskIds(currentTaskIdList);
                    if (CollUtil.isNotEmpty(flwTaskActorList)) {
                        pendingApprovalTaskVOPage.getRecords().forEach(item -> {
                            if (Objects.nonNull(item.getCurrentTaskId())) {
                                item.setTaskActorList(flwTaskActorList.stream()
                                    .filter(flwTaskActor -> flwTaskActor.getTaskId().equals(item.getCurrentTaskId()))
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
    public TaskApprovalVO approvalInfo(ProcessInfoDTO dto) {
        final Long instanceId = dto.getInstanceId();
        BpmHisInstance hisInstance = flowLongEngine.queryService().getHistInstance(instanceId);
        BpmAssert.isTrue(ObjectUtil.isEmpty(hisInstance), FlowApiErrorCodeFlow.PROCESS_NOT_FOUND.getMsg());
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

        // 流程设置
        vo.setProcessSetting(CharSequenceUtil.isNotBlank(extInstance.getProcessSetting())?
          BpmContext.fromJson(extInstance.getProcessSetting(), BpmProcessSetting.class) : null);
        ProcessModel processModel = extInstance.model();
        LoginUser loginUser = UserSession.getLoginUser();
        //查询当前用户在这个流程实例的任务,计划解决依赖于前端传递任务id的场景，后端自己来拿任务id,监控场景业务跟用户没关系不需要走这个逻辑
        if (Objects.nonNull(loginUser) && BooleanUtil.isFalse(dto.isMonitor())) {
            List<String> flwTaskActorIdList = bpmSystemUserHelper.getUserActorIds(String.valueOf(loginUser.getId()));
            List<BpmTask> flwTaskList = bpmTaskExtMapper.selectBpmTaskPendingByInstanceId(
              hisInstance.getId(), flwTaskActorIdList);
            //表明当前用户有任务id
            if (CollUtil.isNotEmpty(flwTaskList)) {
                vo.setTaskId(flwTaskList.get(0).getId());
            }
        }
        //流程监控的场景，随机取第一个任务id
        if (BooleanUtil.isTrue(dto.isMonitor())) {
            List<BpmTask> flwTaskList = bpmTaskExtMapper.selectListByInstanceId(hisInstance.getId());
            //随机取第一个任务id
            if (CollUtil.isNotEmpty(flwTaskList)) {
                vo.setTaskId(flwTaskList.get(0).getId());
            }
        }
        // 表单配置权限
        if (null != vo.getTaskId()) {
            BpmTask flwTask = null;
            try {
                flwTask = this.getBpmTask(vo.getTaskId());
            } catch (Exception e) {
                log.error("获取任务信息失败", e);
            }
            if (Objects.nonNull(flwTask)) {
                NodeModel nodeModel = processModel.getNode(flwTask.getTaskKey());
                Map<String, Object> extendConfig = nodeModel.getExtendConfig();
                if (null != extendConfig) {
                    // 表单配置内容
                    Object formConfig = extendConfig.get("formConfig");
                    if (null != formConfig) {
                        vo.setFormConfig(formConfig);
                    }
                }
                vo.setTaskType(flwTask.getTaskType());
                vo.setActionUrl(nodeModel.getActionUrl());
                vo.setRejectStrategy(nodeModel.getRejectStrategy());
                vo.setRejectStart(nodeModel.getRejectStart());
                //当前任务参与者与登录用户进行比较，如果不包含则即便模型配置了也不会有按钮的返
                List<BpmTaskActor> taskActorList = this.getTaskActorList(flwTask);
                boolean isAllowTask = Objects.nonNull(loginUser) && taskActorList.stream().anyMatch(t -> t.getActorId().equals(loginUser.getId()));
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
                List<BpmTask> ftList = flowLongEngine.queryService().getTasksByInstanceId(instanceId);
                if (ObjectUtil.isNotEmpty(ftList)) {
                    // 查找可能存在的子节点
                    for (BpmTask ft: ftList) {
                        Long parentTaskId = ft.getParentTaskId();
                        if (null != parentTaskId) {
                            // 当前用户为上一个任务审批人
                            List<BpmHisTaskActor> htaList = flowLongEngine.queryService().getHisTaskActorsByTaskId(parentTaskId);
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

        BpmProcessConfigure configure = flwProcessConfigureService.getByProcessId(hisInstance.getProcessId());
        if (null != configure) {
            boolean searchFormContent = true;

            // 表单设置
            if (ProcessType.business.eq(extInstance.getProcessType())) {
                // 业务流程，加载表单模板内
                BpmFormTemplate formTemplate = flwFormTemplateService.getByConfigure(configure.getProcessForm());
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
                vo.setFormContent(flwProcessFormService.getFormContentByBpmHisInstance(hisInstance));
            }
        }

        // 渲染节点列表
        Map<String, Object> formArgs = FlowForm.convertArgs(vo.getFormContent());
        processApprovals(dto, vo, processModel, instanceId, hisInstance, formArgs);
        // 填充父子流程穿透关联信息
        if (hisInstance.getParentInstanceId() != null) {
            vo.setParentInstanceId(hisInstance.getParentInstanceId());
            BpmExtInstance parentExt = flowLongEngine.queryService().getExtInstance(hisInstance.getParentInstanceId());
            if (parentExt != null) {
                vo.setParentProcessName(parentExt.getProcessName());
            }
        }
        vo.setSubInstances(bpmHisInstanceExtMapper.selectSubInstancesByParentId(instanceId));
        //当前是否在发起人节点，如果是在发起人节点则给发起人操作得任务id
        if (vo.getSponsor()) {
            List<BpmTask> flwTaskList = bpmTaskExtMapper.selectByInstanceIdAndNodeKeyList(
              Collections.singletonList(extInstance.getId()),
              Collections.singletonList(extInstance.getTaskKey()));
            if (CollUtil.isNotEmpty(flwTaskList)) {
                BpmTask flwTask = flwTaskList.get(0);
                vo.setTaskId(flwTask.getId());
                vo.setTaskType(flwTask.getTaskType());
            }
            //是否能重新提交的控制逻辑返回
            if (InstanceState.active.getValue() == hisInstance.getInstanceState()
              && loginUser != null
              && loginUser.getId().equals(hisInstance.getCreateId())) {
                vo.setAllowReSubmit(true);
                vo.setAllowDelete(true);
            }
        } else {
            //是否能撤回的控制逻辑返回
            if (Objects.nonNull(vo.getProcessSetting())
              && BooleanUtil.isTrue(vo.getProcessSetting().getAllowRevocation())
              && InstanceState.active.getValue() == hisInstance.getInstanceState()
              && loginUser != null
              && loginUser.getId().equals(hisInstance.getCreateId())) {
                vo.setAllowReclaim(true);
            }
        }
        //发起人一定有抄送的权限，无论流程是否结束以及跟节点配置也无
        if (loginUser != null
          && loginUser.getId().equals(hisInstance.getCreateId())) {
            vo.setAllowCc(true);
        }
        if (Objects.nonNull(vo.getProcessSetting())) {
            // 流程结束后，是否允许流程参与者进行手动抄送（配置前已发起的审批不生效
            if (BooleanUtil.isTrue(vo.getProcessSetting().getAllowCcAfterEnd()) && InstanceState.active.getValue() != hisInstance.getInstanceState()) {
                vo.setAllowCc(true);
            }
        }
        return vo;
    }

    @Override
    public List<BpmProcessApproval> processApprovals(ProcessInfoDTO dto) {
        final Long instanceId = dto.getInstanceId();
        BpmHisInstance hisInstance = flowLongEngine.queryService().getHistInstance(instanceId);
        BpmAssert.isTrue(ObjectUtil.isEmpty(hisInstance), FlowApiErrorCodeFlow.PROCESS_NOT_FOUND.getMsg());
        BpmExtInstance extInstance = extInstanceMapper.selectById(instanceId);
        ProcessModel processModel = extInstance.model();
        TaskApprovalVO vo = new TaskApprovalVO();
        vo.setFormContent(flwProcessFormService.getFormContentByBpmHisInstance(hisInstance));
        // 渲染节点列表
        Map<String, Object> formArgs = null;
        if (null != vo.getFormContent()) {
            Map<String, Object> formMap = FlowJacksonUtils.readMap(vo.getFormContent());
            if (null != formMap) {
                formArgs = (Map<String, Object>) formMap.get("formData");
            }
        }
        processApprovals(dto, vo, processModel, instanceId, hisInstance, formArgs);
        List<BpmProcessApproval> processApprovals = vo.getProcessApprovals();
        Map<String, Integer> renderNodes = vo.getRenderNodes();

        // 分离 type == -1 的节点（当前待处理）
        List<BpmProcessApproval> pendingNodes = processApprovals.stream()
          .filter(node -> node.getType() != null && node.getType() == -1)
          .collect(Collectors.toList());

        List<BpmProcessApproval> historyNodes = processApprovals.stream()
          .filter(node -> node.getType() == null || node.getType() != -1)
          .collect(Collectors.toList());

        boolean hasPendingNode = !pendingNodes.isEmpty();

        // 如果没有待处理节点，renderNodes 中没有、为 1 的，则添加、结束、节点?
        if (!hasPendingNode && renderNodes.values().stream().noneMatch(v -> v == 1)) {
            BpmProcessApproval endNode = new BpmProcessApproval();
            endNode.setTaskName("结束");
            endNode.setTaskKey("end");
            endNode.setCreateTime(java.time.LocalDateTime.ofInstant(hisInstance.getEndTime().toInstant(), java.time.ZoneId.systemDefault()).plusSeconds(1));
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
        final Execution execution = new Execution(FlowHelper.getBpmCreator(), formArgs);
        final BpmContext flowLongContext = flowLongEngine.getContext();
        final NodeModel nodeModel = processModel.getNodeConfig();
        Map<String, Integer> renderNodes = new HashMap<>();
        List<String> usedNodeKeys = ModelHelper.getAllUsedNodeKeys(flowLongContext, execution, nodeModel, hisInstance.getCurrentNodeKey());
        for (String nodeKey : usedNodeKeys) {
            // 已执行节点?
            renderNodes.put(nodeKey, 0);
        }

        // 审批记录列表
        List<BpmProcessApproval> processApprovals = flwProcessApprovalService.listByInstanceId(instanceId);

        // 待执行节点列
        List<String> pendingNodeKeys = new ArrayList<>();

        // 追加当前正在审核任务记录
        if (null == hisInstance.getEndTime()
          || InstanceState.saveAsDraft.eq(hisInstance.getInstanceState())
          || InstanceState.active.eq(hisInstance.getInstanceState())) {
            List<BpmTask> flwTaskList = flowLongEngine.queryService().getTasksByInstanceId(instanceId);
            if (CollUtil.isNotEmpty(flwTaskList)) {
                BpmTask flwTask;
                if (null != vo.getTaskId() && flwTaskList.size() > 1) {
                    // 并行分支情况，找到指定任务ID
                    Optional<BpmTask> firstTask = flwTaskList.stream()
                      .filter(t -> Objects.equals(vo.getTaskId(), t.getId())).findFirst();
                  flwTask = firstTask.orElseGet(() -> flwTaskList.get(0));
                } else {
                    flwTask = flwTaskList.get(0);
                }
                BpmProcessApproval fpa = new BpmProcessApproval();
                fpa.setInstanceId(instanceId);
                fpa.setTaskId(flwTask.getId());
                fpa.setTaskName(flwTask.getTaskName());
                fpa.setTaskKey(flwTask.getTaskKey());
                fpa.setType(-1);
                Integer performType = flwTask.getPerformType();
                if (!PerformType.timer.eq(performType) && !PerformType.trigger.eq(performType)) {
                    // 排除 定时& 触发
                    ApprovalContent content = new ApprovalContent();
                    if (PerformType.countersign.eq(performType)) {
                        // 会签情况
                        flowLongEngine.queryService().getActiveTaskActorsByInstanceId(flwTask.getInstanceId())
                          .ifPresent(content::appendNodeAssignee);
                    } else {
                        // 其它
                        flowLongEngine.queryService().getActiveTaskActorsByTaskId(flwTask.getId())
                          .ifPresent(content::appendNodeAssignee);
                    }
                    fpa.setContent(com.shengyu.framework.bpm.core.core.FlowTypeConverter.toFlowApprovalContent(content));
                }
                processApprovals.add(fpa);

                // 正在执行节点
                for (BpmTask ft : flwTaskList) {
                    renderNodes.put(ft.getTaskKey(), 1);
                    pendingNodeKeys.add(ft.getTaskKey());
                }
            }
        } else {
            // 流程结束，渲染最终完成结束节点?
            renderNodes.put(hisInstance.getCurrentNodeKey(), 0);
        }

        // 找到未记录、执行节点、的办理任务，获取可能在分支中已执行节点【排除包含正在执行节点的历史数据
        processApprovals.stream().filter(t -> Objects.equals(3, t.getType()) && !usedNodeKeys.contains(t.getTaskKey()))
          .map(t -> ModelHelper.getAllUsedNodeKeys(flowLongContext, execution, nodeModel, t.getTaskKey()))
          .filter(nodeKeys -> nodeKeys.stream().noneMatch(pendingNodeKeys::contains))
          .forEach(nodeKeys -> nodeKeys.forEach(nodeKey -> renderNodes.put(nodeKey, 0)));

        // 设置渲染节点信息
        vo.setRenderNodes(renderNodes);
        //扩展字段、，获取当前是否是在发起人节点、nodeModel的第一层节点的key是、发起人
        if (1 == renderNodes.get(nodeModel.getNodeKey())) {
            vo.setSponsor(true);
        }
        vo.setProcessApprovals(processApprovals);
    }

    @Override
    public List<Map<String, String>> listPreviousNodes(Long taskId) {
        BpmTask flwTask = this.getBpmTask(taskId);
        ProcessModel processModel = flowLongEngine.runtimeService().getProcessModelByInstanceId(flwTask.getInstanceId());
        List<String> nodeKeys = ModelHelper.getAllPreviousNodeKeys(processModel.getNode(flwTask.getTaskKey()));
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
        BpmInstance instance = flowLongEngine.queryService().getInstance(dto.getInstanceId());
        BpmAssert.isTrue(null == instance, "当前流程实例不存");
        BpmExtInstance extInstance = flowLongEngine.queryService().getExtInstance(dto.getInstanceId());
        NodeModel rootNodeModel = extInstance.model().getNodeConfig();
        Execution execution = new Execution(FlowHelper.getBpmCreator(), dto.getArgs());
        Map<String, Object> nodeModelsMap = new HashMap<>();
        List<NodeModel> nodeModels = ModelHelper.getNextChildNodes(flowLongEngine.getContext(), execution, rootNodeModel, instance.getCurrentNodeKey());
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
        return flowLongEngine.taskService().viewTask(taskId, FlowHelper.getBpmCreator());
    }

    @Transactional(rollbackFor = Exception.class)
    @Override
    public boolean ccViewed(TaskCirculateViewDTO dto) {
        log.info("[ccViewed] 入参: {}", FlowJacksonUtils.toJSONString(dto));
        BpmHisTaskActor flwHisTaskActor = Optional.ofNullable(flwHisTaskActorMapper.selectById(dto.getHisTaskActorId()))
          .orElseThrow(() -> new ServiceException(500, "历史任务参与者信息不存在"));
        // 设置已阅
        flwHisTaskActor.setViewed(1);
        int updatedById = flwHisTaskActorMapper.updateById(flwHisTaskActor);
        List<BpmHisTaskActor> flwHisTaskActorList = flwHisTaskActorMapper.selectListByTaskId(
          flwHisTaskActor.getTaskId());
        // 传阅生成的流程审批记录
        List<BpmProcessApproval> flwProcessApprovals = flwProcessApprovalService.listByTaskId(
          flwHisTaskActor.getTaskId());
        if (CollUtil.isNotEmpty(flwProcessApprovals)) {
            flwProcessApprovals.forEach(flwProcessApproval -> {
                ApprovalContent content = com.shengyu.framework.bpm.core.core.FlowTypeConverter.toApprovalContent(flwProcessApproval.getContent());
                content.setNodeUserList(flwHisTaskActorList.stream().map(NodeAssignee::of).collect(
                  Collectors.toList()));
                flwProcessApproval.setContent(com.shengyu.framework.bpm.core.core.FlowTypeConverter.toFlowApprovalContent(content));
            });
            flwProcessApprovalService.updateBatchById(flwProcessApprovals);
        }
        //评论
        ProcessApprovalDTO processApprovalDTO = new ProcessApprovalDTO();
        processApprovalDTO.setInstanceId(flwHisTaskActor.getInstanceId());
        processApprovalDTO.setContent(dto.getContent());
        processApprovalDTO.setFileArgs(dto.getFileArgs());
        flwProcessApprovalService.comment(processApprovalDTO, 0);
        return updatedById >0;
    }

    @Transactional(rollbackFor = Exception.class)
    @Override
    public boolean circulateViewed(TaskCirculateViewDTO dto) {
        log.info("[circulateViewed] 入参: {}", FlowJacksonUtils.toJSONString(dto));
        BpmHisTaskActor flwHisTaskActor = Optional.ofNullable(flwHisTaskActorMapper.selectById(dto.getHisTaskActorId()))
          .orElseThrow(() -> new ServiceException(500, "历史任务参与者信息不存在"));
        // 设置已阅
        flwHisTaskActor.setViewed(1);
        int updatedById = flwHisTaskActorMapper.updateById(flwHisTaskActor);
        List<BpmHisTaskActor> flwHisTaskActorList = flwHisTaskActorMapper.selectListByTaskId(
          flwHisTaskActor.getTaskId());
        // 传阅生成的流程审批记录
        List<BpmProcessApproval> flwProcessApprovals = flwProcessApprovalService.listByTaskId(
          flwHisTaskActor.getTaskId());
        if (CollUtil.isNotEmpty(flwProcessApprovals)) {
            flwProcessApprovals.forEach(flwProcessApproval -> {
                ApprovalContent content = com.shengyu.framework.bpm.core.core.FlowTypeConverter.toApprovalContent(flwProcessApproval.getContent());
                content.setNodeUserList(flwHisTaskActorList.stream().map(NodeAssignee::of).collect(
                  Collectors.toList()));
                flwProcessApproval.setContent(com.shengyu.framework.bpm.core.core.FlowTypeConverter.toFlowApprovalContent(content));
            });
            flwProcessApprovalService.updateBatchById(flwProcessApprovals);
        }
        //评论
        if (CharSequenceUtil.isNotBlank(dto.getContent())) {
            ProcessApprovalDTO processApprovalDTO = new ProcessApprovalDTO();
            processApprovalDTO.setInstanceId(flwHisTaskActor.getInstanceId());
            processApprovalDTO.setContent(dto.getContent());
            flwProcessApprovalService.comment(processApprovalDTO, 0);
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
        return dto;
    }

    @Transactional(rollbackFor = Exception.class)
    @Override
    public boolean reclaim(TaskReclaimDTO dto, BpmCreator flowCreator, boolean isMonitor) {
        log.info("[reclaim] 入参: {}", FlowJacksonUtils.toJSONString(dto));
        if (StrUtil.isNotBlank(dto.getOpinion())) {
            ApprovalContent approvalContent = new ApprovalContent();
            approvalContent.setOpinion(dto.getOpinion());
            approvalContent.setFileArgs(dto.getFileArgs());
            FlowHelper.setProcessApprovalOpinion(approvalContent);
        }
        TaskService taskService = flowLongEngine.taskService();
        return taskService.reclaimTask(dto.getTaskId(), flowCreator, isMonitor).isPresent();
    }

    @Transactional(rollbackFor = Exception.class)
    @Override
    public boolean claim(Long taskId, BpmCreator flowCreator, boolean isMonitor) {
        log.info("[claim] 入参: taskId={}, flowCreator={}", taskId, FlowJacksonUtils.toJSONString(flowCreator));
        return claimTask(taskId, flowCreator, isMonitor);
    }

    @Transactional(rollbackFor = Exception.class)
    @Override
    public boolean revoke(ProcessApprovalDTO dto, BpmCreator flowCreator, boolean isMonitor) {
        log.info("[revoke] 入参: {}", FlowJacksonUtils.toJSONString(dto));
        BpmInstance flwInstance = flowLongEngine.queryService().getInstance(dto.getInstanceId());
        BpmAssert.isTrue(null == flwInstance, "流程实例未找到或已结");
        BpmExtInstance extInstance = flowLongEngine.queryService().getExtInstance(dto.getInstanceId());
        BpmProcessSetting processSetting = CharSequenceUtil.isNotBlank(extInstance.getProcessSetting())?
          BpmContext.fromJson(extInstance.getProcessSetting(), BpmProcessSetting.class) : null;
        if (null != processSetting) {
            BpmAssert.isTrue(!Objects.equals(true, processSetting.getAllowRevocation()), "该审批流程不允许撤回");
        }
        BpmAssert.isTrue(!Objects.equals(flowCreator.getCreateId(), flwInstance.getCreateId()), "非发起人不允许撤");
        ApprovalContent approvalContent = new ApprovalContent();
        approvalContent.setOpinion(dto.getContent());
        approvalContent.setFileArgs(dto.getFileArgs());
        FlowHelper.setProcessApprovalOpinion(approvalContent);
        // 发起人撤回任务
        BpmHisTask fht = flowLongEngine.queryService().getStartTaskByInstanceId(dto.getInstanceId());
        BpmAssert.isTrue(null == fht, "没有走过发起人节点的流程不允许继续撤");
        TaskService taskService = flowLongEngine.taskService();
        BpmAssert.isTrue(flwInstance.getCurrentNodeKey().equals(extInstance.getTaskKey()), "发起人节点不允许继续撤回");
        boolean result = taskService.withdrawTask(fht.getId(), flowCreator, isMonitor).isPresent();
        BpmAssert.isTrue(!result, "撤回失败,请联系管理员");
        if (result && dto.isTermination()) {
            // 发起人撤回终
            return flowLongEngine.runtimeService().revoke(dto.getInstanceId(), flowCreator, isMonitor);
        }
        return result;
    }

    @Transactional(rollbackFor = Exception.class)
    @Override
    public boolean execute(ExecuteTaskDTO dto, boolean isMonitor) {
        BpmTask flwTask = flowLongEngine.queryService().getTask(dto.getTaskId());
        ApprovalContent approvalContent = new ApprovalContent();
        approvalContent.setOpinion(dto.getOpinion());
        approvalContent.setFileArgs(dto.getFileArgs());
        FlowHelper.setProcessApprovalOpinion(approvalContent);
        boolean result = flowLongEngine.executeTask(dto.getTaskId(), FlowHelper.getBpmCreator(), dto.getArgs(), isMonitor);
        if (result && flwTask != null && bpmNodeHandlerExecutor != null) {
            bpmNodeHandlerExecutor.executePostHandlers(flwTask, "approve");
        }
        return result;
    }

    @Override
    public List<BpmHisTaskVO> listHisTaskByInstanceId(Long instanceId, boolean isMonitor) {
        List<BpmHisTaskVO> voList = bpmHisTaskExtMapper.selectListHisTaskByInstanceId(instanceId);
        if (CollUtil.isNotEmpty(voList)) {
            List<BpmHisTaskActorVO> actorList = flowlongMapper.selectListHisTaskActorVOByInstanceId(instanceId);
            if (CollUtil.isNotEmpty(actorList)) {
                voList.forEach(t -> t.setActorList(actorList.stream().filter(v -> Objects.equals(v.getTaskId(), t.getId()))
                  .collect(Collectors.toList())));
            }
        }
        return voList;
    }

    @Transactional(rollbackFor = Exception.class)
    @Override
    public boolean reject(RejectTaskDTO dto, boolean isMonitor) {
        log.info("[reject] 入参: {}", FlowJacksonUtils.toJSONString(dto));
        BpmTask flwTask = this.checkBpmTaskById(dto.getTaskId());
        ApprovalContent approvalContent = new ApprovalContent();
        approvalContent.setOpinion(dto.getReason());
        approvalContent.setFileArgs(dto.getFileArgs());
        FlowHelper.setProcessApprovalOpinion(approvalContent);
        boolean result = flowLongEngine.executeRejectTask(flwTask, dto.getNodeKey(), FlowHelper.getBpmCreator(), dto.getArgs(), isMonitor).isPresent();
        if (result && bpmNodeHandlerExecutor != null) {
            bpmNodeHandlerExecutor.executePostHandlers(flwTask, "reject");
        }
        return result;
    }

    private BpmTask checkBpmTaskById(Long taskId) {
        BpmTask flwTask = flowLongEngine.queryService().getTask(taskId);
        BpmAssert.isEmpty(flwTask, "当前ID执行任务不存");
        return flwTask;
    }

    @Override
    @Transactional(rollbackFor = Exception.class)
    public boolean carbonCopy(TaskCarbonCopyDTO dto, boolean isMonitor) {
        log.info("[carbonCopy] 入参: {}", FlowJacksonUtils.toJSONString(dto));
        BpmTask flwTask = null;
        if (Objects.nonNull(dto.getTaskId())) {
            flwTask = this.checkBpmTaskById(dto.getTaskId());
        }
        BpmHisInstance hisInstance = flowLongEngine.queryService().getHistInstance(dto.getInstanceId());
        BpmAssert.isTrue(ObjectUtil.isEmpty(hisInstance), FlowApiErrorCodeFlow.PROCESS_NOT_FOUND.getMsg());
        return carbon(dto.getUserIds(), dto.getInstanceId(), flwTask, dto.getContent(), dto.getFileArgs(), dto.getCcSubmit(), isMonitor);
    }

    private boolean carbon(List<String> userIds, Long instanceId, BpmTask flwTask, String content,
      List<FileArgs> fileArgs, Boolean ccSubmit, boolean isMonitor) {
        List<AdminUserRespDTO> sysUsers = bpmSystemUserHelper.getUserList(userIds);
        BpmAssert.isTrue(CollUtil.isEmpty(sysUsers), "指定用户不存在");
        flowLongEngine.queryService().getCcTaskActorsByInstanceId(instanceId)
          .ifPresent(t -> t.forEach(actor -> sysUsers.forEach(user -> {
              if (Objects.equals(actor.getActorId(), String.valueOf(user.getId()))) {
                  BpmAssert.isTrue(true, "用户【" + user.getNickname() + "】已抄送，请勿重复操作");
              }
          })));

        // 传阅抄送意见
        ApprovalContent approvalContent = new ApprovalContent();
        approvalContent.setOpinion(content);
        approvalContent.setFileArgs(fileArgs);
        FlowHelper.setProcessApprovalOpinion(approvalContent);
        //抄送的扩展参数传阅到每个抄送人
        CcArgs args = CcArgs.of(ccSubmit);
        // 创建抄送任务
        return flowLongEngine.createCcTask(flwTask, instanceId, sysUsers.stream().map(t -> {
            NodeAssignee nodeAssignee = new NodeAssignee();
            nodeAssignee.setId(String.valueOf(t.getId()));
            nodeAssignee.setName(t.getNickname());
            nodeAssignee.setExtendConfig(BpmContext.obj2map(args));
            return nodeAssignee;
        }).collect(Collectors.toList()), FlowHelper.getBpmCreator(), isMonitor);
    }

    @Override
    @Transactional(rollbackFor = Exception.class)
    public boolean manualCirculate(ManualCirculateDTO dto, boolean isMonitor) {
        log.info("[manualCirculate] 入参: {}", FlowJacksonUtils.toJSONString(dto));
        BpmTask flwTask = null;
        BpmHisTask flwHisTask = null;
        if (Objects.nonNull(dto.getTaskId())) {
            flwTask = flowLongEngine.queryService().getTask(dto.getTaskId());
            BpmAssert.isEmpty(flwTask, "当前ID执行任务不存在");
        }
        if (Objects.nonNull(dto.getHisTaskId())) {
            flwHisTask = flowLongEngine.queryService().getHistTask(dto.getHisTaskId());
            BpmAssert.isEmpty(flwHisTask, "当前ID执行历史任务不存在");
        }
        //查询需要传阅的用户
        List<AdminUserRespDTO> sysUsers = bpmSystemUserHelper.getUserList(dto.getUserIdList());
        BpmAssert.isTrue(CollUtil.isEmpty(sysUsers), "指定用户不存在");
        flowLongEngine.queryService().getCirculateTaskActorsByInstanceId(dto.getInstanceId())
          .ifPresent(t -> t.forEach(actor -> sysUsers.forEach(user -> {
              if (Objects.equals(actor.getActorId(), String.valueOf(user.getId()))) {
                  BpmAssert.isTrue(true, "用户【" + user.getNickname() + "】已传阅，请勿重复操作");
              }
          })));

        // 传阅传阅意见
        ApprovalContent approvalContent = new ApprovalContent();
        approvalContent.setOpinion(dto.getContent());
        approvalContent.setFileArgs(dto.getFileArgs());
        FlowHelper.setProcessApprovalOpinion(approvalContent);
        // 传阅的特殊配置
        CirculateArgs args = CirculateArgs.of(dto.getAllowOpinion(), dto.getAllowCirculate(), dto.getNotifyMe());
        // 创建传阅任务
        return flowLongEngine.createCirculateTask(flwTask, flwHisTask, dto.getInstanceId(), sysUsers.stream().map(t -> {
            NodeAssignee nodeAssignee = new NodeAssignee();
            nodeAssignee.setId(String.valueOf(t.getId()));
            nodeAssignee.setName(t.getNickname());
            nodeAssignee.setExtendConfig(BpmContext.obj2map(args));
            return nodeAssignee;
        }).collect(Collectors.toList()), FlowHelper.getBpmCreator(), isMonitor);
    }

    @Transactional(rollbackFor = Exception.class)
    @Override
    public boolean transfer(TaskTransferDTO dto, boolean isMonitor) {
        log.info("[transfer] 入参: {}", FlowJacksonUtils.toJSONString(dto));
        LoginUser userSession = UserSession.getLoginUser();
        //任务当前处理人
        List<BpmTaskActor> flwTaskActorList = flwTaskActorMapper.selectListByTaskId(dto.getTaskId());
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
        FlowHelper.setProcessApprovalOpinion(approvalContent);
        BpmCreator flowCreator = BpmCreator.of(String.valueOf(userSession.getId()), userSession.getNickname());
        TaskService taskService = flowLongEngine.taskService();
        List<BpmCreator> flowCreators = dto.toBpmCreators();
        if (Objects.equals(0, dto.getType())) {
            // 转办
            return taskService.transferTask(dto.getTaskId(), flowCreator, flowCreators.get(0), isMonitor);
        } else if (Objects.equals(1, dto.getType())) {
            // 委派
            return taskService.delegateTask(dto.getTaskId(), flowCreator, flowCreators.get(0), isMonitor);
        }
        // 代理
        return taskService.agentTask(dto.getTaskId(), flowCreator, flowCreators, isMonitor);
    }

    private BpmTask getBpmTask(Long taskId) {
        BpmTask flwTask = flowLongEngine.queryService().getTask(taskId);
        BpmAssert.isEmpty(flwTask, "此流程已被处理");
        return flwTask;
    }

    @Transactional(rollbackFor = Exception.class)
    @Override
    public boolean comment(ProcessApprovalDTO dto) {
        log.info("[comment] 入参: {}", FlowJacksonUtils.toJSONString(dto));
        return flwProcessApprovalService.comment(dto, 0);
    }

    @Transactional(rollbackFor = Exception.class)
    @Override
    public boolean consent(TaskApprovalDTO dto, boolean isMonitor) {
        log.info("[consent] 入参: {}", FlowJacksonUtils.toJSONString(dto));
        //当前任务处理人员为角色或者部门时，进行任务认领操作
        this.claimTask(dto.getTaskId(), Objects.nonNull(dto.getFlowCreator())? dto.getFlowCreator() : FlowHelper.getBpmCreator(), isMonitor);

        // 判断是否修改模型
        if (MapUtil.isNotEmpty(dto.getAssigneeMap())) {

            // 传阅动态分配处理人员
            FlowDataTransfer.dynamicAssignee(Collections.unmodifiableMap(dto.getAssigneeMap()));
        }

        // 获取任务，保存表单
        BpmTask flwTask = this.getBpmTask(dto.getTaskId());
        ApprovalContent approvalContent = new ApprovalContent();
        approvalContent.setOpinion(dto.getContent());
        approvalContent.setFileArgs(dto.getFileArgs());
        if (CharSequenceUtil.isNotBlank(dto.getNodeSubFormData())) {
            approvalContent.setSubFormSnapshot(dto.getNodeSubFormData());
        }
        FlowHelper.setProcessApprovalOpinion(approvalContent);
        BpmAssert.isTrue(!flwProcessFormService.saveForm(flwTask.getInstanceId(), dto.getProcessForm()), "保存表单内容失败");
        FlowForm.argsTransfer(dto.getProcessForm());

        // 委派审批
        if (TaskType.delegate.eq(flwTask.getTaskType())) {
            return flowLongEngine.taskService().resolveTask(flwTask.getId(), Objects.nonNull(dto.getFlowCreator())? dto.getFlowCreator() : FlowHelper.getBpmCreator(), isMonitor);
        }
        // 重新提交
        if (dto.isResubmit()) {
            List<BpmHisTaskActor> flwHisTaskActorList = flwHisTaskActorMapper.selectListByInstanceId(
              flwTask.getInstanceId());
            flwHisTaskActorList.forEach(t -> {
                t.setResubmit(1);
                flwHisTaskActorMapper.updateById(t);
            });
        }
        // 普通审批：若节点子表单配置了回写映射，将子表单字段值合并传入流程实例变量
        Map<String, Object> writeBackArgs = extractSubFormWriteBackArgs(flwTask, dto.getNodeSubFormData());
        BpmCreator flowCreator = Objects.nonNull(dto.getFlowCreator()) ? dto.getFlowCreator() : FlowHelper.getBpmCreator();
        boolean result = CollUtil.isNotEmpty(writeBackArgs)
                ? flowLongEngine.executeTask(dto.getTaskId(), flowCreator, writeBackArgs, isMonitor)
                : flowLongEngine.executeTask(dto.getTaskId(), flowCreator, isMonitor);
        if (result && bpmNodeHandlerExecutor != null) {
            bpmNodeHandlerExecutor.executePostHandlers(flwTask, "approve");
        }
        return result;
    }

    @SuppressWarnings("unchecked")
    private Map<String, Object> extractSubFormWriteBackArgs(BpmTask flwTask, String nodeSubFormData) {
        if (flwTask == null || CharSequenceUtil.isBlank(nodeSubFormData)) {
            return Collections.emptyMap();
        }
        try {
            BpmExtInstance extInstance = flowLongEngine.queryService().getExtInstance(flwTask.getInstanceId());
            if (extInstance == null) {
                return Collections.emptyMap();
            }
            NodeModel nodeModel = extInstance.model().getNode(flwTask.getTaskKey());
            if (nodeModel == null || nodeModel.getExtendConfig() == null) {
                return Collections.emptyMap();
            }
            Object subCfgObj = nodeModel.getExtendConfig().get("subFormConfig");
            if (!(subCfgObj instanceof Map)) {
                return Collections.emptyMap();
            }
            Object mappingsObj = ((Map<String, Object>) subCfgObj).get("writeBackMappings");
            if (!(mappingsObj instanceof List)) {
                return Collections.emptyMap();
            }
            Map<String, Object> snapshotMap = com.shengyu.framework.common.util.json.JsonUtils.parseObject(nodeSubFormData, Map.class);
            Object rawFormData = snapshotMap != null ? snapshotMap.get("formData") : null;
            if (!(rawFormData instanceof Map)) {
                return Collections.emptyMap();
            }
            Map<String, Object> subFormValues = (Map<String, Object>) rawFormData;
            Map<String, Object> writeBackArgs = new HashMap<>();
            for (Object rowObj : (List<?>) mappingsObj) {
                if (!(rowObj instanceof Map)) {
                    continue;
                }
                Map<String, Object> row = (Map<String, Object>) rowObj;
                Object subKey = row.get("subFieldKey");
                Object targetKey = row.get("targetVarKey");
                if (subKey != null && targetKey != null && subFormValues.containsKey(String.valueOf(subKey))) {
                    writeBackArgs.put(String.valueOf(targetKey), subFormValues.get(String.valueOf(subKey)));
                }
            }
            return writeBackArgs;
        } catch (Exception e) {
            log.warn("[extractSubFormWriteBackArgs] 解析节点子表单回写失败, taskId={}", flwTask.getId(), e);
            return Collections.emptyMap();
        }
    }

    @Transactional(rollbackFor = Exception.class)
    @Override
    public boolean rejection(TaskApprovalDTO dto, boolean isMonitor) {
        log.info("[rejection] 入参: {}", FlowJacksonUtils.toJSONString(dto));
        //当前任务处理人员为角色或者部门时，进行任务认领操作
        this.claimTask(dto.getTaskId(), Objects.nonNull(dto.getFlowCreator())? dto.getFlowCreator() : FlowHelper.getBpmCreator(), isMonitor);
        BpmTask flwTask = this.getBpmTask(dto.getTaskId());
        ApprovalContent approvalContent = new ApprovalContent();
        approvalContent.setOpinion(dto.getContent());
        approvalContent.setFileArgs(dto.getFileArgs());
        FlowHelper.setProcessApprovalOpinion(approvalContent);

        // 处理操作人员自定义驳回策略：当 rejectStart=3 时，更新模型节点的 customRejectStart 值
        if (Objects.nonNull(dto.getCustomRejectStart())) {
            ProcessModel processModel = flowLongEngine.runtimeService().getProcessModelByInstanceId(flwTask.getInstanceId());
            NodeModel nodeModel = processModel.getNode(flwTask.getTaskKey());
            if (Objects.equals(3, nodeModel.getRejectStart())) {
                // 更新模型节点的 customRejectStart 值
                nodeModel.setCustomRejectStart(dto.getCustomRejectStart());
                // 持久化更新后的模型
                flowLongEngine.runtimeService().updateInstanceModelById(flwTask.getInstanceId(), processModel);
            }
        }

        boolean result = flowLongEngine.executeRejectTask(flwTask, dto.getNodeKey(), FlowHelper.getBpmCreator(), dto.getArgs(), dto.isTermination()).isPresent();
        if (result && bpmNodeHandlerExecutor != null) {
            bpmNodeHandlerExecutor.executePostHandlers(flwTask, "reject");
        }
        return result;
    }

    @Override
    @Transactional(rollbackFor = Exception.class)
    public boolean refuse(TaskRefuseDTO dto, boolean isMonitor) {
        log.info("[refuse] 入参: {}", FlowJacksonUtils.toJSONString(dto));
        //当前任务处理人员为角色或者部门时，进行任务认领操作
        this.claimTask(dto.getTaskId(), Objects.nonNull(dto.getFlowCreator())? dto.getFlowCreator() : FlowHelper.getBpmCreator(), isMonitor);
        BpmTask flwTask = this.getBpmTask(dto.getTaskId());
        ApprovalContent approvalContent = new ApprovalContent();
        approvalContent.setOpinion(dto.getContent());
        approvalContent.setFileArgs(dto.getFileArgs());
        FlowHelper.setProcessApprovalOpinion(approvalContent);
        boolean result = flowLongEngine.rejectTerminate(flwTask, FlowHelper.getBpmCreator(), dto.getArgs(), isMonitor).isPresent();
        if (result && bpmNodeHandlerExecutor != null) {
            bpmNodeHandlerExecutor.executePostHandlers(flwTask, "reject");
        }
        return result;
    }

    /**
     * 认领
     * @param taskId 任务ID
     * @param flowCreator 创建人
     * @param isMonitor 是否是监控
     */
    private boolean claimTask(Long taskId, BpmCreator flowCreator, boolean isMonitor) {
        // 判断当前任务处理人员为角色或者部门时，进行任务认领操作
        Optional<BpmTaskActor> ftaOpt = flwTaskActorMapper.selectListByTaskId(taskId).stream().filter(t ->
          Objects.equals(ActorType.role.getValue(), t.getActorType()) || Objects.equals(ActorType.department.getValue(), t.getActorType())).findFirst();
        if (!ftaOpt.isPresent()) {
            return true;
        }
        BpmTaskActor flwTaskActor = ftaOpt.get();
        ProcessModel processModel = flowLongEngine.runtimeService().getProcessModelByInstanceId(flwTaskActor.getInstanceId());
        BpmTask flwTask = this.getBpmTask(taskId);
        NodeModel nodeModel = processModel.getNode(flwTask.getTaskKey());
        // 判断节点是否为1，全部人员参与审批，这种情况下不需要进行任务认领
        if (nodeModel.allJoinGroupStrategy()) {
            return true;
        }
        // 进行任务认领操作
        TaskService taskService = flowLongEngine.taskService();
        if (ActorType.role.eq(flwTaskActor.getActorType())) {
            return null != taskService.claimRole(taskId, flowCreator, isMonitor);
        } else if (ActorType.department.eq(flwTaskActor.getActorType())) {
            return null != taskService.claimDepartment(taskId, flowCreator, isMonitor);
        }
        return false;
    }

    @Transactional(rollbackFor = Exception.class)
    @Override
    public boolean appendNode(TaskAppendNodeDTO dto, boolean isMonitor) {
        BpmTask flwTask = this.getBpmTask(dto.getTaskId());
        ApprovalContent approvalContent = new ApprovalContent();
        approvalContent.setOpinion(dto.getContent());
        approvalContent.setFileArgs(dto.getFileArgs());
        FlowHelper.setProcessApprovalOpinion(approvalContent);
        return flowLongEngine.executeAppendNodeModel(flwTask.getId(), dto.toNodeModel(),
          FlowHelper.getBpmCreator(), dto.getType() == 9, isMonitor);
    }

    @Transactional(rollbackFor = Exception.class)
    @Override
    public boolean jump(TaskJumpDTO dto, boolean isMonitor) {
        log.info("[jump] 入参: {}", FlowJacksonUtils.toJSONString(dto));
        ApprovalContent approvalContent = new ApprovalContent();
        approvalContent.setOpinion(dto.getContent());
        approvalContent.setFileArgs(dto.getFileArgs());
        FlowHelper.setProcessApprovalOpinion(approvalContent);
        return flowLongEngine.executeJumpTask(dto.getTaskId(), dto.getNodeKey(), FlowHelper.getBpmCreator(), isMonitor);
    }

    @Override
    public Long countPendingApproval() {
        LoginUser userSession = UserSession.getLoginUser();
        List<String> flwTaskActorIdList = bpmSystemUserHelper.getUserActorIds(String.valueOf(userSession.getId()));
        return bpmTaskExtMapper.selectCountPendingApproval(flwTaskActorIdList);
    }

    @Override
    public boolean urgeByInstanceId(Long instanceId) {
        BpmAssert.isNull(instanceId, "流程实例ID不能为空");
        LoginUser userSession = UserSession.getLoginUser();
        String urgerId = userSession != null ? String.valueOf(userSession.getId()) : "0";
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

        flowLongEngine.queryService().getActiveTaskActorsByInstanceId(instanceId)
                .ifPresent(taskActors -> {
                    Set<Long> notifiedUserIds = new HashSet<>();
                    for (BpmTaskActor actor : taskActors) {
                        if (actor.getActorId() == null) {
                            continue;
                        }
                        try {
                            Long targetUserId = Long.parseLong(actor.getActorId());
                            if (!notifiedUserIds.add(targetUserId) || notifyMessageSendApi == null) {
                                continue;
                            }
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
                            log.warn("[urgeByInstanceId] 发送催办站内信失败, instanceId={}, actorId={}",
                                    instanceId, actor.getActorId(), e);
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
        return flowlongMapper.selectCountByParentTaskIdAndActorId(parentTaskId, actorId) > 0;
    }

    @Override
    public boolean approvedCompleteParentNode(BpmTask flwTask, String actorId) {
        //只查询审批节点已通过的任务
        BpmHisTask current = bpmHisTaskExtMapper.selectOneApprovedTaskById(flwTask.getParentTaskId());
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
        List<BpmHisTaskActor> flwHisTaskActorList = flwHisTaskActorMapper.selectListByTaskIdsAndResubmit(
          result.stream().map(BpmHisTask::getId).collect(
            Collectors.toList()));
        return flwHisTaskActorList.stream().anyMatch(t -> Objects.equals(actorId, t.getActorId()));
    }

    @Override
    public boolean approvedCompleteAllNode(BpmTask flwTask, String actorId) {
        return !flwHisTaskActorMapper.selectListByTaskAndActorIdApprovalAndComplete(flwTask, actorId).isEmpty();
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
        BpmInstanceSimpleVO flwInstanceVO = bpmHisInstanceExtMapper.approvalInstance(instanceId);
        if (Objects.isNull(flwInstanceVO.getDuration())) {
            flwInstanceVO.setDuration(
              DateUtils.calculateDateDifference(flwInstanceVO.getCreateTime(), DateUtils.getCurrentDate()));
        }
        return flwInstanceVO;
    }

    @Override
    public List<BpmTaskActor> getTaskActorList(BpmTask flwTask) {
        Optional<List<BpmTaskActor>> taskActorsOptional = flowLongEngine.queryService().getActiveTaskActorsByTaskId(flwTask.getId());
        if (!taskActorsOptional.isPresent()) {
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
              .map(user -> BpmTaskActor.ofUser(String.valueOf(String.valueOf(flwTask.getTenantId())), String.valueOf(user.getId()), user.getNickname()))
              .collect(Collectors.toList());
        }
        if (ActorType.department.eq(fta.getActorType())) {
            List<BpmTaskActor> flwTaskActorUserList = new ArrayList<>();
            taskActorList.forEach(flwTaskActor -> {
                Long deptId = bpmSystemUserHelper.parseLong(flwTaskActor.getActorId());
                if (deptId != null) {
                    List<AdminUserRespDTO> users = adminUserApi.getUserListByDeptIds(Collections.singletonList(deptId));
                    if (CollUtil.isNotEmpty(users)) {
                        users.forEach(u -> flwTaskActorUserList.add(
                            BpmTaskActor.ofUser(String.valueOf(flwTaskActor.getTenantId()), String.valueOf(u.getId()), u.getNickname())));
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

    @Override
    public BatchExecuteResultVO batchExecuteTasks(BatchExecuteTaskDTO dto) {
        BatchExecuteResultVO result = new BatchExecuteResultVO();
        if (dto == null || CollUtil.isEmpty(dto.getTaskIds())) {
            return result;
        }
        boolean isReject = "reject".equalsIgnoreCase(dto.getAction());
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
                ProcessModel processModel = flowLongEngine.runtimeService().getProcessModelByInstanceId(task.getInstanceId());
                NodeModel nodeModel = processModel != null ? processModel.getNode(task.getTaskKey()) : null;
                boolean hasSubForm = StrUtil.isNotBlank(task.getActionUrl())
                        || (nodeModel != null && nodeModel.getExtendConfig() != null
                        && nodeModel.getExtendConfig().get("subFormTemplateId") != null
                        && StrUtil.isNotBlank(String.valueOf(nodeModel.getExtendConfig().get("subFormTemplateId"))));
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
                if (isReject) {
                    TaskRefuseDTO refuseDTO = new TaskRefuseDTO();
                    refuseDTO.setTaskId(taskId);
                    refuseDTO.setContent(opinion);
                    this.refuse(refuseDTO, false);
                } else {
                    ExecuteTaskDTO execDTO = new ExecuteTaskDTO();
                    execDTO.setTaskId(taskId);
                    execDTO.setOpinion(opinion);
                    this.execute(execDTO, false);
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

}

