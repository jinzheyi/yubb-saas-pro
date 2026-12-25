package com.shengyu.module.system.service.im;

import cn.hutool.core.util.IdUtil;
import cn.hutool.core.util.StrUtil;
import cn.hutool.json.JSONUtil;
import com.shengyu.framework.tenant.core.util.TenantUtils;
import com.shengyu.framework.websocket.core.sender.NettyMessageSender;
import com.shengyu.framework.websocket.core.protocol.MessageType;
import com.shengyu.framework.websocket.core.protocol.TextMessage;
import com.shengyu.module.system.dal.dataobject.im.ImSyncMetadataDO;
import com.shengyu.module.system.dal.mysql.im.ImSyncMetadataMapper;
import jakarta.annotation.Resource;
import lombok.extern.slf4j.Slf4j;
import org.springframework.beans.factory.ObjectProvider;
import org.springframework.dao.DataIntegrityViolationException;
import org.springframework.stereotype.Service;

/**
 * IM 租户数据纪元与强清广播服务实现
 *
 * 设计要点：
 * 1. data_epoch 持久化在租户自身的业务库（im_sync_metadata）中；
 * 2. 一旦发生清库、独立库重建或回档，im_sync_metadata 为空，本服务自动生成全新 UUID 纪元；
 * 3. 平台端执行独立库初始化/切库/回迁、或用户切换企业时，主动轮换纪元并通过 Netty WebSocket
 *    向在线客户端实时推送 SYSTEM_NOTIFY(action=sync_reset_required)。
 *
 * @author 圣钰科技
 */
@Service
@Slf4j
public class ImSyncEpochServiceImpl implements ImSyncEpochService {

    public static final String WS_ACTION_SYNC_RESET_REQUIRED = "sync_reset_required";

    @Resource
    private ImSyncMetadataMapper syncMetadataMapper;

    @Resource
    private ObjectProvider<NettyMessageSender> nettyMessageSenderProvider;

    @Override
    public String getOrCreateDataEpoch(Long tenantId) {
        if (tenantId == null) {
            return "default";
        }
        return TenantUtils.execute(tenantId, () -> {
            ImSyncMetadataDO existing = syncMetadataMapper.selectByTenantId(tenantId);
            if (existing != null && StrUtil.isNotBlank(existing.getDataEpoch())) {
                return existing.getDataEpoch();
            }
            String newEpoch = generateEpoch();
            ImSyncMetadataDO entity = new ImSyncMetadataDO();
            entity.setTenantId(tenantId);
            entity.setDataEpoch(newEpoch);
            entity.setResetReason("AUTO_INIT");
            try {
                syncMetadataMapper.insert(entity);
                log.info("[ImSyncEpoch] 自动初始化租户数据纪元: tenantId={}, dataEpoch={}", tenantId, newEpoch);
                return newEpoch;
            } catch (DataIntegrityViolationException e) {
                // 并发首次初始化冲突，回读已写入的纪元
                ImSyncMetadataDO race = syncMetadataMapper.selectByTenantId(tenantId);
                return race != null && StrUtil.isNotBlank(race.getDataEpoch()) ? race.getDataEpoch() : newEpoch;
            }
        });
    }

    @Override
    public String rotateEpochAndBroadcast(Long tenantId, String reason) {
        if (tenantId == null) {
            return "default";
        }
        String safeReason = StrUtil.blankToDefault(reason, "EPOCH_ROTATED");
        String newEpoch = TenantUtils.execute(tenantId, () -> {
            String generated = generateEpoch();
            ImSyncMetadataDO existing = syncMetadataMapper.selectByTenantId(tenantId);
            if (existing != null) {
                existing.setDataEpoch(generated);
                existing.setResetReason(safeReason);
                syncMetadataMapper.updateById(existing);
            } else {
                ImSyncMetadataDO entity = new ImSyncMetadataDO();
                entity.setTenantId(tenantId);
                entity.setDataEpoch(generated);
                entity.setResetReason(safeReason);
                try {
                    syncMetadataMapper.insert(entity);
                } catch (DataIntegrityViolationException e) {
                    ImSyncMetadataDO race = syncMetadataMapper.selectByTenantId(tenantId);
                    if (race != null) {
                        race.setDataEpoch(generated);
                        race.setResetReason(safeReason);
                        syncMetadataMapper.updateById(race);
                    }
                }
            }
            return generated;
        });

        broadcastToTenant(tenantId, newEpoch, safeReason);
        return newEpoch;
    }

    @Override
    public void broadcastResetToUser(Long tenantId, Long userId, String reason) {
        if (tenantId == null || userId == null) {
            return;
        }
        String safeReason = StrUtil.blankToDefault(reason, "TENANT_SWITCH");
        String epoch = getOrCreateDataEpoch(tenantId);
        NettyMessageSender sender = nettyMessageSenderProvider.getIfAvailable();
        if (sender == null) {
            return;
        }
        try {
            String extra = buildResetExtra(tenantId, epoch, safeReason);
            TextMessage body = TextMessage.newBuilder().setContent("SYNC_RESET_REQUIRED").build();
            sender.sendToUserWithExtra(userId, MessageType.SYSTEM_NOTIFY, body,
                    0L, userId, 0L, tenantId,
                    null, null, null,
                    null, null, extra);
            log.info("[ImSyncEpoch] 已向用户下发强清指令: tenantId={}, userId={}, dataEpoch={}, reason={}",
                    tenantId, userId, epoch, safeReason);
        } catch (Exception e) {
            log.warn("[ImSyncEpoch] 向用户下发强清指令失败: tenantId={}, userId={}, error={}",
                    tenantId, userId, e.getMessage());
        }
    }

    private void broadcastToTenant(Long tenantId, String dataEpoch, String reason) {
        NettyMessageSender sender = nettyMessageSenderProvider.getIfAvailable();
        if (sender == null) {
            return;
        }
        try {
            String extra = buildResetExtra(tenantId, dataEpoch, reason);
            TextMessage body = TextMessage.newBuilder().setContent("SYNC_RESET_REQUIRED").build();
            sender.sendToTenantWithExtra(tenantId, MessageType.SYSTEM_NOTIFY, body, extra);
            log.info("[ImSyncEpoch] 已向租户广播强清指令: tenantId={}, dataEpoch={}, reason={}",
                    tenantId, dataEpoch, reason);
        } catch (Exception e) {
            log.warn("[ImSyncEpoch] 向租户广播强清指令失败: tenantId={}, error={}", tenantId, e.getMessage());
        }
    }

    private String buildResetExtra(Long tenantId, String dataEpoch, String reason) {
        return JSONUtil.createObj()
                .set("action", WS_ACTION_SYNC_RESET_REQUIRED)
                .set("tenantId", String.valueOf(tenantId))
                .set("dataEpoch", dataEpoch)
                .set("reason", reason)
                .set("timestamp", System.currentTimeMillis())
                .toString();
    }

    private String generateEpoch() {
        return "ep_" + System.currentTimeMillis() + "_" + IdUtil.fastSimpleUUID().substring(0, 8);
    }

}
