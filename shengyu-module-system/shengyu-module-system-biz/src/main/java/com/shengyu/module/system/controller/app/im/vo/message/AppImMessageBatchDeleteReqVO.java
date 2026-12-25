package com.shengyu.module.system.controller.app.im.vo.message;

import io.swagger.v3.oas.annotations.media.Schema;
import lombok.Data;

import jakarta.validation.constraints.NotEmpty;
import jakarta.validation.constraints.Size;
import java.util.List;

@Schema(description = "移动端 - IM 批量删除消息 Request VO")
@Data
public class AppImMessageBatchDeleteReqVO {

    @Schema(description = "消息ID列表", requiredMode = Schema.RequiredMode.REQUIRED)
    @NotEmpty(message = "消息ID列表不能为空")
    @Size(max = 50, message = "单次最多删除50条消息")
    private List<Long> ids;
}
