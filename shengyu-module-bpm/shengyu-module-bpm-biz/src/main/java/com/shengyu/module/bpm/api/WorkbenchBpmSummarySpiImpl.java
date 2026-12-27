package com.shengyu.module.bpm.api;

import cn.hutool.core.collection.CollUtil;
import cn.hutool.core.text.CharSequenceUtil;
import com.baomidou.mybatisplus.extension.plugins.pagination.Page;
import com.shengyu.framework.bpm.common.enums.TaskType;
import com.shengyu.framework.bpm.core.core.PageParam;
import com.shengyu.module.bpm.controller.admin.vo.dto.ListCategoryDTO;
import com.shengyu.module.bpm.controller.admin.vo.dto.ProcessTaskDTO;
import com.shengyu.module.bpm.controller.admin.vo.vo.BpmLaunchOverviewVO;
import com.shengyu.module.bpm.controller.admin.vo.vo.BpmProcessCategoryVO;
import com.shengyu.module.bpm.controller.admin.vo.vo.BpmProcessVO;
import com.shengyu.module.bpm.controller.admin.vo.vo.PendingApprovalTaskVO;
import com.shengyu.module.bpm.controller.admin.vo.vo.ProcessTaskVO;
import com.shengyu.module.bpm.service.IBpmLaunchFavoriteService;
import com.shengyu.module.bpm.service.IBpmProcessService;
import com.shengyu.module.bpm.service.IBpmProcessTaskService;
import com.shengyu.module.system.api.workbench.WorkbenchBpmSummarySpi;
import com.shengyu.module.system.api.workbench.dto.WorkbenchBpmSearchRespDTO;
import com.shengyu.module.system.api.workbench.dto.WorkbenchBpmSummaryDTO;
import jakarta.annotation.Resource;
import lombok.extern.slf4j.Slf4j;
import org.springframework.stereotype.Component;

import java.text.SimpleDateFormat;
import java.util.ArrayList;
import java.util.Collections;
import java.util.HashSet;
import java.util.LinkedHashMap;
import java.util.List;
import java.util.Map;
import java.util.Set;

/**
 * BPM 模块对工作台聚合 SPI 的实现（零循环依赖）
 *
 * @author 圣钰科技
 */
@Slf4j
@Component
public class WorkbenchBpmSummarySpiImpl implements WorkbenchBpmSummarySpi {

    private static final int MAX_QUICK_PROCESSES = 8;

    @Resource
    private IBpmProcessTaskService bpmProcessTaskService;
    @Resource
    private IBpmProcessService bpmProcessService;
    @Resource
    private IBpmLaunchFavoriteService bpmLaunchFavoriteService;

    @Override
    public long countPendingApproval(Long userId) {
        if (userId == null) {
            return 0L;
        }
        try {
            Long pending = bpmProcessTaskService.countPendingApproval(userId);
            return pending != null ? pending : 0L;
        } catch (Exception e) {
            log.warn("[WorkbenchBpmSummarySpi] countPendingApproval failed, userId={}", userId, e);
            return 0L;
        }
    }

    @Override
    public WorkbenchBpmSummaryDTO getUserWorkbenchSummary(Long userId) {
        WorkbenchBpmSummaryDTO dto = new WorkbenchBpmSummaryDTO();
        if (userId == null) {
            return dto;
        }
        dto.setPendingApprovalCount(countPendingApproval(userId));
        try {
            PageParam<ProcessTaskDTO> myAppParam = new PageParam<>();
            myAppParam.setPage(1L);
            myAppParam.setPageSize(1L);
            myAppParam.setData(new ProcessTaskDTO());
            Page<ProcessTaskVO> myAppPage = bpmProcessTaskService.pageMyApplication(myAppParam);
            dto.setMyApplicationCount(myAppPage != null ? myAppPage.getTotal() : 0L);
        } catch (Exception e) {
            log.warn("[WorkbenchBpmSummarySpi] pageMyApplication count failed, userId={}", userId, e);
        }
        try {
            PageParam<ProcessTaskDTO> draftParam = new PageParam<>();
            draftParam.setPage(1L);
            draftParam.setPageSize(1L);
            ProcessTaskDTO draftFilter = new ProcessTaskDTO();
            draftFilter.setInstanceState(-1);
            draftParam.setData(draftFilter);
            Page<ProcessTaskVO> draftPage = bpmProcessTaskService.pageMyApplication(draftParam);
            dto.setDraftCount(draftPage != null ? draftPage.getTotal() : 0L);
        } catch (Exception e) {
            log.warn("[WorkbenchBpmSummarySpi] draft count failed, userId={}", userId, e);
        }
        try {
            PageParam<ProcessTaskDTO> ccParam = new PageParam<>();
            ccParam.setPage(1L);
            ccParam.setPageSize(1L);
            ccParam.setData(new ProcessTaskDTO());
            Page<ProcessTaskVO> ccPage = bpmProcessTaskService.pageMyReceived(ccParam, TaskType.cc.getValue());
            dto.setCcCount(ccPage != null ? ccPage.getTotal() : 0L);
        } catch (Exception e) {
            log.warn("[WorkbenchBpmSummarySpi] cc count failed, userId={}", userId, e);
        }
        dto.setQuickProcesses(resolveQuickProcesses(userId));
        return dto;
    }

