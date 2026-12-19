package com.shengyu.module.bpm.service;

import com.shengyu.framework.bpm.core.entity.BpmMatrix;
import com.shengyu.framework.bpm.core.model.NodeAssignee;
import com.shengyu.module.bpm.controller.admin.vo.dto.BpmMatrixSaveDTO;

import java.util.List;
import java.util.Map;

public interface IBpmMatrixService {

    List<BpmMatrix> listMatrices(String keyword);

    Map<String, Object> getMatrixDetail(Long id);

    Long saveMatrix(BpmMatrixSaveDTO dto);

    boolean deleteMatrix(Long id);

    boolean updateStatus(Long id, Integer status);

    /**
     * 查询引用了该矩阵的流程与节点（变更前影响面评估）
     */
    List<Map<String, Object>> listMatrixReferences(String matrixCode);

    /**
     * 按矩阵编码、目标结果列与业务变量匹配审批人列表，未命中时走 fallbackUserIds
     */
    List<NodeAssignee> resolveMatrixActors(String matrixCode, String targetOutputKey,
                                           Map<String, Object> variables, List<String> fallbackUserIds);

    /**
     * 模拟试算矩阵匹配结果（用于运维配置页实时验证）
     */
    Map<String, Object> simulateMatch(String matrixCode, String targetOutputKey,
                                      Map<String, Object> variables, List<String> fallbackUserIds);

    /**
     * 查询矩阵历史版本列表（按版本号倒序）
     */
    List<Map<String, Object>> listVersions(Long matrixId);

    /**
     * 查看某个版本快照
     */
    Map<String, Object> getVersion(Long versionId);

    /**
     * 回滚矩阵到指定历史版本（生成新版本记录，不覆盖历史）
     */
    boolean rollbackVersion(Long versionId);

    /**
     * 查询矩阵命中日志（供运维排查）
     */
    List<Map<String, Object>> listHitLogs(String matrixCode, Integer limit);
}
