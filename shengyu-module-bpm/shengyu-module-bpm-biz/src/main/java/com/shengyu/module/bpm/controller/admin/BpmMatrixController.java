package com.shengyu.module.bpm.controller.admin;

import org.springframework.security.access.prepost.PreAuthorize;
import com.shengyu.framework.bpm.core.entity.BpmMatrix;
import com.shengyu.framework.common.pojo.CommonResult;
import com.shengyu.module.bpm.controller.admin.vo.dto.BpmMatrixSaveDTO;
import com.shengyu.module.bpm.service.IBpmMatrixService;
import io.swagger.v3.oas.annotations.Operation;
import io.swagger.v3.oas.annotations.tags.Tag;
import org.springframework.validation.annotation.Validated;
import org.springframework.web.bind.annotation.*;

import jakarta.annotation.Resource;
import java.util.List;
import java.util.Map;

@Tag(name = "多维审批矩阵")
@RestController
@RequestMapping("/bpm/matrix")
public class BpmMatrixController {

    @Resource
    private IBpmMatrixService bpmMatrixService;

    @Operation(summary = "查询审批矩阵列表")
    @PreAuthorize("@ss.hasAnyPermissions('bpm:model:query','bpm:model:update','bpm:monitor:query')")
    @GetMapping("/list")
    public CommonResult<List<BpmMatrix>> list(@RequestParam(value = "keyword", required = false) String keyword) {
        return CommonResult.success(bpmMatrixService.listMatrices(keyword));
    }

    @Operation(summary = "获取审批矩阵详情（含规则行）")
    @PreAuthorize("@ss.hasAnyPermissions('bpm:model:query','bpm:model:update','bpm:monitor:query')")
    @GetMapping("/get/{id}")
    public CommonResult<Map<String, Object>> get(@PathVariable("id") Long id) {
        return CommonResult.success(bpmMatrixService.getMatrixDetail(id));
    }

    @Operation(summary = "保存审批矩阵（含规则行）")
    @PreAuthorize("@ss.hasPermission('bpm:model:update')")
    @PostMapping("/save")
    public CommonResult<Long> save(@Validated @RequestBody BpmMatrixSaveDTO dto) {
        return CommonResult.success(bpmMatrixService.saveMatrix(dto));
    }

    @Operation(summary = "启用或停用审批矩阵")
    @PreAuthorize("@ss.hasPermission('bpm:model:update')")
    @PostMapping("/status/{id}")
    public CommonResult<Boolean> updateStatus(@PathVariable("id") Long id, @RequestParam("status") Integer status) {
        return CommonResult.success(bpmMatrixService.updateStatus(id, status));
    }

    @Operation(summary = "删除审批矩阵")
    @PreAuthorize("@ss.hasPermission('bpm:model:update')")
    @DeleteMapping("/delete/{id}")
    public CommonResult<Boolean> delete(@PathVariable("id") Long id) {
        return CommonResult.success(bpmMatrixService.deleteMatrix(id));
    }

    @Operation(summary = "查询审批矩阵被哪些流程节点引用")
    @PreAuthorize("@ss.hasAnyPermissions('bpm:model:query','bpm:model:update','bpm:monitor:query')")
    @GetMapping("/references")
    public CommonResult<List<Map<String, Object>>> references(@RequestParam("matrixCode") String matrixCode) {
        return CommonResult.success(bpmMatrixService.listMatrixReferences(matrixCode));
    }

    @Operation(summary = "模拟试算审批矩阵命中结果")
    @PreAuthorize("@ss.hasAnyPermissions('bpm:model:query','bpm:model:update','bpm:monitor:query')")
    @PostMapping("/simulate")
    @SuppressWarnings("unchecked")
    public CommonResult<Map<String, Object>> simulate(@RequestBody Map<String, Object> body) {
        String matrixCode = body.get("matrixCode") != null ? String.valueOf(body.get("matrixCode")) : null;
        String targetOutputKey = body.get("targetOutputKey") != null ? String.valueOf(body.get("targetOutputKey")) : null;
        Map<String, Object> variables = body.get("variables") instanceof Map
                ? (Map<String, Object>) body.get("variables")
                : java.util.Collections.emptyMap();
        List<String> fallbackUserIds = body.get("fallbackUserIds") instanceof List
                ? ((List<?>) body.get("fallbackUserIds")).stream().map(String::valueOf).collect(java.util.stream.Collectors.toList())
                : java.util.Collections.emptyList();
        return CommonResult.success(bpmMatrixService.simulateMatch(matrixCode, targetOutputKey, variables, fallbackUserIds));
    }

    @Operation(summary = "查询矩阵历史版本列表")
    @PreAuthorize("@ss.hasAnyPermissions('bpm:model:query','bpm:model:update','bpm:monitor:query')")
    @GetMapping("/versions")
    public CommonResult<List<Map<String, Object>>> versions(@RequestParam("matrixId") Long matrixId) {
        return CommonResult.success(bpmMatrixService.listVersions(matrixId));
    }

    @Operation(summary = "查看矩阵版本快照")
    @PreAuthorize("@ss.hasAnyPermissions('bpm:model:query','bpm:model:update','bpm:monitor:query')")
    @GetMapping("/version/{versionId}")
    public CommonResult<Map<String, Object>> version(@PathVariable("versionId") Long versionId) {
        return CommonResult.success(bpmMatrixService.getVersion(versionId));
    }

    @Operation(summary = "回滚矩阵到历史版本")
    @PreAuthorize("@ss.hasPermission('bpm:model:update')")
    @PostMapping("/rollback/{versionId}")
    public CommonResult<Boolean> rollback(@PathVariable("versionId") Long versionId) {
        return CommonResult.success(bpmMatrixService.rollbackVersion(versionId));
    }

    @Operation(summary = "查询矩阵命中日志")
    @PreAuthorize("@ss.hasAnyPermissions('bpm:model:query','bpm:model:update','bpm:monitor:query')")
    @GetMapping("/hit-logs")
    public CommonResult<List<Map<String, Object>>> hitLogs(
            @RequestParam(value = "matrixCode", required = false) String matrixCode,
            @RequestParam(value = "limit", required = false, defaultValue = "100") Integer limit) {
        return CommonResult.success(bpmMatrixService.listHitLogs(matrixCode, limit));
    }
}
