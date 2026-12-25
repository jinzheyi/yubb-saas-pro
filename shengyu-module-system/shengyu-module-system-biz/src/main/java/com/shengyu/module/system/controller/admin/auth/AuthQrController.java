package com.shengyu.module.system.controller.admin.auth;

import cn.hutool.core.util.IdUtil;
import cn.hutool.core.util.StrUtil;
import com.shengyu.framework.common.exception.enums.GlobalErrorCodeConstants;
import com.shengyu.framework.common.pojo.CommonResult;
import com.shengyu.framework.common.util.json.JsonUtils;
import com.shengyu.framework.common.util.servlet.ServletUtils;
import com.shengyu.framework.tenant.core.aop.TenantIgnore;
import com.shengyu.framework.tenant.core.context.TenantContextHolder;
import com.shengyu.module.system.controller.admin.auth.vo.AuthLoginRespVO;
import com.shengyu.module.system.controller.admin.user.vo.user.UserRespVO;
import com.shengyu.framework.common.enums.logger.LoginLogTypeEnum;
import com.shengyu.module.system.service.auth.AdminAuthService;
import com.shengyu.module.system.service.user.AdminUserService;
import io.swagger.v3.oas.annotations.Operation;
import io.swagger.v3.oas.annotations.tags.Tag;
import lombok.Data;
import org.springframework.data.redis.core.StringRedisTemplate;
import org.springframework.validation.annotation.Validated;
import org.springframework.web.bind.annotation.*;

import jakarta.annotation.Resource;
import jakarta.annotation.security.PermitAll;
import jakarta.validation.Valid;
import jakarta.validation.constraints.NotEmpty;
import java.time.Duration;
import java.util.Objects;

import static com.shengyu.framework.common.exception.util.ServiceExceptionUtil.exception0;
import static com.shengyu.framework.common.pojo.CommonResult.success;
import static com.shengyu.framework.security.core.util.SecurityFrameworkUtils.getLoginUserId;

@Tag(name = "管理后台 - 扫码登录")
@RestController
@RequestMapping("/system/auth/qr")
@Validated
public class AuthQrController {

    private static final String QR_REDIS_KEY_PREFIX = "auth:qr:session:";
    private static final String QR_SCHEME_PREFIX = "sylogin://qr?id=";
    private static final long QR_EXPIRE_SECONDS = 180L;
    private static final long TICKET_EXPIRE_SECONDS = 30L;

    @Resource
    private StringRedisTemplate stringRedisTemplate;
    @Resource
    private AdminUserService adminUserService;
    @Resource
    private AdminAuthService adminAuthService;

    @PostMapping("/generate")
    @PermitAll
    @TenantIgnore
    @Operation(summary = "Web 端生成扫码登录二维码")
    public CommonResult<QrGenerateRespVO> generate() {
        String qrId = IdUtil.fastSimpleUUID();
        String qrSecret = IdUtil.fastSimpleUUID();
        QrSession session = new QrSession();
        session.setQrId(qrId);
        session.setQrSecret(qrSecret);
        session.setStatus("PENDING");
        session.setWebIp(ServletUtils.getClientIP());
        session.setWebUserAgent(StrUtil.sub(ServletUtils.getUserAgent(), 0, 120));

        stringRedisTemplate.opsForValue().set(
                QR_REDIS_KEY_PREFIX + qrId,
                JsonUtils.toJsonString(session),
                Duration.ofSeconds(QR_EXPIRE_SECONDS));

        QrGenerateRespVO respVO = new QrGenerateRespVO();
        respVO.setQrId(qrId);
        respVO.setQrSecret(qrSecret);
        respVO.setQrContent(QR_SCHEME_PREFIX + qrId);
        respVO.setExpireSeconds(QR_EXPIRE_SECONDS);
        return success(respVO);
    }

    @GetMapping("/poll")
    @PermitAll
    @TenantIgnore
    @Operation(summary = "Web 端轮询扫码登录状态")
    public CommonResult<QrPollRespVO> poll(@RequestParam("qrId") @NotEmpty String qrId,
                                           @RequestParam("qrSecret") @NotEmpty String qrSecret) {
        QrSession session = getSession(qrId);
        QrPollRespVO respVO = new QrPollRespVO();
        if (session == null) {
            respVO.setStatus("EXPIRED");
            return success(respVO);
        }
        if (!StrUtil.equals(qrSecret, session.getQrSecret())) {
            throw exception0(GlobalErrorCodeConstants.FORBIDDEN.getCode(), "二维码凭证校验失败");
        }
        respVO.setStatus(session.getStatus());
        if ("SCANNED".equals(session.getStatus()) || "CONFIRMED".equals(session.getStatus())) {
            respVO.setNickname(session.getNickname());
            respVO.setAvatar(session.getAvatar());
        }
        if ("CONFIRMED".equals(session.getStatus())) {
            respVO.setTicket(session.getOneTimeTicket());
        }
        return success(respVO);
    }

    @PostMapping("/exchange")
    @PermitAll
    @TenantIgnore
    @Operation(summary = "Web 端凭一次性 ticket 换取登录令牌")
    public CommonResult<AuthLoginRespVO> exchange(@RequestBody @Valid QrExchangeReqVO reqVO) {
        String key = QR_REDIS_KEY_PREFIX + reqVO.getQrId();
        QrSession session = getSession(reqVO.getQrId());
        if (session == null) {
            throw exception0(GlobalErrorCodeConstants.BAD_REQUEST.getCode(), "二维码已过期，请刷新重试");
        }
        if (!StrUtil.equals(reqVO.getQrSecret(), session.getQrSecret())
                || !"CONFIRMED".equals(session.getStatus())
                || !StrUtil.equals(reqVO.getTicket(), session.getOneTimeTicket())
                || session.getSaasUserId() == null) {
            throw exception0(GlobalErrorCodeConstants.FORBIDDEN.getCode(), "扫码登录凭证无效");
        }
        // 单次消费：立即删除会话 Key
        stringRedisTemplate.delete(key);
        return success(adminAuthService.loginBySaasUserId(
                session.getSaasUserId(), session.getTargetTenantId(), LoginLogTypeEnum.LOGIN_SOCIAL));
    }

