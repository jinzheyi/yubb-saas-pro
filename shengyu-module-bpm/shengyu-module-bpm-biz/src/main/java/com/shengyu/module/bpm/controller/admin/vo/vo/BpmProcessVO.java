package com.shengyu.module.bpm.controller.admin.vo.vo;

import com.shengyu.framework.bpm.common.core.BpmApiConstants;
import com.shengyu.module.bpm.dal.dataobject.BpmFormTemplate;
import io.swagger.v3.oas.annotations.media.Schema;
import com.fasterxml.jackson.annotation.JsonFormat;
import com.fasterxml.jackson.annotation.JsonIgnore;

import java.util.Date;
import lombok.Getter;
import lombok.Setter;

/**
 * 流程定义分类VO
 *
 * @author 圣钰科技
 * @since 2023-09-07
 */
@Getter
@Setter
public class BpmProcessVO {

    @JsonIgnore
    @Schema(description = "流程分类ID")
    private Long categoryId;

    @Schema(description = "流程定义ID")
    private Long processId;

    @Schema(description = "流程定义 key 唯一标识")
    private String processKey;

    @Schema(description = "流程定义名称")
    private String processName;

    @Schema(description = "流程定义图标地址")
    private String processIcon;

    @Schema(description = "流程类型")
    private String processType;

    @Schema(description = "流程定义版本")
    private Integer processVersion;

    @Schema(description = "实例地址")
    private String instanceUrl;

    @Schema(description = "备注说明")
    private String remark;

    @Schema(description = "使用范围 0，全1，指定人员（业务关联2，均不可提交")
    private Integer useScope;

    @Schema(description = "流程状态0，不可用 1，可")
    private Integer processState;

    @Schema(description = "流程定义排序")
    private Integer processSort;

    @JsonFormat(timezone = "GMT+8", pattern = BpmApiConstants.DATE_MM_SS)
    @Schema(description = "创建时间")
    private Date createTime;

    @Schema(description = "流程定义表单")
    private String processForm;

    @Schema(description = "业务流程表单")
    private String businessForm;

    @Schema(description = "流程表单模板")
    private BpmFormTemplate formTemplate;

    @Schema(description = "是否官方预置基线数据（只读保护）")
    private Boolean isPreset;

}

