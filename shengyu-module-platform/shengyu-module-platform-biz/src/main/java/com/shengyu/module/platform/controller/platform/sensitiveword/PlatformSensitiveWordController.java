package com.shengyu.module.platform.controller.platform.sensitiveword;

import com.shengyu.framework.common.pojo.CommonResult;
import com.shengyu.framework.common.pojo.PageResult;
import com.shengyu.framework.common.util.object.BeanUtils;
import com.shengyu.module.platform.controller.platform.sensitiveword.vo.SensitiveWordPageReqVO;
import com.shengyu.module.platform.controller.platform.sensitiveword.vo.SensitiveWordRespVO;
import com.shengyu.module.platform.controller.platform.sensitiveword.vo.SensitiveWordSaveReqVO;
import com.shengyu.module.platform.controller.platform.sensitiveword.vo.SensitiveWordSyncReqVO;
import com.shengyu.module.platform.dal.dataobject.sensitiveword.PlatformSensitiveWordDO;
import com.shengyu.module.platform.service.sensitiveword.PlatformSensitiveWordService;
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

@Tag(name = "管理后台 - 敏感词（平台主数据）")
@RestController
@RequestMapping("/system/sensitive-word")
@Validated
public class PlatformSensitiveWordController {

    @Resource
    private PlatformSensitiveWordService sensitiveWordService;

    @PostMapping("/create")
    @Operation(summary = "创建敏感词（可选立即同步到租户）")
    @PreAuthorize("@ps.hasPermission('system:sensitive-word:create')")
    public CommonResult<Long> createSensitiveWord(@Valid @RequestBody SensitiveWordSaveReqVO createReqVO) {
        return success(sensitiveWordService.createSensitiveWord(createReqVO));
    }

    @PutMapping("/update")
    @Operation(summary = "更新敏感词（已同步的自动重新同步）")
    @PreAuthorize("@ps.hasPermission('system:sensitive-word:update')")
    public CommonResult<Boolean> updateSensitiveWord(@Valid @RequestBody SensitiveWordSaveReqVO updateReqVO) {
        sensitiveWordService.updateSensitiveWord(updateReqVO);
        return success(true);
    }

    @DeleteMapping("/delete")
    @Operation(summary = "删除敏感词（已同步的自动从租户移除）")
    @Parameter(name = "id", description = "编号", required = true, example = "1024")
    @PreAuthorize("@ps.hasPermission('system:sensitive-word:delete')")
    public CommonResult<Boolean> deleteSensitiveWord(@RequestParam("id") Long id) {
        sensitiveWordService.deleteSensitiveWord(id);
        return success(true);
    }

    @GetMapping("/get")
    @Operation(summary = "获得敏感词")
    @Parameter(name = "id", description = "编号", required = true, example = "1024")
    @PreAuthorize("@ps.hasPermission('system:sensitive-word:query')")
    public CommonResult<SensitiveWordRespVO> getSensitiveWord(@RequestParam("id") Long id) {
        PlatformSensitiveWordDO word = sensitiveWordService.getSensitiveWord(id);
        return success(BeanUtils.toBean(word, SensitiveWordRespVO.class));
    }

    @GetMapping("/page")
    @Operation(summary = "获得敏感词分页（平台主数据）")
    @PreAuthorize("@ps.hasPermission('system:sensitive-word:query')")
    public CommonResult<PageResult<SensitiveWordRespVO>> getSensitiveWordPage(@Valid SensitiveWordPageReqVO pageVO) {
        PageResult<PlatformSensitiveWordDO> pageResult = sensitiveWordService.getSensitiveWordPage(pageVO);
        return success(BeanUtils.toBean(pageResult, SensitiveWordRespVO.class));
    }

    @GetMapping("/tag-list")
    @Operation(summary = "获取敏感词标签列表（平台主数据去重）")
    @PreAuthorize("@ps.hasPermission('system:sensitive-word:query')")
    public CommonResult<List<String>> getSensitiveWordTagList() {
        List<String> tagList = sensitiveWordService.getEnabledSensitiveWordList().stream()
                .flatMap(word -> word.getTags().stream())
                .distinct()
                .collect(java.util.stream.Collectors.toList());
        return success(tagList);
    }

    @PutMapping("/sync-batch")
    @Operation(summary = "批量同步到全部租户")
    @PreAuthorize("@ps.hasPermission('system:sensitive-word:sync')")
    public CommonResult<Boolean> syncSensitiveWordBatch(@Valid @RequestBody SensitiveWordSyncReqVO reqVO) {
        sensitiveWordService.syncSensitiveWordBatch(reqVO.getIds());
        return success(true);
    }

    @PutMapping("/unsync-batch")
    @Operation(summary = "批量取消同步（移除租户侧内置副本）")
    @PreAuthorize("@ps.hasPermission('system:sensitive-word:sync')")
    public CommonResult<Boolean> unsyncSensitiveWordBatch(@Valid @RequestBody SensitiveWordSyncReqVO reqVO) {
        sensitiveWordService.unsyncSensitiveWordBatch(reqVO.getIds());
        return success(true);
    }

}
