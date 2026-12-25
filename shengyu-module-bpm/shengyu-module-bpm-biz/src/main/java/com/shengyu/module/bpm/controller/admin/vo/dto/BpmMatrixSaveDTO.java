package com.shengyu.module.bpm.controller.admin.vo.dto;

import io.swagger.v3.oas.annotations.media.Schema;
import lombok.Data;

import jakarta.validation.constraints.NotBlank;
import java.util.List;
import java.util.Map;

@Data
public class BpmMatrixSaveDTO {

    private Long id;

    @Schema(description = "矩阵唯一编码")
    @NotBlank(message = "矩阵编码不能为空")
    private String matrixCode;

    @Schema(description = "矩阵名称")
    @NotBlank(message = "矩阵名称不能为空")
    private String matrixName;

    @Schema(description = "状态：0 启用，1 停用")
    private Integer status;

    @Schema(description = "维度字段列表")
    private List<String> dimensions;

    @Schema(description = "输出结果列定义列表")
    private List<Map<String, Object>> outputs;

    @Schema(description = "备注")
    private String remark;

    @Schema(description = "本次变更说明（写入版本快照）")
    private String changeSummary;

    @Schema(description = "规则行列表")
    private List<MatrixRowItem> rows;

    @Data
    public static class MatrixRowItem {
        private Long id;
        private Integer priority;
        private Map<String, Object> conditions;
        private List<String> actorIds;
        private Map<String, List<String>> outputs;
    }
}
