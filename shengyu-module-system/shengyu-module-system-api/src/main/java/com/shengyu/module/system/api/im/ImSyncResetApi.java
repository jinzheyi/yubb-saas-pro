package com.shengyu.module.system.api.im;

/**
 * IM 数据同步纪元与强清控制指令 API
 *
 * 供平台端（租户独立库初始化、切库、回迁）及认证端（企业切换）调用：
 * 1. 轮换租户业务库的 data_epoch；
 * 2. 通过 Netty WebSocket 向租户在线端或指定用户下发 SYNC_RESET_REQUIRED 强清指令。
 *
 * @author 圣钰科技
 */
public interface ImSyncResetApi {

    /**
     * 获取当前租户的数据纪元（若不存在则自动生成并持久化到当前租户库）
     *
     * @param tenantId 租户编号
     * @return dataEpoch
     */
    String getOrCreateDataEpoch(Long tenantId);

    /**
     * 轮换租户数据纪元，并向该租户所有在线 WebSocket 会话广播强清缓存指令
     *
     * @param tenantId 租户编号
     * @param reason   轮换原因（如 DEDICATED_DB_INIT / DATASOURCE_SWITCH / MIGRATE_BACK / MANUAL_RESET）
     * @return 新的 dataEpoch
     */
    String rotateEpochAndBroadcast(Long tenantId, String reason);

    /**
     * 向指定用户的在线 WebSocket 会话下发强清缓存指令（如企业切换场景）
     *
     * @param tenantId 目标租户编号
     * @param userId   目标用户编号
     * @param reason   原因（如 TENANT_SWITCH）
     */
    void broadcastResetToUser(Long tenantId, Long userId, String reason);

}
