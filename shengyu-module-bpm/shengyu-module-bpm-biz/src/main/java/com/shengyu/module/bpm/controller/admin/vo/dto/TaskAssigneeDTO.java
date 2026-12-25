package com.shengyu.module.bpm.controller.admin.vo.dto;

import io.swagger.v3.oas.annotations.media.Schema;
import com.shengyu.framework.bpm.core.core.BpmCreator;

import jakarta.validation.constraints.NotBlank;
import jakarta.validation.constraints.NotNull;
import jakarta.validation.constraints.PositiveOrZero;
import lombok.Getter;
import lombok.Setter;

/**
 * 流程任务处理DTO
 *
 * @author 圣钰科技
 * @since 2024-03-08
 */
@Getter
@Setter
public class TaskAssigneeDTO {

    @Schema(description = "用户ID")
    @NotBlank
    private String userId;

    @Schema(description = "用户名称")
    @NotBlank
    private String username;

    public BpmCreator toBpmCreator() {
        return BpmCreator.of(this.userId, this.username);
    }

}

