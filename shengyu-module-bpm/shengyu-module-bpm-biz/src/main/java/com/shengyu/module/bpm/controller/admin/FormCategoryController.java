package com.shengyu.module.bpm.controller.admin;

import org.springframework.security.access.prepost.PreAuthorize;
import com.baomidou.mybatisplus.extension.plugins.pagination.Page;
import jakarta.validation.groups.Default;

import com.shengyu.framework.common.pojo.CommonResult;
import com.shengyu.framework.bpm.common.base.core.util.FlowBeanUtils;
import com.shengyu.module.bpm.controller.admin.vo.dto.FlwCategoryDTO;
import com.shengyu.module.bpm.controller.admin.vo.dto.UpdateGroup;
import com.shengyu.module.bpm.controller.admin.vo.dto.FlwCategoryQueryDTO;
import com.shengyu.module.bpm.controller.admin.vo.vo.formcategory.BpmFormCategoryTreeVO;
import com.shengyu.module.bpm.controller.admin.vo.vo.formcategory.BpmFormCategoryVO;
import com.shengyu.framework.bpm.core.core.ApiController;
import com.shengyu.framework.bpm.core.core.PageParam;
import com.shengyu.module.bpm.dal.dataobject.BpmFormCategory;
import com.shengyu.module.bpm.service.IBpmFormCategoryService;
import io.swagger.v3.oas.annotations.tags.Tag;
import io.swagger.v3.oas.annotations.Operation;
import java.util.List;
import jakarta.validation.constraints.NotEmpty;
import lombok.AllArgsConstructor;
import org.springframework.validation.annotation.Validated;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.RequestBody;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RequestParam;
import org.springframework.web.bind.annotation.RestController;

/**
 * 流程表单分类 前端控制器
 *
 * @author 圣钰科技
 * @since 2024-05-19
 */
@Tag(name = "流程表单分类")
@RestController
@AllArgsConstructor
@RequestMapping("/bpm/form-category")
public class FormCategoryController extends ApiController {
    private IBpmFormCategoryService flwFormCategoryService;
    @Operation(summary ="分页列表")
    //@RequiresPermissions("flw:formCategory:page")
    @PreAuthorize("@ss.hasAnyPermissions('bpm:form:query','bpm:model:query','bpm:model:update')")
    @PostMapping("/page")
    public CommonResult<Page<BpmFormCategoryVO>> getPage(@RequestBody PageParam<FlwCategoryQueryDTO> dto) {
        return CommonResult.success(flwFormCategoryService.page(dto.page(), dto.getData()));
    }
    @Operation(summary ="树列表")
//    @RequiresPermissions("flw:formCategory:listTree")
    @PreAuthorize("@ss.hasAnyPermissions('bpm:form:query','bpm:model:query','bpm:model:update')")
    @PostMapping("/list-tree")
    public CommonResult<List<BpmFormCategoryTreeVO>> listTree(@RequestBody(required = false) FlwCategoryQueryDTO flwFormCategory) {
        return CommonResult.success(flwFormCategoryService.listTree(flwFormCategory != null ? flwFormCategory : new FlwCategoryQueryDTO()));
    }
    @Operation(summary ="列表（显示所有表单分类）")
//    @RequiresPermissions("flw:formCategory:listAll")
    @PreAuthorize("@ss.hasAnyPermissions('bpm:form:query','bpm:model:query','bpm:model:update')")
    @GetMapping("/list-all")
    public CommonResult<List<BpmFormCategoryVO>> listAll() {
        return CommonResult.success(flwFormCategoryService.listAll());
    }
    @Operation(summary ="查询 id 信息")
//    @RequiresPermissions("flw:formCategory:get")
    @PreAuthorize("@ss.hasAnyPermissions('bpm:form:query','bpm:model:query','bpm:model:update')")
    @GetMapping("/get")
    public CommonResult<BpmFormCategoryVO> get(@RequestParam Long id) {
        return CommonResult.success(FlowBeanUtils.toBean(flwFormCategoryService.getById(id), BpmFormCategoryVO.class));
    }
    @Operation(summary ="根据 id 修改信息")
//    @RequiresPermissions("flw:formCategory:update")
    @PreAuthorize("@ss.hasAnyPermissions('bpm:form:update','bpm:model:update')")
    @PostMapping("/update")
    public CommonResult<Boolean> update(@Validated({Default.class, UpdateGroup.class}) @RequestBody FlwCategoryDTO flwFormCategory) {
        return CommonResult.success(flwFormCategoryService.updateById(
          FlowBeanUtils.toBean(flwFormCategory, BpmFormCategory.class)));
    }
    @Operation(summary ="创建添加")
//    @RequiresPermissions("flw:formCategory:create")
    @PreAuthorize("@ss.hasAnyPermissions('bpm:form:create','bpm:model:update')")
    @PostMapping("/create")
    public CommonResult<Boolean> create(@Validated(Default.class) @RequestBody FlwCategoryDTO flwFormCategory) {
        return CommonResult.success(flwFormCategoryService.save(FlowBeanUtils.toBean(flwFormCategory, BpmFormCategory.class)));
    }
    @Operation(summary ="根据 ids 删除")
//    @RequiresPermissions("flw:formCategory:delete")
    @PreAuthorize("@ss.hasAnyPermissions('bpm:form:delete','bpm:model:update')")
    @PostMapping("/delete")
    public CommonResult<Boolean> delete(@NotEmpty @RequestBody List<Long> ids) {
        return CommonResult.success(flwFormCategoryService.removeByIds(ids));
    }
}
