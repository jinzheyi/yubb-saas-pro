package com.shengyu.module.bpm.service.impl;

import com.shengyu.module.bpm.framework.bpm.BpmFormHelper;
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
        BpmFormHelper.validateProcessForm(content);
        if (instanceId == null) {
            return false;
        }
        BpmHisInstance hist = bpmEngine.queryService().getHistInstance(instanceId);
        // 独立子流程表单隔离：若当前实例已存在自身表单记录，或为子流程且携带独立 formStructure，则写入自身实例 ID，避免覆盖主流程表单
        Long targetInstanceId = instanceId;
        BpmProcessForm selfForm = this.getByInstanceId(instanceId);
        if (selfForm == null && hist != null && hist.getParentInstanceId() != null) {
            boolean hasOwnStructure = content != null && content.contains("\"formStructure\"");
            if (!hasOwnStructure) {
                Long parentId = this.getParentInstanceId(hist);
                if (parentId != null) {
                    targetInstanceId = parentId;
                }
            }
        }
        BpmProcessForm fpf = targetInstanceId.equals(instanceId) ? selfForm : this.getByInstanceId(targetInstanceId);
        if (null == fpf) {
            fpf = new BpmProcessForm();
            fpf.setInstanceId(targetInstanceId);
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
        if (fhi == null || fhi.getId() == null) {
            return null;
        }
        // 优先读取当前实例自身表单（支持独立表单子流程），不存在时再回退读取顶级父流程表单
        BpmProcessForm selfForm = this.getByInstanceId(fhi.getId());
        if (selfForm != null) {
            return selfForm.getContent();
        }
        Long rootInstanceId = this.getParentInstanceId(fhi);
        if (null == rootInstanceId || rootInstanceId.equals(fhi.getId())) {
            return null;
        }
        BpmProcessForm parentForm = this.getByInstanceId(rootInstanceId);
        return null == parentForm ? null : parentForm.getContent();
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
        BpmProcessForm bpmProcessForm = this.getByInstanceId(instanceId);
        if (null != bpmProcessForm) {
            return BpmFormHelper.convertArgs(bpmProcessForm.getContent());
        }
        return new HashMap<>();
    }

}

