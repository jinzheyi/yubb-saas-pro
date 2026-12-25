package com.shengyu.module.bpm.controller.admin;

import org.springframework.security.access.prepost.PreAuthorize;
import com.baomidou.mybatisplus.extension.plugins.pagination.Page;
import jakarta.validation.groups.Default;

import com.shengyu.framework.common.pojo.CommonResult;
import com.shengyu.module.bpm.controller.admin.vo.dto.TaskTransferConfigureDTO;
import com.shengyu.module.bpm.controller.admin.vo.dto.UpdateGroup;
import com.shengyu.module.bpm.controller.admin.vo.dto.TaskTransferConfigureQueryDTO;
import com.shengyu.module.bpm.controller.admin.vo.vo.TaskTransferConfigureVO;
import com.shengyu.framework.bpm.core.core.ApiController;
import com.shengyu.framework.bpm.core.core.PageParam;
import com.shengyu.module.bpm.service.IBpmTransferConfigureService;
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
 * 流程转办配置 前端控制器
 *
 * @author 圣钰科技
 * @since 2025-08-17
 */
@Tag(name = "流程转办配置")
@RestController
@AllArgsConstructor
@RequestMapping("/bpm/transfer-configure")
public class TransferConfigureController extends ApiController {
    private IBpmTransferConfigureService flwTransferConfigureService;

    // ==================== 历史接口（保留） ====================

    @Operation(summary ="我的流程转办配置")
//    @RequiresPermissions("flw:transferConfigure:info")
    @PreAuthorize("@ss.hasPermission('bpm:transfer:config')")
    @GetMapping("/info")
    public CommonResult<TaskTransferConfigureVO> getInfoByUserId(@RequestParam("userId") String userId) {
        return CommonResult.success(flwTransferConfigureService.getInfoByUserId(userId));
    }

    @Operation(summary ="保存我的流程转办配置")
//    @RequiresPermissions("flw:transferConfigure:saveInfo")
    @PreAuthorize("@ss.hasPermission('bpm:transfer:config')")
    @PostMapping("/save-info")
    public CommonResult<Boolean> saveInfo(@RequestBody TaskTransferConfigureDTO dto) {
        return CommonResult.success(flwTransferConfigureService.saveInfo(dto));
    }

    @Operation(summary ="我的流程转办配置")
//    @RequiresPermissions("flw:transferConfigure:my")
    @GetMapping("/my")
    public CommonResult<TaskTransferConfigureVO> getMyConfigure() {
        return CommonResult.success(flwTransferConfigureService.getMyConfigure());
    }

    @Operation(summary ="保存我的流程转办配置")
//    @RequiresPermissions("flw:transferConfigure:save")
    @PostMapping("/save")
    public CommonResult<Boolean> saveMyConfigure(@RequestBody TaskTransferConfigureDTO dto) {
        return CommonResult.success(flwTransferConfigureService.saveMyConfigure(dto));
    }

    // ==================== 标准 CRUD 接口 ====================

    @Operation(summary ="分页列表")
//    @RequiresPermissions("flw:transferConfigure:page")
    @PreAuthorize("@ss.hasPermission('bpm:transfer:config')")
    @PostMapping("/page")
    public CommonResult<Page<TaskTransferConfigureVO>> page(@RequestBody PageParam<TaskTransferConfigureQueryDTO> pageParam) {
        return CommonResult.success(flwTransferConfigureService.page(pageParam.page(), pageParam.getData()));
    }

    @Operation(summary ="查询详情")
//    @RequiresPermissions("flw:transferConfigure:get")
    @PreAuthorize("@ss.hasPermission('bpm:transfer:config')")
    @GetMapping("/get")
    public CommonResult<TaskTransferConfigureVO> get(@RequestParam Long id) {
        return CommonResult.success(flwTransferConfigureService.getVOById(id));
    }

    @Operation(summary ="新增")
//    @RequiresPermissions("flw:transferConfigure:create")
    @PreAuthorize("@ss.hasPermission('bpm:transfer:config')")
    @PostMapping("/create")
    public CommonResult<Boolean> create(@Validated(Default.class) @RequestBody TaskTransferConfigureDTO dto) {
        return CommonResult.success(flwTransferConfigureService.create(dto));
    }

    @Operation(summary ="编辑")
//    @RequiresPermissions("flw:transferConfigure:update")
    @PreAuthorize("@ss.hasPermission('bpm:transfer:config')")
    @PostMapping("/update")
    public CommonResult<Boolean> update(@Validated({Default.class, UpdateGroup.class}) @RequestBody TaskTransferConfigureDTO dto) {
        return CommonResult.success(flwTransferConfigureService.update(dto));
    }

    @Operation(summary ="删除")
//    @RequiresPermissions("flw:transferConfigure:delete")
    @PreAuthorize("@ss.hasPermission('bpm:transfer:config')")
    @PostMapping("/delete")
    public CommonResult<Boolean> delete(@NotEmpty @RequestBody List<Long> ids) {
        return CommonResult.success(flwTransferConfigureService.deleteByIds(ids));
    }

    @Operation(summary ="启用/禁用转办配置")
//    @RequiresPermissions("flw:transferConfigure:toggle")
    @PreAuthorize("@ss.hasPermission('bpm:transfer:config')")
    @PostMapping("/toggle-enable")
    public CommonResult<Boolean> toggleEnable(@RequestParam Long id, @RequestParam Integer enable) {
        return CommonResult.success(flwTransferConfigureService.toggleEnable(id, enable));
    }

}
