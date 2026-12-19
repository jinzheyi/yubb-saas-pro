package com.shengyu.module.bpm.controller.admin.vo.vo;

import com.shengyu.framework.bpm.common.base.entity.vo.FlowBaseVO;
import io.swagger.v3.oas.annotations.media.Schema;
import java.util.List;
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
public class ProcessCategoryVO extends FlowBaseVO {

    /**
     * 名称
     */
    @Schema(description = "名称")
    private String name;

    /**
     * 备注
     */
    @Schema(description = "备注")
    private String remark;

    /**
     * 父级分类ID
     */
    @Schema(description = "父级分类ID")
    private Long parentId;

    /**
     * 排序
     */
    @Schema(description = "排序")
    private Integer sort;

    /**
     * 分组管理员用户ID列表（逗号分隔）
     */
    @Schema(description = "分组管理员用户ID列表")
    private String adminIds;

    /**
     * 分组管理员姓名列表（逗号分隔，用于回显）
     */
    @Schema(description = "分组管理员姓名列表")
    private String adminNames;

    /**
     * 子集数据
     */
    @Schema(description = "子集数据")
    private List<ProcessCategoryVO> children;

}