    @PostMapping("/scan")
    @Operation(summary = "App 端扫描二维码，标记为已扫码")
    public CommonResult<QrScanRespVO> scan(@RequestBody @Valid QrIdReqVO reqVO) {
        QrSession session = getSession(reqVO.getQrId());
        if (session == null) {
            throw exception0(GlobalErrorCodeConstants.BAD_REQUEST.getCode(), "二维码已过期，请刷新后重扫");
        }
        if (!"PENDING".equals(session.getStatus())) {
            throw exception0(GlobalErrorCodeConstants.BAD_REQUEST.getCode(), "二维码已被使用，请刷新后重扫");
        }
        UserRespVO user = adminUserService.getUser(getLoginUserId());
        if (user == null || user.getSaasUserId() == null) {
            throw exception0(GlobalErrorCodeConstants.UNAUTHORIZED.getCode(), "当前登录状态异常");
        }
        session.setStatus("SCANNED");
        session.setSaasUserId(user.getSaasUserId());
        session.setNickname(user.getNickname());
        session.setAvatar(user.getAvatar());
        saveSession(session, QR_EXPIRE_SECONDS);

        QrScanRespVO respVO = new QrScanRespVO();
        respVO.setWebIp(session.getWebIp());
        respVO.setWebDeviceDesc(StrUtil.blankToDefault(session.getWebUserAgent(), "Web 浏览器"));
        respVO.setCurrentTenantId(TenantContextHolder.getTenantId());
        return success(respVO);
    }

    @PostMapping("/confirm")
    @Operation(summary = "App 端确认扫码登录")
    public CommonResult<Boolean> confirm(@RequestBody @Valid QrConfirmReqVO reqVO) {
        QrSession session = getSession(reqVO.getQrId());
        if (session == null) {
            throw exception0(GlobalErrorCodeConstants.BAD_REQUEST.getCode(), "二维码已过期，请刷新后重扫");
        }
        UserRespVO user = adminUserService.getUser(getLoginUserId());
        if (user == null || !Objects.equals(session.getSaasUserId(), user.getSaasUserId())) {
            throw exception0(GlobalErrorCodeConstants.FORBIDDEN.getCode(), "无权确认该二维码");
        }
        if (!"SCANNED".equals(session.getStatus())) {
            throw exception0(GlobalErrorCodeConstants.BAD_REQUEST.getCode(), "二维码状态无效，请重新扫码");
        }
        session.setStatus("CONFIRMED");
        session.setTargetTenantId(reqVO.getTenantId() != null ? reqVO.getTenantId() : TenantContextHolder.getTenantId());
        session.setOneTimeTicket(IdUtil.fastSimpleUUID());
        saveSession(session, TICKET_EXPIRE_SECONDS);
        return success(true);
    }

    @PostMapping("/cancel")
    @Operation(summary = "App 端取消扫码登录")
    public CommonResult<Boolean> cancel(@RequestBody @Valid QrIdReqVO reqVO) {
        QrSession session = getSession(reqVO.getQrId());
        if (session == null) {
            return success(true);
        }
        UserRespVO user = adminUserService.getUser(getLoginUserId());
        if (user != null && Objects.equals(session.getSaasUserId(), user.getSaasUserId())) {
            session.setStatus("CANCELLED");
            saveSession(session, 30L);
        }
        return success(true);
    }

    private QrSession getSession(String qrId) {
        String json = stringRedisTemplate.opsForValue().get(QR_REDIS_KEY_PREFIX + qrId);
        if (StrUtil.isBlank(json)) {
            return null;
        }
        return JsonUtils.parseObject(json, QrSession.class);
    }

    private void saveSession(QrSession session, long ttlSeconds) {
        stringRedisTemplate.opsForValue().set(
                QR_REDIS_KEY_PREFIX + session.getQrId(),
                JsonUtils.toJsonString(session),
                Duration.ofSeconds(ttlSeconds));
    }

    @Data
    public static class QrSession {
        private String qrId;
        private String qrSecret;
        private String status;
        private String webIp;
        private String webUserAgent;
        private Long saasUserId;
        private String nickname;
        private String avatar;
        private Long targetTenantId;
        private String oneTimeTicket;
    }

    @Data
    public static class QrGenerateRespVO {
        private String qrId;
        private String qrSecret;
        private String qrContent;
        private Long expireSeconds;
    }

    @Data
    public static class QrPollRespVO {
        private String status;
        private String nickname;
        private String avatar;
        private String ticket;
    }

    @Data
    public static class QrExchangeReqVO {
        @NotEmpty(message = "qrId 不能为空")
        private String qrId;
        @NotEmpty(message = "qrSecret 不能为空")
        private String qrSecret;
        @NotEmpty(message = "ticket 不能为空")
        private String ticket;
    }

    @Data
    public static class QrIdReqVO {
        @NotEmpty(message = "qrId 不能为空")
        private String qrId;
    }

    @Data
    public static class QrConfirmReqVO {
        @NotEmpty(message = "qrId 不能为空")
        private String qrId;
        private Long tenantId;
    }

    @Data
    public static class QrScanRespVO {
        private String webIp;
        private String webDeviceDesc;
        private Long currentTenantId;
    }

}
