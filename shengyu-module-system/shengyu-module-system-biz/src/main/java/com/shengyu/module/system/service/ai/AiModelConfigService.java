package com.shengyu.module.system.service.ai;

import com.shengyu.module.system.api.ai.dto.AiChatRespDTO;
import com.shengyu.module.system.controller.admin.ai.vo.AiModelConfigSaveReqVO;
import com.shengyu.module.system.dal.dataobject.ai.AiModelConfigDO;

import java.util.List;

/**
 * AI 模型配置服务
 */
public interface AiModelConfigService {

    /**
     * 查询当前租户全部模型配置（按创建时间倒序）
     */
    List<AiModelConfigDO> list();

    /**
     * 获取模型配置
     */
    AiModelConfigDO get(Long id);

    /**
     * 新增或修改模型配置（apiKey 留空表示保持原值）
     */
    Long save(AiModelConfigSaveReqVO reqVO);

    /**
     * 删除模型配置
     */
    void delete(Long id);

    /**
     * 获取当前租户启用的模型配置（多条时取最早创建的一条）
     */
    /**
     * 设置主配置（每个租户仅一个；设置前该配置必须已启用）
     */
    void setMaster(Long id);

    AiModelConfigDO getEnabledConfig();

    /**
     * 使用已保存的配置发送测试对话
     */
    AiChatRespDTO test(Long id);
}
