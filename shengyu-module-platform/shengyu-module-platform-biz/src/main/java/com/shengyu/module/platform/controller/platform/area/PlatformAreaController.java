package com.shengyu.module.platform.controller.platform.area;

import com.shengyu.framework.common.pojo.CommonResult;
import com.shengyu.module.platform.controller.platform.area.vo.AreaNodeRespVO;
import com.shengyu.module.platform.controller.platform.area.vo.AreaSaveReqVO;
import com.shengyu.module.platform.service.area.PlatformAreaService;
import io.swagger.v3.oas.annotations.Operation;
import io.swagger.v3.oas.annotations.Parameter;
import io.swagger.v3.oas.annotations.tags.Tag;
import org.springframework.security.access.prepost.PreAuthorize;
import org.springframework.validation.annotation.Validated;
import org.springframework.web.bind.annotation.DeleteMapping;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.PutMapping;
import org.springframework.web.bind.annotation.RequestBody;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RequestParam;
import org.springframework.web.bind.annotation.RestController;

import jakarta.annotation.Resource;
import jakarta.validation.Valid;
import java.util.List;

import static com.shengyu.framework.common.pojo.CommonResult.success;

/**
 * 地区数据由平台统一维护（platform_area 表，DB 化；表为空时回退静态数据）
 */
@Tag(name = "管理后台 - 地区")
@RestController
@RequestMapping("/system/area")
@Validated
public class PlatformAreaController {

    @Resource
    private PlatformAreaService areaService;

    @GetMapping("/tree")
    @Operation(summary = "获得地区树")
    public CommonResult<List<AreaNodeRespVO>> getAreaTree() {
        return success(areaService.getAreaTree());
    }

    @PostMapping("/create")
    @Operation(summary = "新增地区节点")
    @PreAuthorize("@ps.hasPermission('system:area:create')")
    public CommonResult<Integer> createArea(@Valid @RequestBody AreaSaveReqVO saveReqVO) {
        return success(areaService.createArea(saveReqVO));
    }

    @PutMapping("/update")
    @Operation(summary = "修改地区名称")
    @PreAuthorize("@ps.hasPermission('system:area:update')")
    public CommonResult<Boolean> updateArea(@Valid @RequestBody AreaSaveReqVO saveReqVO) {
        areaService.updateArea(saveReqVO);
        return success(true);
    }

    @DeleteMapping("/delete")
    @Operation(summary = "删除地区节点")
    @Parameter(name = "id", description = "地区编号", required = true, example = "90000001")
    @PreAuthorize("@ps.hasPermission('system:area:delete')")
    public CommonResult<Boolean> deleteArea(@RequestParam("id") Integer id) {
        areaService.deleteArea(id);
        return success(true);
    }

}
