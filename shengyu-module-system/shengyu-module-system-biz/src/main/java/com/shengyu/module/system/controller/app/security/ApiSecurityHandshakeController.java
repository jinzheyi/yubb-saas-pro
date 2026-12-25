package com.shengyu.module.system.controller.app.security;

import com.shengyu.framework.common.pojo.CommonResult;
import com.shengyu.framework.tenant.core.aop.TenantIgnore;
import com.shengyu.module.system.framework.security.transport.ApiSecurityKeyService;
import io.swagger.v3.oas.annotations.Operation;
import io.swagger.v3.oas.annotations.tags.Tag;
import lombok.Data;
import lombok.RequiredArgsConstructor;
import org.springframework.validation.annotation.Validated;
import org.springframework.web.bind.annotation.*;

import jakarta.annotation.security.PermitAll;
import jakarta.validation.Valid;
import jakarta.validation.constraints.NotBlank;

import static com.shengyu.framework.common.pojo.CommonResult.success;

/**
 * App 端全链路传输安全握手控制器（RSA-2048-OAEP -> AES-256-GCM 会话密钥协商）
 */
@Tag(name = "用户 App - 传输安全握手")
@RestController
@RequestMapping("/system/security")
@Validated
@RequiredArgsConstructor
public class ApiSecurityHandshakeController {

    private final ApiSecurityKeyService keyService;

    @GetMapping("/public-key")
    @PermitAll
    @TenantIgnore
    @Operation(summary = "获取服务端 RSA-2048 公钥（X.509 SPKI Base64）")
    public CommonResult<PublicKeyRespVO> getPublicKey() {
        PublicKeyRespVO vo = new PublicKeyRespVO();
        vo.setAlgorithm("RSA-OAEP-SHA256");
        vo.setPublicKey(keyService.getPublicKeyBase64());
        return success(vo);
    }

    @PostMapping("/handshake")
    @PermitAll
    @TenantIgnore
    @Operation(summary = "协商 AES-256-GCM 会话密钥")
    public CommonResult<HandshakeRespVO> handshake(@Valid @RequestBody HandshakeReqVO reqVO) {
        ApiSecurityKeyService.HandshakeResult result = keyService.registerSessionKey(reqVO.getEncryptedKey());
        HandshakeRespVO vo = new HandshakeRespVO();
        vo.setKeyId(result.getKeyId());
        vo.setExpireAt(result.getExpireAt());
        return success(vo);
    }

    @Data
    public static class PublicKeyRespVO {
        private String algorithm;
        private String publicKey;
    }

    @Data
    public static class HandshakeReqVO {
        @NotBlank(message = "encryptedKey 不能为空")
        private String encryptedKey;
        private String clientNonce;
    }

    @Data
    public static class HandshakeRespVO {
        private String keyId;
        private long expireAt;
    }

}
