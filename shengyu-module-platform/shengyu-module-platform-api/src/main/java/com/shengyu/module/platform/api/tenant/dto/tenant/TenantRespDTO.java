package com.shengyu.module.platform.api.tenant.dto.tenant;

import com.shengyu.framework.common.enums.CommonStatusEnum;
import java.time.LocalDateTime;
import lombok.Data;

/**
 * 租户对象
 *
 * @author 圣钰科技
 * @since 2022/8/6
 */
@Data
public class TenantRespDTO {

    /**
     * 租户编号，自增
     */
    private Long id;
    /**
     * 租户名，唯一
     */
    private String name;
    /**
     * 联系人的用户编号
     */
    private Long contactUserId;
    /**
     * 企业所有者 SaaS 用户编号
     */
    private Long ownerSaasUserId;
    /**
     * 联系人
     */
    private String contactName;
    /**
     * 联系手机
     */
    private String contactMobile;
    /**
     * 租户状态
     *
     * 枚举 {@link CommonStatusEnum}
     */
    private Integer status;
    /**
     * 绑定域名
     */
    private String website;
    /**
     * 租户自定义登录配置（JSON）
     */
    private String loginConfig;
    /**
     * 租户套餐编号
     */
    private Long packageId;
    /**
     * 过期时间
     */
    private LocalDateTime expireTime;
    /**
     * 账号数量
     */
    private Integer accountCount;

}
