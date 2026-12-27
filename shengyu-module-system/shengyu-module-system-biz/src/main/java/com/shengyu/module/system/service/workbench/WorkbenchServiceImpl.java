package com.shengyu.module.system.service.workbench;

import cn.hutool.core.collection.CollUtil;
import cn.hutool.core.text.CharSequenceUtil;
import cn.hutool.json.JSONUtil;
import com.shengyu.framework.common.enums.CommonStatusEnum;
import com.shengyu.framework.common.enums.UserTypeEnum;
import com.shengyu.framework.mybatis.core.query.LambdaQueryWrapperX;
import com.shengyu.framework.security.core.service.SecurityFrameworkService;
import com.shengyu.framework.tenant.core.context.TenantContextHolder;
import com.shengyu.module.system.api.workbench.WorkbenchBpmSummarySpi;
import com.shengyu.module.system.api.workbench.dto.WorkbenchBpmSearchRespDTO;
import com.shengyu.module.system.api.workbench.dto.WorkbenchBpmSummaryDTO;
import com.shengyu.module.system.controller.app.workbench.vo.AppWorkbenchHomeRespVO;
import com.shengyu.module.system.controller.app.workbench.vo.AppWorkbenchPrefSaveReqVO;
import com.shengyu.module.system.controller.app.workbench.vo.AppWorkbenchSearchRespVO;
import com.shengyu.module.system.dal.dataobject.notice.NoticeDO;
import com.shengyu.module.system.dal.dataobject.notice.NoticeReadDO;
import com.shengyu.module.platform.api.tenant.TenantApi;
import com.shengyu.module.platform.api.tenant.dto.tenant.TenantRespDTO;
import com.shengyu.module.system.dal.dataobject.workbench.WorkbenchUserPrefDO;
import com.shengyu.module.system.dal.mysql.notice.NoticeMapper;
import com.shengyu.module.system.dal.mysql.notice.NoticeReadMapper;
import com.shengyu.module.system.dal.mysql.notify.NotifyMessageMapper;
import com.shengyu.module.system.dal.mysql.workbench.WorkbenchUserPrefMapper;
import com.shengyu.module.system.service.workbench.spi.WorkbenchAppItem;
import com.shengyu.module.system.service.workbench.spi.WorkbenchAppProvider;
import com.shengyu.module.system.service.workbench.spi.WorkbenchContext;
import jakarta.annotation.Resource;
import lombok.extern.slf4j.Slf4j;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.stereotype.Service;

import java.util.ArrayList;
import java.util.Arrays;
import java.util.Collections;
import java.util.Comparator;
import java.util.HashMap;
import java.util.HashSet;
import java.util.LinkedHashMap;
import java.util.List;
import java.util.Map;
import java.util.Set;
import java.util.stream.Collectors;

/**
 * 移动端工作台聚合 Service 实现类
 *
 * @author 圣钰科技
 */
@Slf4j
@Service
public class WorkbenchServiceImpl implements WorkbenchService {

    private static final List<String> DEFAULT_COMMON_APP_CODES = Arrays.asList(
            "bpm_center", "bpm_launch", "enterprise_notice", "enterprise_files", "instant_meeting"
    );

    @Resource
    private List<WorkbenchAppProvider> appProviders;

    @Resource
    private WorkbenchUserPrefMapper userPrefMapper;

    @Resource
    private NoticeMapper noticeMapper;

    @Resource
    private NoticeReadMapper noticeReadMapper;

    @Resource
    private NotifyMessageMapper notifyMessageMapper;

    @Resource
    private TenantApi tenantApi;

    @Resource(name = "ss")
    private SecurityFrameworkService securityFrameworkService;

    @Autowired(required = false)
    private WorkbenchBpmSummarySpi workbenchBpmSummarySpi;

