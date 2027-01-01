package com.shengyu.module.bpm.controller.admin;

import com.baomidou.mybatisplus.extension.plugins.pagination.Page;
import com.shengyu.framework.bpm.common.util.BpmAssert;
import com.shengyu.framework.bpm.core.core.ApiController;
import com.shengyu.framework.common.pojo.CommonResult;
import com.shengyu.module.bpm.controller.admin.vo.dto.BpmOpenAppSaveDTO;
import com.shengyu.module.bpm.dal.dataobject.BpmOpenApp;
import com.shengyu.module.bpm.service.IBpmOpenAppService;
import io.swagger.v3.oas.annotations.Operation;
import io.swagger.v3.oas.annotations.Parameter;
import io.swagger.v3.oas.annotations.tags.Tag;
import lombok.AllArgsConstructor;
import org.springframework.security.access.prepost.PreAuthorize;
import org.springframework.validation.annotation.Validated;
import org.springframework.web.bind.annotation.*;

import java.util.HashMap;
import java.util.Map;

/**
 * 流程 OpenAPI 应用管理 前端控制器
 */
@Tag(name = "流程 OpenAPI 应用管理")
@RestController
@AllArgsConstructor
@RequestMapping("/bpm/open-app")
public class BpmOpenAppController extends ApiController {

    private IBpmOpenAppService openAppService;

    @Operation(summary = "应用分页列表")
    @PreAuthorize("@ss.hasAnyPermissions('bpm:open-app:query','bpm:model:query')")
    @PostMapping("/page")
    public CommonResult<Page<BpmOpenApp>> page(@RequestParam(value = "name", required = false) String name,
                                               @RequestParam(value = "pageNo", defaultValue = "1") Integer pageNo,
                                               @RequestParam(value = "pageSize", defaultValue = "10") Integer pageSize) {
        Page<BpmOpenApp> page = openAppService.page(name, pageNo, pageSize);
        // 列表脱敏：不返回完整密钥
        page.getRecords().forEach(app -> {
            app.setAppSecret(maskSecret(app.getAppSecret()));
        });
        return CommonResult.success(page);
    }

    @Operation(summary = "新增应用（返回完整 AppKey/AppSecret，仅此一次）")
    @PreAuthorize("@ss.hasPermission('bpm:model:update')")
    @PostMapping("/save")
    public CommonResult<Map<String, String>> save(@Validated @RequestBody BpmOpenAppSaveDTO dto) {
        BpmAssert.isTrue(dto.getId() != null, "新增应用请勿传 id");
        Long id = openAppService.save(dto);
        BpmOpenApp app = openAppService.getById(id);
        Map<String, String> result = new HashMap<>();
        if (app != null) {
            result.put("id", String.valueOf(app.getId()));
            result.put("appKey", app.getAppKey());
            result.put("appSecret", app.getAppSecret());
        }
        return CommonResult.success(result);
    }

    @Operation(summary = "更新应用基础信息")
    @PreAuthorize("@ss.hasPermission('bpm:model:update')")
    @PostMapping("/update")
    public CommonResult<Boolean> update(@Validated @RequestBody BpmOpenAppSaveDTO dto) {
        BpmAssert.isNull(dto.getId(), "应用ID不能为空");
        openAppService.save(dto);
        return CommonResult.success(true);
    }

    @Operation(summary = "重置密钥（返回新 AppSecret，仅此一次）")
    @PreAuthorize("@ss.hasPermission('bpm:model:update')")
    @PostMapping("/reset-secret")
    @Parameter(name = "id", description = "应用ID", required = true)
    public CommonResult<Map<String, String>> resetSecret(@RequestParam("id") Long id) {
        String secret = openAppService.resetSecret(id);
        Map<String, String> result = new HashMap<>();
        result.put("appSecret", secret);
        return CommonResult.success(result);
    }

    @Operation(summary = "删除应用")
    @PreAuthorize("@ss.hasPermission('bpm:model:update')")
    @PostMapping("/delete")
    @Parameter(name = "id", description = "应用ID", required = true)
    public CommonResult<Boolean> delete(@RequestParam("id") Long id) {
        openAppService.delete(id);
        return CommonResult.success(true);
    }

    private String maskSecret(String secret) {
        if (secret == null || secret.length() < 8) {
            return "****";
        }
        return secret.substring(0, 4) + "****" + secret.substring(secret.length() - 4);
    }
}
