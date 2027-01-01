package com.shengyu.module.bpm.dal.mysql;

import com.baomidou.mybatisplus.core.conditions.query.LambdaQueryWrapper;
import com.github.yulichang.wrapper.MPJLambdaWrapper;
import com.shengyu.module.bpm.controller.admin.vo.vo.BpmProcessVO;
import com.shengyu.framework.bpm.core.entity.BpmProcess;
import com.shengyu.framework.bpm.core.entity.BpmProcessConfigure;
import com.shengyu.framework.bpm.core.mapper.BpmProcessMapper;
import com.shengyu.framework.bpm.common.enums.BpmState;
import com.shengyu.framework.bpm.common.enums.ProcessType;
import org.apache.ibatis.annotations.Mapper;
import org.springframework.context.annotation.Primary;

import java.util.Arrays;
import java.util.List;

@Primary
@Mapper
public interface BpmProcessExtMapper extends BpmProcessMapper {

    default List<BpmProcessVO> selectBpmProcessList() {
        return selectJoinList(BpmProcessVO.class,
                new MPJLambdaWrapper<BpmProcess>()
                        .select(
                          BpmProcessConfigure::getCategoryId,
                          BpmProcessConfigure::getProcessId)
                        .select(
                          BpmProcess::getProcessKey,
                          BpmProcess::getProcessName,
                          BpmProcess::getProcessIcon,
                          BpmProcess::getProcessType,
                          BpmProcess::getProcessVersion,
                          BpmProcess::getInstanceUrl,
                          BpmProcess::getRemark,
                          BpmProcess::getUseScope,
                          BpmProcess::getProcessState,
                          BpmProcess::getIsPreset,
                          BpmProcess::getCreateTime)
                        .selectAs(BpmProcess::getSort, BpmProcessVO::getProcessSort)
                        .innerJoin(BpmProcessConfigure.class, BpmProcessConfigure::getProcessId, BpmProcess::getId)
                        .in(BpmProcess::getProcessState, Arrays.asList(BpmState.inactive.getValue(), BpmState.active.getValue()))
        );
    }

    /**
     * 查询所在有流程模型（包括未启用的，不包含历史版本的）
     * @return List<BpmProcess>
     */
    default List<BpmProcess> selectBpmProcessListByActive() {
        return selectList(new LambdaQueryWrapper<BpmProcess>()
                        .in(BpmProcess::getProcessState, Arrays.asList(BpmState.inactive.getValue(), BpmState.active.getValue()))
        );
    }

    /**
     * 查询已启用的主流程列
     * @return List<BpmProcessVO>
     */
    default List<BpmProcessVO> selectLaunchProcessList() {
        return selectJoinList(BpmProcessVO.class,
                new MPJLambdaWrapper<BpmProcess>()
                        .select(BpmProcessConfigure::getCategoryId, BpmProcessConfigure::getProcessId)
                        .select(
                          BpmProcess::getProcessKey,
                          BpmProcess::getProcessName,
                          BpmProcess::getProcessIcon,
                          BpmProcess::getProcessType,
                          BpmProcess::getProcessVersion,
                          BpmProcess::getInstanceUrl,
                          BpmProcess::getRemark,
                          BpmProcess::getUseScope,
                          BpmProcess::getProcessState,
                          BpmProcess::getIsPreset,
                          BpmProcess::getCreateTime)
                        .selectAs(BpmProcess::getSort, BpmProcessVO::getProcessSort)
                        .innerJoin(BpmProcessConfigure.class, BpmProcessConfigure::getProcessId, BpmProcess::getId)
                        .eq(BpmProcess::getProcessState, BpmState.active.getValue())
                        .eq(BpmProcess::getProcessType, ProcessType.main.name())
        );
    }

}