    @Override
    public AppWorkbenchHomeRespVO getHome(Long userId) {
        Long tenantId = TenantContextHolder.getTenantId();
        AppWorkbenchHomeRespVO resp = new AppWorkbenchHomeRespVO();
        resp.setTenantId(tenantId);
        resp.setTenantName(resolveTenantName(tenantId));

        // 1. BPM 统计与快捷发起
        WorkbenchBpmSummaryDTO bpmSummary = workbenchBpmSummarySpi != null
                ? workbenchBpmSummarySpi.getUserWorkbenchSummary(userId)
                : new WorkbenchBpmSummaryDTO();

        // 2. 公告与站内信未读统计
        long unreadNoticeCount = countUnreadNotices(userId);
        Long unreadNotifyRaw = notifyMessageMapper.selectUnreadCountByUserIdAndUserType(
                userId, UserTypeEnum.ADMIN.getValue());
        long unreadNotifyCount = unreadNotifyRaw != null ? unreadNotifyRaw : 0L;

        AppWorkbenchHomeRespVO.Summary summary = new AppWorkbenchHomeRespVO.Summary();
        summary.setPendingApprovalCount(bpmSummary.getPendingApprovalCount());
        summary.setMyApplicationCount(bpmSummary.getMyApplicationCount());
        summary.setCcCount(bpmSummary.getCcCount());
        summary.setDraftCount(bpmSummary.getDraftCount());
        summary.setUnreadNoticeCount(unreadNoticeCount);
        summary.setUnreadNotifyCount(unreadNotifyCount);
        resp.setSummary(summary);
        resp.setQuickProcesses(bpmSummary.getQuickProcesses());

        // 3. 最近 3 条企业公告
        resp.setRecentNotices(loadRecentNotices(userId, 3));

        // 4. 聚合全部可见应用（经策略链按 Order 排序 + 插件授权零运维联动）
        Map<String, Long> badges = new HashMap<>();
        badges.put("workbenchBpmPending", bpmSummary.getPendingApprovalCount());
        badges.put("workbenchNoticeUnread", unreadNoticeCount);
        badges.put("workbenchNotifyUnread", unreadNotifyCount);

        WorkbenchContext ctx = WorkbenchContext.builder()
                .tenantId(tenantId)
                .userId(userId)
                .tenantAdmin(isTenantAdmin())
                .badgeCounts(badges)
                .build();

        List<WorkbenchAppItem> allApps = aggregateApps(ctx);
        resp.setGroups(groupApps(allApps));

        // 5. 读取用户个性化常用偏好（自动过滤不可见编码）
        Set<String> visibleCodes = allApps.stream()
                .map(WorkbenchAppItem::getAppCode)
                .collect(Collectors.toSet());
        WorkbenchUserPrefDO pref = safeLoadUserPref(userId);
        List<String> commonCodes;
        if (pref == null || pref.getCommonAppCodes() == null) {
            commonCodes = DEFAULT_COMMON_APP_CODES.stream()
                    .filter(visibleCodes::contains)
                    .collect(Collectors.toList());
        } else {
            commonCodes = parseJsonStringList(pref.getCommonAppCodes()).stream()
                    .filter(visibleCodes::contains)
                    .distinct()
                    .limit(8)
                    .collect(Collectors.toList());
        }
        resp.setCommonAppCodes(commonCodes);
        resp.setLayoutMode(pref != null && CharSequenceUtil.isNotBlank(pref.getLayoutMode())
                ? pref.getLayoutMode() : "GRID");
        resp.setConfigVersion(System.currentTimeMillis());
        return resp;
    }

    @Override
    public void savePreference(Long userId, AppWorkbenchPrefSaveReqVO reqVO) {
        WorkbenchUserPrefDO existing = userPrefMapper.selectByUserId(userId);
        String commonJson = reqVO.getCommonAppCodes() != null
                ? JSONUtil.toJsonStr(reqVO.getCommonAppCodes().stream().distinct().limit(8).collect(Collectors.toList()))
                : null;
        String collapsedJson = reqVO.getCollapsedGroups() != null
                ? JSONUtil.toJsonStr(reqVO.getCollapsedGroups())
                : null;
        String layoutMode = CharSequenceUtil.blankToDefault(reqVO.getLayoutMode(), "GRID");

        if (existing == null) {
            WorkbenchUserPrefDO record = new WorkbenchUserPrefDO();
            record.setUserId(userId);
            record.setCommonAppCodes(commonJson);
            record.setLayoutMode(layoutMode);
            record.setCollapsedGroups(collapsedJson);
            userPrefMapper.insert(record);
        } else {
            WorkbenchUserPrefDO update = new WorkbenchUserPrefDO();
            update.setId(existing.getId());
            if (commonJson != null) {
                update.setCommonAppCodes(commonJson);
            }
            update.setLayoutMode(layoutMode);
            if (collapsedJson != null) {
                update.setCollapsedGroups(collapsedJson);
            }
            userPrefMapper.updateById(update);
        }
    }

