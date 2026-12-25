package com.shengyu.module.bpm.controller.admin;

import org.springframework.security.access.prepost.PreAuthorize;
import cn.hutool.core.util.IdUtil;
import com.baomidou.mybatisplus.extension.plugins.pagination.Page;
import jakarta.validation.groups.Default;

import com.shengyu.framework.common.pojo.CommonResult;
import com.shengyu.framework.bpm.common.base.core.util.FlowBeanUtils;
import com.shengyu.module.bpm.controller.admin.vo.dto.BpmFormTemplateDTO;
import com.shengyu.module.bpm.controller.admin.vo.dto.UpdateGroup;
import com.shengyu.module.bpm.controller.admin.vo.dto.BpmFormTemplateQueryDTO;
import com.shengyu.module.bpm.controller.admin.vo.vo.formtemplate.BpmFormTemplateVO;
import com.shengyu.module.bpm.controller.admin.vo.vo.formtemplate.FormTemplateUsageVO;
import com.shengyu.framework.bpm.core.core.ApiController;
import com.shengyu.framework.bpm.core.core.PageParam;
import com.shengyu.module.bpm.dal.dataobject.BpmFormTemplate;
import com.shengyu.module.bpm.service.IBpmFormTemplateService;
import io.swagger.v3.oas.annotations.tags.Tag;
import io.swagger.v3.oas.annotations.Operation;
import java.util.List;
import jakarta.validation.constraints.NotEmpty;
import lombok.AllArgsConstructor;
import org.springframework.validation.annotation.Validated;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PathVariable;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.RequestBody;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RequestParam;
import org.springframework.web.bind.annotation.RestController;

/**
 * 流程表单模板 前端控制器
 *
 * @author 圣钰科技
 * @since 2024-05-19
 */
@Tag(name = "流程表单模板")
@RestController
@AllArgsConstructor
@RequestMapping("/bpm/form-template")
public class FormTemplateController extends ApiController {
    private IBpmFormTemplateService flwFormTemplateService;
    @Operation(summary ="分页列表")
    //@RequiresPermissions("flw:formTemplate:page")
    @PreAuthorize("@ss.hasAnyPermissions('bpm:form:query','bpm:model:query','bpm:model:update')")
    @PostMapping("/page")
    public CommonResult<Page<BpmFormTemplateVO>> getPage(@RequestBody PageParam<BpmFormTemplateQueryDTO> dto) {
        return CommonResult.success(flwFormTemplateService.page(dto.page(), dto.getData()));
    }
    @Operation(summary ="简单分页列表")
    //@RequiresPermissions("flw:formTemplate:pageSimple")
    @PreAuthorize("@ss.hasAnyPermissions('bpm:form:query','bpm:model:query','bpm:model:update')")
    @PostMapping("/page-simple")
    public CommonResult<Page<BpmFormTemplateVO>> getPageSimple(@RequestBody PageParam<BpmFormTemplateQueryDTO> dto) {
        return CommonResult.success(flwFormTemplateService.pageSimple(dto.page(), dto.getData()));
    }
    @Operation(summary ="查询 id 信息")
    //@RequiresPermissions("flw:formTemplate:get")
    // 运行态接口：审批详情加载节点附加子表单、表单预览均需普通审批人可读，故只要求登录态；
    // 列表/新增/修改/删除/状态变更仍保留管理端权限。
    @GetMapping("/get")
    public CommonResult<BpmFormTemplateVO> get(@RequestParam Long id) {
        return CommonResult.success(FlowBeanUtils.toBean(flwFormTemplateService.getById(id), BpmFormTemplateVO.class));
    }
    @Operation(summary ="查询表单模板引用情况（被哪些流程/节点引用）")
    @PreAuthorize("@ss.hasAnyPermissions('bpm:form:query','bpm:model:query','bpm:model:update')")
    @GetMapping("/usage")
    public CommonResult<FormTemplateUsageVO> usage(@RequestParam Long id) {
        return CommonResult.success(flwFormTemplateService.getUsage(id));
    }
    @Operation(summary ="根据 id 修改信息")
    //@RequiresPermissions("flw:formTemplate:update")
    @PreAuthorize("@ss.hasAnyPermissions('bpm:form:update','bpm:model:update')")
    @PostMapping("/update")
    public CommonResult<Boolean> update(@Validated({Default.class, UpdateGroup.class}) @RequestBody BpmFormTemplateDTO flwFormTemplate) {
        return CommonResult.success(flwFormTemplateService.updateById(
          FlowBeanUtils.toBean(flwFormTemplate, BpmFormTemplate.class)));
    }
    @Operation(summary ="根据 id 修改状态")
    //@RequiresPermissions("flw:formTemplate:status")
    @PreAuthorize("@ss.hasAnyPermissions('bpm:form:update','bpm:model:update')")
    @PostMapping("/status/{id}")
    public CommonResult<Boolean> status(@PathVariable("id") Long id, @RequestParam Integer status) {
        return CommonResult.success(flwFormTemplateService.updateStatusById(id, status));
    }
    @Operation(summary ="创建添加")
    //@RequiresPermissions("flw:formTemplate:create")
    @PreAuthorize("@ss.hasAnyPermissions('bpm:form:create','bpm:model:update')")
    @PostMapping("/create")
    public CommonResult<Boolean> create(@Validated(Default.class) @RequestBody BpmFormTemplateDTO flwFormTemplate) {
        BpmFormTemplate formTemplate = FlowBeanUtils.toBean(flwFormTemplate, BpmFormTemplate.class);
        formTemplate.setCode(IdUtil.getSnowflakeNextIdStr());
        return CommonResult.success(flwFormTemplateService.save(formTemplate));
    }
    @Operation(summary ="根据 ids 删除")
    //@RequiresPermissions("flw:formTemplate:delete")
    @PreAuthorize("@ss.hasAnyPermissions('bpm:form:delete','bpm:model:update')")
    @PostMapping("/delete")
    public CommonResult<Boolean> delete(@NotEmpty @RequestBody List<Long> ids) {
        return CommonResult.success(flwFormTemplateService.removeNotBindByIds(ids));
    }
}
