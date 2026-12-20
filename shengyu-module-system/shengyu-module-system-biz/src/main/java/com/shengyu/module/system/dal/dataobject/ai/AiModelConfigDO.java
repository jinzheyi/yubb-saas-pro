package com.shengyu.module.system.dal.dataobject.ai;

import com.baomidou.mybatisplus.annotation.TableName;
import com.shengyu.framework.tenant.core.db.TenantBaseDO;
import lombok.Data;
import lombok.EqualsAndHashCode;

/**
 * AI 模型配置 DO（外接大模型，OpenAI 兼容接口）。
 *
 * <p>独立于流程引擎，放在「系统管理 - AI 模型配置」入口统一维护；
 * 供 AI 审单等能力通过 {@code AiModelApi} 调用。</p>
 *
 * @author 圣钰科技
 */
@TableName("sy_ai_model_config")
@Data
@EqualsAndHashCode(callSuper = true)
public class AiModelConfigDO extends TenantBaseDO {

    /** 主键 */
    private Long id;

    /** 配置名称（如：通义千问生产、DeepSeek 测试） */
    private String name;

    /** 提供方标识（默认 openai_compatible） */
    private String provider;

    /** 接口地址（如 https://api.deepseek.com/v1） */
    private String baseUrl;

    /** API Key（敏感字段，响应中脱敏） */
    private String apiKey;

    /** 模型名称（如 deepseek-chat / qwen-plus） */
    private String model;

    /** 采样温度 */
    private Double temperature;

    /** 最大输出 token */
    private Integer maxTokens;

    /** 超时时间（秒） */
    private Integer timeoutSeconds;

    /** 是否启用 */
    private Boolean enabled;

    /** 是否主配置（每个租户唯一；引用处优先取主配置） */
    private Boolean isMaster;

    /** 自定义系统提示词（可选，为空使用默认） */
    private String systemPrompt;

    /** 备注 */
    private String remark;
}