    @Override
    public AppWorkbenchSearchRespVO search(Long userId, String keyword) {
        AppWorkbenchSearchRespVO resp = new AppWorkbenchSearchRespVO();
        if (CharSequenceUtil.isBlank(keyword)) {
            return resp;
        }
        String kw = keyword.trim().toLowerCase();
        Long tenantId = TenantContextHolder.getTenantId();

        // 1. 搜索工作台可见应用
        WorkbenchContext ctx = WorkbenchContext.builder()
                .tenantId(tenantId)
                .userId(userId)
                .tenantAdmin(isTenantAdmin())
                .badgeCounts(Collections.emptyMap())
                .build();
        List<WorkbenchAppItem> matchedApps = aggregateApps(ctx).stream()
                .filter(app -> containsIgnoreCase(app.getName(), kw)
                        || containsIgnoreCase(app.getNameEn(), kw)
                        || containsIgnoreCase(app.getDescription(), kw))
                .limit(10)
                .collect(Collectors.toList());
        resp.setApps(matchedApps);

        // 2. 搜索 BPM 流程模板与我的单据
        if (workbenchBpmSummarySpi != null) {
            WorkbenchBpmSearchRespDTO bpmSearch = workbenchBpmSummarySpi.searchForWorkbench(userId, keyword.trim(), 10);
            resp.setProcesses(bpmSearch.getProcesses());
            resp.setTasks(bpmSearch.getTasks());
        }

        // 3. 搜索企业公告
        List<NoticeDO> notices = noticeMapper.selectList(new LambdaQueryWrapperX<NoticeDO>()
                .eq(NoticeDO::getStatus, CommonStatusEnum.ENABLE.getStatus())
                .like(NoticeDO::getTitle, keyword.trim())
                .orderByDesc(NoticeDO::getCreateTime)
                .last("LIMIT 10"));
        resp.setNotices(toNoticeBriefList(notices, userId));
        return resp;
    }

    @Override
    public long countUnreadNotices(Long userId) {
        try {
            List<NoticeDO> activeNotices = noticeMapper.selectList(new LambdaQueryWrapperX<NoticeDO>()
                    .select(NoticeDO::getId)
                    .eq(NoticeDO::getStatus, CommonStatusEnum.ENABLE.getStatus()));
            if (CollUtil.isEmpty(activeNotices)) {
                return 0L;
            }
            Set<Long> readIds = safeLoadReadNoticeIds(userId,
                    activeNotices.stream().map(NoticeDO::getId).collect(Collectors.toList()));
            return activeNotices.stream().filter(n -> !readIds.contains(n.getId())).count();
        } catch (Exception e) {
            log.warn("[WorkbenchService] countUnreadNotices failed, userId={}", userId, e);
            return 0L;
        }
    }

    private List<AppWorkbenchHomeRespVO.NoticeBrief> loadRecentNotices(Long userId, int limit) {
        List<NoticeDO> notices = noticeMapper.selectList(new LambdaQueryWrapperX<NoticeDO>()
                .eq(NoticeDO::getStatus, CommonStatusEnum.ENABLE.getStatus())
                .orderByDesc(NoticeDO::getCreateTime)
                .last("LIMIT " + limit));
        return toNoticeBriefList(notices, userId);
    }

    private List<AppWorkbenchHomeRespVO.NoticeBrief> toNoticeBriefList(List<NoticeDO> notices, Long userId) {
        if (CollUtil.isEmpty(notices)) {
            return Collections.emptyList();
        }
        Set<Long> readIds = safeLoadReadNoticeIds(userId,
                notices.stream().map(NoticeDO::getId).collect(Collectors.toList()));
        List<AppWorkbenchHomeRespVO.NoticeBrief> result = new ArrayList<>(notices.size());
        for (NoticeDO n : notices) {
            AppWorkbenchHomeRespVO.NoticeBrief brief = new AppWorkbenchHomeRespVO.NoticeBrief();
            brief.setId(n.getId());
            brief.setTitle(n.getTitle());
            brief.setType(n.getType());
            brief.setReadFlag(readIds.contains(n.getId()));
            brief.setCreateTime(n.getCreateTime());
            result.add(brief);
        }
        return result;
    }

