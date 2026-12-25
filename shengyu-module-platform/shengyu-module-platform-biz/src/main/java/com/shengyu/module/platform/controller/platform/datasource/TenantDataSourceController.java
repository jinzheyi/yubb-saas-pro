package com.shengyu.module.platform.controller.platform.datasource;

import com.shengyu.framework.common.pojo.CommonResult;
import com.shengyu.framework.tenant.core.datasource.TenantDataSourceTestResult;
import com.shengyu.module.platform.controller.platform.datasource.vo.TenantDataSourceBindReqVO;
import com.shengyu.module.platform.controller.platform.datasource.vo.TenantDataSourceInitReqVO;
import com.shengyu.module.platform.controller.platform.datasource.vo.TenantDataSourceInitRespVO;
import com.shengyu.module.platform.controller.platform.datasource.vo.TenantDataSourceMigrateBackRespVO;
import com.shengyu.module.platform.controller.platform.datasource.vo.TenantDataSourcePurgeRespVO;
import com.shengyu.module.platform.controller.platform.datasource.vo.TenantDataSourceRespVO;
import com.shengyu.module.platform.controller.platform.datasource.vo.TenantDataSourceSaveReqVO;
import com.shengyu.module.platform.dal.dataobject.datasource.TenantDataSourceBindingDO;
import com.shengyu.module.platform.service.datasource.TenantDataSourceProvisionService;
import com.shengyu.module.platform.service.datasource.TenantDataSourceService;
import io.swagger.v3.oas.annotations.Operation;
import io.swagger.v3.oas.annotations.tags.Tag;
import jakarta.annotation.Resource;
import jakarta.validation.Valid;
import org.springframework.security.access.prepost.PreAuthorize;
import org.springframework.validation.annotation.Validated;
import org.springframework.web.bind.annotation.*;

import java.util.List;

import static com.shengyu.framework.common.pojo.CommonResult.success;

@Tag(name = "平台端 - 租户动态数据源与隔离路由")
@RestController
@RequestMapping("/platform/tenant-datasource")
@Validated
public class TenantDataSourceController {

    @Resource
    private TenantDataSourceService tenantDataSourceService;
    @Resource
    private TenantDataSourceProvisionService tenantDataSourceProvisionService;

    @PostMapping("/create")
    @Operation(summary = "新增租户/远端数据源")
    @PreAuthorize("@ps.hasPermission('platform:tenant-datasource:create')")
    public CommonResult<Long> createDataSource(@Valid @RequestBody TenantDataSourceSaveReqVO reqVO) {
        return success(tenantDataSourceService.createDataSource(reqVO));
    }

    @PutMapping("/update")
    @Operation(summary = "更新租户/远端数据源（自动广播集群热刷新）")
    @PreAuthorize("@ps.hasPermission('platform:tenant-datasource:update')")
    public CommonResult<Boolean> updateDataSource(@Valid @RequestBody TenantDataSourceSaveReqVO reqVO) {
        tenantDataSourceService.updateDataSource(reqVO);
        return success(true);
    }

    @DeleteMapping("/delete")
    @Operation(summary = "删除租户/远端数据源")
    @PreAuthorize("@ps.hasPermission('platform:tenant-datasource:delete')")
    public CommonResult<Boolean> deleteDataSource(@RequestParam("id") Long id) {
        tenantDataSourceService.deleteDataSource(id);
        return success(true);
    }

    @GetMapping("/get")
    @Operation(summary = "获取数据源详情")
    @PreAuthorize("@ps.hasPermission('platform:tenant-datasource:query')")
    public CommonResult<TenantDataSourceRespVO> getDataSource(@RequestParam("id") Long id) {
        return success(tenantDataSourceService.getDataSource(id));
    }

    @GetMapping("/list")
    @Operation(summary = "获取指定租户的数据源列表（含活跃状态与熔断器状态）")
    @PreAuthorize("@ps.hasPermission('platform:tenant-datasource:query')")
    public CommonResult<List<TenantDataSourceRespVO>> getDataSourceList(
            @RequestParam(value = "tenantId", required = false) Long tenantId,
            @RequestParam(value = "name", required = false) String name,
            @RequestParam(value = "dbType", required = false) String dbType,
            @RequestParam(value = "status", required = false) Integer status) {
        return success(tenantDataSourceService.getDataSourceList(tenantId, name, dbType, status));
    }

