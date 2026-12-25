package com.shengyu.module.system.controller.app.im.vo.conversation;

import com.fasterxml.jackson.databind.annotation.JsonSerialize;
import com.fasterxml.jackson.databind.ser.std.ToStringSerializer;
import io.swagger.v3.oas.annotations.media.Schema;
import lombok.Data;

import java.util.List;

@Schema(description = "移动端 - IM 会话增量同步 Response")
@Data
public class AppImConversationSyncRespVO {

    @Schema(description = "下一次同步游标", requiredMode = Schema.RequiredMode.REQUIRED, example = "1000")
    @JsonSerialize(using = ToStringSerializer.class)
    private Long nextCursorVersion;

    @Schema(description = "是否还有更多", requiredMode = Schema.RequiredMode.REQUIRED, example = "false")
    private Boolean hasMore;

    @Schema(description = "会话变更列表", requiredMode = Schema.RequiredMode.REQUIRED)
    private List<AppImConversationSyncItemRespVO> items;

    @Schema(description = "租户业务库当前数据纪元（清库/换库/重置后变化）", example = "ep_1798015000000_a1b2c3d4")
    private String dataEpoch;

    @Schema(description = "服务端当前用户最大游标版本（用于检测游标回退/清库）", example = "1000")
    @JsonSerialize(using = ToStringSerializer.class)
    private Long serverMaxCursorVersion;

    @Schema(description = "是否需要客户端清空本地缓存并全量重建同步", example = "false")
    private Boolean needFullReset;

    @Schema(description = "触发全量重置的原因（EPOCH_MISMATCH / CURSOR_REGRESSION）", example = "EPOCH_MISMATCH")
    private String resetReason;
}
