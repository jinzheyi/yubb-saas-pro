package com.shengyu.module.bpm.controller.admin.vo.vo;

import com.shengyu.framework.bpm.core.core.BpmCreator;
import io.swagger.v3.oas.annotations.media.Schema;
import lombok.Getter;
import lombok.Setter;

/**
 * 流程任务转办待处理人VO
 *
 * @author 圣钰科技
 * @since 2025-08-17
 */
@Getter
@Setter
public class TaskTransferVO {

    @Schema(description = "用户id")
    private String id;

    @Schema(description = "用户名称")
    private String username;

    public BpmCreator toBpmCreator() {
        return BpmCreator.of(id, username);
    }

}

