package com.shengyu.module.system.api.workbench.dto;

import lombok.Data;

import java.util.Collections;
import java.util.List;

/**
 * 工作台 BPM 行动驾驶舱统计与快捷发起 DTO
 *
 * @author 圣钰科技
 */
@Data
public class WorkbenchBpmSummaryDTO {

    /** 待我审批数量（含角色/部门候选待办） */
    private long pendingApprovalCount;

    /** 我发起的数量 */
    private long myApplicationCount;

    /** 抄送我的数量 */
    private long ccCount;

    /** 草稿箱数量 */
    private long draftCount;

    /** 快捷发起流程列表（收藏优先 + 最近发起，最多 8 条） */
    private List<QuickProcessItem> quickProcesses = Collections.emptyList();

    @Data
    public static class QuickProcessItem {
        private Long processId;
        private String processKey;
        private String processName;
        private String processIcon;
        private String remark;
        private boolean favorite;
    }

}