    @Override
    public WorkbenchBpmSearchRespDTO searchForWorkbench(Long userId, String keyword, int limit) {
        WorkbenchBpmSearchRespDTO resp = new WorkbenchBpmSearchRespDTO();
        if (userId == null || CharSequenceUtil.isBlank(keyword)) {
            return resp;
        }
        String kw = keyword.trim().toLowerCase();
        int max = Math.max(1, Math.min(limit, 20));

        // 1. 搜索可发起的流程模板
        try {
            Map<Long, BpmProcessVO> allLaunchable = loadLaunchableProcessMap();
            BpmLaunchOverviewVO overview = safeGetOverview(userId);
            Set<Long> favIds = overview != null && CollUtil.isNotEmpty(overview.getFavoriteProcessIds())
                    ? new HashSet<>(overview.getFavoriteProcessIds()) : Collections.emptySet();
            List<WorkbenchBpmSummaryDTO.QuickProcessItem> matchedProcs = new ArrayList<>();
            for (BpmProcessVO proc : allLaunchable.values()) {
                if (matchedProcs.size() >= max) {
                    break;
                }
                String name = CharSequenceUtil.blankToDefault(proc.getProcessName(), "").toLowerCase();
                String remark = CharSequenceUtil.blankToDefault(proc.getRemark(), "").toLowerCase();
                if (name.contains(kw) || remark.contains(kw)) {
                    matchedProcs.add(toQuickItem(proc, favIds.contains(proc.getProcessId())));
                }
            }
            resp.setProcesses(matchedProcs);
        } catch (Exception e) {
            log.warn("[WorkbenchBpmSummarySpi] search launchable processes failed, userId={}", userId, e);
        }

        // 2. 搜索我的待办与我发起的审批单
        List<WorkbenchBpmSearchRespDTO.TaskHit> hits = new ArrayList<>();
        Set<Long> seenInstances = new HashSet<>();
        SimpleDateFormat sdf = new SimpleDateFormat("yyyy-MM-dd HH:mm");
        try {
            PageParam<ProcessTaskDTO> pendingParam = new PageParam<>();
            pendingParam.setPage(1L);
            pendingParam.setPageSize((long) max);
            ProcessTaskDTO filter = new ProcessTaskDTO();
            filter.setProcessName(keyword.trim());
            pendingParam.setData(filter);
            Page<PendingApprovalTaskVO> pendingPage = bpmProcessTaskService.pagePendingApproval(pendingParam);
            if (pendingPage != null && CollUtil.isNotEmpty(pendingPage.getRecords())) {
                for (PendingApprovalTaskVO row : pendingPage.getRecords()) {
                    if (hits.size() >= max) break;
                    if (row.getInstanceId() != null && seenInstances.add(row.getInstanceId())) {
                        WorkbenchBpmSearchRespDTO.TaskHit hit = new WorkbenchBpmSearchRespDTO.TaskHit();
                        hit.setInstanceId(row.getInstanceId());
                        hit.setTaskId(row.getTaskId());
                        hit.setProcessName(row.getProcessName());
                        hit.setTitle(row.getTitle());
                        hit.setInstanceState(row.getInstanceState());
                        hit.setApplicantName(row.getLaunchBy());
                        hit.setTaskName(row.getTaskName());
                        hit.setUrgent(row.getUrgent());
                        if (row.getLaunchTime() != null) {
                            hit.setCreateTime(sdf.format(row.getLaunchTime()));
                        } else if (row.getCreateTime() != null) {
                            hit.setCreateTime(sdf.format(row.getCreateTime()));
                        }
                        hits.add(hit);
                    }
                }
            }
        } catch (Exception e) {
            log.warn("[WorkbenchBpmSummarySpi] search pending tasks failed, userId={}", userId, e);
        }

        if (hits.size() < max) {
            try {
                PageParam<ProcessTaskDTO> myParam = new PageParam<>();
                myParam.setPage(1L);
                myParam.setPageSize((long) (max - hits.size()));
                ProcessTaskDTO filter = new ProcessTaskDTO();
                filter.setProcessName(keyword.trim());
                myParam.setData(filter);
                Page<ProcessTaskVO> myPage = bpmProcessTaskService.pageMyApplication(myParam);
                if (myPage != null && CollUtil.isNotEmpty(myPage.getRecords())) {
                    for (ProcessTaskVO row : myPage.getRecords()) {
                        if (hits.size() >= max) break;
                        if (row.getInstanceId() != null && seenInstances.add(row.getInstanceId())) {
                            WorkbenchBpmSearchRespDTO.TaskHit hit = new WorkbenchBpmSearchRespDTO.TaskHit();
                            hit.setInstanceId(row.getInstanceId());
                            if (CollUtil.isNotEmpty(row.getTaskId())) {
                                hit.setTaskId(row.getTaskId().get(0));
                            }
                            hit.setProcessName(row.getProcessName());
                            hit.setTitle(row.getTitle());
                            hit.setInstanceState(row.getInstanceState());
                            hit.setApplicantName(row.getCreateBy());
                            hit.setTaskName(row.getCurrentNodeName());
                            hit.setUrgent(row.getUrgent());
                            if (row.getCreateTime() != null) {
                                hit.setCreateTime(sdf.format(row.getCreateTime()));
                            }
                            hits.add(hit);
                        }
                    }
                }
            } catch (Exception e) {
                log.warn("[WorkbenchBpmSummarySpi] search my applications failed, userId={}", userId, e);
            }
        }
        resp.setTasks(hits);
        return resp;
    }

