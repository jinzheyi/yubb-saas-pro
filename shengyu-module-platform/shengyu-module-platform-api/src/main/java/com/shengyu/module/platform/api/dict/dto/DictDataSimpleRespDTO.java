package com.shengyu.module.platform.api.dict.dto;

import lombok.Data;

/**
 * 字典数据 Response DTO
 *
 * @author 圣钰科技
 */
@Data
public class DictDataSimpleRespDTO {

    /**
     * 字典类型
     */
    private String dictType;

    /**
     * 字典键值
     */
    private String value;

    /**
     * 字典标签
     */
    private String label;

    /**
     * 多语言标签 JSON（如 {"en":"Enabled"}）
     */
    private String labelI18n;

    /**
     * 颜色类型
     */
    private String colorType;

    /**
     * css 样式
     */
    private String cssClass;

}
