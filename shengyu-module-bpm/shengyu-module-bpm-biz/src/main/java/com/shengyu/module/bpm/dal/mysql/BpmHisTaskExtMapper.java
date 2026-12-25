package com.shengyu.module.bpm.dal.mysql;

import cn.hutool.core.collection.CollUtil;
import cn.hutool.core.text.CharSequenceUtil;
import cn.hutool.core.util.StrUtil;
import com.baomidou.mybatisplus.core.conditions.query.LambdaQueryWrapper;
import com.baomidou.mybatisplus.extension.plugins.pagination.Page;
import com.github.yulichang.wrapper.MPJLambdaWrapper;
import com.shengyu.module.bpm.controller.admin.vo.dto.ProcessTaskDTO;
import com.shengyu.module.bpm.controller.admin.vo.vo.BpmHisTaskVO;
import com.shengyu.module.bpm.controller.admin.vo.vo.PendingApprovalTaskVO;
import com.shengyu.framework.bpm.common.base.core.util.FlowBeanUtils;
import com.shengyu.framework.bpm.common.enums.PerformType;
import com.shengyu.framework.bpm.common.enums.TaskState;
import com.shengyu.framework.bpm.common.enums.TaskType;
import com.shengyu.framework.bpm.core.entity.BpmExtInstance;
import com.shengyu.framework.bpm.core.entity.BpmHisInstance;
import com.shengyu.framework.bpm.core.entity.BpmHisTask;
import com.shengyu.framework.bpm.core.entity.BpmHisTaskActor;
import com.shengyu.framework.bpm.core.mapper.BpmHisTaskMapper;
import java.util.Arrays;
import java.util.Collections;
import java.util.List;
import java.util.Objects;
import jakarta.validation.constraints.NotNull;
import org.apache.ibatis.annotations.Mapper;
import org.springframework.context.annotation.Primary;

@Primary
@Mapper
public interface BpmHisTaskExtMapper extends BpmHisTaskMapper {

    /**
     * 查询流程实例ID的审批历
     */
    default List<BpmHisTaskVO> selectListHisTaskByInstanceId(Long instanceId) {
        return FlowBeanUtils.toBean(selectList(new LambdaQueryWrapper<BpmHisTask>()
                .eq(BpmHisTask::getInstanceId, instanceId)
                .orderByAsc(BpmHisTask::getCreateTime)), BpmHisTaskVO.class);
    }

    /**
     * 所在有已审批任务分页列表
     */
    default Page<PendingApprovalTaskVO> selectPageAllApproved(Page<PendingApprovalTaskVO> page, @NotNull ProcessTaskDTO dto) {
        return selectJoinPage(page, PendingApprovalTaskVO.class,
          new MPJLambdaWrapper<BpmHisTask>()
            .select(BpmHisInstance::getProcessId, BpmHisInstance::getInstanceState, BpmHisInstance::getBusinessKey)
            .selectAs(BpmHisInstance::getId, PendingApprovalTaskVO::getInstanceId)
            .selectAs(BpmHisInstance::getCreatorName, PendingApprovalTaskVO::getLaunchBy)
            .selectAs(BpmHisInstance::getCreateTime, PendingApprovalTaskVO::getLaunchTime)

            .select(BpmExtInstance::getProcessName, BpmExtInstance::getProcessType)

            .select(
              BpmHisTask::getCreateTime,
              BpmHisTask::getTaskName,
              BpmHisTask::getTaskKey,
              BpmHisTask::getPerformType,
              BpmHisTask::getAssignor,
              BpmHisTask::getExpireTime,
              BpmHisTask::getRemindTime,
              BpmHisTask::getRemindRepeat)
            .selectAs(BpmHisTask::getId, PendingApprovalTaskVO::getTaskId)

            .leftJoin(BpmHisInstance.class, BpmHisInstance::getId, BpmHisTask::getInstanceId)
            .leftJoin(BpmExtInstance.class, BpmExtInstance::getId, BpmHisInstance::getId)

            .like(CharSequenceUtil.isNotBlank(dto.getProcessName()), BpmExtInstance::getProcessName, dto.getProcessName())
            .like(CharSequenceUtil.isNotBlank(dto.getCreateBy()), BpmHisInstance::getCreatorName, dto.getCreateBy())
            .eq(Objects.nonNull(dto.getInstanceId()), BpmHisInstance::getId, dto.getInstanceId())
            .eq(Objects.nonNull(dto.getInstanceState()), BpmHisInstance::getInstanceState, dto.getInstanceState())
            .in(CollUtil.isNotEmpty(dto.getBusinessKeyList()), BpmHisInstance::getBusinessKey, dto.getBusinessKeyList())
            .ge(Objects.nonNull(dto.getBeginTime()), BpmHisInstance::getCreateTime, dto.getBeginTime())
            .le(Objects.nonNull(dto.getEndTime()), BpmHisInstance::getCreateTime, dto.getEndTime())
            .orderByDesc(BpmHisInstance::getCreateTime)
        );
    }

    /**
     * 获取审批通过的审批节点任务
     */
    default BpmHisTask selectOneApprovedTaskById(Long taskId) {
        return selectOne(new LambdaQueryWrapper<BpmHisTask>()
          .eq(BpmHisTask::getId, taskId)
          .eq(BpmHisTask::getTaskType, TaskType.approval.getValue())
          .eq(BpmHisTask::getTaskState, TaskState.complete.getValue()), false);
    }

    /**
     * 查询指定用户是否在指定流程审批过
     * @param instanceId 流程实例ID
     * @param userId 用户ID
     * @return 列表
     */
    default List<BpmHisTask> selectApprovedListByInstanceIdAndUserId(Long instanceId, String userId) {
        if (null == instanceId || StrUtil.isBlank(userId)) {
            return Collections.emptyList();
        }
        return selectJoinList(BpmHisTask.class, new MPJLambdaWrapper<BpmHisTask>()
          .selectAll(BpmHisTask.class)
          .innerJoin(BpmHisTaskActor.class, BpmHisTaskActor::getTaskId, BpmHisTask::getId)
          .eq(BpmHisTask::getInstanceId, instanceId)
          .isNull(BpmHisTaskActor::getWeight)
          .eq(BpmHisTaskActor::getActorId, userId)
          .ne(BpmHisTask::getPerformType, PerformType.start.getValue()));
    }

    /**
     * 根据流程实例ID查询已审批过的节点（发起人+审批节点）
     * @param instanceId 流程实例ID
     * @return 历史任务列表
     */
    default List<BpmHisTask> selectApprovedNodesByInstanceId(Long instanceId) {
        return selectList(new LambdaQueryWrapper<BpmHisTask>()
          .eq(BpmHisTask::getInstanceId, instanceId)
          .in(BpmHisTask::getTaskType, Arrays.asList(TaskType.major.getValue(), TaskType.approval.getValue()))
          .orderByAsc(BpmHisTask::getCreateTime));
    }

}

