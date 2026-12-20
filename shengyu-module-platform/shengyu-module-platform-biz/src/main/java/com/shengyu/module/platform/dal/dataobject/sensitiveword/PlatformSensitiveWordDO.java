package com.shengyu.module.platform.dal.dataobject.sensitiveword;

import com.baomidou.mybatisplus.annotation.KeySequence;
import com.baomidou.mybatisplus.annotation.TableField;
import com.baomidou.mybatisplus.annotation.TableId;
import com.baomidou.mybatisplus.annotation.TableName;
import com.shengyu.framework.common.enums.CommonStatusEnum;
import com.shengyu.framework.mybatis.core.dataobject.BaseDO;
import com.shengyu.framework.mybatis.core.type.StringListTypeHandler;
import lombok.Data;
import lombok.EqualsAndHashCode;
import lombok.ToString;

import java.util.List;

/**
 * 敏感词 DO（平台维度 = tenant_id = 0 主数据；租户数据由同步产生，见 builtin 字段）
 */
@TableName(value = "system_sensitive_word", autoResultMap = true)
@KeySequence("system_sensitive_word_seq")
@Data
@EqualsAndHashCode(callSuper = true)
@ToString(callSuper = true)
public class PlatformSensitiveWordDO extends BaseDO {

    /**
     * 编号
     */
    @TableId
    private Long id;
    /**
     * 敏感词
     */
    private String name;
    /**
     * 描述
     */
    private String description;
    /**
     * 标签数组
     */
    @TableField(typeHandler = StringListTypeHandler.class)
    private List<String> tags;
    /**
     * 状态
     *
     * 枚举 {@link CommonStatusEnum}
     */
    private Integer status;
    /**
     * 租户 ID（0 = 平台主数据）
     */
    private Long tenantId;
    /**
     * 是否平台同步内置（租户侧行：1 = 平台同步产生，租户只读）
     */
    private Integer builtin;
    /**
     * 同步状态（仅平台主数据行有效：0 未同步 / 1 已同步到租户）
     */
    private Integer syncStatus;

}
