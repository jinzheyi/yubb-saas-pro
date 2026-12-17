package com.shengyu.module.bpm.controller.admin;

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
    @GetMapping("/page")
    public CommonResult<Page<BpmDataSourceDO>> page(
            @RequestParam(value = "page", defaultValue = "1") Integer page,
            @RequestParam(value = "pageSize", defaultValue = "20") Integer pageSize,
            @RequestParam(value = "keyword", required = false) String keyword,
            @RequestParam(value = "dsType", required = false) String dsType) {
        return CommonResult.success(bpmDataSourceService.getPage(page, pageSize, keyword, dsType));
    }

    @Operation(summary = "获取已启用数据源精简列表")
    @GetMapping("/simple-list")
    public CommonResult<List<BpmDataSourceDO>> simpleList() {
        return CommonResult.success(bpmDataSourceService.getSimpleList());
    }

    @Operation(summary = "新增动态数据源")
    @PostMapping("/create")
    public CommonResult<Long> create(@RequestBody BpmDataSourceDO dataSource) {
        return CommonResult.success(bpmDataSourceService.create(dataSource));
    }

    @Operation(summary = "更新动态数据源")
    @PostMapping("/update")
    public CommonResult<Boolean> update(@RequestBody BpmDataSourceDO dataSource) {
        bpmDataSourceService.update(dataSource);
        return CommonResult.success(true);
    }

    @Operation(summary = "删除动态数据源")
    @DeleteMapping("/delete")
    public CommonResult<Boolean> delete(@RequestParam("id") Long id) {
        bpmDataSourceService.delete(id);
        return CommonResult.success(true);
    }

    @Operation(summary = "运行态执行数据源查询")
    @PostMapping("/execute")
    public CommonResult<Object> execute(@RequestBody ExecuteReq req) {
        return CommonResult.success(bpmDataSourceService.execute(req.getDsCode(), req.getParams()));
    }

    @Operation(summary = "设计态在线试跑数据源")
    @PostMapping("/test")
    public CommonResult<Object> test(@RequestBody TestReq req) {
        return CommonResult.success(bpmDataSourceService.testExecute(req.getDsType(), req.getConfigJson(), req.getParams()));
    }

    @Data
    public static class ExecuteReq {
        private String dsCode;
        private Map<String, Object> params;
    }

    @Data
    public static class TestReq {
        private String dsType;
        private String configJson;
        private Map<String, Object> params;
    }
}
