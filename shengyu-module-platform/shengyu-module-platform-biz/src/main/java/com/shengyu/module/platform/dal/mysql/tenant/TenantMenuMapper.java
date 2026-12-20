package com.shengyu.module.platform.dal.mysql.tenant;

import com.shengyu.framework.mybatis.core.mapper.BaseMapperX;
import com.shengyu.framework.mybatis.core.query.LambdaQueryWrapperX;
import com.shengyu.module.platform.controller.platform.tenant.vo.menu.TenantMenuListReqVO;
import com.shengyu.module.platform.dal.dataobject.tenant.TenantMenuDO;
import java.util.List;
import org.apache.ibatis.annotations.Mapper;

@Mapper
public interface TenantMenuMapper extends BaseMapperX<TenantMenuDO> {

    default TenantMenuDO selectByParentIdAndName(Long parentId, String name) {
        return selectOne(TenantMenuDO::getParentId, parentId, TenantMenuDO::getName, name);
    }

    default Long selectCountByParentId(Long parentId) {
        return selectCount(TenantMenuDO::getParentId, parentId);
    }

    default List<TenantMenuDO> selectList(TenantMenuListReqVO reqVO) {
        return selectList(new LambdaQueryWrapperX<TenantMenuDO>()
                .inIfPresent(TenantMenuDO::getId, reqVO.getIds())
                .likeIfPresent(TenantMenuDO::getName, reqVO.getName())
                .eqIfPresent(TenantMenuDO::getStatus, reqVO.getStatus())
                .eqIfPresent(TenantMenuDO::getDimension, reqVO.getDimension())
                .eqIfPresent(TenantMenuDO::getPlugAppSn, reqVO.getPlugAppSn())
                .inIfPresent(TenantMenuDO::getPlugAppSn, reqVO.getPlugAppSns()));
    }

    default List<TenantMenuDO> selectListByPermission(String permission) {
        return selectList(TenantMenuDO::getPermission, permission);
    }

    /**
     * 查询权限对应菜单所归属的插件编码（tenant_menu.plug_app_sn，供权限热路径的插件权益防线使用）
     *
     * @param permission 权限标识
     * @return 插件编码列表，菜单未归属插件时为空
     */
    default List<String> selectPlugSnListByPermission(String permission) {
        return selectList(TenantMenuDO::getPermission, permission).stream()
                .map(TenantMenuDO::getPlugAppSn)
                .filter(sn -> sn != null && !sn.isEmpty())
                .distinct()
                .collect(java.util.stream.Collectors.toList());
    }

    default TenantMenuDO selectByComponentName(String componentName) {
        return selectOne(TenantMenuDO::getComponentName, componentName);
    }

}
