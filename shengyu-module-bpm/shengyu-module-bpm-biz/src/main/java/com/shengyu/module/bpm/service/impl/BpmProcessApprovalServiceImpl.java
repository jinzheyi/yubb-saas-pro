package com.shengyu.module.bpm.service.impl;

import com.baomidou.mybatisplus.core.conditions.query.LambdaQueryWrapper;
import com.baomidou.mybatisplus.core.toolkit.Wrappers;
import com.baomidou.mybatisplus.extension.plugins.pagination.Page;
import com.shengyu.framework.bpm.core.BpmEngine;
import com.shengyu.framework.bpm.core.core.BaseServiceImpl;
import com.shengyu.module.bpm.dal.dataobject.BpmProcessApproval;
import com.shengyu.framework.bpm.core.entity.BpmTask;
import com.shengyu.module.bpm.controller.admin.vo.dto.ProcessApprovalDTO;
import com.shengyu.framework.bpm.core.model.ApprovalContent;
import com.shengyu.module.bpm.dal.mysql.BpmProcessApprovalMapper;
import com.shengyu.module.bpm.service.IBpmProcessApprovalService;
import java.util.List;
import lombok.AllArgsConstructor;
import org.springframework.stereotype.Service;

/**
 * 流程审批记录 服务实现
 *
 * @author 圣钰科技
 * @since 2024-03-03
 */
@Service
@AllArgsConstructor
public class BpmProcessApprovalServiceImpl extends
  BaseServiceImpl<BpmProcessApprovalMapper, BpmProcessApproval> implements
  IBpmProcessApprovalService {

    private BpmEngine flowLongEngine;

    @Override
    public Page<BpmProcessApproval> page(Page<BpmProcessApproval> page, BpmProcessApproval flwProcessApproval) {
        LambdaQueryWrapper<BpmProcessApproval> lqw = Wrappers.lambdaQuery(flwProcessApproval);
        return super.page(page, lqw);
    }

    @Override
    public List<BpmProcessApproval> listByInstanceId(Long instanceId) {
        return lambdaQuery().eq(BpmProcessApproval::getInstanceId, instanceId)
                .orderByAsc(BpmProcessApproval::getCreateTime).list();
    }

    private BpmProcessApproval getBpmProcessApproval(Long instanceId, Long taskId, Integer type, ProcessApprovalDTO dto) {
        BpmProcessApproval fpa = new BpmProcessApproval();
        fpa.setInstanceId(instanceId);
        fpa.setType(type);
        if (null != taskId) {
            // 任务节点信息记录
            BpmTask flwTask = flowLongEngine.queryService().getTask(taskId);
            if (null != flwTask) {
                fpa.setTenantId(flwTask.getTenantId());
                fpa.setTaskId(flwTask.getId());
                fpa.setTaskKey(flwTask.getTaskKey());
                fpa.setTaskName(flwTask.getTaskName());
            }
        }
        ApprovalContent approvalContent = new ApprovalContent();
        approvalContent.setOpinion(dto.getContent());
        approvalContent.setFileArgs(dto.getFileArgs());
        fpa.setContent(com.shengyu.framework.bpm.core.core.FlowTypeConverter.toFlowApprovalContent(approvalContent));
        return fpa;
    }

    @Override
    public boolean comment(ProcessApprovalDTO dto, Integer type) {
        return super.save(getBpmProcessApproval(dto.getInstanceId(), dto.getTaskId(), type, dto));
    }

    @Override
    public List<BpmProcessApproval> listByTaskId(Long taskId) {
        return lambdaQuery().eq(BpmProcessApproval::getTaskId, taskId).list();
    }
}

