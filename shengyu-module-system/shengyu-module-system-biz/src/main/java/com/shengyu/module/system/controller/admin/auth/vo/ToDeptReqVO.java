package com.shengyu.module.system.controller.admin.auth.vo;

import io.swagger.v3.oas.annotations.media.Schema;
import lombok.AllArgsConstructor;
import lombok.Builder;
import lombok.Data;
import lombok.NoArgsConstructor;

/**
 * @author 圣钰科技
 * @description: 跳转到目标部门的请求 VO
 * @date 2024/3/31 11:42
 */
@Schema(description = "管理后台 - 跳转到目标部门的请求 VO")
@Data
@NoArgsConstructor
@AllArgsConstructor
@Builder
public class ToDeptReqVO {

    @Schema(description = "部门id（为空表示取消定位具体部门，恢复全部归属部门视角）", requiredMode = Schema.RequiredMode.NOT_REQUIRED, example = "10")
    private Long id;

}
