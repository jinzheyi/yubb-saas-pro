package com.shengyu.module.platform.controller.platform.sensitiveword.vo;

import io.swagger.v3.oas.annotations.media.Schema;
import lombok.Data;

import jakarta.validation.constraints.NotEmpty;
import java.util.List;

@Schema(description = "管理后台 - 敏感词同步/取消同步 Request VO（批量）")
@Data
public class SensitiveWordSyncReqVO {

    @Schema(description = "敏感词编号列表", requiredMode = Schema.RequiredMode.REQUIRED)
    @NotEmpty(message = "请选择要操作的敏感词")
    private List<Long> ids;

}
