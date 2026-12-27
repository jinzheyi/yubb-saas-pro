package com.shengyu.module.system.api.workbench.dto;

import lombok.Data;

import java.util.Collections;
import java.util.List;

/**
 * 工作台聚合搜索 - BPM 流程与单据结果 DTO
 *
 * @author 圣钰科技
 */
@Data
public class WorkbenchBpmSearchRespDTO {

    /** 匹配的可发起流程模板 */
    private List<WorkbenchBpmSummaryDTO.QuickProcessItem> processes = Collections.emptyList();

    /** 匹配的我的待办/发起审批单 */
    private List<TaskHit> tasks = Collections.emptyList();

    @Data
    public static class TaskHit {
        private Long instanceId;
        private Long taskId;
        private String processName;
        private String title;
        private Integer instanceState;
        private String applicantName;
        private String taskName;
        private String createTime;
        private Boolean urgent;
    }

}
