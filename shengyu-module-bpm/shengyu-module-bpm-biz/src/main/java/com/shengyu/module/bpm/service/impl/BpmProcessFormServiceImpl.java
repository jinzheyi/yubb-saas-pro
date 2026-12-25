package com.shengyu.module.bpm.service.impl;

import com.shengyu.module.bpm.framework.bpm.FlowForm;
import com.shengyu.module.bpm.controller.admin.vo.vo.BpmProcessFormVO;
import com.shengyu.framework.bpm.core.BpmEngine;
import com.shengyu.framework.bpm.core.entity.BpmHisInstance;
import com.shengyu.framework.bpm.core.entity.BpmProcessForm;
import com.shengyu.module.bpm.dal.mysql.BpmProcessFormExtMapper;
import com.shengyu.module.bpm.service.IBpmProcessFormService;
import com.shengyu.framework.bpm.core.core.BaseServiceImpl;
import java.util.HashMap;
import java.util.Map;
import jakarta.annotation.Resource;
import org.springframework.stereotype.Service;

/**
 * 流程定义表单 服务实现
 *
 * @author 圣钰科技
 * @since 2024-02-29
 */
@Service
public class BpmProcessFormServiceImpl extends BaseServiceImpl<BpmProcessFormExtMapper, BpmProcessForm> implements IBpmProcessFormService {

    @Resource
    private BpmEngine bpmEngine;

    @Override
    public boolean saveForm(Long instanceId, String content) {
        // 校验表单参数
        FlowForm.validateProcessForm(content);
        Long fiId = this.getParentInstanceId(bpmEngine.queryService().getHistInstance(instanceId));
        if (null == fiId) {
            return false;
        }
        BpmProcessForm fpf = this.getByInstanceId(fiId);
        if (null == fpf) {
            // 保存表单内容（统一挂载在顶级父流程实例 ID 上，与读取口径保持一致）
            fpf = new BpmProcessForm();
            fpf.setInstanceId(fiId);
            fpf.setContent(content);
            return super.save(fpf);
        }

        // 更新表单内容
        fpf.setContent(content);
        return super.updateById(fpf);
    }

    @Override
    public Long getParentInstanceId(BpmHisInstance fhi) {
        Long instanceId = null;
        if (null != fhi) {
            instanceId = fhi.getId();
            if (null != fhi.getParentInstanceId()) {
                BpmHisInstance fhiParent = bpmEngine.queryService().getHistInstance(fhi.getParentInstanceId());
                if (null == fhiParent) {
                    return instanceId;
                }
                if (null == fhiParent.getParentInstanceId()) {
                    // 父流程为顶级流程，设置返回实例ID
                    instanceId = fhiParent.getId();
                } else {
                    // 递归找到顶级父流程?
                    return this.getParentInstanceId(fhiParent);
                }
            }
        }
        return instanceId;
    }

    private BpmProcessForm getByInstanceId(Long instanceId) {
        return lambdaQuery().eq(BpmProcessForm::getInstanceId, instanceId).one();
    }

    @Override
    public String getFormContentByBpmHisInstance(BpmHisInstance fhi) {
        Long instanceId = this.getParentInstanceId(fhi);
        if (null == instanceId) {
            return null;
        }
        BpmProcessForm flwProcessForm = this.getByInstanceId(instanceId);
        return null == flwProcessForm ? null : flwProcessForm.getContent();
    }

    @Override
    public BpmProcessFormVO getFormContentByBpmHisInstance(Long instanceId) {
        BpmProcessFormVO processFormVO = new BpmProcessFormVO();
        BpmHisInstance histInstance = bpmEngine.queryService().getHistInstance(instanceId);
        BpmProcessForm processForm = getByInstanceId(instanceId);
        if (null != processForm) {
            processFormVO.setId(processForm.getId());
        }
        processFormVO.setInstanceId(instanceId);
        processFormVO.setContent(this.getFormContentByBpmHisInstance(histInstance));
        return processFormVO;
    }

    @Override
    public Map<String, Object> getArgsByInstanceId(Long instanceId) {
        BpmProcessForm flwProcessForm = this.getByInstanceId(instanceId);
        if (null != flwProcessForm) {
            return FlowForm.convertArgs(flwProcessForm.getContent());
        }
        return new HashMap<>();
    }

}

