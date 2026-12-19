package com.shengyu.module.bpm.dal.dataobject;

import com.baomidou.mybatisplus.annotation.TableName;
import com.shengyu.framework.bpm.core.entity.BpmBaseDO;
import lombok.Data;
import lombok.EqualsAndHashCode;

import java.time.LocalDateTime;

/**
 * 流程 OpenAPI 第三方应用（HMAC-SHA256 签名鉴权）
 */
@Data
@EqualsAndHashCode(callSuper = true)
@TableName("sy_bpm_open_app")
public class BpmOpenApp extends BpmBaseDO {

    /** 应用 AppKey */
    private String appKey;

    /** 应用 AppSecret（HMAC-SHA256 签名密钥） */
    private String appSecret;

    /** 应用名称 */
    private String name;

    /** 状态：0 开启 1 禁用 */
    private Integer status;

    /** 授权范围，逗号分隔，* 为全部 */
    private String scopes;

    /** IP 白名单，逗号分隔，空表示不限制 */
    private String allowedIps;

    /** 密钥过期时间，NULL 表示长期有效 */
    private LocalDateTime expireTime;

    /** 备注 */
    private String remark;
}
