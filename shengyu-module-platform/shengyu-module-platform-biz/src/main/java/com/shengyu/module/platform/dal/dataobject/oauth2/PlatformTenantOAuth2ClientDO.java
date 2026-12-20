package com.shengyu.module.platform.dal.dataobject.oauth2;

import com.baomidou.mybatisplus.annotation.KeySequence;
import com.baomidou.mybatisplus.annotation.TableField;
import com.baomidou.mybatisplus.annotation.TableId;
import com.baomidou.mybatisplus.annotation.TableName;
import com.baomidou.mybatisplus.extension.handlers.JacksonTypeHandler;
import com.shengyu.framework.common.enums.CommonStatusEnum;
import com.shengyu.framework.mybatis.core.dataobject.BaseDO;
import lombok.Data;
import lombok.EqualsAndHashCode;

import java.util.List;

/**
 * 租户级 OAuth2 客户端覆盖配置 DO
 *
 * 表名前缀 tenant 已在 shengyu.tenant.ignore-tables-prefix 中（全局表），
 * 行内显式携带 tenant_id，由业务代码自行按租户过滤。
 *
 * 校验顺序：本表（租户覆盖）→ platform_oauth2_client（全局默认回退）。
 * 仅允许覆盖 secret / token 有效期 / redirect_uris / 状态 / 名称，
 * 授权类型与授权范围一律继承全局配置，避免覆盖后 scope 收窄导致误拒。
 *
 * @author 圣钰科技
 */
@TableName(value = "tenant_oauth2_client", autoResultMap = true)
@KeySequence("tenant_oauth2_client_seq") // 用于 Oracle、PostgreSQL、Kingbase、DB2、H2 数据库的主键自增。如果是 MySQL 等数据库，可不写。
@Data
@EqualsAndHashCode(callSuper = true)
public class PlatformTenantOAuth2ClientDO extends BaseDO {

    /**
     * 编号，数据库自增
     */
    @TableId
    private Long id;
    /**
     * 租户编号
     */
    private Long tenantId;
    /**
     * 客户端编号
     *
     * 当前仅支持 tenant / tenant_im_uniappx
     */
    private String clientId;
    /**
     * 客户端密钥（null = 沿用全局）
     */
    private String secret;
    /**
     * 应用名
     */
    private String name;
    /**
     * 状态
     *
     * 枚举 {@link CommonStatusEnum}
     */
    private Integer status;
    /**
     * 访问令牌的有效期（秒）
     */
    private Integer accessTokenValiditySeconds;
    /**
     * 刷新令牌的有效期（秒）
     */
    private Integer refreshTokenValiditySeconds;
    /**
     * 可重定向的 URI 地址（null = 沿用全局）
     */
    @TableField(typeHandler = JacksonTypeHandler.class)
    private List<String> redirectUris;

}