    private Set<Long> safeLoadReadNoticeIds(Long userId, List<Long> noticeIds) {
        try {
            List<NoticeReadDO> reads = noticeReadMapper.selectListByUserAndNoticeIds(userId, noticeIds);
            return reads.stream().map(NoticeReadDO::getNoticeId).collect(Collectors.toSet());
        } catch (Exception e) {
            // 若数据库尚未执行 Stage 1 增量建表脚本，降级返回空集避免首屏报错
            log.debug("[WorkbenchService] selectListByUserAndNoticeIds fallback: {}", e.getMessage());
            return Collections.emptySet();
        }
    }

    private WorkbenchUserPrefDO safeLoadUserPref(Long userId) {
        try {
            return userPrefMapper.selectByUserId(userId);
        } catch (Exception e) {
            log.debug("[WorkbenchService] selectByUserId fallback: {}", e.getMessage());
            return null;
        }
    }

    private List<WorkbenchAppItem> aggregateApps(WorkbenchContext ctx) {
        if (CollUtil.isEmpty(appProviders)) {
            return Collections.emptyList();
        }
        List<WorkbenchAppProvider> sorted = appProviders.stream()
                .sorted(Comparator.comparingInt(WorkbenchAppProvider::getOrder))
                .collect(Collectors.toList());
        List<WorkbenchAppItem> result = new ArrayList<>();
        Set<String> seenCodes = new HashSet<>();
        for (WorkbenchAppProvider provider : sorted) {
            List<WorkbenchAppItem> items = provider.loadVisibleApps(ctx);
            if (CollUtil.isEmpty(items)) continue;
            for (WorkbenchAppItem item : items) {
                if (item != null && CharSequenceUtil.isNotBlank(item.getAppCode())
                        && seenCodes.add(item.getAppCode())) {
                    result.add(item);
                }
            }
        }
        return result;
    }

    private List<AppWorkbenchHomeRespVO.AppGroup> groupApps(List<WorkbenchAppItem> apps) {
        if (CollUtil.isEmpty(apps)) {
            return Collections.emptyList();
        }
        Map<String, AppWorkbenchHomeRespVO.AppGroup> groupMap = new LinkedHashMap<>();
        for (WorkbenchAppItem app : apps) {
            String code = CharSequenceUtil.blankToDefault(app.getGroupCode(), "default");
            AppWorkbenchHomeRespVO.AppGroup group = groupMap.computeIfAbsent(code, k -> {
                AppWorkbenchHomeRespVO.AppGroup g = new AppWorkbenchHomeRespVO.AppGroup();
                g.setGroupCode(code);
                g.setGroupName(CharSequenceUtil.blankToDefault(app.getGroupName(), "办公协同"));
                g.setGroupNameEn(CharSequenceUtil.blankToDefault(app.getGroupNameEn(), "Workspace"));
                g.setItems(new ArrayList<>());
                return g;
            });
            group.getItems().add(app);
        }
        for (AppWorkbenchHomeRespVO.AppGroup g : groupMap.values()) {
            g.getItems().sort(Comparator.comparingInt(WorkbenchAppItem::getSort));
        }
        return new ArrayList<>(groupMap.values());
    }

    private String resolveTenantName(Long tenantId) {
        if (tenantId == null) {
            return "";
        }
        try {
            TenantRespDTO tenant = tenantApi.getTenant(tenantId);
            return tenant != null ? CharSequenceUtil.blankToDefault(tenant.getName(), "") : "";
        } catch (Exception e) {
            return "";
        }
    }

    private boolean isTenantAdmin() {
        try {
            return securityFrameworkService != null && securityFrameworkService.hasPermission("system:tenant:update");
        } catch (Exception e) {
            return false;
        }
    }

    private List<String> parseJsonStringList(String json) {
        if (CharSequenceUtil.isBlank(json)) {
            return Collections.emptyList();
        }
        try {
            return JSONUtil.toList(json, String.class);
        } catch (Exception e) {
            return Collections.emptyList();
        }
    }

    private boolean containsIgnoreCase(String text, String lowerKeyword) {
        return text != null && text.toLowerCase().contains(lowerKeyword);
    }

}
