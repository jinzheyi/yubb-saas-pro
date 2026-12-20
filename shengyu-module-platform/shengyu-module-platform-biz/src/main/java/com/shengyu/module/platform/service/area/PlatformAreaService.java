package com.shengyu.module.platform.service.area;

import com.shengyu.module.platform.controller.platform.area.vo.AreaNodeRespVO;
import com.shengyu.module.platform.controller.platform.area.vo.AreaSaveReqVO;

import java.util.List;

/**
 * 地区 Service 接口（平台统一维护）
 *
 * 数据源：platform_area 表（DB 化）；表为空时回退 shengyu-core 静态数据，保证新鲜部署可用。
 *
 * @author 圣钰科技
 */
public interface PlatformAreaService {

    /**
     * 获得地区树（中国根节点的子树）
     *
     * @return 地区树（省级及以下）
     */
    List<AreaNodeRespVO> getAreaTree();

    /**
     * 获得完整的地区树（含中国根节点），供维护时选择上级使用
     *
     * @return 地区树（根为"中国"）
     */
    List<AreaNodeRespVO> getAreaTreeWithRoot();

    /**
     * 新增地区节点
     *
     * @param saveReqVO 保存信息（parentId + name）
     * @return 新节点编号
     */
    Integer createArea(AreaSaveReqVO saveReqVO);

    /**
     * 修改地区名称
     *
     * @param saveReqVO 保存信息（id + name）
     */
    void updateArea(AreaSaveReqVO saveReqVO);

    /**
     * 删除地区节点（存在子节点时拒绝删除）
     *
     * @param id 节点编号
     */
    void deleteArea(Integer id);

}
