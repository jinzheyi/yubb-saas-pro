package com.shengyu.module.system.controller.admin.auth;

import com.shengyu.framework.common.exception.ServiceException;
import com.shengyu.framework.common.pojo.CommonResult;
import com.shengyu.framework.common.util.json.JsonUtils;
import com.shengyu.framework.security.core.LoginUser;
import com.shengyu.framework.tenant.core.context.TenantContextHolder;
import com.shengyu.module.system.controller.admin.auth.vo.AuthLoginRespVO;
import com.shengyu.module.system.controller.admin.user.vo.user.UserRespVO;
import com.shengyu.framework.common.enums.logger.LoginLogTypeEnum;
import com.shengyu.module.system.service.auth.AdminAuthService;
import com.shengyu.module.system.service.user.AdminUserService;
import org.junit.jupiter.api.AfterEach;
import org.junit.jupiter.api.BeforeEach;
import org.junit.jupiter.api.Test;
import org.junit.jupiter.api.extension.ExtendWith;
import org.mockito.InjectMocks;
import org.mockito.Mock;
import org.mockito.junit.jupiter.MockitoExtension;
import org.springframework.data.redis.core.StringRedisTemplate;
import org.springframework.data.redis.core.ValueOperations;
import org.springframework.security.authentication.UsernamePasswordAuthenticationToken;
import org.springframework.security.core.context.SecurityContextHolder;
import org.springframework.test.util.ReflectionTestUtils;

import java.lang.reflect.Proxy;
import java.time.Duration;
import java.util.HashMap;
import java.util.Map;

import static org.junit.jupiter.api.Assertions.*;
import static org.mockito.Mockito.*;

@ExtendWith(MockitoExtension.class)
class AuthQrControllerTest {

    @InjectMocks
    private AuthQrController authQrController;

    @Mock
    private AdminUserService adminUserService;
    @Mock
    private AdminAuthService adminAuthService;

    private final Map<String, String> redisStore = new HashMap<>();

    @BeforeEach
    @SuppressWarnings("unchecked")
    void setUp() {
        ValueOperations<String, String> ops = (ValueOperations<String, String>) Proxy.newProxyInstance(
                ValueOperations.class.getClassLoader(),
                new Class<?>[]{ValueOperations.class},
                (proxy, method, args) -> {
                    if ("set".equals(method.getName()) && args != null && args.length >= 2) {
                        redisStore.put((String) args[0], (String) args[1]);
                        return null;
                    }
                    if ("get".equals(method.getName()) && args != null && args.length >= 1) {
                        return redisStore.get((String) args[0]);
                    }
                    return null;
                });
        StringRedisTemplate stubRedis = new StringRedisTemplate() {
            @Override
            public ValueOperations<String, String> opsForValue() {
                return ops;
            }

            @Override
            public Boolean delete(String key) {
                return redisStore.remove(key) != null;
            }
        };
        ReflectionTestUtils.setField(authQrController, "stringRedisTemplate", stubRedis);
    }

    @AfterEach
    void tearDown() {
        SecurityContextHolder.clearContext();
        TenantContextHolder.clear();
        redisStore.clear();
    }

    private void mockLoginUser(Long userId, Long saasUserId, Long tenantId) {
        LoginUser loginUser = new LoginUser();
        loginUser.setId(userId);
        loginUser.setTenantId(tenantId);
        SecurityContextHolder.getContext().setAuthentication(
                new UsernamePasswordAuthenticationToken(loginUser, null));
        TenantContextHolder.setTenantId(tenantId);
        UserRespVO userRespVO = new UserRespVO();
        userRespVO.setId(userId);
        userRespVO.setSaasUserId(saasUserId);
        userRespVO.setNickname("测试用户");
        userRespVO.setAvatar("https://example.com/avatar.png");
        lenient().when(adminUserService.getUser(userId)).thenReturn(userRespVO);
    }

