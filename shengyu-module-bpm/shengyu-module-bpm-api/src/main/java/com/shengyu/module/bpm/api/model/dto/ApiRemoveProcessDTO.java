package com.shengyu.module.bpm.api.model.dto;

import io.swagger.v3.oas.annotations.media.Schema;
import java.util.List;
import jakarta.validation.constraints.NotBlank;
import jakarta.validation.constraints.NotEmpty;
import lombok.Getter;
import lombok.Setter;

/**
 * @description: 动态修改流程分配处理人员dto
 * @author 圣钰科技
 * @date: 2025/8/14 13:54
 **/
@Getter
@Setter
public class ApiRemoveProcessDTO {

    @Schema(description = "流程实例ID列表")
    @NotEmpty(message = "流程实例ID列表不能为空")
    private List<Long> instanceIdList;

    @Schema(description = "操作者，只能操作属于这个用户id得流程实例信息，否则操作不成功")
    @NotBlank(message = "操作者不能为空")
    private String userId;

}
