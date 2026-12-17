package com.shengyu.module.bpm.controller.admin.vo.vo;

import io.swagger.v3.oas.annotations.media.Schema;
import lombok.Data;

import java.util.ArrayList;
import java.util.List;
import java.util.Map;

@Data
public class BatchExecuteResultVO {

    @Schema(description = "成功处理数量")
    private int successCount;

    @Schema(description = "跳过或失败数量")
    private int skippedCount;

    @Schema(description = "跳过或失败明细（含 taskId、taskName、reason）")
    private List<Map<String, Object>> skippedDetails = new ArrayList<>();
}
