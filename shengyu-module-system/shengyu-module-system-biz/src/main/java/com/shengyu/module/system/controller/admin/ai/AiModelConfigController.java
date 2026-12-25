package com.shengyu.module.system.controller.admin.ai;

import cn.hutool.core.util.StrUtil;
import com.shengyu.framework.common.pojo.CommonResult;
import com.shengyu.framework.common.util.object.BeanUtils;
import com.shengyu.module.system.api.ai.dto.AiChatRespDTO;
import com.shengyu.module.system.controller.admin.ai.vo.AiModelConfigRespVO;
import com.shengyu.module.system.controller.admin.ai.vo.AiModelConfigSaveReqVO;
import com.shengyu.module.system.controller.admin.ai.vo.AiModelConfigTestRespVO;
import com.shengyu.module.system.dal.dataobject.ai.AiModelConfigDO;
import com.shengyu.module.system.service.ai.AiModelConfigService;
import io.swagger.v3.oas.annotations.Operation;
import io.swagger.v3.oas.annotations.tags.Tag;
import org.springframework.security.access.prepost.PreAuthorize;
import org.springframework.validation.annotation.Validated;
import org.springframework.web.bind.annotation.*;

import jakarta.annotation.Resource;
import jakarta.validation.Valid;
import java.util.List;
import java.util.stream.Collectors;

import static com.shengyu.framework.common.pojo.CommonResult.success;

/**
 * AI 模型配置（外接大模型，独立于流程引擎的系统管理入口）
 */
@Tag(name = "管理后台 - AI 模型配置")
@RestController
@RequestMapping("/system/ai-model-config")
@Validated
public class AiModelConfigController {

    @Resource
    private AiModelConfigService aiModelConfigService;

    @GetMapping("/list")
    @Operation(summary = "获取 AI 模型配置列表")
    @PreAuthorize("@ss.hasPermission('system:ai-model-config:query')")
    public CommonResult<List<AiModelConfigRespVO>> list() {
        List<AiModelConfigRespVO> list = aiModelConfigService.list().stream()
                .map(this::toRespVO).collect(Collectors.toList());
        return success(list);
    }

    @GetMapping("/get")
    @Operation(summary = "获取 AI 模型配置详情")
    @PreAuthorize("@ss.hasPermission('system:ai-model-config:query')")
    public CommonResult<AiModelConfigRespVO> get(@RequestParam("id") Long id) {
        return success(toRespVO(aiModelConfigService.get(id)));
    }

    @PostMapping("/save")
    @Operation(summary = "新增或修改 AI 模型配置")
    @PreAuthorize("@ss.hasPermission('system:ai-model-config:update')")
    public CommonResult<Long> save(@Valid @RequestBody AiModelConfigSaveReqVO reqVO) {
        return success(aiModelConfigService.save(reqVO));
    }

    @DeleteMapping("/delete/{id}")
    @Operation(summary = "删除 AI 模型配置")
    @PreAuthorize("@ss.hasPermission('system:ai-model-config:update')")
    public CommonResult<Boolean> delete(@PathVariable("id") Long id) {
        aiModelConfigService.delete(id);
        return success(true);
    }

    @PostMapping("/set-master/{id}")
    @Operation(summary = "设置为主配置（其它引用处统一引用主配置）")
    @PreAuthorize("@ss.hasPermission('system:ai-model-config:update')")
    public CommonResult<Boolean> setMaster(@PathVariable("id") Long id) {
        aiModelConfigService.setMaster(id);
        return success(true);
    }

    @PostMapping("/test/{id}")
    @Operation(summary = "测试 AI 模型连接")
    @PreAuthorize("@ss.hasPermission('system:ai-model-config:update')")
    public CommonResult<AiModelConfigTestRespVO> test(@PathVariable("id") Long id) {
        AiChatRespDTO resp = aiModelConfigService.test(id);
        AiModelConfigTestRespVO vo = new AiModelConfigTestRespVO();
        vo.setSuccess(resp.getSuccess());
        vo.setMessage(Boolean.TRUE.equals(resp.getSuccess()) ? "连接成功" : resp.getErrorMessage());
        vo.setContent(resp.getContent());
        vo.setModel(resp.getModel());
        vo.setTotalTimeMs(resp.getTotalTimeMs());
        return success(vo);
    }

    private AiModelConfigRespVO toRespVO(AiModelConfigDO entity) {
        if (entity == null) {
            return null;
        }
        AiModelConfigRespVO vo = BeanUtils.toBean(entity, AiModelConfigRespVO.class);
        boolean configured = StrUtil.isNotBlank(entity.getApiKey());
        vo.setApiKeyConfigured(configured);
        vo.setApiKey(configured ? maskApiKey(entity.getApiKey()) : "");
        return vo;
    }

    private String maskApiKey(String apiKey) {
        String key = apiKey.trim();
        if (key.length() <= 8) {
            return "****";
        }
        return key.substring(0, 4) + "****" + key.substring(key.length() - 4);
    }
}
