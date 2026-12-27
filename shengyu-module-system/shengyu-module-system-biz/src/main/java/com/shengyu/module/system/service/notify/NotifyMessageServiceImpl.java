package com.shengyu.module.system.service.notify;

import cn.hutool.json.JSONUtil;
import com.shengyu.framework.common.enums.UserTypeEnum;
import com.shengyu.framework.common.pojo.PageResult;
import com.shengyu.framework.tenant.core.context.TenantContextHolder;
import com.shengyu.framework.websocket.core.protocol.MessageType;
import com.shengyu.framework.websocket.core.protocol.TextMessage;
import com.shengyu.framework.websocket.core.sender.NettyMessageSender;
import com.shengyu.module.system.controller.admin.notify.vo.message.NotifyMessageMyPageReqVO;
import com.shengyu.module.system.controller.admin.notify.vo.message.NotifyMessagePageReqVO;
import com.shengyu.module.system.dal.dataobject.notify.NotifyMessageDO;
import com.shengyu.module.system.dal.dataobject.notify.NotifyTemplateDO;
import com.shengyu.module.system.dal.mysql.notify.NotifyMessageMapper;
import com.shengyu.module.system.service.im.ImBadgeService;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.context.annotation.Lazy;
import org.springframework.stereotype.Service;
import org.springframework.validation.annotation.Validated;

import jakarta.annotation.Resource;
import java.util.Collection;
import java.util.List;
import java.util.Map;

/**
 * 站内信 Service 实现类
 *
 * @author 圣钰科技
 */
@Service
@Validated
public class NotifyMessageServiceImpl implements NotifyMessageService {

    @Resource
    private NotifyMessageMapper notifyMessageMapper;

    @Autowired(required = false)
    @Lazy
    private ImBadgeService imBadgeService;

    @Autowired(required = false)
    @Lazy
    private NettyMessageSender messageSender;

    @Override
    public Long createNotifyMessage(Long userId, Integer userType,
                                    NotifyTemplateDO template, String templateContent, Map<String, Object> templateParams) {
        NotifyMessageDO message = new NotifyMessageDO().setUserId(userId).setUserType(userType)
                .setTemplateId(template.getId()).setTemplateCode(template.getCode())
                .setTemplateType(template.getType()).setTemplateNickname(template.getNickname())
                .setTemplateContent(templateContent).setTemplateParams(templateParams).setReadStatus(false);
        notifyMessageMapper.insert(message);
        pushNotifyUpdate(userId, userType, message.getId());
        return message.getId();
    }

    @Override
    public PageResult<NotifyMessageDO> getNotifyMessagePage(NotifyMessagePageReqVO pageReqVO) {
        return notifyMessageMapper.selectPage(pageReqVO);
    }

    @Override
    public PageResult<NotifyMessageDO> getMyMyNotifyMessagePage(NotifyMessageMyPageReqVO pageReqVO, Long userId, Integer userType) {
        return notifyMessageMapper.selectPage(pageReqVO, userId, userType);
    }

    @Override
    public NotifyMessageDO getNotifyMessage(Long id) {
        return notifyMessageMapper.selectById(id);
    }

    @Override
    public List<NotifyMessageDO> getUnreadNotifyMessageList(Long userId, Integer userType, Integer size) {
        return notifyMessageMapper.selectUnreadListByUserIdAndUserType(userId, userType, size);
    }

    @Override
    public Long getUnreadNotifyMessageCount(Long userId, Integer userType) {
        return notifyMessageMapper.selectUnreadCountByUserIdAndUserType(userId, userType);
    }

    @Override
    public int updateNotifyMessageRead(Collection<Long> ids, Long userId, Integer userType) {
        int updated = notifyMessageMapper.updateListRead(ids, userId, userType);
        if (updated > 0) {
            pushNotifyUpdate(userId, userType, null);
        }
        return updated;
    }

    @Override
    public int updateAllNotifyMessageRead(Long userId, Integer userType) {
        int updated = notifyMessageMapper.updateListRead(userId, userType);
        if (updated > 0) {
            pushNotifyUpdate(userId, userType, null);
        }
        return updated;
    }

    private void pushNotifyUpdate(Long userId, Integer userType, Long notifyId) {
        if (userId == null || !UserTypeEnum.ADMIN.getValue().equals(userType)) {
            return;
        }
        if (imBadgeService != null) {
            imBadgeService.pushBadgeUpdate(userId);
        }
        if (messageSender != null) {
            cn.hutool.json.JSONObject payload = JSONUtil.createObj()
                    .set("action", "workbench_notify_updated");
            if (notifyId != null) {
                payload.set("notifyId", String.valueOf(notifyId));
            }
            String notifyJson = payload.toString();
            messageSender.sendToUserWithExtra(
                    userId,
                    MessageType.SYSTEM_NOTIFY,
                    TextMessage.newBuilder().setContent(notifyJson).build(),
                    0L,
                    userId,
                    0L,
                    TenantContextHolder.getTenantId(),
                    null,
                    null,
                    null,
                    null,
                    null,
                    notifyJson
            );
        }
    }

}
