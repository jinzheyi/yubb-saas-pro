package com.shengyu.module.system.service.workbench.spi;

/**
 * [H5 / 第三方微应用扩展骨架预留] 一次性免登票据 SPI
 *
 * <p>遵循 OAuth2 Auth-Code 安全规范：绝不将用户主 AccessToken 拼入 H5 URL，
 * 未来接入自建 H5 或第三方 ISV 应用时，由实现类签发 60 秒一次性 code 供三方服务端换取用户身份。</p>
 *
 * @author 圣钰科技
 */
public interface WorkbenchAppSsoTicketSpi {

    /**
     * 签发 60 秒一次性免登票据 code
     *
     * @param tenantId 租户 ID
     * @param userId   用户 ID
     * @param appCode  应用编码
     * @return 一次性票据 code
     */
    String issueOneTimeAuthCode(Long tenantId, Long userId, String appCode);

}
