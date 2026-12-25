package com.shengyu.module.platform.service.datasource;

import com.shengyu.framework.tenant.core.datasource.TenantDataSourceTestResult;
import com.shengyu.module.platform.controller.platform.datasource.vo.TenantDataSourceBindReqVO;
import com.shengyu.module.platform.controller.platform.datasource.vo.TenantDataSourceRespVO;
import com.shengyu.module.platform.controller.platform.datasource.vo.TenantDataSourceSaveReqVO;
import com.shengyu.module.platform.dal.dataobject.datasource.TenantDataSourceBindingDO;

import java.util.List;

/**
 * 平台租户数据源与隔离路由管理 Service
 *
 * @author 圣钰科技
 */
public interface TenantDataSourceService {

    Long createDataSource(TenantDataSourceSaveReqVO reqVO);

    void updateDataSource(TenantDataSourceSaveReqVO reqVO);

    void deleteDataSource(Long id);

    TenantDataSourceRespVO getDataSource(Long id);

    List<TenantDataSourceRespVO> getDataSourceList(Long tenantId, String name, String dbType, Integer status);

    TenantDataSourceTestResult testDataSourceById(Long id);

    TenantDataSourceTestResult testDataSourceConfig(TenantDataSourceSaveReqVO reqVO);

    void evictDataSourcePool(String dsKey);

    void bindTenantDataSource(TenantDataSourceBindReqVO reqVO);

    void toggleTenantReadOnly(Long tenantId, boolean readOnly);

    TenantDataSourceBindingDO getTenantBinding(Long tenantId);

    List<TenantDataSourceBindingDO> getTenantBindingList();

}
