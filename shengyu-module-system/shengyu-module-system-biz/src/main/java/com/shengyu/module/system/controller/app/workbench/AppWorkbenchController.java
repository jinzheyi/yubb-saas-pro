package com.shengyu.module.system.controller.app.workbench;

import com.shengyu.framework.common.pojo.CommonResult;
import com.shengyu.framework.datapermission.core.annotation.DataPermission;
import com.shengyu.framework.security.core.util.SecurityFrameworkUtils;
import com.shengyu.module.system.controller.app.workbench.vo.AppWorkbenchHomeRespVO;
import com.shengyu.module.system.controller.app.workbench.vo.AppWorkbenchPrefSaveReqVO;
import com.shengyu.module.system.controller.app.workbench.vo.AppWorkbenchSearchRespVO;
import com.shengyu.module.system.service.workbench.WorkbenchService;
import io.swagger.v3.oas.annotations.Operation;
import io.swagger.v3.oas.annotations.Parameter;
import io.swagger.v3.oas.annotations.tags.Tag;
import jakarta.annotation.Resource;
import jakarta.validation.Valid;
import org.springframework.validation.annotation.Validated;
import org.springframework.web.bind.annotation.*;

import static com.shengyu.framework.common.pojo.CommonResult.success;

/**
 * 移动端 - 工作台聚合 Controller（/app-api/system/workbench/**）
 *
 * @author 圣钰科技
 */
@Tag(name = "移动端 - 工作台")
@RestController
@RequestMapping("/system/workbench")
@Validated
@DataPermission(enable = false)
public class AppWorkbenchController {

    @Resource
    private WorkbenchService workbenchService;

    @GetMapping("/home")
    @Operation(summary = "获取工作台首屏聚合数据")
    public CommonResult<AppWorkbenchHomeRespVO> getHome() {
        return success(workbenchService.getHome(SecurityFrameworkUtils.getLoginUserId()));
    }

    @PutMapping("/preference")
    @Operation(summary = "保存工作台个人常用与布局偏好")
    public CommonResult<Boolean> savePreference(@Valid @RequestBody AppWorkbenchPrefSaveReqVO reqVO) {
        workbenchService.savePreference(SecurityFrameworkUtils.getLoginUserId(), reqVO);
        return success(true);
    }

    @GetMapping("/search")
    @Operation(summary = "工作台聚合搜索（应用 / 流程 / 单据 / 公告）")
    @Parameter(name = "keyword", description = "搜索关键词", required = true)
    public CommonResult<AppWorkbenchSearchRespVO> search(@RequestParam("keyword") String keyword) {
        return success(workbenchService.search(SecurityFrameworkUtils.getLoginUserId(), keyword));
    }

}
