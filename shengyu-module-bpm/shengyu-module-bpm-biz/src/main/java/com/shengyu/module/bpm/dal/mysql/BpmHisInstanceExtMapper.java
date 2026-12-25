/*
 * Copyright 2023-2025 Licensed under the Dual Licensing
 * website: https://aizuda.com
 */
package com.shengyu.module.bpm.dal.mysql;

import cn.hutool.core.collection.CollUtil;
import cn.hutool.core.text.CharSequenceUtil;
import com.baomidou.mybatisplus.extension.plugins.pagination.Page;
import com.github.yulichang.wrapper.MPJLambdaWrapper;
import com.shengyu.module.bpm.controller.admin.vo.dto.ProcessListDTO;
import com.shengyu.module.bpm.controller.admin.vo.dto.ProcessTaskDTO;
import com.shengyu.module.bpm.controller.admin.vo.dto.monitor.BpmProcessInstanceMonitorDTO;
import com.shengyu.module.bpm.controller.admin.vo.vo.BpmInstanceSimpleVO;
import com.shengyu.module.bpm.controller.admin.vo.vo.BpmInstanceVO;
import com.shengyu.module.bpm.controller.admin.vo.vo.ProcessTaskVO;
import com.shengyu.framework.bpm.core.entity.BpmExtInstance;
import com.shengyu.framework.bpm.core.entity.BpmHisInstance;
import com.shengyu.framework.bpm.core.entity.BpmHisTask;
import com.shengyu.framework.bpm.core.entity.BpmHisTaskActor;
import com.shengyu.framework.bpm.core.entity.BpmProcessForm;
import com.shengyu.framework.bpm.core.mapper.BpmHisInstanceMapper;
import java.util.List;
import java.util.Objects;
import jakarta.validation.constraints.NotNull;
import org.apache.ibatis.annotations.Mapper;
import org.springframework.context.annotation.Primary;

/**
 * 历史流程实例 Mapper
 *
 * <p>
 * <a href="https://aizuda.com">官网</a>尊重知识产权，不允许非法使用，后果自负
 * </p>
 *
 * @author 圣钰科技
 * @since 1.0
 */
@Primary
@Mapper
public interface BpmHisInstanceExtMapper extends BpmHisInstanceMapper {