    @PostMapping("/test-by-id")
    @Operation(summary = "按编号探活数据源连通性并更新健康状态")
    @PreAuthorize("@ps.hasPermission('platform:tenant-datasource:query')")
    public CommonResult<TenantDataSourceTestResult> testById(@RequestParam("id") Long id) {
        return success(tenantDataSourceService.testDataSourceById(id));
    }

    @PostMapping("/test-config")
    @Operation(summary = "提交前探活远端数据源连通性")
    @PreAuthorize("@ps.hasPermission('platform:tenant-datasource:query')")
    public CommonResult<TenantDataSourceTestResult> testConfig(@Valid @RequestBody TenantDataSourceSaveReqVO reqVO) {
        return success(tenantDataSourceService.testDataSourceConfig(reqVO));
    }

    @PostMapping("/evict-pool")
    @Operation(summary = "手动热驱逐集群内指定数据源连接池")
    @PreAuthorize("@ps.hasPermission('platform:tenant-datasource:update')")
    public CommonResult<Boolean> evictPool(@RequestParam("dsKey") String dsKey) {
        tenantDataSourceService.evictDataSourcePool(dsKey);
        return success(true);
    }

    @PostMapping("/initialize")
    @Operation(summary = "一键初始化租户独立库纯净业务表结构并可选同步该租户存量数据")
    @PreAuthorize("@ps.hasPermission('platform:tenant-datasource:init')")
    public CommonResult<TenantDataSourceInitRespVO> initializeDatabase(@Valid @RequestBody TenantDataSourceInitReqVO reqVO) {
        return success(tenantDataSourceProvisionService.initializeTenantDatabase(reqVO));
    }

    @PostMapping("/migrate-back")
    @Operation(summary = "安全反向回迁：自动只读保护 -> 独立库业务数据回灌共享主库 -> 校验一致 -> 切回共享池")
    @PreAuthorize("@ps.hasPermission('platform:tenant-datasource:migrate')")
    public CommonResult<TenantDataSourceMigrateBackRespVO> migrateBackToSharedPool(@RequestParam("tenantId") Long tenantId) {
        return success(tenantDataSourceProvisionService.migrateBackToSharedPool(tenantId));
    }

    @PostMapping("/purge-shared-data")
    @Operation(summary = "清理共享主库中已迁出租户的 71 张历史业务表残留数据（保留平台控制面表）")
    @PreAuthorize("@ps.hasPermission('platform:tenant-datasource:purge')")
    public CommonResult<TenantDataSourcePurgeRespVO> purgeSharedPoolResidualData(@RequestParam("tenantId") Long tenantId) {
        return success(tenantDataSourceProvisionService.purgeSharedPoolResidualData(tenantId));
    }

    @PostMapping("/bind-tenant")
    @Operation(summary = "绑定租户隔离模式与数据源路由（秒级生效）")
    @PreAuthorize("@ps.hasPermission('platform:tenant-datasource:update')")
    public CommonResult<Boolean> bindTenant(@Valid @RequestBody TenantDataSourceBindReqVO reqVO) {
        tenantDataSourceService.bindTenantDataSource(reqVO);
        return success(true);
    }

    @PostMapping("/toggle-read-only")
    @Operation(summary = "切换租户迁库只读保护窗口")
    @PreAuthorize("@ps.hasPermission('platform:tenant-datasource:update')")
    public CommonResult<Boolean> toggleReadOnly(@RequestParam("tenantId") Long tenantId,
                                                @RequestParam("readOnly") boolean readOnly) {
        tenantDataSourceService.toggleTenantReadOnly(tenantId, readOnly);
        return success(true);
    }

    @GetMapping("/tenant-binding")
    @Operation(summary = "查询指定租户当前的数据源路由绑定")
    @PreAuthorize("@ps.hasPermission('platform:tenant-datasource:query')")
    public CommonResult<TenantDataSourceBindingDO> getTenantBinding(@RequestParam("tenantId") Long tenantId) {
        return success(tenantDataSourceService.getTenantBinding(tenantId));
    }

    @GetMapping("/tenant-bindings")
    @Operation(summary = "批量查询全部租户的数据源路由绑定列表（用于租户管理列表展示隔离态）")
    @PreAuthorize("@ps.hasPermission('platform:tenant-datasource:query')")
    public CommonResult<List<TenantDataSourceBindingDO>> getTenantBindingList() {
        return success(tenantDataSourceService.getTenantBindingList());
    }

}
