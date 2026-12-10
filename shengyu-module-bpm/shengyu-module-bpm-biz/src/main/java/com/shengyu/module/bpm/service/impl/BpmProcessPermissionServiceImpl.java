package com.shengyu.module.bpm.service.impl;

import com.shengyu.module.bpm.dal.dataobject.BpmProcessPermission;
import com.shengyu.module.bpm.controller.admin.vo.dto.BpmProcessPermissionDTO;
import com.shengyu.module.bpm.dal.mysql.BpmProcessPermissionMapper;
import com.shengyu.module.bpm.service.IBpmProcessPermissionService;
import com.shengyu.framework.bpm.core.core.BaseServiceImpl;
import com.baomidou.mybatisplus.core.conditions.query.LambdaQueryWrapper;
import com.baomidou.mybatisplus.core.toolkit.Wrappers;
import java.util.List;
import java.util.stream.Collectors;
import org.springframework.stereotype.Service;

/**
 * 流程定义权限 服务实现
 *
 * @author 圣钰科技
 * @since 2023-09-07
 */
@Service
public class BpmProcessPermissionServiceImpl extends BaseServiceImpl<BpmProcessPermissionMapper, BpmProcessPermission> implements IBpmProcessPermissionService {

    @Override
    public boolean saveProcessPermissions(Long processId, List<BpmProcessPermissionDTO> dtoList) {
        // 保存流程定义权限列表
        return super.saveBatch(dtoList.stream().map(t -> t.toBpmProcessPermission(processId)).collect(
          Collectors.toList()));
    }

    @Override
    public boolean removeByProcessId(Long processId) {
        return super.remove(this.getWrappers(processId));
    }

    private LambdaQueryWrapper<BpmProcessPermission> getWrappers(Long processId) {
        return Wrappers.<BpmProcessPermission>lambdaQuery().eq(BpmProcessPermission::getProcessId, processId);
    }

    @Override
    public List<BpmProcessPermission> getByProcessId(Long processId) {
        return super.list(this.getWrappers(processId));
    }

    @Override
    public BpmProcessPermission getByUserIdAndProcessId(String userId, Long processId) {
        BpmProcessPermission fpp = new BpmProcessPermission();
        fpp.setUserId(userId);
        fpp.setProcessId(processId);
        return super.getOne(Wrappers.query(fpp));
    }
}

