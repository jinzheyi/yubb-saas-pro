package com.shengyu.module.bpm.dal.mysql;

import cn.hutool.core.collection.CollUtil;
import com.github.yulichang.base.MPJBaseMapper;
import com.github.yulichang.wrapper.MPJLambdaWrapper;
import com.shengyu.framework.bpm.common.enums.FlowState;
import com.shengyu.framework.bpm.core.entity.BpmProcess;
import com.shengyu.module.bpm.dal.dataobject.BpmProcessActor;
import java.util.Collections;
import java.util.List;
import org.apache.ibatis.annotations.Mapper;

/**
 * <p>
 * 流程定义参与者?Mapper 接口
 * </p>
 *
 * @author 圣钰科技
 * @since 2023-09-07
 */
@Mapper
public interface BpmProcessActorMapper extends MPJBaseMapper<BpmProcessActor> {

  /**
   * 不存在角色权限的流程ID列表
   */
  default List<Long> selectNotExistProcessIds(List<Long> processIdList) {
    return selectJoinList(Long.class, new MPJLambdaWrapper<BpmProcessActor>()
      .distinct()
      .select(BpmProcessActor::getProcessId)
      .innerJoin(BpmProcess.class, BpmProcess::getId, BpmProcessActor::getProcessId, fp -> fp.eq(BpmProcess::getProcessState, FlowState.active.getValue()))
      .notIn(CollUtil.isNotEmpty(processIdList), BpmProcessActor::getProcessId, processIdList)
    );
  }

  /**
   * 根据角色权限ID列表查询流程定义参与者列
   */
  default List<BpmProcessActor> selectListByActorIdList(List<Long> actorIdList, Integer actorType) {
    if (CollUtil.isEmpty(actorIdList)) {
      return Collections.emptyList();
    }
    return selectList(new MPJLambdaWrapper<BpmProcessActor>()
      .in(BpmProcessActor::getActorId, actorIdList)
      .eq(BpmProcessActor::getActorType, actorType)
    );
  }

}

