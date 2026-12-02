package com.shengyu.module.system.api.im.dto;

import com.shengyu.framework.common.pojo.PageParam;
import lombok.Data;
import lombok.EqualsAndHashCode;

/**
 * 斗图表情分页查询 Request DTO
 */
@Data
@EqualsAndHashCode(callSuper = true)
public class ImMemePageReqDTO extends PageParam {

    /**
     * 表情标题 / 搜索关键词
     */
    private String keyword;

    /**
     * 状态（0 正常，1 停用）
     */
    private Integer status;
}
