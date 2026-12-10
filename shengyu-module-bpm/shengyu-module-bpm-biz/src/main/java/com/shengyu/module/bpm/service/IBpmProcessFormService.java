package com.shengyu.module.bpm.service;

import com.shengyu.module.bpm.controller.admin.vo.vo.BpmProcessFormVO;
import com.shengyu.framework.bpm.core.entity.BpmHisInstance;
import com.shengyu.framework.bpm.core.entity.BpmProcessForm;
import com.shengyu.framework.bpm.core.core.IBaseService;
import java.util.Map;

/**
 * 流程定义表单 服务
 *
 * @author 圣钰科技
 * @since 2024-02-29
 */
public interface IBpmProcessFormService extends IBaseService<BpmProcessForm> {

    /**
     * 保存表单内容
     *
     * @param instanceId 流程实例ID
     * @param content    表单内容
     */
    boolean saveForm(Long instanceId, String content);

    /**
     * 获取顶级父流程实例ID
     */
    Long getParentInstanceId(BpmHisInstance fhi);

    /**
     * 根据 流程实例ID 获取流程定义表单
     *
     * @param fhi 流程历史实例
     */
    String getFormContentByBpmHisInstance(BpmHisInstance fhi);

    /**
     * 根据 流程实例ID 获取流程定义表单
     *
     * @param instanceId 流程历史实例id
     */
    BpmProcessFormVO getFormContentByBpmHisInstance(Long instanceId);

    /**
     * 根据流程实例ID获取表单参数MAP
     */
    Map<String, Object> getArgsByInstanceId(Long instanceId);

}

