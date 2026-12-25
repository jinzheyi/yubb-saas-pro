package com.shengyu.module.platform.dal.dataobject.datasource;

import com.baomidou.mybatisplus.annotation.TableId;
import com.baomidou.mybatisplus.annotation.TableName;
import com.shengyu.framework.mybatis.core.dataobject.BaseDO;
import lombok.*;

import java.time.LocalDateTime;

/**
 * 平台租户数据源池配置 DO（控制面表，永走 master 主库）
 *
 * @author 圣钰科技
 */
@TableName("platform_tenant_datasource")
@Data
@EqualsAndHashCode(callSuper = true)
@ToString(callSuper = true, exclude = {"passwordCipher", "sshPasswordCipher", "sshPrivateKeyCipher", "sslTrustStorePwdCipher"})
@Builder
@NoArgsConstructor
@AllArgsConstructor
public class TenantDataSourceDO extends BaseDO {

    @TableId
    private Long id;

    /**
     * 归属租户编号（每租户专属维护，避免跨租户误用）
     */
    private Long tenantId;

    /**
     * 数据源全局唯一 key
     */
    private String dsKey;

    /**
     * 数据源名称
     */
    private String name;

    /**
     * 数据库类型（MYSQL / POSTGRESQL / DM8）
     */
    private String dbType;

    /**
     * JDBC 连接地址
     */
    private String jdbcUrl;

    /**
     * 数据库用户名
     */
    private String username;

    /**
     * AES-256-GCM 密文密码
     */
    private String passwordCipher;

    /**
     * 网络接入模式（DIRECT / SSL / SSH_TUNNEL）
     */
    private String networkMode;

    private String sshHost;
    private Integer sshPort;
    private String sshUsername;
    private String sshPasswordCipher;
    private String sshPrivateKeyCipher;
    private String remoteDbHost;
    private Integer remoteDbPort;

    private String sslTrustStorePath;
    private String sslTrustStorePwdCipher;

    private Integer maxPoolSize;
    private Integer minIdle;
    private Long connectionTimeoutMs;
    private Integer socketTimeoutMs;

    /**
     * 状态（0 启用 1 停用）
     */
    private Integer status;

    /**
     * 健康状态（UNKNOWN / HEALTHY / UNHEALTHY）
     */
    private String healthStatus;

    private LocalDateTime lastCheckTime;
    private String lastCheckMessage;
    private String remark;

}
