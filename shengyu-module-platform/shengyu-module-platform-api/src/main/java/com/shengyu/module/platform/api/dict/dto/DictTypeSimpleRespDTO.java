package com.shengyu.module.platform.api.dict.dto;

import lombok.Data;

/**
 * 字典类型精简 Response DTO
 *
 * @author 圣钰科技
 */
@Data
public class DictTypeSimpleRespDTO {

    /**
     * 字典类型编号
     */
    private Long id;

    /**
     * 字典类型名称
     */
    private String name;

    /**
     * 字典类型编码
     */
    private String type;

}
