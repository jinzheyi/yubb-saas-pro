package com.shengyu.module.system.controller.app.workbench.vo;

import com.shengyu.module.system.api.workbench.dto.WorkbenchBpmSummaryDTO;
import com.shengyu.module.system.service.workbench.spi.WorkbenchAppItem;
import io.swagger.v3.oas.annotations.media.Schema;
import lombok.Data;

import java.time.LocalDateTime;
import java.util.Collections;
import java.util.List;

@Schema(description = "移动端 - 工作台首屏聚合响应 VO")
@Data
public class AppWorkbenchHomeRespVO {

    @Schema(description = "当前租户 ID")
    private Long tenantId;

    @Schema(description = "当前租户名称")
    private String tenantName;

    @Schema(description = "行动驾驶舱统计")
    private Summary summary = new Summary();

    @Schema(description = "最近企业公告（最多 3 条）")
    private List<NoticeBrief> recentNotices = Collections.emptyList();

    @Schema(description = "快捷发起审批流程列表（收藏优先 + 最近发起）")
    private List<WorkbenchBpmSummaryDTO.QuickProcessItem> quickProcesses = Collections.emptyList();

    @Schema(description = "用户自定义常用应用编码有序列表")
    private List<String> commonAppCodes = Collections.emptyList();

    @Schema(description = "工作台视图模式 (GRID / LIST)")
    private String layoutMode = "GRID";

    @Schema(description = "按分组聚合后的可见应用树")
    private List<AppGroup> groups = Collections.emptyList();

    @Schema(description = "配置版本号（用于端侧增量对比）")
    private Long configVersion;

    @Data
    public static class Summary {
        private long pendingApprovalCount;
        private long myApplicationCount;
        private long ccCount;
        private long draftCount;
        private long unreadNoticeCount;
        private long unreadNotifyCount;
    }

    @Data
    public static class NoticeBrief {
        private Long id;
        private String title;
        private Integer type;
        private boolean readFlag;
        private LocalDateTime createTime;
    }

    @Data
    public static class AppGroup {
        private String groupCode;
        private String groupName;
        private String groupNameEn;
        private List<WorkbenchAppItem> items = Collections.emptyList();
    }

}
