package com.shengyu.module.bpm.dal.dataobject;

import com.baomidou.mybatisplus.annotation.TableName;
import com.shengyu.framework.bpm.core.entity.BpmBaseDO;
import lombok.Data;
import lombok.EqualsAndHashCode;

/**
 * BPM 个人电子签章 DO
 */
@Data
@EqualsAndHashCode(callSuper = true)
@TableName("sy_bpm_user_signature")
public class BpmUserSignatureDO extends BpmBaseDO {

    /**
     * 用户ID
     */
    private Long userId;

    /**
     * 签章名称（如：默认手写签名）
     */
    private String name;

    /**
     * 类型：1-手写签名 2-个人名章
     */
    private Integer signType;

    /**
     * 透明底 PNG/SVG 图片 URL
     */
    private String imageUrl;

    /**
     * 是否默认签章
     */
    private Boolean isDefault;

    /**
     * 状态：0-启用 1-停用
     */
    private Integer status;
}
