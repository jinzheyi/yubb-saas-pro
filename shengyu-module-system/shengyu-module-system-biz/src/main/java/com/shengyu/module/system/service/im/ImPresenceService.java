package com.shengyu.module.system.service.im;

import com.shengyu.framework.websocket.core.session.NettySession;

import java.util.Collection;
import java.util.Map;

public interface ImPresenceService {

    ImPresenceSnapshot getUserPresence(Long userId);

    Map<Long, ImPresenceSnapshot> batchGetUserPresence(Collection<Long> userIds);

    void markSessionOnline(NettySession session);

    void markSessionOffline(NettySession session);

    void refreshSessionBizActive(NettySession session);
}
