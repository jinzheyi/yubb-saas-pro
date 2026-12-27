package com.shengyu.module.system.api.im;

import com.shengyu.module.system.api.im.dto.ImBpmCardPushReqDTO;
import com.shengyu.module.system.api.im.dto.ImBpmCardStateUpdateReqDTO;

import java.util.Collection;

/**
 * IM 办公助手服务号（chat_type=3）推送与卡片原位刷新 API（供 BPM 等业务模块跨模块调用）
 *
 * @author 圣钰科技
 */
public interface ImServiceAccountApi {

    /**
     * 固定服务号编码：办公助手 / 审批通知
     */
    String SERVICE_CODE_OA_ASSISTANT = "oa_assistant";

    /**
     * 办公助手虚拟发送者/目标 ID
     */
    long OA_ASSISTANT_VIRTUAL_ID = 100001L;

    /**
     * 向指定用户的「办公助手」服务号推送 CUSTOM(9) 审批/通知卡片，并联动推送实时角标与离线推送
     */
    void pushBpmCard(ImBpmCardPushReqDTO reqDTO);

    /**
     * 原位更新指定 taskId / instanceId 对应的待办卡片状态（rev + 1），并通过 SYSTEM_NOTIFY(200) 推送多端刷新与角标扣减
     */
    void updateBpmCardState(ImBpmCardStateUpdateReqDTO reqDTO);

    /**
     * 主动触发指定用户的工作台/IM 实时角标推送
     */
    void pushWorkbenchBadge(Collection<Long> userIds);

}
