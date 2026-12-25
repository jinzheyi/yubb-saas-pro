package com.shengyu.module.system.service.im;

/**
 * IM 租户数据纪元与强清广播服务
 *
 * @author 圣钰科技
 */
public interface ImSyncEpochService {

    /**
     * 获取当前租户业务库的 dataEpoch；若表为空则自动生成并持久化
     */
    String getOrCreateDataEpoch(Long tenantId);

    /**
     * 轮换租户业务库的 dataEpoch，并通过 Netty WebSocket 向该租户所有在线客户端广播强清指令
     */
    String rotateEpochAndBroadcast(Long tenantId, String reason);

    /**
     * 向指定用户的在线 WebSocket 客户端下发强清指令（如切换企业场景）
     */
    void broadcastResetToUser(Long tenantId, Long userId, String reason);

}
