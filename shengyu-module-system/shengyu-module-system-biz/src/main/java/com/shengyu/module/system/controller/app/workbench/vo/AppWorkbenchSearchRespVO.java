package com.shengyu.module.system.controller.app.workbench.vo;

import com.shengyu.module.system.api.workbench.dto.WorkbenchBpmSearchRespDTO;
import com.shengyu.module.system.api.workbench.dto.WorkbenchBpmSummaryDTO;
import com.shengyu.module.system.service.workbench.spi.WorkbenchAppItem;
import io.swagger.v3.oas.annotations.media.Schema;
import lombok.Data;

import java.util.Collections;
import java.util.List;

@Schema(description = "移动端 - 工作台聚合搜索 Response VO")
@Data
public class AppWorkbenchSearchRespVO {

    @Schema(description = "匹配的工作台应用")
    private List<WorkbenchAppItem> apps = Collections.emptyList();

    @Schema(description = "匹配的可发起审批流程")
    private List<WorkbenchBpmSummaryDTO.QuickProcessItem> processes = Collections.emptyList();

    @Schema(description = "匹配的我的审批单据")
    private List<WorkbenchBpmSearchRespDTO.TaskHit> tasks = Collections.emptyList();

    @Schema(description = "匹配的企业公告")
    private List<AppWorkbenchHomeRespVO.NoticeBrief> notices = Collections.emptyList();

}
