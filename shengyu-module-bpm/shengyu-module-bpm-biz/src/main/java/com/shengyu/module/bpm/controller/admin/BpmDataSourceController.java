package com.shengyu.module.bpm.controller.admin;

import org.springframework.security.access.prepost.PreAuthorize;
import com.baomidou.mybatisplus.extension.plugins.pagination.Page;
import com.shengyu.framework.common.pojo.CommonResult;
import com.shengyu.module.bpm.dal.dataobject.BpmDataSourceDO;
import com.shengyu.module.bpm.service.BpmDataSourceService;
import io.swagger.v3.oas.annotations.Operation;
import io.swagger.v3.oas.annotations.tags.Tag;
import lombok.Data;
import org.springframework.web.bind.annotation.*;

import javax.annotation.Resource;
import java.util.List;
import java.util.Map;

@Tag(name = "BPM 动态数据源管理与执行")
@RestController
@RequestMapping("/bpm/datasource")
public class BpmDataSourceController {

    @Resource
    private BpmDataSourceService bpmDataSourceService;

    @Operation(summary = "分页查询动态数据源")
    @PreAuthorize("@ss.hasAnyPermissions('bpm:form:query','bpm:model:update','bpm:monitor:query')")
    @GetMapping("/page")
    public CommonResult<Page<BpmDataSourceDO>> page(
            @RequestParam(value = "page", defaultValue = "1") Integer page,
            @RequestParam(value = "pageSize", defaultValue = "20") Integer pageSize,
            @RequestParam(value = "keyword", required = false) String keyword,
            @RequestParam(value = "dsType", required = false) String dsType) {
        return CommonResult.success(bpmDataSourceService.getPage(page, pageSize, keyword, dsType));
    }

    @Operation(summary = "获取已启用数据源精简列表")
    @PreAuthorize("@ss.hasAnyPermissions('bpm:form:query','bpm:model:update','bpm:monitor:query')")
    @GetMapping("/simple-list")
    public CommonResult<List<BpmDataSourceDO>> simpleList() {
        return CommonResult.success(bpmDataSourceService.getSimpleList());
    }

    @Operation(summary = "新增动态数据源")
    @PreAuthorize("@ss.hasAnyPermissions('bpm:form:query','bpm:model:update')")
    @PostMapping("/create")
    public CommonResult<Long> create(@RequestBody BpmDataSourceDO dataSource) {
        return CommonResult.success(bpmDataSourceService.create(dataSource));
    }

    @Operation(summary = "更新动态数据源")
    @PreAuthorize("@ss.hasAnyPermissions('bpm:form:query','bpm:model:update')")
    @PostMapping("/update")
    public CommonResult<Boolean> update(@RequestBody BpmDataSourceDO dataSource) {
        bpmDataSourceService.update(dataSource);
        return CommonResult.success(true);
    }

    @Operation(summary = "删除动态数据源")
    @PreAuthorize("@ss.hasAnyPermissions('bpm:form:query','bpm:model:update')")
    @DeleteMapping("/delete")
    public CommonResult<Boolean> delete(@RequestParam("id") Long id) {
        bpmDataSourceService.delete(id);
        return CommonResult.success(true);
    }

    @Operation(summary = "运行态执行数据源查询")
    // 运行态接口：表单数据联动 / JS 增强 callDataSource 会由普通员工在填单/审批时调用，不能限制为管理端权限；
    // 数据源本身的安全边界由数据源配置（只读 SQL/HTTP 白名单/Bean 白名单）与 dsCode 注册制保证。
    @PostMapping("/execute")
    public CommonResult<Object> execute(@RequestBody ExecuteReq req) {
        // processInstanceId：审批单场景由前端运行时携带，用于解析 ${sys.startUserId} 等流程上下文变量；
        // 未传按「发起单」语义（发起人=当前登录用户）
        Long processInstanceId = req.getProcessInstanceId() == null || String.valueOf(req.getProcessInstanceId()).trim().isEmpty()
                ? null : Long.valueOf(String.valueOf(req.getProcessInstanceId()).trim());
        return CommonResult.success(bpmDataSourceService.execute(req.getDsCode(), req.getParams(), processInstanceId));
    }

    @Operation(summary = "设计态在线试跑数据源")
    @PreAuthorize("@ss.hasAnyPermissions('bpm:form:query','bpm:model:update')")
    @PostMapping("/test")
    public CommonResult<Object> test(@RequestBody TestReq req) {
        return CommonResult.success(bpmDataSourceService.testExecute(req.getDsType(), req.getConfigJson(), req.getParams()));
    }

    @Data
    public static class ExecuteReq {
        private String dsCode;
        private Map<String, Object> params;
        /** 当前流程实例 ID（可选）：审批单填写/查看时由前端运行时携带；发起单不传 */
        private Object processInstanceId;
    }

    @Data
    public static class TestReq {
        private String dsType;
        private String configJson;
        private Map<String, Object> params;
    }
}
