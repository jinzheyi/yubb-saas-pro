package com.shengyu.module.system.controller.app.ip;

import com.shengyu.framework.common.pojo.CommonResult;
import com.shengyu.framework.common.util.object.BeanUtils;
import com.shengyu.framework.datapermission.core.annotation.DataPermission;
import com.shengyu.module.platform.api.area.PlatformAreaApi;
import com.shengyu.module.system.controller.app.ip.vo.AppAreaNodeRespVO;
import io.swagger.v3.oas.annotations.Operation;
import io.swagger.v3.oas.annotations.tags.Tag;
import org.springframework.validation.annotation.Validated;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RestController;

import jakarta.annotation.Resource;
import java.util.List;

import static com.shengyu.framework.common.pojo.CommonResult.success;

@Tag(name = "用户 App - 地区")
@RestController
@RequestMapping("/system/area")
@Validated
@DataPermission(enable = false)
public class AppAreaController {

    @Resource
    private PlatformAreaApi platformAreaApi;

    @GetMapping("/tree")
    @Operation(summary = "获得地区树")
    public CommonResult<List<AppAreaNodeRespVO>> getAreaTree() {
        // 委托平台统一维护的地区数据（platform_area 表），保证与平台端维护结果一致
        return success(BeanUtils.toBean(platformAreaApi.getAreaTree(), AppAreaNodeRespVO.class));
    }

}
