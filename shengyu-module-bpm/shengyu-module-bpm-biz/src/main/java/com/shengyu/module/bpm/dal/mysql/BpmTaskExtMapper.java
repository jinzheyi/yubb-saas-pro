package com.shengyu.module.bpm.dal.mysql;

import cn.hutool.core.collection.CollUtil;
import cn.hutool.core.text.CharSequenceUtil;
import com.baomidou.mybatisplus.extension.plugins.pagination.Page;
import com.github.yulichang.wrapper.MPJLambdaWrapper;
import com.shengyu.module.bpm.controller.admin.vo.dto.ProcessTaskDTO;
import com.shengyu.module.bpm.controller.admin.vo.vo.PendingApprovalTaskVO;
import com.shengyu.module.bpm.controller.admin.vo.vo.PendingClaimTaskVO;
import com.shengyu.framework.bpm.core.entity.BpmExtInstance;
import com.shengyu.framework.bpm.core.entity.BpmHisInstance;
import com.shengyu.framework.bpm.core.entity.BpmTask;
import com.shengyu.framework.bpm.core.entity.BpmTaskActor;
import com.shengyu.framework.bpm.core.mapper.BpmTaskMapper;
import java.util.List;
import java.util.Objects;
import cn.hutool.core.collection.CollUtil;
import org.apache.ibatis.annotations.Mapper;
import org.springframework.context.annotation.Primary;

@Primary
@Mapper
public interface BpmTaskExtMapper extends BpmTaskMapper {

