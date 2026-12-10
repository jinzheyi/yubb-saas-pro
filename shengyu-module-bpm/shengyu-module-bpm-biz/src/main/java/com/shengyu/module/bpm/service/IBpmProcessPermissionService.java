package com.shengyu.module.bpm.service;

import com.shengyu.module.bpm.dal.dataobject.BpmProcessPermission;
import com.shengyu.module.bpm.controller.admin.vo.dto.BpmProcessPermissionDTO;
import com.shengyu.framework.bpm.core.core.IBaseService;
import java.util.List;

/**
 * 流程定义权限 服务
 *
 * @author 圣钰科技
 * @since 2023-09-07
 */
public interface IBpmProcessPermissionService extends IBaseService<BpmProcessPermission> {

    /**
     * 保存流程定义权限
     *
     * @param processId 流程定义ID
     * @param dtoList   流程定义权限列表
     */
    boolean saveProcessPermissions(Long processId, List<BpmProcessPermissionDTO> dtoList);

    /**
     * 根据流程定义ID删除流程定义权限
     *
     * @param processId 流程定义ID
     */
    boolean removeByProcessId(Long processId);

    /**
     * 根据流程定义ID查询流程定义权限列表
     *
     * @param processId 流程定义ID
     */
    List<BpmProcessPermission> getByProcessId(Long processId);

    /**
     * 根据用户ID获取指定流程定义ID的权限信
     *
     * @param userId    用户ID
     * @param processId 流程定义ID
     */
    BpmProcessPermission getByUserIdAndProcessId(String userId, Long processId);
}

