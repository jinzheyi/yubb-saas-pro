package com.shengyu.module.system.controller.app.workbench.vo;

import io.swagger.v3.oas.annotations.media.Schema;
import jakarta.validation.constraints.Size;
import lombok.Data;

import java.util.List;

@Schema(description = "移动端 - 工作台个人偏好保存 Request VO")
@Data
public class AppWorkbenchPrefSaveReqVO {

    @Schema(description = "自定义常用应用编码列表（最多 8 个）")
    @Size(max = 8, message = "常用应用最多配置 8 个")
    private List<String> commonAppCodes;

    @Schema(description = "视图模式 (GRID / LIST)")
    private String layoutMode;

    @Schema(description = "折叠的分组编码列表")
    private List<String> collapsedGroups;

}