    /**
     * 待认领任务分页列
     */
    default Page<PendingClaimTaskVO> selectPagePendingClaim(Page<PendingClaimTaskVO> page, ProcessTaskDTO dto, List<Long> flwTaskActorIdList) {
        if (CollUtil.isEmpty(flwTaskActorIdList)) {
            return new Page<>();
        }
        return selectJoinPage(page, PendingClaimTaskVO.class,
                new MPJLambdaWrapper<BpmTask>()
                  .distinct()
                  .select(BpmHisInstance::getProcessId, BpmHisInstance::getInstanceState, BpmHisInstance::getBusinessKey)
                  .selectAs(BpmHisInstance::getId, PendingClaimTaskVO::getInstanceId)
                  .selectAs(BpmHisInstance::getCreatorName, PendingClaimTaskVO::getLaunchBy)
                  .selectAs(BpmHisInstance::getCreateTime, PendingClaimTaskVO::getLaunchTime)
                  .select(BpmExtInstance::getProcessName, BpmExtInstance::getProcessType)
                  .selectAs(BpmTask::getId, PendingClaimTaskVO::getTaskId)
                  .select(BpmTask::getCreateTime,
                    BpmTask::getTaskName,
                    BpmTask::getTaskKey,
                    BpmTask::getTaskType,
                    BpmTask::getPerformType,
                    BpmTask::getExpireTime,
                    BpmTask::getRemindTime,
                    BpmTask::getRemindRepeat)
                  .innerJoin(BpmTaskActor.class, BpmTaskActor::getTaskId, BpmTask::getId)
                  .leftJoin(BpmHisInstance.class, BpmHisInstance::getId, BpmTask::getInstanceId)
                  .leftJoin(BpmExtInstance.class, BpmExtInstance::getId, BpmHisInstance::getId)
                  .in(BpmTaskActor::getId, flwTaskActorIdList)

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
     * 待审批任务分页列
     */
    default Page<PendingApprovalTaskVO> selectPagePendingApproval(Page<PendingApprovalTaskVO> page, ProcessTaskDTO dto,
      List<String> flwTaskActorIdList) {
        if (CollUtil.isEmpty(flwTaskActorIdList)) {
            return new Page<>();
        }
        return selectJoinPage(page, PendingApprovalTaskVO.class,
                new MPJLambdaWrapper<BpmTask>()
                        .distinct()
                        .select(BpmHisInstance::getProcessId, BpmHisInstance::getInstanceState, BpmHisInstance::getBusinessKey)
                        .selectAs(BpmHisInstance::getId, PendingApprovalTaskVO::getInstanceId)
                        .selectAs(BpmHisInstance::getCreatorName, PendingApprovalTaskVO::getLaunchBy)
                        .selectAs(BpmHisInstance::getCreateTime, PendingApprovalTaskVO::getLaunchTime)

                        .select(BpmExtInstance::getProcessName, BpmExtInstance::getProcessType)

                        .select(
                          BpmTask::getCreateTime,
                          BpmTask::getTaskName,
                          BpmTask::getTaskKey,
                          BpmTask::getPerformType,
                          BpmTask::getAssignor,
                          BpmTask::getExpireTime,
                          BpmTask::getRemindTime,
                          BpmTask::getRemindRepeat)
                        .selectAs(BpmTask::getId, PendingApprovalTaskVO::getTaskId)

                        .innerJoin(BpmTaskActor.class, BpmTaskActor::getTaskId, BpmTask::getId)
                        .leftJoin(BpmHisInstance.class, BpmHisInstance::getId, BpmTask::getInstanceId)
                        .leftJoin(BpmExtInstance.class, BpmExtInstance::getId, BpmHisInstance::getId)
                         // 待审批任务+ 待认领的任务
                        .in(BpmTaskActor::getActorId, flwTaskActorIdList)
                         // 排除掉节点在第一个节点的流程数据（发起人节点
                        .ne(BpmTask::getTaskKey, BpmExtInstance::getTaskKey)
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
     * 查询指定流程实例的待审批任务信息
     */
    default List<BpmTask> selectBpmTaskPendingByInstanceId(Long instanceId,
      List<String> flwTaskActorIdList) {
        if (CollUtil.isEmpty(flwTaskActorIdList)) {
            return java.util.Collections.emptyList();
        }
        return selectJoinList(BpmTask.class,
          new MPJLambdaWrapper<BpmTask>()
            .distinct()
            .select(
              BpmTask::getId,
              BpmTask::getCreateTime,
              BpmTask::getTaskName,
              BpmTask::getTaskKey,
              BpmTask::getPerformType,
              BpmTask::getAssignor,
              BpmTask::getExpireTime,
              BpmTask::getRemindTime,
              BpmTask::getRemindRepeat)
            .innerJoin(BpmTaskActor.class, BpmTaskActor::getTaskId, BpmTask::getId)
            .innerJoin(BpmHisInstance.class, BpmHisInstance::getId, BpmTask::getInstanceId)
            // 待审批任务+ 待认领的任务
            .in(BpmTaskActor::getActorId, flwTaskActorIdList)
            .eq(BpmHisInstance::getId, instanceId)
        );
    }

    /**
     * 按类型（用户/角色/部门）精确查询指定流程实例的待审批任务，防止 userId 与 roleId/deptId 数值碰撞
     */
    default List<BpmTask> selectBpmTaskPendingByInstanceIdTyped(Long instanceId,
      String userId, List<String> roleIds, String deptId) {
        if (instanceId == null || (cn.hutool.core.util.StrUtil.isBlank(userId) && CollUtil.isEmpty(roleIds) && cn.hutool.core.util.StrUtil.isBlank(deptId))) {
            return java.util.Collections.emptyList();
        }
        return selectJoinList(BpmTask.class,
          new MPJLambdaWrapper<BpmTask>()
            .distinct()
            .select(
              BpmTask::getId,
              BpmTask::getCreateTime,
              BpmTask::getTaskName,
              BpmTask::getTaskKey,
              BpmTask::getPerformType,
              BpmTask::getAssignor,
              BpmTask::getExpireTime,
              BpmTask::getRemindTime,
              BpmTask::getRemindRepeat)
            .innerJoin(BpmTaskActor.class, BpmTaskActor::getTaskId, BpmTask::getId)
            .innerJoin(BpmHisInstance.class, BpmHisInstance::getId, BpmTask::getInstanceId)
            .eq(BpmHisInstance::getId, instanceId)
            .and(w -> {
                boolean hasCond = false;
                if (cn.hutool.core.util.StrUtil.isNotBlank(userId)) {
                    w.and(u -> u.eq(BpmTaskActor::getActorType, 0).eq(BpmTaskActor::getActorId, userId));
                    hasCond = true;
                }
                if (CollUtil.isNotEmpty(roleIds)) {
                    if (hasCond) {
                        w.or(r -> r.eq(BpmTaskActor::getActorType, 1).in(BpmTaskActor::getActorId, roleIds));
                    } else {
                        w.and(r -> r.eq(BpmTaskActor::getActorType, 1).in(BpmTaskActor::getActorId, roleIds));
                    }
                    hasCond = true;
                }
                if (cn.hutool.core.util.StrUtil.isNotBlank(deptId)) {
                    if (hasCond) {
                        w.or(d -> d.eq(BpmTaskActor::getActorType, 2).eq(BpmTaskActor::getActorId, deptId));
                    } else {
                        w.and(d -> d.eq(BpmTaskActor::getActorType, 2).eq(BpmTaskActor::getActorId, deptId));
                    }
                }
            })
        );
    }

    /**
     * 所在有待审批任务分页列表
     */
    default Page<PendingApprovalTaskVO> selectPageAllPendingApproval(Page<PendingApprovalTaskVO> page, ProcessTaskDTO dto) {
        return selectJoinPage(page, PendingApprovalTaskVO.class,
          new MPJLambdaWrapper<BpmTask>()
            .select(BpmHisInstance::getProcessId, BpmHisInstance::getInstanceState, BpmHisInstance::getBusinessKey)
            .selectAs(BpmHisInstance::getId, PendingApprovalTaskVO::getInstanceId)
            .selectAs(BpmHisInstance::getCreatorName, PendingApprovalTaskVO::getLaunchBy)
            .selectAs(BpmHisInstance::getCreateTime, PendingApprovalTaskVO::getLaunchTime)

            .select(BpmExtInstance::getProcessName, BpmExtInstance::getProcessType)

            .select(
              BpmTask::getCreateTime,
              BpmTask::getTaskName,
              BpmTask::getTaskKey,
              BpmTask::getPerformType,
              BpmTask::getAssignor,
              BpmTask::getExpireTime,
              BpmTask::getRemindTime,
              BpmTask::getRemindRepeat)
            .selectAs(BpmTask::getId, PendingApprovalTaskVO::getTaskId)

            .leftJoin(BpmHisInstance.class, BpmHisInstance::getId, BpmTask::getInstanceId)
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
     * 待办数量
     */
    default Long selectCountPendingApproval(List<String> flwTaskActorIdList) {
        if (CollUtil.isEmpty(flwTaskActorIdList)) {
            return 0L;
        }
        return selectJoinCount(new MPJLambdaWrapper<BpmTask>()
                .distinct()
                .select(BpmTask::getId)
                .innerJoin(BpmTaskActor.class, BpmTaskActor::getTaskId, BpmTask::getId)
                .leftJoin(BpmHisInstance.class, BpmHisInstance::getId, BpmTask::getInstanceId)
                .leftJoin(BpmExtInstance.class, BpmExtInstance::getId, BpmHisInstance::getId)
                // 待审批任务+ 待认领的任务
                .in(BpmTaskActor::getActorId, flwTaskActorIdList)
                // 排除掉节点在第一个节点的流程数据（发起人节点）
                .ne(BpmTask::getTaskKey, BpmExtInstance::getTaskKey)
        );
    }

    /**
     * 根据流程实例id列表查询待处理任务（用于批量回填taskId和taskKey）
     */
    default List<BpmTask> selectByInstanceIds(List<Long> instanceIdList) {
        if (CollUtil.isEmpty(instanceIdList)) {
            return CollUtil.newArrayList();
        }
        return selectList(new MPJLambdaWrapper<BpmTask>()
            .select(BpmTask::getId, BpmTask::getInstanceId, BpmTask::getTaskKey, BpmTask::getTaskName)
            .in(BpmTask::getInstanceId, instanceIdList)
        );
    }

    /**
     * 根据流程实例id和节点key查询最新时间的任务信息
     */
    default List<BpmTask> selectByInstanceIdAndNodeKeyList(List<Long> instanceIdList, List<String> nodeKeyList) {
        if (CollUtil.isEmpty(instanceIdList) || CollUtil.isEmpty(nodeKeyList)) {
            return CollUtil.newArrayList();
        }
        return selectList(new MPJLambdaWrapper<BpmTask>()
            .in(BpmTask::getInstanceId, instanceIdList)
            .in(BpmTask::getTaskKey, nodeKeyList)
            .orderByDesc(BpmTask::getCreateTime)
        );
    }

}

