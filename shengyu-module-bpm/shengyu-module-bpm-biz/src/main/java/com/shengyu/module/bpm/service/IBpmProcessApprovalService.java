package com.shengyu.module.bpm.service;

import com.baomidou.mybatisplus.extension.plugins.pagination.Page;
import com.shengyu.module.bpm.controller.admin.vo.dto.ProcessApprovalDTO;
import com.shengyu.framework.bpm.core.core.IBaseService;
import com.shengyu.module.bpm.dal.dataobject.BpmProcessApproval;
import java.util.List;

/**
 * 流程审批记录 服务
 *
 * @author 圣钰科技
 * @since 2024-03-03
 */
public interface IBpmProcessApprovalService extends IBaseService<BpmProcessApproval> {

    Page<BpmProcessApproval> page(Page<BpmProcessApproval> page, BpmProcessApproval flwProcessApproval);

    /**
     * 根据流程实例ID查询审批记录列表
     *
     * @param instanceId 流程实例ID
     */
    List<BpmProcessApproval> listByInstanceId(Long instanceId);

    /**
     * 审批评论
     */
    boolean comment(ProcessApprovalDTO dto, Integer type);

    /**
     * 根据任务ID查询审批记录列表
     * @param taskId 任务ID
     * @return 审批记录列表
     */
    List<BpmProcessApproval> listByTaskId(Long taskId);

}

