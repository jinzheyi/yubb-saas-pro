package com.shengyu.module.bpm.service.impl;

import com.shengyu.module.bpm.dal.dataobject.BpmProcessActor;
import com.shengyu.module.bpm.dal.mysql.BpmProcessActorMapper;
import com.shengyu.module.bpm.service.IBpmProcessActorService;
import com.shengyu.framework.bpm.core.core.BaseServiceImpl;
import com.baomidou.mybatisplus.core.conditions.query.LambdaQueryWrapper;
import com.baomidou.mybatisplus.core.toolkit.Wrappers;
import java.util.List;
import org.springframework.stereotype.Service;

/**
 * 流程定义参与者?服务实现
 *
 * @author 圣钰科技
 * @since 2023-09-07
 */
@Service
public class BpmProcessActorServiceImpl extends BaseServiceImpl<BpmProcessActorMapper, BpmProcessActor> implements IBpmProcessActorService {

    @Override
    public boolean saveProcessActors(Long processId, List<BpmProcessActor> flwProcessActors) {
        // 先删除流程定义ID历史数据
        this.removeByProcessId(processId);
        // 保存流程定义参与者列
        return super.saveBatch(flwProcessActors);
    }

    @Override
    public void removeByProcessId(Long processId) {
        super.remove(this.getWrappers(processId));
    }

    private LambdaQueryWrapper<BpmProcessActor> getWrappers(Long processId) {
        return Wrappers.<BpmProcessActor>lambdaQuery().eq(BpmProcessActor::getProcessId, processId);
    }

    @Override
    public List<BpmProcessActor> getByProcessId(Long processId) {
        return super.list(this.getWrappers(processId));
    }
}

