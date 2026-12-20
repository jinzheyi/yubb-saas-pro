package com.shengyu.module.platform.api.area.dto;

import lombok.Data;

import java.io.Serializable;
import java.util.List;

/**
 * 地区节点 Response DTO
 *
 * @author 圣钰科技
 */
@Data
public class AreaNodeRespDTO implements Serializable {

    /**
     * 编号
     */
    private Integer id;
    /**
     * 名字
     */
    private String name;
    /**
     * 地区类型：1 国家 2 省份 3 城市 4 地区（区县） 5 街道
     */
    private Integer type;
    /**
     * 子节点
     */
    private List<AreaNodeRespDTO> children;

}
