package com.shengyu.module.bpm.controller.admin.vo.dto;

import io.swagger.v3.oas.annotations.media.Schema;
import lombok.Data;

import jakarta.validation.constraints.NotEmpty;
import jakarta.validation.constraints.Size;
import java.util.List;

@Data
public class BatchExecuteTaskDTO {

    @Schema(description = "待处理任务 ID 列表（单次最多 50 条）")
    @NotEmpty(message = "请选择至少一条待办任务")
    @Size(max = 50, message = "单次批量审批最多支持 50 条任务")
    private List<Long> taskIds;

    @Schema(description = "批量动作: agree(同意) / reject(拒绝)")
    private String action = "agree";

    @Schema(description = "统一审批意见")
    private String opinion;
}
