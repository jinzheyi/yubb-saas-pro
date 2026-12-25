package com.shengyu.module.system.controller.app.im.vo.message;

import io.swagger.v3.oas.annotations.media.Schema;
import lombok.Data;

import jakarta.validation.constraints.NotEmpty;
import jakarta.validation.constraints.NotNull;
import java.util.List;

/**
 * 移动端 - IM 消息转发 Request VO
 * 
 * 企业级设计考量：
 * 1. 支持逐条转发和合并转发
 * 2. 权限校验：仅可转发自己可见的消息
 * 3. 隐私保护：转发显示原发送者，不暴露原会话成员
 */
@Schema(description = "移动端 - IM 消息转发 Request VO")
@Data
public class AppImMessageForwardReqVO {

    @Schema(description = "目标ChatID（单目标时必传，多目标时可传 targetChatIds）", example = "1")
    private Long targetChatId;

    @Schema(description = "多目标ChatID列表（支持一次转发到多个会话，最多20个）", example = "[1, 2]")
    private List<Long> targetChatIds;

    @Schema(description = "待转发的消息ID列表", requiredMode = Schema.RequiredMode.REQUIRED, example = "[100, 101]")
    @NotEmpty(message = "{validation.im.forward_message_ids.required}")
    private List<Long> messageIds;

    @Schema(description = "转发类型(1-逐条转发 2-合并转发)", requiredMode = Schema.RequiredMode.REQUIRED, example = "1")
    @NotNull(message = "{validation.im.forward_type.required}")
    private Integer forwardType;

    @Schema(description = "合并转发时的附加留言", example = "请看这些消息")
    private String comment;

}
