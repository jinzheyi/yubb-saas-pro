package com.shengyu.module.system.controller.admin.notice;

import cn.hutool.json.JSONUtil;
import com.shengyu.framework.common.pojo.CommonResult;
import com.shengyu.framework.common.pojo.PageResult;
import com.shengyu.framework.common.util.object.BeanUtils;
import com.shengyu.framework.tenant.core.context.TenantContextHolder;
import com.shengyu.framework.websocket.core.protocol.MessageType;
import com.shengyu.framework.websocket.core.protocol.TextMessage;
import com.shengyu.framework.websocket.core.sender.NettyMessageSender;
import com.shengyu.framework.websocket.core.session.NettySession;
import com.shengyu.framework.websocket.core.session.NettySessionManager;
import com.shengyu.module.system.controller.admin.notice.vo.NoticePageReqVO;
import com.shengyu.module.system.controller.admin.notice.vo.NoticeRespVO;
import com.shengyu.module.system.controller.admin.notice.vo.NoticeSaveReqVO;
import com.shengyu.module.system.dal.dataobject.notice.NoticeDO;
import com.shengyu.module.system.service.im.ImBadgeService;
import com.shengyu.module.system.service.notice.NoticeService;
import io.swagger.v3.oas.annotations.Operation;
import io.swagger.v3.oas.annotations.Parameter;
import io.swagger.v3.oas.annotations.tags.Tag;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.security.access.prepost.PreAuthorize;
import org.springframework.validation.annotation.Validated;
import org.springframework.web.bind.annotation.*;

import jakarta.annotation.Resource;
import jakarta.validation.Valid;

import static com.shengyu.framework.common.pojo.CommonResult.success;

@Tag(name = "管理后台 - 通知公告")
@RestController
@RequestMapping("/system/notice")
@Validated
public class NoticeController {

    @Resource
    private NoticeService noticeService;

    @Autowired(required = false)
    private NettySessionManager sessionManager;

    @Autowired(required = false)
    private NettyMessageSender messageSender;

    @Autowired(required = false)
    private ImBadgeService imBadgeService;

    @PostMapping("/create")
    @Operation(summary = "创建通知公告")
    @PreAuthorize("@ss.hasPermission('system:notice:create')")
    public CommonResult<Long> createNotice(@Valid @RequestBody NoticeSaveReqVO createReqVO) {
        Long noticeId = noticeService.createNotice(createReqVO);
        broadcastNoticeToImUsers(noticeId, createReqVO.getTitle());
        return success(noticeId);
    }

    @PutMapping("/update")
    @Operation(summary = "修改通知公告")
    @PreAuthorize("@ss.hasPermission('system:notice:update')")
    public CommonResult<Boolean> updateNotice(@Valid @RequestBody NoticeSaveReqVO updateReqVO) {
        noticeService.updateNotice(updateReqVO);
        broadcastNoticeToImUsers(updateReqVO.getId(), updateReqVO.getTitle());
        return success(true);
    }

    @DeleteMapping("/delete")
    @Operation(summary = "删除通知公告")
    @Parameter(name = "id", description = "编号", required = true, example = "1024")
    @PreAuthorize("@ss.hasPermission('system:notice:delete')")
    public CommonResult<Boolean> deleteNotice(@RequestParam("id") Long id) {
        noticeService.deleteNotice(id);
        broadcastNoticeToImUsers(id, null);
        return success(true);
    }

    @GetMapping("/page")
    @Operation(summary = "获取通知公告列表")
    @PreAuthorize("@ss.hasPermission('system:notice:query')")
    public CommonResult<PageResult<NoticeRespVO>> getNoticePage(@Validated NoticePageReqVO pageReqVO) {
        PageResult<NoticeDO> pageResult = noticeService.getNoticePage(pageReqVO);
        return success(BeanUtils.toBean(pageResult, NoticeRespVO.class));
    }

    @GetMapping("/get")
    @Operation(summary = "获得通知公告")
    @Parameter(name = "id", description = "编号", required = true, example = "1024")
    @PreAuthorize("@ss.hasPermission('system:notice:query')")
    public CommonResult<NoticeRespVO> getNotice(@RequestParam("id") Long id) {
        NoticeDO notice = noticeService.getNotice(id);
        return success(BeanUtils.toBean(notice, NoticeRespVO.class));
    }

    private void broadcastNoticeToImUsers(Long noticeId, String title) {
        if (sessionManager == null) {
            return;
        }
        Long tenantId = TenantContextHolder.getTenantId();
        if (tenantId == null) {
            return;
        }
        java.util.List<NettySession> sessions = sessionManager.getSessionsByTenantId(tenantId);
        if (sessions == null || sessions.isEmpty()) {
            return;
        }
        java.util.Set<Long> userIds = new java.util.LinkedHashSet<>();
        for (NettySession s : sessions) {
            if (s != null && s.getUserId() != null) {
                userIds.add(s.getUserId());
            }
        }
        String notifyJson = JSONUtil.createObj()
                .set("action", "workbench_notice_updated")
                .set("noticeId", noticeId != null ? String.valueOf(noticeId) : "")
                .set("title", title != null ? title : "")
                .toString();
        TextMessage wsBody = TextMessage.newBuilder().setContent(notifyJson).build();
        for (Long uid : userIds) {
            if (imBadgeService != null) {
                imBadgeService.pushBadgeUpdate(uid);
            }
            if (messageSender != null) {
                messageSender.sendToUserWithExtra(
                        uid,
                        MessageType.SYSTEM_NOTIFY,
                        wsBody,
                        0L,
                        uid,
                        0L,
                        tenantId,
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

}
