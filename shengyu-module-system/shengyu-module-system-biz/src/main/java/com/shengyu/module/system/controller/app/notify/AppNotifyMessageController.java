package com.shengyu.module.system.controller.app.notify;

import com.shengyu.framework.common.enums.UserTypeEnum;
import com.shengyu.framework.common.pojo.CommonResult;
import com.shengyu.framework.common.pojo.PageResult;
import com.shengyu.framework.common.util.object.BeanUtils;
import com.shengyu.framework.datapermission.core.annotation.DataPermission;
import com.shengyu.module.system.controller.admin.notify.vo.message.NotifyMessageMyPageReqVO;
import com.shengyu.module.system.controller.admin.notify.vo.message.NotifyMessageRespVO;
import com.shengyu.module.system.dal.dataobject.notify.NotifyMessageDO;
import com.shengyu.module.system.service.im.ImBadgeService;
import com.shengyu.module.system.service.notify.NotifyMessageService;
import io.swagger.v3.oas.annotations.Operation;
import io.swagger.v3.oas.annotations.Parameter;
import io.swagger.v3.oas.annotations.tags.Tag;
import jakarta.annotation.Resource;
import jakarta.validation.Valid;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.validation.annotation.Validated;
import org.springframework.web.bind.annotation.*;

import java.util.List;

import static com.shengyu.framework.common.pojo.CommonResult.success;
import static com.shengyu.framework.security.core.util.SecurityFrameworkUtils.getLoginUserId;

/**
 * 移动端 - 我的站内通知 Controller（/app-api/system/notify-message/**）
 *
 * @author 圣钰科技
 */
@Tag(name = "移动端 - 站内通知")
@RestController
@RequestMapping("/system/notify-message")
@Validated
@DataPermission(enable = false)
public class AppNotifyMessageController {

    @Resource
    private NotifyMessageService notifyMessageService;

    @Autowired(required = false)
    private ImBadgeService imBadgeService;

    @GetMapping("/my-page")
    @Operation(summary = "获得我的站内通知分页")
    public CommonResult<PageResult<NotifyMessageRespVO>> getMyNotifyMessagePage(
            @Valid NotifyMessageMyPageReqVO pageVO) {
        PageResult<NotifyMessageDO> pageResult = notifyMessageService.getMyMyNotifyMessagePage(
                pageVO, getLoginUserId(), UserTypeEnum.ADMIN.getValue());
        return success(BeanUtils.toBean(pageResult, NotifyMessageRespVO.class));
    }

    @PutMapping("/update-read")
    @Operation(summary = "标记指定站内通知为已读")
    @Parameter(name = "ids", description = "站内信编号列表", required = true)
    public CommonResult<Boolean> updateNotifyMessageRead(@RequestParam("ids") List<Long> ids) {
        Long userId = getLoginUserId();
        notifyMessageService.updateNotifyMessageRead(ids, userId, UserTypeEnum.ADMIN.getValue());
        if (imBadgeService != null && userId != null) {
            imBadgeService.pushBadgeUpdate(userId);
        }
        return success(Boolean.TRUE);
    }

    @PutMapping("/update-all-read")
    @Operation(summary = "标记所有站内通知为已读")
    public CommonResult<Boolean> updateAllNotifyMessageRead() {
        Long userId = getLoginUserId();
        notifyMessageService.updateAllNotifyMessageRead(userId, UserTypeEnum.ADMIN.getValue());
        if (imBadgeService != null && userId != null) {
            imBadgeService.pushBadgeUpdate(userId);
        }
        return success(Boolean.TRUE);
    }

    @GetMapping("/unread-count")
    @Operation(summary = "获取当前用户未读站内通知数量")
    public CommonResult<Long> getUnreadNotifyMessageCount() {
        return success(notifyMessageService.getUnreadNotifyMessageCount(
                getLoginUserId(), UserTypeEnum.ADMIN.getValue()));
    }

}
