package com.shengyu.module.system.controller.app.notice;

import cn.hutool.core.collection.CollUtil;
import cn.hutool.core.text.CharSequenceUtil;
import com.baomidou.mybatisplus.extension.plugins.pagination.Page;
import com.shengyu.framework.common.enums.CommonStatusEnum;
import com.shengyu.framework.common.pojo.CommonResult;
import com.shengyu.framework.common.pojo.PageResult;
import com.shengyu.framework.datapermission.core.annotation.DataPermission;
import com.shengyu.framework.mybatis.core.query.LambdaQueryWrapperX;
import com.shengyu.framework.security.core.util.SecurityFrameworkUtils;
import com.shengyu.module.system.dal.dataobject.notice.NoticeDO;
import com.shengyu.module.system.dal.dataobject.notice.NoticeReadDO;
import com.shengyu.module.system.dal.mysql.notice.NoticeMapper;
import com.shengyu.module.system.dal.mysql.notice.NoticeReadMapper;
import com.shengyu.module.system.service.im.ImBadgeService;
import com.shengyu.module.system.service.workbench.WorkbenchService;
import io.swagger.v3.oas.annotations.Operation;
import io.swagger.v3.oas.annotations.Parameter;
import io.swagger.v3.oas.annotations.tags.Tag;
import jakarta.annotation.Resource;
import lombok.Data;
import lombok.extern.slf4j.Slf4j;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.dao.DuplicateKeyException;
import org.springframework.validation.annotation.Validated;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RequestParam;
import org.springframework.web.bind.annotation.RestController;

import java.time.LocalDateTime;
import java.util.Collections;
import java.util.List;
import java.util.Set;
import java.util.stream.Collectors;

import static com.shengyu.framework.common.pojo.CommonResult.success;

/**
 * 移动端 - 企业公告 Controller（/app-api/system/notice/**）
 *
 * @author 圣钰科技
 */
@Tag(name = "移动端 - 企业公告")
@RestController
@RequestMapping("/system/notice")
@Validated
@Slf4j
@DataPermission(enable = false)
public class AppNoticeController {

    @Resource
    private NoticeMapper noticeMapper;

    @Resource
    private NoticeReadMapper noticeReadMapper;

    @Resource
    private WorkbenchService workbenchService;

    @Autowired(required = false)
    private ImBadgeService imBadgeService;

    @GetMapping("/page")
    @Operation(summary = "分页获取企业公告列表（含已读标识）")
    public CommonResult<PageResult<AppNoticeRespVO>> getNoticePage(
            @RequestParam(value = "pageNo", defaultValue = "1") Integer pageNo,
            @RequestParam(value = "pageSize", defaultValue = "20") Integer pageSize,
            @RequestParam(value = "type", required = false) Integer type,
            @RequestParam(value = "title", required = false) String title,
            @RequestParam(value = "onlyUnread", required = false) Boolean onlyUnread) {
        Long userId = SecurityFrameworkUtils.getLoginUserId();
        LambdaQueryWrapperX<NoticeDO> wrapper = new LambdaQueryWrapperX<NoticeDO>()
                .eq(NoticeDO::getStatus, CommonStatusEnum.ENABLE.getStatus())
                .eqIfPresent(NoticeDO::getType, type)
                .likeIfPresent(NoticeDO::getTitle, CharSequenceUtil.trimToNull(title))
                .orderByDesc(NoticeDO::getCreateTime);

        Set<Long> readIds = safeLoadAllReadIds(userId);
        if (Boolean.TRUE.equals(onlyUnread) && !readIds.isEmpty()) {
            wrapper.notIn(NoticeDO::getId, readIds);
        }

        Page<NoticeDO> page = noticeMapper.selectPage(new Page<>(pageNo, pageSize), wrapper);
        List<AppNoticeRespVO> list = page.getRecords().stream().map(n -> {
            AppNoticeRespVO vo = new AppNoticeRespVO();
            vo.setId(n.getId());
            vo.setTitle(n.getTitle());
            vo.setType(n.getType());
            vo.setContent(n.getContent());
            vo.setReadFlag(readIds.contains(n.getId()));
            vo.setCreateTime(n.getCreateTime());
            return vo;
        }).collect(Collectors.toList());
        return success(new PageResult<>(list, page.getTotal()));
    }

    @GetMapping("/get")
    @Operation(summary = "获取企业公告详情并自动标记已读")
    @Parameter(name = "id", description = "公告 ID", required = true)
    public CommonResult<AppNoticeRespVO> getNoticeDetail(@RequestParam("id") Long id) {
        Long userId = SecurityFrameworkUtils.getLoginUserId();
        NoticeDO notice = noticeMapper.selectById(id);
        if (notice == null || !CommonStatusEnum.ENABLE.getStatus().equals(notice.getStatus())) {
            return success(null);
        }
        markReadIdempotently(id, userId);
        if (imBadgeService != null && userId != null) {
            imBadgeService.pushBadgeUpdate(userId);
        }

        AppNoticeRespVO vo = new AppNoticeRespVO();
        vo.setId(notice.getId());
        vo.setTitle(notice.getTitle());
        vo.setType(notice.getType());
        vo.setContent(notice.getContent());
        vo.setReadFlag(true);
        vo.setCreateTime(notice.getCreateTime());
        return success(vo);
    }

    @GetMapping("/unread-count")
    @Operation(summary = "获取未读企业公告数")
    public CommonResult<Long> getUnreadCount() {
        return success(workbenchService.countUnreadNotices(SecurityFrameworkUtils.getLoginUserId()));
    }

    private Set<Long> safeLoadAllReadIds(Long userId) {
        try {
            List<NoticeReadDO> reads = noticeReadMapper.selectListByUser(userId);
            if (CollUtil.isEmpty(reads)) {
                return Collections.emptySet();
            }
            return reads.stream().map(NoticeReadDO::getNoticeId).collect(Collectors.toSet());
        } catch (Exception e) {
            log.debug("[AppNoticeController] load read ids fallback: {}", e.getMessage());
            return Collections.emptySet();
        }
    }

    private void markReadIdempotently(Long noticeId, Long userId) {
        if (noticeId == null || userId == null) {
            return;
        }
        try {
            if (noticeReadMapper.selectByNoticeAndUser(noticeId, userId) != null) {
                return;
            }
            NoticeReadDO readDO = new NoticeReadDO();
            readDO.setNoticeId(noticeId);
            readDO.setUserId(userId);
            readDO.setReadTime(LocalDateTime.now());
            noticeReadMapper.insert(readDO);
        } catch (DuplicateKeyException ignored) {
            // 并发重复阅读幂等忽略
        } catch (Exception e) {
            log.debug("[AppNoticeController] markRead fallback: {}", e.getMessage());
        }
    }

    @Data
    public static class AppNoticeRespVO {
        private Long id;
        private String title;
        private Integer type;
        private String content;
        private boolean readFlag;
        private LocalDateTime createTime;
    }

}
