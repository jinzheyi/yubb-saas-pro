package com.shengyu.module.system.controller.app.im.vo.call;

import io.swagger.v3.oas.annotations.media.Schema;
import lombok.Data;

import jakarta.validation.constraints.NotBlank;

@Schema(description = "移动端 - 通话会话操作 Request VO")
@Data
public class AppCallSessionReqVO {

    @Schema(description = "通话会话ID", requiredMode = Schema.RequiredMode.REQUIRED, example = "abc123def456")
    @NotBlank(message = "通话会话ID不能为空")
    private String callSessionId;

    @Schema(description = "当前接听设备 ID（多端互斥接听）", example = "android-abc123")
    private String deviceId;
}