    /**
     * 我的申请任务分页列表
     */
    default Page<ProcessTaskVO> selectPageMyApplication(Page<ProcessTaskVO> page, @NotNull ProcessTaskDTO dto) {
        return selectJoinPage(page, ProcessTaskVO.class,
                new MPJLambdaWrapper<BpmHisInstance>()
                        .select(
                          BpmHisInstance::getProcessId,
                          BpmHisInstance::getCurrentNodeName,
                          BpmHisInstance::getCurrentNodeKey,
                          BpmHisInstance::getInstanceState,
                          BpmHisInstance::getCreateTime,
                          BpmHisInstance::getExpireTime,
                          BpmHisInstance::getEndTime,
                          BpmHisInstance::getDuration, BpmHisInstance::getBusinessKey)
                        .selectAs(BpmHisInstance::getCreator, ProcessTaskVO::getCreateId)
                        .selectAs(BpmHisInstance::getCreatorName, ProcessTaskVO::getCreateBy)
                        .selectAs(BpmHisInstance::getId, ProcessTaskVO::getInstanceId)

                        .select(BpmExtInstance::getProcessName, BpmExtInstance::getProcessType)
                        .selectAs(BpmExtInstance::getTaskKey, ProcessTaskVO::getFirstNodeKey)

                        .leftJoin(BpmExtInstance.class, BpmExtInstance::getId, BpmHisInstance::getId)

                        .eq(BpmHisInstance::getCreator, dto.getCreateId())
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
     * 我收到的任务分页列表
     */
    default Page<ProcessTaskVO> selectPageMyReceived(Page<ProcessTaskVO> page, @NotNull ProcessTaskDTO dto, @NotNull Integer taskType) {
        return selectJoinPage(page, ProcessTaskVO.class,
                new MPJLambdaWrapper<BpmHisInstance>()
                        .select(
                          BpmHisInstance::getProcessId,
                          BpmHisInstance::getCurrentNodeName,
                          BpmHisInstance::getCurrentNodeKey,
                          BpmHisInstance::getInstanceState,
                          BpmHisInstance::getCreateTime,
                          BpmHisInstance::getExpireTime,
                          BpmHisInstance::getEndTime,
                          BpmHisInstance::getDuration, BpmHisInstance::getBusinessKey)
                        .selectAs(BpmHisInstance::getCreator, ProcessTaskVO::getCreateId)
                        .selectAs(BpmHisInstance::getCreatorName, ProcessTaskVO::getCreateBy)
                        .selectAs(BpmHisInstance::getId, ProcessTaskVO::getInstanceId)

                        .select(BpmExtInstance::getProcessName, BpmExtInstance::getProcessType)
                        .selectAs(BpmExtInstance::getTaskKey, ProcessTaskVO::getFirstNodeKey)

                        .select(BpmHisTaskActor::getViewed, BpmHisTaskActor::getExtend)
                        .selectAs(BpmHisTaskActor::getId, ProcessTaskVO::getHisTaskActorId)

                        .select(BpmHisTask::getTaskType)
                        .selectAs(BpmHisTask::getId, ProcessTaskVO::getHisTaskId)

                        .leftJoin(BpmExtInstance.class, BpmExtInstance::getId, BpmHisInstance::getId)
                        .innerJoin(BpmHisTask.class, BpmHisTask::getInstanceId, BpmHisInstance::getId)
                        .innerJoin(BpmHisTaskActor.class, BpmHisTaskActor::getTaskId, BpmHisTask::getId)
                         //抄送的业务
                        .eq(BpmHisTask::getTaskType, taskType)
                        .eq(BpmHisTaskActor::getActorId, dto.getCreateId())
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
     * 流程实例分页列表
     */
    default Page<BpmInstanceVO> selectPageInstance(Page<BpmInstanceVO> page, BpmProcessInstanceMonitorDTO dto, List<Long> processIdList) {
        return selectJoinPage(page, BpmInstanceVO.class,
                new MPJLambdaWrapper<BpmHisInstance>()
                  .select(BpmHisInstance::getId,
                          BpmHisInstance::getProcessId,
                          BpmHisInstance::getCurrentNodeName,
                          BpmHisInstance::getExpireTime,
                          BpmHisInstance::getInstanceState,
                          BpmHisInstance::getEndTime,
                          BpmHisInstance::getDuration,
                          BpmHisInstance::getCreateTime, BpmHisInstance::getBusinessKey
                        )
                  .selectAs(BpmHisInstance::getCreator, BpmInstanceVO::getCreateId)
                  .selectAs(BpmHisInstance::getCreatorName, BpmInstanceVO::getCreateBy)
                  .selectAs(BpmHisInstance::getId, BpmInstanceVO::getInstanceId)
                  .select(BpmExtInstance::getProcessName, BpmExtInstance::getProcessType)
                  //关闭本次查询副表逻辑删除
                  .disableSubLogicDel()
                  .innerJoin(BpmExtInstance.class, on -> on.eq(BpmExtInstance::getId, BpmHisInstance::getId))
                  .leftJoin(BpmProcessForm.class, on -> on.eq(BpmProcessForm::getInstanceId, BpmHisInstance::getId))
                  .like(Objects.nonNull(dto) && CharSequenceUtil.isNotBlank(dto.getProcessName()), BpmExtInstance::getProcessName, Objects.nonNull(dto)? dto.getProcessName() : "")
                  .like(Objects.nonNull(dto) && CharSequenceUtil.isNotBlank(dto.getCurrentNodeName()), BpmHisInstance::getCurrentNodeName, Objects.nonNull(dto)? dto.getCurrentNodeName() : "")
                  .in(CollUtil.isNotEmpty(processIdList), BpmExtInstance::getProcessId, processIdList)
                  .eq(Objects.nonNull(dto) && Objects.nonNull(dto.getInstanceId()), BpmHisInstance::getId, dto.getInstanceId())
                  .in(Objects.nonNull(dto) && CollUtil.isNotEmpty(dto.getBusinessKeyList()), BpmHisInstance::getBusinessKey, Objects.nonNull(dto) ? dto.getBusinessKeyList() : null)
                  .like(Objects.nonNull(dto) && CharSequenceUtil.isNotBlank(dto.getCreateId()), BpmHisInstance::getCreatorName, Objects.nonNull(dto) ? dto.getCreateId() : "")
                  .like(Objects.nonNull(dto) && CharSequenceUtil.isNotBlank(dto.getBusinessData()), BpmProcessForm::getContent, Objects.nonNull(dto) ? dto.getBusinessData() : "")
                  .in(Objects.nonNull(dto) && CollUtil.isNotEmpty(dto.getInstanceState()), BpmHisInstance::getInstanceState, Objects.nonNull(dto) ? dto.getInstanceState() : null)
                  .ge(Objects.nonNull(dto) && Objects.nonNull(dto.getBeginTime()), BpmHisInstance::getCreateTime, Objects.nonNull(dto) ? dto.getBeginTime() : null)
                  .le(Objects.nonNull(dto) && Objects.nonNull(dto.getEndTime()), BpmHisInstance::getCreateTime, Objects.nonNull(dto) ? dto.getEndTime() : null)
                  .orderByDesc(BpmHisInstance::getCreateTime)
        );
    }

    default BpmInstanceSimpleVO approvalInstance(Long instanceId) {
        return selectJoinOne(BpmInstanceSimpleVO.class,
          new MPJLambdaWrapper<BpmHisInstance>()
            .select(BpmHisInstance::getId,
              BpmHisInstance::getProcessId,
              BpmHisInstance::getCurrentNodeName,
              BpmHisInstance::getExpireTime,
              BpmHisInstance::getInstanceState,
              BpmHisInstance::getEndTime,
              BpmHisInstance::getDuration,
              BpmHisInstance::getCreateTime,
              BpmHisInstance::getBusinessKey
            )
            .selectAs(BpmHisInstance::getCreator, BpmInstanceSimpleVO::getCreateId)
            .selectAs(BpmHisInstance::getCreatorName, BpmInstanceSimpleVO::getCreateBy)
            .selectAs(BpmHisInstance::getId, BpmInstanceSimpleVO::getInstanceId)
            .select(BpmExtInstance::getProcessName, BpmExtInstance::getProcessType)
            .innerJoin(BpmExtInstance.class, BpmExtInstance::getId, BpmHisInstance::getId)
            .eq(BpmHisInstance::getId, instanceId)
        );
    }

    default List<BpmInstanceSimpleVO> selectSubInstancesByParentId(Long parentInstanceId) {
        if (parentInstanceId == null) {
            return CollUtil.newArrayList();
        }
        return selectJoinList(BpmInstanceSimpleVO.class,
          new MPJLambdaWrapper<BpmHisInstance>()
            .select(BpmHisInstance::getId,
              BpmHisInstance::getProcessId,
              BpmHisInstance::getCurrentNodeName,
              BpmHisInstance::getExpireTime,
              BpmHisInstance::getInstanceState,
              BpmHisInstance::getEndTime,
              BpmHisInstance::getDuration,
              BpmHisInstance::getCreateTime,
              BpmHisInstance::getBusinessKey
            )
            .selectAs(BpmHisInstance::getCreator, BpmInstanceSimpleVO::getCreateId)
            .selectAs(BpmHisInstance::getCreatorName, BpmInstanceSimpleVO::getCreateBy)
            .selectAs(BpmHisInstance::getId, BpmInstanceSimpleVO::getInstanceId)
            .select(BpmExtInstance::getProcessName, BpmExtInstance::getProcessType)
            .innerJoin(BpmExtInstance.class, BpmExtInstance::getId, BpmHisInstance::getId)
            .eq(BpmHisInstance::getParentInstanceId, parentInstanceId)
            .orderByDesc(BpmHisInstance::getCreateTime)
        );
    }

    /**
     * 流程实例列表
     */
    default List<BpmInstanceVO> selectListInstance(@NotNull ProcessListDTO dto) {
        if (CollUtil.isEmpty(dto.getInstanceIdList())) {
            return CollUtil.newArrayList();
        }
        return selectJoinList(BpmInstanceVO.class,
          new MPJLambdaWrapper<BpmHisInstance>()
            .select(BpmHisInstance::getId,
              BpmHisInstance::getProcessId,
              BpmHisInstance::getCurrentNodeName,
              BpmHisInstance::getExpireTime,
              BpmHisInstance::getInstanceState,
              BpmHisInstance::getEndTime,
              BpmHisInstance::getDuration
            )
            .selectAs(BpmHisInstance::getCreatorName, BpmInstanceVO::getCreateBy)
            .select(BpmExtInstance::getProcessName)
            .innerJoin(BpmExtInstance.class, BpmExtInstance::getId, BpmHisInstance::getId)
            .in(BpmHisInstance::getId, dto.getInstanceIdList())
        );
    }

}

