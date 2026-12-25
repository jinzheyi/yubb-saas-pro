package com.shengyu.module.system.api.im;

import com.shengyu.module.system.service.im.ImSyncEpochService;
import jakarta.annotation.Resource;
import org.springframework.stereotype.Service;

/**
 * IM 数据同步纪元与强清控制指令 API 实现
 *
 * @author 圣钰科技
 */
@Service
public class ImSyncResetApiImpl implements ImSyncResetApi {

    @Resource
    private ImSyncEpochService imSyncEpochService;

    @Override
    public String getOrCreateDataEpoch(Long tenantId) {
        return imSyncEpochService.getOrCreateDataEpoch(tenantId);
    }

    @Override
    public String rotateEpochAndBroadcast(Long tenantId, String reason) {
        return imSyncEpochService.rotateEpochAndBroadcast(tenantId, reason);
    }

    @Override
    public void broadcastResetToUser(Long tenantId, Long userId, String reason) {
        imSyncEpochService.broadcastResetToUser(tenantId, userId, reason);
    }

}
