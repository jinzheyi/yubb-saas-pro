package com.shengyu.module.platform.api.area;

import com.shengyu.module.platform.api.area.dto.AreaNodeRespDTO;

import java.util.List;

/**
 * 地区 API 接口
 *
 * 供 system 等模块获得平台统一维护的地区树（DB 化 + 静态兜底）。
 *
 * @author 圣钰科技
 */
public interface PlatformAreaApi {

    /**
     * 获得地区树（中国根节点的子树，省级及以下）
     *
     * @return 地区树
     */
    List<AreaNodeRespDTO> getAreaTree();

}
