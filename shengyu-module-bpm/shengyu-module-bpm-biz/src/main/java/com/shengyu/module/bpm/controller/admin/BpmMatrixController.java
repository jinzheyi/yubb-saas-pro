package com.shengyu.module.bpm.controller.admin;

import com.shengyu.framework.bpm.core.entity.BpmMatrix;
import com.shengyu.framework.common.pojo.CommonResult;
import com.shengyu.module.bpm.controller.admin.vo.dto.BpmMatrixSaveDTO;
import com.shengyu.module.bpm.service.IBpmMatrixService;
import io.swagger.v3.oas.annotations.Operation;
import io.swagger.v3.oas.annotations.tags.Tag;
import org.springframework.validation.annotation.Validated;
import org.springframework.web.bind.annotation.*;

import javax.annotation.Resource;
import java.util.List;
import java.util.Map;

@Tag(name = "多维审批矩阵")
@RestController
@RequestMapping("/bpm/matrix")
public class BpmMatrixController {

    @Resource
    private IBpmMatrixService bpmMatrixService;

    @Operation(summary = "查询审批矩阵列表")
    @GetMapping("/list")
    public CommonResult<List<BpmMatrix>> list(@RequestParam(value = "keyword", required = false) String keyword) {
        return CommonResult.success(bpmMatrixService.listMatrices(keyword));
    }

    @Operation(summary = "获取审批矩阵详情（含规则行）")
    @GetMapping("/get/{id}")
    public CommonResult<Map<String, Object>> get(@PathVariable("id") Long id) {
        return CommonResult.success(bpmMatrixService.getMatrixDetail(id));
    }

    @Operation(summary = "保存审批矩阵（含规则行）")
    @PostMapping("/save")
    public CommonResult<Long> save(@Validated @RequestBody BpmMatrixSaveDTO dto) {
        return CommonResult.success(bpmMatrixService.saveMatrix(dto));
    }

    @Operation(summary = "启用或停用审批矩阵")
    @PostMapping("/status/{id}")
    public CommonResult<Boolean> updateStatus(@PathVariable("id") Long id, @RequestParam("status") Integer status) {
        return CommonResult.success(bpmMatrixService.updateStatus(id, status));
    }

    @Operation(summary = "删除审批矩阵")
    @DeleteMapping("/delete/{id}")
    public CommonResult<Boolean> delete(@PathVariable("id") Long id) {
        return CommonResult.success(bpmMatrixService.deleteMatrix(id));
    }

    @Operation(summary = "查询审批矩阵被哪些流程节点引用")
    @GetMapping("/references")
    public CommonResult<List<Map<String, Object>>> references(@RequestParam("matrixCode") String matrixCode) {
        return CommonResult.success(bpmMatrixService.listMatrixReferences(matrixCode));
    }

    @Operation(summary = "模拟试算审批矩阵命中结果")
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
}
