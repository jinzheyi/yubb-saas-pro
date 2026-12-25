package com.shengyu.module.system.service.ai;

import cn.hutool.core.util.StrUtil;
import com.baomidou.mybatisplus.core.conditions.query.LambdaQueryWrapper;
import com.shengyu.framework.common.exception.ServiceException;
import com.shengyu.module.system.api.ai.dto.AiChatReqDTO;
import com.shengyu.module.system.api.ai.dto.AiChatRespDTO;
import com.shengyu.module.system.controller.admin.ai.vo.AiModelConfigSaveReqVO;
import com.shengyu.module.system.dal.dataobject.ai.AiModelConfigDO;
import com.shengyu.module.system.dal.mysql.ai.AiModelConfigMapper;
import org.springframework.stereotype.Service;

import jakarta.annotation.Resource;
import java.util.List;

/**
 * AI 模型配置服务实现
 */
@Service
public class AiModelConfigServiceImpl implements AiModelConfigService {

    @Resource
    private AiModelConfigMapper aiModelConfigMapper;

    @Override
    public List<AiModelConfigDO> list() {
        return aiModelConfigMapper.selectList(new LambdaQueryWrapper<AiModelConfigDO>()
                .orderByDesc(AiModelConfigDO::getId));
    }

    @Override
    public AiModelConfigDO get(Long id) {
        return aiModelConfigMapper.selectById(id);
    }

    @Override
    public Long save(AiModelConfigSaveReqVO reqVO) {
        String baseUrl = reqVO.getBaseUrl() == null ? "" : reqVO.getBaseUrl().trim();
        if (!baseUrl.startsWith("http://") && !baseUrl.startsWith("https://")) {
            throw new ServiceException(400, "接口地址必须以 http:// 或 https:// 开头");
        }
        if (reqVO.getId() != null) {
            AiModelConfigDO existing = aiModelConfigMapper.selectById(reqVO.getId());
            if (existing == null) {
                throw new ServiceException(404, "AI 模型配置不存在");
            }
            existing.setName(reqVO.getName().trim());
            existing.setProvider(StrUtil.blankToDefault(reqVO.getProvider(), "openai_compatible"));
            existing.setBaseUrl(baseUrl);
            // apiKey 留空表示保持原值，避免编辑其他字段时误清空密钥
            if (StrUtil.isNotBlank(reqVO.getApiKey())) {
                existing.setApiKey(reqVO.getApiKey().trim());
            }
            existing.setModel(reqVO.getModel().trim());
            existing.setTemperature(reqVO.getTemperature() != null ? reqVO.getTemperature() : 0.2D);
            existing.setMaxTokens(reqVO.getMaxTokens() != null ? reqVO.getMaxTokens() : 1024);
            existing.setTimeoutSeconds(reqVO.getTimeoutSeconds() != null ? reqVO.getTimeoutSeconds() : 30);
            existing.setEnabled(reqVO.getEnabled() != null ? reqVO.getEnabled() : Boolean.TRUE);
            existing.setSystemPrompt(reqVO.getSystemPrompt());
            existing.setRemark(reqVO.getRemark());
            aiModelConfigMapper.updateById(existing);
            return existing.getId();
        }
        AiModelConfigDO entity = new AiModelConfigDO();
        entity.setName(reqVO.getName().trim());
        entity.setProvider(StrUtil.blankToDefault(reqVO.getProvider(), "openai_compatible"));
        entity.setBaseUrl(baseUrl);
        entity.setApiKey(reqVO.getApiKey() != null ? reqVO.getApiKey().trim() : "");
        entity.setModel(reqVO.getModel().trim());
        entity.setTemperature(reqVO.getTemperature() != null ? reqVO.getTemperature() : 0.2D);
        entity.setMaxTokens(reqVO.getMaxTokens() != null ? reqVO.getMaxTokens() : 1024);
        entity.setTimeoutSeconds(reqVO.getTimeoutSeconds() != null ? reqVO.getTimeoutSeconds() : 30);
        entity.setEnabled(reqVO.getEnabled() != null ? reqVO.getEnabled() : Boolean.TRUE);
        entity.setSystemPrompt(reqVO.getSystemPrompt());
        entity.setRemark(reqVO.getRemark());
        aiModelConfigMapper.insert(entity);
        return entity.getId();
    }

    @Override
    public void delete(Long id) {
        aiModelConfigMapper.deleteById(id);
    }

    @Override
    public void setMaster(Long id) {
        AiModelConfigDO config = aiModelConfigMapper.selectById(id);
        if (config == null) {
            throw new ServiceException(404, "AI 模型配置不存在");
        }
        if (!Boolean.TRUE.equals(config.getEnabled())) {
            throw new ServiceException(400, "请先启用该配置，再设置为主配置");
        }
        // 清空原主配置（租户拦截器自动限定本租户范围）
        AiModelConfigDO clear = new AiModelConfigDO();
        clear.setIsMaster(Boolean.FALSE);
        aiModelConfigMapper.update(clear, new LambdaQueryWrapper<AiModelConfigDO>()
                .eq(AiModelConfigDO::getIsMaster, Boolean.TRUE));
        // 设置新主配置
        AiModelConfigDO update = new AiModelConfigDO();
        update.setId(id);
        update.setIsMaster(Boolean.TRUE);
        aiModelConfigMapper.updateById(update);
    }

    @Override
    public AiModelConfigDO getEnabledConfig() {
        // 优先取主配置（未设置主配置时保持旧行为：取最早启用的配置）
        List<AiModelConfigDO> masters = aiModelConfigMapper.selectList(new LambdaQueryWrapper<AiModelConfigDO>()
                .eq(AiModelConfigDO::getIsMaster, Boolean.TRUE)
                .eq(AiModelConfigDO::getEnabled, Boolean.TRUE)
                .orderByAsc(AiModelConfigDO::getId)
                .last("LIMIT 1"));
        if (masters != null && !masters.isEmpty()) {
            return masters.get(0);
        }
        List<AiModelConfigDO> list = aiModelConfigMapper.selectList(new LambdaQueryWrapper<AiModelConfigDO>()
                .eq(AiModelConfigDO::getEnabled, Boolean.TRUE)
                .orderByAsc(AiModelConfigDO::getId)
                .last("LIMIT 1"));
        return list != null && !list.isEmpty() ? list.get(0) : null;
    }

    @Override
    public AiChatRespDTO test(Long id) {
        AiModelConfigDO config = aiModelConfigMapper.selectById(id);
        if (config == null) {
            return AiChatRespDTO.failure("AI 模型配置不存在");
        }
        AiChatReqDTO request = new AiChatReqDTO();
        request.setSystemPrompt("你是一个连通性测试助手，只需简短回复。");
        request.setUserPrompt("请回复：连接成功");
        return OpenAiCompatibleClient.chat(config, request);
    }
}
