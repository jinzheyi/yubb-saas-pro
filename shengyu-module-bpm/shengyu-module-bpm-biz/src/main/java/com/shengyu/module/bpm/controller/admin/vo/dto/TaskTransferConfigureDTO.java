package com.shengyu.module.bpm.controller.admin.vo.dto;

import com.fasterxml.jackson.annotation.JsonFormat;
import jakarta.validation.groups.Default;

import com.shengyu.framework.bpm.common.core.FlowApiConstants;
import com.shengyu.framework.mybatis.core.dataobject.BeanConvert;
import io.swagger.v3.oas.annotations.media.Schema;
import java.util.Date;
import jakarta.validation.constraints.NotBlank;
import jakarta.validation.constraints.NotNull;
import jakarta.validation.constraints.Positive;
import lombok.Getter;
import lombok.Setter;

/**
 * 流程转办配置DTO
 *
 * @author 圣钰科技
 * @since 2025-08-17
 */
@Getter
@Setter
public class TaskTransferConfigureDTO implements BeanConvert {

    @Schema(description = "ID（编辑时必填）")
    @NotNull(message = "ID不能为空", groups = {UpdateGroup.class})
    @Positive(message = "ID必须为正数", groups = {Default.class})
    private Long id;

    @Schema(description = "转交人用户ID（必填）")
    @NotBlank(message = "转交人用户ID不能为空", groups = {Default.class, Default.class})
    private String userId;

    @Schema(description = "转办开始时间（传递则必须符合格式）")
    @NotNull(message = "转办开始时不能为空", groups = {Default.class, Default.class})
    @JsonFormat(timezone = "GMT+8", pattern = FlowApiConstants.DATE_MM_SS)
    private Date beginTime;

    @Schema(description = "转办结束时间（传递则必须符合格式）")
    @NotNull(message = "转办结束时间不能为空", groups = {Default.class, Default.class})
    @JsonFormat(timezone = "GMT+8", pattern = FlowApiConstants.DATE_MM_SS)
    private Date endTime;

    @Schema(description = "代理人ID（必填）")
    @NotBlank(message = "代理人ID不能为空", groups = {Default.class, Default.class})
    private String transferId;

    @Schema(description = "是否启用（1=启用 0=禁用，默认启用）")
    private Integer enable;

    @Schema(description = "生效流程范围（processKey 列表 JSON，为空表示全部流程）")
    private String processScope;

    @Schema(description = "是否同步转交当前名下在途待办（1=是 0=否）")
    private Integer transferExisting;

}