    @Test
    void testFullQrLoginLifecycleSuccess() {
        // 1. Web 生成二维码
        CommonResult<AuthQrController.QrGenerateRespVO> genRes = authQrController.generate();
        assertTrue(genRes.isSuccess());
        String qrId = genRes.getData().getQrId();
        String qrSecret = genRes.getData().getQrSecret();
        assertTrue(genRes.getData().getQrContent().startsWith("sylogin://qr?id="));

        // 2. App 扫码
        mockLoginUser(10L, 100L, 200L);
        AuthQrController.QrIdReqVO scanReq = new AuthQrController.QrIdReqVO();
        scanReq.setQrId(qrId);
        CommonResult<AuthQrController.QrScanRespVO> scanRes = authQrController.scan(scanReq);
        assertEquals(200L, scanRes.getData().getCurrentTenantId());

        // 3. Web 轮询状态为 SCANNED
        CommonResult<AuthQrController.QrPollRespVO> pollScanned = authQrController.poll(qrId, qrSecret);
        assertEquals("SCANNED", pollScanned.getData().getStatus());
        assertEquals("测试用户", pollScanned.getData().getNickname());
        assertNull(pollScanned.getData().getTicket());

        // 4. App 确认登录
        AuthQrController.QrConfirmReqVO confirmReq = new AuthQrController.QrConfirmReqVO();
        confirmReq.setQrId(qrId);
        confirmReq.setTenantId(300L);
        assertTrue(authQrController.confirm(confirmReq).getData());

        // 5. Web 轮询获得 CONFIRMED 与 ticket
        CommonResult<AuthQrController.QrPollRespVO> pollConfirmed = authQrController.poll(qrId, qrSecret);
        assertEquals("CONFIRMED", pollConfirmed.getData().getStatus());
        assertNotNull(pollConfirmed.getData().getTicket());

        // 6. Web 兑换 Token 并单次销毁会话
        AuthLoginRespVO expectedToken = new AuthLoginRespVO();
        expectedToken.setAccessToken("web-token-123");
        when(adminAuthService.loginBySaasUserId(100L, 300L, LoginLogTypeEnum.LOGIN_SOCIAL))
                .thenReturn(expectedToken);

        AuthQrController.QrExchangeReqVO exchangeReq = new AuthQrController.QrExchangeReqVO();
        exchangeReq.setQrId(qrId);
        exchangeReq.setQrSecret(qrSecret);
        exchangeReq.setTicket(pollConfirmed.getData().getTicket());
        CommonResult<AuthLoginRespVO> exchangeRes = authQrController.exchange(exchangeReq);
        assertEquals("web-token-123", exchangeRes.getData().getAccessToken());
        assertFalse(redisStore.containsKey("auth:qr:session:" + qrId));
    }

    @Test
    void testPollWithInvalidSecretThrowsForbidden() {
        AuthQrController.QrGenerateRespVO gen = authQrController.generate().getData();
        assertThrows(ServiceException.class, () -> authQrController.poll(gen.getQrId(), "wrong-secret"));
    }

    @Test
    void testPollExpiredReturnsExpiredStatus() {
        CommonResult<AuthQrController.QrPollRespVO> res = authQrController.poll("non-existent", "any");
        assertEquals("EXPIRED", res.getData().getStatus());
    }

    @Test
    void testConfirmByDifferentUserThrowsForbidden() {
        AuthQrController.QrGenerateRespVO gen = authQrController.generate().getData();
        mockLoginUser(10L, 100L, 200L);
        AuthQrController.QrIdReqVO scanReq = new AuthQrController.QrIdReqVO();
        scanReq.setQrId(gen.getQrId());
        authQrController.scan(scanReq);

        // 切换为另一个 saasUserId 尝试确认
        mockLoginUser(11L, 999L, 200L);
        AuthQrController.QrConfirmReqVO confirmReq = new AuthQrController.QrConfirmReqVO();
        confirmReq.setQrId(gen.getQrId());
        assertThrows(ServiceException.class, () -> authQrController.confirm(confirmReq));
    }

    @Test
    void testCancelUpdatesStatusToCancelled() {
        AuthQrController.QrGenerateRespVO gen = authQrController.generate().getData();
        mockLoginUser(10L, 100L, 200L);
        AuthQrController.QrIdReqVO req = new AuthQrController.QrIdReqVO();
        req.setQrId(gen.getQrId());
        authQrController.scan(req);
        authQrController.cancel(req);

        AuthQrController.QrPollRespVO poll = authQrController.poll(gen.getQrId(), gen.getQrSecret()).getData();
        assertEquals("CANCELLED", poll.getStatus());
        assertNotNull(JsonUtils.parseObject(redisStore.get("auth:qr:session:" + gen.getQrId()), AuthQrController.QrSession.class));
    }
}
