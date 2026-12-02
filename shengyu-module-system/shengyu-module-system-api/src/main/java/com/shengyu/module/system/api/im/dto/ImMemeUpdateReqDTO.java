package com.shengyu.module.system.api.im.dto;

import lombok.Data;
import lombok.EqualsAndHashCode;

import javax.validation.constraints.NotNull;

/**
 * 斗图表情更新 Request DTO
 */
@Data
@EqualsAndHashCode(callSuper = true)
public class ImMemeUpdateReqDTO extends ImMemeCreateReqDTO {

    @NotNull(message = "表情ID不能为空")
    private Long id;
}
