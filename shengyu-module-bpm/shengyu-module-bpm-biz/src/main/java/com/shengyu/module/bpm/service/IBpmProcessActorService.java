package com.shengyu.module.bpm.service;

import com.shengyu.module.bpm.dal.dataobject.BpmProcessActor;
import com.shengyu.framework.bpm.core.core.IBaseService;
import java.util.List;

/**
 * 流程定义参与者?服务
 *
 * @author 圣钰科技
 * @since 2023-09-07
 */
public interface IBpmProcessActorService extends IBaseService<BpmProcessActor> {

    /**
     * 保存流程定义使用范围参与者?
     *
     * @param processId        流程定义ID
     * @param flwProcessActors 使用范围参与者列
     * @return true 成功 false 失败
     */
    boolean saveProcessActors(Long processId, List<BpmProcessActor> flwProcessActors);

    /**
     * 根据流程定义ID删除流程定义参与者?
     *
     * @param processId 流程定义ID
     */
    void removeByProcessId(Long processId);

    /**
     * 根据流程定义ID查询程定义参与者列
     *
     * @param processId 流程定义ID
     * @return true 成功 false 失败
     */
    List<BpmProcessActor> getByProcessId(Long processId);
}

