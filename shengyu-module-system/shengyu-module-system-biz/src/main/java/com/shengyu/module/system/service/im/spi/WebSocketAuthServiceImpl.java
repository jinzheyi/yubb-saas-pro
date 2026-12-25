package com.shengyu.module.system.service.im.spi;

import cn.hutool.core.util.StrUtil;
import com.shengyu.framework.websocket.core.security.WebSocketUser;
import com.shengyu.framework.websocket.core.service.AuthService;
import com.shengyu.module.system.dal.dataobject.oauth2.OAuth2AccessTokenDO;
import com.shengyu.module.system.service.oauth2.OAuth2TokenService;
import lombok.extern.slf4j.Slf4j;
import org.springframework.stereotype.Service;

import jakarta.annotation.Resource;

/**
 * System 模块 - WebSocket 认证服务实现
 * 
 * 实现 WebSocket 中间件的 AuthService SPI 接口
 * 负责验证 WebSocket 连接的 Token，支持租户端认证
 * 
 * 认证流程（完全对齐 Web 端）：
 * 1. 调用 OAuth2TokenService.checkAccessToken() 验证 Token
 * 2. checkAccessToken() 内部会：
 *    - 优先从 Redis 缓存获取 Token（性能优化）
 *    - 缓存未命中则从 MySQL 查询
 *    - 使用 DateUtils.isExpired() 检查是否过期
 *    - Token 不存在或已过期会抛出 ServiceException
 * 3. 验证成功后，构建 LoginUser 对象返回
 * 4. WebSocket 中间件将 LoginUser 保存到 Session 中
 * 
 * 与 Web 端认证的对比：
 * - Web 端：通过 Spring Security Filter 拦截 HTTP 请求，验证 Token 后设置到 SecurityContext
 * - IM 端：通过 WebSocket 握手时验证 Token，验证后保存到 NettySession
 * - 共同点：都使用 OAuth2TokenService.checkAccessToken() 验证 Token
 * - 差异点：Web 端需要完整用户信息（权限、角色等），IM 端只需要基本身份信息
 *
 * Bean 命名说明：
 * - 类名：WebSocketAuthServiceImpl
 * - Bean名称：webSocketAuthServiceImpl（Spring自动生成）
 * - 实现接口：com.shengyu.framework.websocket.core.service.AuthService
 * - 不会与 AdminAuthService（不同接口）冲突
 * 
 * 注意：
 * - 不使用 @Primary，因为 AdminAuthService 和 AuthService 是不同的接口
 * - WebSocket 中间件会通过类型自动注入此实现
 *
 * @author 圣钰科技
 */
@Service
@Slf4j
public class WebSocketAuthServiceImpl implements AuthService {

    @Resource
    private OAuth2TokenService oauth2TokenService;

    @Override
    public WebSocketUser validateToken(String accessToken) {
        // 1. 参数校验
        if (StrUtil.isBlank(accessToken)) {
            log.warn("[IM-WebSocketAuth] Token 为空");
            return null;
        }

        try {
            // 2. 验证 Token 有效性（完全对齐 Web 端逻辑）
            OAuth2AccessTokenDO accessTokenDO = oauth2TokenService.checkAccessToken(accessToken);

            // 3. 构建 WebSocketUser 对象（仅携带身份路由所需最小字段）
            WebSocketUser user = new WebSocketUser(
                    accessTokenDO.getUserId(),
                    accessTokenDO.getUserType(),
                    accessTokenDO.getTenantId()
            );

            log.info("[IM-WebSocketAuth] Token 验证成功, userId: {}, tenantId: {}, userType: {}",
                    user.getId(), user.getTenantId(), user.getUserType());

            return user;

        } catch (Exception e) {
            // 4. 异常处理
            // 捕获所有异常，返回 null 表示认证失败
            // WebSocket 中间件会关闭连接并返回认证失败响应
            log.warn("[IM-WebSocketAuth] Token 验证失败: {}", e.getMessage());
            return null;
        }
    }

}