    private List<WorkbenchBpmSummaryDTO.QuickProcessItem> resolveQuickProcesses(Long userId) {
        try {
            Map<Long, BpmProcessVO> allLaunchable = loadLaunchableProcessMap();
            if (allLaunchable.isEmpty()) {
                return Collections.emptyList();
            }
            BpmLaunchOverviewVO overview = safeGetOverview(userId);
            List<WorkbenchBpmSummaryDTO.QuickProcessItem> result = new ArrayList<>();
            Set<Long> seen = new HashSet<>();

            if (overview != null && CollUtil.isNotEmpty(overview.getFavoriteProcessIds())) {
                for (Long pid : overview.getFavoriteProcessIds()) {
                    if (result.size() >= MAX_QUICK_PROCESSES) break;
                    BpmProcessVO proc = allLaunchable.get(pid);
                    if (proc != null && seen.add(pid)) {
                        result.add(toQuickItem(proc, true));
                    }
                }
            }
            if (overview != null && CollUtil.isNotEmpty(overview.getRecentProcessIds())) {
                for (Long pid : overview.getRecentProcessIds()) {
                    if (result.size() >= MAX_QUICK_PROCESSES) break;
                    BpmProcessVO proc = allLaunchable.get(pid);
                    if (proc != null && seen.add(pid)) {
                        result.add(toQuickItem(proc, false));
                    }
                }
            }
            return result;
        } catch (Exception e) {
            log.warn("[WorkbenchBpmSummarySpi] resolveQuickProcesses failed, userId={}", userId, e);
            return Collections.emptyList();
        }
    }

    private Map<Long, BpmProcessVO> loadLaunchableProcessMap() {
        List<BpmProcessCategoryVO> categories = bpmProcessService.listLaunch(new ListCategoryDTO());
        if (CollUtil.isEmpty(categories)) {
            return Collections.emptyMap();
        }
        Map<Long, BpmProcessVO> map = new LinkedHashMap<>();
        for (BpmProcessCategoryVO cat : categories) {
            if (CollUtil.isEmpty(cat.getProcessList())) continue;
            for (BpmProcessVO proc : cat.getProcessList()) {
                if (proc != null && proc.getProcessId() != null
                        && !java.util.Objects.equals(2, proc.getUseScope())) {
                    map.putIfAbsent(proc.getProcessId(), proc);
                }
            }
        }
        return map;
    }

    private BpmLaunchOverviewVO safeGetOverview(Long userId) {
        try {
            return bpmLaunchFavoriteService.getOverview(userId);
        } catch (Exception e) {
            return null;
        }
    }

    private WorkbenchBpmSummaryDTO.QuickProcessItem toQuickItem(BpmProcessVO proc, boolean favorite) {
        WorkbenchBpmSummaryDTO.QuickProcessItem item = new WorkbenchBpmSummaryDTO.QuickProcessItem();
        item.setProcessId(proc.getProcessId());
        item.setProcessKey(proc.getProcessKey());
        item.setProcessName(proc.getProcessName());
        item.setProcessIcon(proc.getProcessIcon());
        item.setRemark(proc.getRemark());
        item.setFavorite(favorite);
        return item;
    }

}
