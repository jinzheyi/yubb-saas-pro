package com.shengyu.module.bpm.api;

import com.shengyu.module.bpm.api.model.dto.ApiProcessInfoDTO;
import com.shengyu.module.bpm.api.model.dto.ApiProcessListDTO;
import com.shengyu.module.bpm.api.model.dto.ApiProcessStartDTO;
import com.shengyu.module.bpm.api.model.dto.ApiTaskApprovalDTO;
import com.shengyu.module.bpm.api.model.vo.ApiBpmInstanceVO;
import com.shengyu.module.bpm.api.model.vo.ApiProcessApprovalVO;
import com.shengyu.module.bpm.api.model.vo.ApiTaskApprovalVO;

import java.util.List;

/**
 * 圣钰 BPM 内部业务模块调用 API 接口
 *
 * @author 圣钰科技
 */
public interface BpmProcessApi {

    /**
     * 发起流程实例
     *
     * @param dto 启动参数
     * @return 流程实例 ID
     */
    Long launchProcess(ApiProcessStartDTO dto);

    /**
     * 查询流程详情
     */
    ApiTaskApprovalVO getApprovalInfo(ApiProcessInfoDTO dto);

    /**
     * 查询流程审批记录
     */
    List<ApiProcessApprovalVO> getProcessApprovals(ApiProcessInfoDTO dto);

    /**
     * 批量查询流程简要信息
     */
    List<ApiBpmInstanceVO> getProcessList(ApiProcessListDTO dto);

    /**
     * 审批通过
     */
    Boolean consent(ApiTaskApprovalDTO dto);

    /**
     * 审批拒绝
     */
    Boolean rejection(ApiTaskApprovalDTO dto);

    /**
     * 删除流程实例
     */
    Boolean removeInstances(List<Long> instanceIds);
}
