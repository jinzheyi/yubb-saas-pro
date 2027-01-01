package com.shengyu.module.bpm.controller.admin;

import com.baomidou.mybatisplus.extension.plugins.pagination.Page;
import com.shengyu.framework.bpm.core.core.ApiController;
import com.shengyu.framework.common.pojo.CommonResult;
import com.shengyu.module.bpm.controller.admin.vo.dto.BpmPrintTemplateSaveDTO;
import com.shengyu.module.bpm.dal.dataobject.BpmPrintTemplate;
import com.shengyu.module.bpm.service.IBpmPrintTemplateService;
import io.swagger.v3.oas.annotations.Operation;
import io.swagger.v3.oas.annotations.Parameter;
import io.swagger.v3.oas.annotations.tags.Tag;
import lombok.AllArgsConstructor;
import org.springframework.security.access.prepost.PreAuthorize;
import org.springframework.validation.annotation.Validated;
import org.springframework.web.bind.annotation.*;

import java.util.List;

/**
 * 流程套打模板 前端控制器
 */
@Tag(name = "流程套打模板")
@RestController
@AllArgsConstructor
@RequestMapping("/bpm/print-template")
public class BpmPrintTemplateController extends ApiController {

    private IBpmPrintTemplateService printTemplateService;

    @Operation(summary = "套打模板分页列表")
    @PreAuthorize("@ss.hasAnyPermissions('bpm:print-template:query','bpm:model:query')")
    @PostMapping("/page")
    public CommonResult<Page<BpmPrintTemplate>> page(@RequestParam(value = "formTemplateId", required = false) Long formTemplateId,
                                                     @RequestParam(value = "name", required = false) String name,
                                                     @RequestParam(value = "pageNo", defaultValue = "1") Integer pageNo,
                                                     @RequestParam(value = "pageSize", defaultValue = "10") Integer pageSize) {
        return CommonResult.success(printTemplateService.page(formTemplateId, name, pageNo, pageSize));
    }

    @Operation(summary = "按表单模板获取可用套打模板（含通用模板；不传 formTemplateId 时返回全部启用模板）")
    @GetMapping("/list-by-form")
    @Parameter(name = "formTemplateId", description = "表单模板ID", required = false)
    public CommonResult<List<BpmPrintTemplate>> listByForm(@RequestParam(value = "formTemplateId", required = false) Long formTemplateId) {
        return CommonResult.success(printTemplateService.listByFormTemplate(formTemplateId));
    }

    @Operation(summary = "获取套打模板详情")
    @PreAuthorize("@ss.hasAnyPermissions('bpm:print-template:query','bpm:model:query','bpm:model:update')")
    @GetMapping("/get")
    @Parameter(name = "id", description = "模板ID", required = true)
    public CommonResult<BpmPrintTemplate> get(@RequestParam("id") Long id) {
        return CommonResult.success(printTemplateService.getById(id));
    }

    @Operation(summary = "新增/更新套打模板")
    @PreAuthorize("@ss.hasPermission('bpm:model:update')")
    @PostMapping("/save")
    public CommonResult<Long> save(@Validated @RequestBody BpmPrintTemplateSaveDTO dto) {
        return CommonResult.success(printTemplateService.save(dto));
    }

    @Operation(summary = "删除套打模板")
    @PreAuthorize("@ss.hasPermission('bpm:model:update')")
    @PostMapping("/delete")
    @Parameter(name = "id", description = "模板ID", required = true)
    public CommonResult<Boolean> delete(@RequestParam("id") Long id) {
        printTemplateService.delete(id);
        return CommonResult.success(true);
    }
}
