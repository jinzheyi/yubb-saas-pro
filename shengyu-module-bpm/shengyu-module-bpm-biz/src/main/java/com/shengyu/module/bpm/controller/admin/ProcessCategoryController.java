package com.shengyu.module.bpm.controller.admin;

import org.springframework.security.access.prepost.PreAuthorize;
import jakarta.validation.groups.Default;

import com.shengyu.framework.common.pojo.CommonResult;
import com.shengyu.framework.bpm.common.base.core.util.FlowBeanUtils;
import com.shengyu.module.bpm.controller.admin.vo.dto.BpmProcessCategoryDTO;
import com.shengyu.module.bpm.controller.admin.vo.dto.UpdateGroup;
import com.shengyu.module.bpm.controller.admin.vo.vo.ProcessCategoryVO;
import com.shengyu.framework.bpm.core.core.ApiController;
import com.shengyu.module.bpm.dal.dataobject.BpmProcessCategory;
import com.shengyu.module.bpm.service.IBpmProcessCategoryService;
import io.swagger.v3.oas.annotations.tags.Tag;
import io.swagger.v3.oas.annotations.Operation;
import java.util.List;
import jakarta.validation.constraints.NotEmpty;
import lombok.AllArgsConstructor;
import org.springframework.validation.annotation.Validated;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.RequestBody;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RestController;

/**
 * 流程分类 前端控制器
 *
 * @author 圣钰科技
 * @since 2023-09-07
 */
@Tag(name = "流程分类")
@RestController
@AllArgsConstructor
@RequestMapping("/bpm/process-category")
public class ProcessCategoryController extends ApiController {
    private IBpmProcessCategoryService flwProcessCategoryService;

    @Operation(summary ="根据 id 修改信息")
    //@RequiresPermissions("flw:processCategory:update")
    @PreAuthorize("@ss.hasPermission('bpm:model:update')")
    @PostMapping("/update")
    public CommonResult<Boolean> update(@Validated({Default.class, UpdateGroup.class}) @RequestBody BpmProcessCategoryDTO flwProcessCategory) {
        return CommonResult.success(flwProcessCategoryService.updateById(
          FlowBeanUtils.toBean(flwProcessCategory, BpmProcessCategory.class)));
    }

    @Operation(summary ="所有列表(树结构)")
    //@RequiresPermissions("flw:processCategory:listAll")
    @PreAuthorize("@ss.hasAnyPermissions('bpm:model:query','bpm:model:update')")
    @PostMapping("/list-all")
    public CommonResult<List<ProcessCategoryVO>> listAll() {
        return CommonResult.success(flwProcessCategoryService.listAll());
    }

    @Operation(summary ="创建添加")
    //@RequiresPermissions("flw:processCategory:create")
    @PreAuthorize("@ss.hasPermission('bpm:model:update')")
    @PostMapping("/create")
    public CommonResult<Boolean> create(@Validated(Default.class) @RequestBody BpmProcessCategoryDTO flwProcessCategory) {
        return CommonResult.success(flwProcessCategoryService.save(
          FlowBeanUtils.toBean(flwProcessCategory, BpmProcessCategory.class)));
    }

    @Operation(summary ="根据 ids 删除")
    //@RequiresPermissions("flw:processCategory:delete")
    @PreAuthorize("@ss.hasPermission('bpm:model:update')")
    @PostMapping("/delete")
    public CommonResult<Boolean> delete(@NotEmpty @RequestBody List<Long> ids) {
        return CommonResult.success(flwProcessCategoryService.removeCategoryByIds(ids));
    }

    @Operation(summary = "排序流程分类")
    @PreAuthorize("@ss.hasPermission('bpm:model:update')")
    @PostMapping("/sort")
    public CommonResult<Boolean> sort(@RequestBody List<BpmProcessCategory> processCategoryList) {
        if (processCategoryList == null || processCategoryList.isEmpty()) {
            return CommonResult.success(true);
        }
        return CommonResult.success(flwProcessCategoryService.sort(processCategoryList));
    }
}
