package com.shengyu.module.bpm.controller.admin.vo.vo.formtemplate;

import io.swagger.v3.oas.annotations.media.Schema;
import java.util.ArrayList;
import java.util.List;
import lombok.Getter;
import lombok.Setter;

/**
 * 流程表单模板引用情况
 */
@Getter
@Setter
public class FormTemplateUsageVO {

    @Schema(description = "表单模板ID")
    private Long templateId;

    @Schema(description = "被引用总次数")
    private Integer count = 0;

    @Schema(description = "当前版本引用次数（含启用与停用，不含历史版本）")
    private Integer activeCount = 0;

    @Schema(description = "历史归档版本引用次数")
    private Integer historyCount = 0;

    @Schema(description = "引用位置列表")
    private List<Reference> references = new ArrayList<>();

    @Getter
    @Setter
    public static class Reference {

        @Schema(description = "流程ID")
        private Long processId;

        @Schema(description = "流程名称")
        private String processName;

        @Schema(description = "流程标识")
        private String processKey;

        @Schema(description = "流程版本")
        private Integer processVersion;

        @Schema(description = "流程状态：0-停用 1-启用 2-历史版本")
        private Integer processState;

        @Schema(description = "是否历史版本")
        private Boolean isHistory;

        @Schema(description = "引用位置描述，如：主表单 / 节点「审批人」附加子表单")
        private String location;
    }
}
