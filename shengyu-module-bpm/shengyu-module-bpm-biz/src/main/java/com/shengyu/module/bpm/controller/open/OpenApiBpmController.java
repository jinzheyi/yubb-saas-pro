package com.shengyu.module.bpm.controller.open;

import com.shengyu.framework.bpm.common.exception.BpmException;
import com.shengyu.framework.bpm.core.core.BpmCreator;
import com.shengyu.framework.bpm.core.entity.BpmHisInstance;
import com.shengyu.framework.bpm.core.BpmEngine;
import com.shengyu.framework.common.pojo.CommonResult;
import com.shengyu.framework.tenant.core.context.TenantContextHolder;
import com.shengyu.module.bpm.controller.admin.vo.dto.BpmOpenAppSaveDTO;
import com.shengyu.module.bpm.controller.admin.vo.dto.ProcessStartDTO;
import com.shengyu.module.bpm.controller.admin.vo.dto.TaskApprovalDTO;
import com.shengyu.module.bpm.dal.dataobject.BpmOpenApp;
import com.shengyu.module.bpm.framework.openapi.BpmOpenApiSignatureUtil;
import com.shengyu.module.bpm.service.IBpmOpenAppService;
import com.shengyu.module.bpm.service.IBpmProcessService;
import com.shengyu.module.bpm.service.IBpmProcessTaskService;
import io.swagger.v3.oas.annotations.Operation;
import io.swagger.v3.oas.annotations.tags.Tag;
import lombok.extern.slf4j.Slf4j;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.data.redis.core.StringRedisTemplate;
import org.springframework.validation.annotation.Validated;
import org.springframework.web.bind.annotation.*;
import org.springframework.web.util.ContentCachingRequestWrapper;

import jakarta.annotation.Resource;
import jakarta.servlet.http.HttpServletRequest;
import java.io.Reader;
import java.nio.charset.StandardCharsets;
import java.util.HashMap;
import java.util.Map;
import java.util.concurrent.ConcurrentHashMap;
import java.util.concurrent.TimeUnit;

/**
 * 流程 OpenAPI（第三方系统接入）。
 *
 * <p>鉴权：HMAC-SHA256 签名。请求头：
 * <ul>
 *   <li>{@code X-Bpm-AppKey} 应用 AppKey</li>
 *   <li>{@code X-Bpm-Timestamp} Unix 秒级时间戳（误差 ≤ 300s）</li>
 *   <li>{@code X-Bpm-Nonce} 随机数</li>
 *   <li>{@code X-Bpm-Signature} = HMAC-SHA256(appSecret, METHOD\nPATH\nTIMESTAMP\nNONCE\nSHA256(body))</li>
 * </ul>
 * 授权范围 scopes：process:start / process:query / task:approve / task:reject（应用配置 {@code *} 为全部）。</p>
 */
@Tag(name = "流程 OpenAPI（第三方接入）")
@Slf4j
@RestController
@RequestMapping("/open-api/bpm")
public class OpenApiBpmController {

    private static final long NONCE_TTL_SECONDS = 600L;
    private static final int LOCAL_NONCE_MAX_SIZE = 10_000;
    private final ConcurrentHashMap<String, Long> localNonceCache = new ConcurrentHashMap<>();

    @Resource
    private IBpmOpenAppService openAppService;
    @Resource
    private IBpmProcessService bpmProcessService;
    @Resource
    private IBpmProcessTaskService processTaskService;
    @Resource
    private BpmEngine bpmEngine;
    @Autowired(required = false)
    private StringRedisTemplate stringRedisTemplate;

    @Operation(summary = "发起流程（scope: process:start）")
    @PostMapping("/process/start")
    public CommonResult<Long> startProcess(@Validated @RequestBody OpenApiStartReq req, HttpServletRequest request) {
        Long prevTenantId = TenantContextHolder.getTenantId();
        try {
            BpmOpenApp app = auth(request, "process:start");
            BpmCreator creator = buildCreator(app, req.getOperatorId(), req.getOperatorName());
            ProcessStartDTO dto = new ProcessStartDTO();
            dto.setProcessId(req.getProcessId());
            dto.setProcessForm(req.getProcessForm());
            dto.setBusinessKey(req.getBusinessKey());
            Long instanceId = bpmProcessService.launchProcess(dto, creator, false);
            return CommonResult.success(instanceId);
        } finally {
            restoreTenantContext(prevTenantId);
        }
    }

    @Operation(summary = "查询流程实例状态（scope: process:query）")
    @GetMapping("/process/get")
    public CommonResult<Map<String, Object>> getProcess(@RequestParam("instanceId") Long instanceId, HttpServletRequest request) {
        Long prevTenantId = TenantContextHolder.getTenantId();
        try {
            auth(request, "process:query");
            BpmHisInstance hisInstance = bpmEngine.queryService().getHistInstance(instanceId);
            if (hisInstance == null) {
                throw new BpmException("流程实例不存在：" + instanceId);
            }
            Map<String, Object> result = new HashMap<>();
            result.put("instanceId", hisInstance.getId());
            result.put("processId", hisInstance.getProcessId());
            result.put("instanceNo", hisInstance.getInstanceNo());
            result.put("instanceState", hisInstance.getInstanceState());
            result.put("currentNodeName", hisInstance.getCurrentNodeName());
            result.put("createId", hisInstance.getCreateId());
            result.put("createTime", hisInstance.getCreateTime());
            result.put("businessKey", hisInstance.getBusinessKey());
            return CommonResult.success(result);
        } finally {
            restoreTenantContext(prevTenantId);
        }
    }

    @Operation(summary = "同意任务（scope: task:approve）")
    @PostMapping("/task/approve")
    public CommonResult<Boolean> approveTask(@Validated @RequestBody OpenApiTaskReq req, HttpServletRequest request) {
        Long prevTenantId = TenantContextHolder.getTenantId();
        try {
            BpmOpenApp app = auth(request, "task:approve");
            TaskApprovalDTO dto = new TaskApprovalDTO();
            dto.setTaskId(req.getTaskId());
            dto.setContent(req.getOpinion());
            dto.setArgs(req.getArgs());
            dto.setBpmCreator(buildCreator(app, req.getOperatorId(), req.getOperatorName()));
            // 严禁传 isMonitor=true，必须校验 operatorId 是否为该任务合法处理人/角色/部门
            return CommonResult.success(processTaskService.consent(dto, false));
        } finally {
            restoreTenantContext(prevTenantId);
        }
    }

    @Operation(summary = "拒绝任务（scope: task:reject）")
    @PostMapping("/task/reject")
    public CommonResult<Boolean> rejectTask(@Validated @RequestBody OpenApiTaskReq req, HttpServletRequest request) {
        Long prevTenantId = TenantContextHolder.getTenantId();
        try {
            BpmOpenApp app = auth(request, "task:reject");
            TaskApprovalDTO dto = new TaskApprovalDTO();
            dto.setTaskId(req.getTaskId());
            dto.setContent(req.getOpinion());
            dto.setBpmCreator(buildCreator(app, req.getOperatorId(), req.getOperatorName()));
            // 严禁传 isMonitor=true，必须校验 operatorId 是否为该任务合法处理人/角色/部门
            return CommonResult.success(processTaskService.refuse(
                    convertToRefuse(dto), false));
        } finally {
            restoreTenantContext(prevTenantId);
        }
    }

    private void restoreTenantContext(Long prevTenantId) {
        if (prevTenantId != null) {
            TenantContextHolder.setTenantId(prevTenantId);
        } else {
            TenantContextHolder.clear();
        }
    }

    // ==================== 鉴权 ====================

    private BpmOpenApp auth(HttpServletRequest request, String scope) {
        com.shengyu.framework.bpm.core.license.BpmLicenseGuard.assertFeature(
                com.shengyu.framework.bpm.core.license.BpmLicenseFeature.BPM_OPENAPI, "开放平台 OpenAPI");
        String appKey = request.getHeader("X-Bpm-AppKey");
        String timestamp = request.getHeader("X-Bpm-Timestamp");
        String nonce = request.getHeader("X-Bpm-Nonce");
        String signature = request.getHeader("X-Bpm-Signature");
        if (appKey == null || timestamp == null || signature == null || nonce == null || nonce.trim().isEmpty()) {
            throw new BpmException("OpenAPI 鉴权失败：缺少签名请求头");
        }
        // 跨租户查询应用（AppKey 全局唯一），需忽略租户行级过滤
        final java.util.concurrent.atomic.AtomicReference<BpmOpenApp> appRef = new java.util.concurrent.atomic.AtomicReference<>();
        com.shengyu.framework.tenant.core.util.TenantUtils.executeIgnore(() -> appRef.set(openAppService.getByAppKey(appKey)));
        BpmOpenApp app = appRef.get();
        if (app == null) {
            throw new BpmException("OpenAPI 鉴权失败：AppKey 不存在");
        }
        if (app.getStatus() != null && app.getStatus() != 0) {
            throw new BpmException("OpenAPI 鉴权失败：应用已禁用");
        }
        if (app.getExpireTime() != null && app.getExpireTime().isBefore(java.time.LocalDateTime.now())) {
            throw new BpmException("OpenAPI 鉴权失败：密钥已过期");
        }
        // IP 白名单
        if (app.getAllowedIps() != null && !app.getAllowedIps().trim().isEmpty()) {
            String ip = clientIp(request);
            boolean allowed = java.util.Arrays.stream(app.getAllowedIps().split(","))
                    .map(String::trim).anyMatch(v -> v.equals(ip));
            if (!allowed) {
                throw new BpmException("OpenAPI 鉴权失败：IP 不在白名单内");
            }
        }
        String body = readBody(request);
        boolean ok = BpmOpenApiSignatureUtil.verify(app.getAppSecret(), request.getMethod(),
                request.getRequestURI(), timestamp, nonce, body, signature);
        if (!ok) {
            throw new BpmException("OpenAPI 鉴权失败：签名校验不通过");
        }
        // Nonce 防重放（600s TTL）
        checkAndRecordNonce(appKey, nonce.trim());
        // scope 校验
        String scopes = app.getScopes() == null ? "*" : app.getScopes();
        if (!"*".equals(scopes.trim())) {
            boolean allowed = java.util.Arrays.stream(scopes.split(","))
                    .map(String::trim).anyMatch(v -> v.equals(scope));
            if (!allowed) {
                throw new BpmException("OpenAPI 鉴权失败：应用无 " + scope + " 权限");
            }
        }
        // 恢复租户上下文（开放接口无登录态，必须绑定有效租户）
        if (app.getTenantId() == null) {
            throw new BpmException("OpenAPI 鉴权失败：应用未绑定租户");
        }
        TenantContextHolder.setTenantId(app.getTenantId());
        return app;
    }

    private BpmCreator buildCreator(BpmOpenApp app, Long operatorId, String operatorName) {
        if (operatorId == null) {
            throw new BpmException("operatorId 不能为空");
        }
        String name = operatorName != null && !operatorName.isEmpty() ? operatorName : String.valueOf(operatorId);
        return BpmCreator.of(app.getTenantId(), String.valueOf(operatorId), name);
    }

    private void checkAndRecordNonce(String appKey, String nonce) {
        String key = "bpm:openapi:nonce:" + appKey + ":" + nonce;
        if (stringRedisTemplate != null) {
            try {
                Boolean absent = stringRedisTemplate.opsForValue().setIfAbsent(key, "1", NONCE_TTL_SECONDS, TimeUnit.SECONDS);
                if (!Boolean.TRUE.equals(absent)) {
                    throw new BpmException("OpenAPI 鉴权失败：重复请求（Nonce 已使用）");
                }
                return;
            } catch (BpmException e) {
                throw e;
            } catch (Exception e) {
                log.warn("[OpenApiBpmController] Redis Nonce 去重不可用，降级本地缓存: {}", e.getMessage());
            }
        }
        long now = System.currentTimeMillis();
        long expireAt = now + NONCE_TTL_SECONDS * 1000L;
        if (localNonceCache.size() > LOCAL_NONCE_MAX_SIZE) {
            localNonceCache.entrySet().removeIf(entry -> entry.getValue() <= now);
        }
        Long prev = localNonceCache.putIfAbsent(key, expireAt);
        if (prev != null) {
            if (prev > now) {
                throw new BpmException("OpenAPI 鉴权失败：重复请求（Nonce 已使用）");
            }
            if (!localNonceCache.replace(key, prev, expireAt)) {
                throw new BpmException("OpenAPI 鉴权失败：重复请求（Nonce 已使用）");
            }
        }
    }

    private String readBody(HttpServletRequest request) {
        try {
            if (request instanceof ContentCachingRequestWrapper) {
                byte[] bytes = ((ContentCachingRequestWrapper) request).getContentAsByteArray();
                if (bytes != null && bytes.length > 0) {
                    return new String(bytes, StandardCharsets.UTF_8);
                }
            }
            StringBuilder sb = new StringBuilder();
            Reader reader = request.getReader();
            char[] buf = new char[4096];
            int len;
            while ((len = reader.read(buf)) != -1) {
                sb.append(buf, 0, len);
            }
            return sb.toString();
        } catch (Exception e) {
            return "";
        }
    }

    private String clientIp(HttpServletRequest request) {
        // 不盲信客户端可伪造的 X-Forwarded-For 头，直接取连接来源地址（需反代透传时由服务端 TrustedProxy/ForwardedHeaderFilter 统一处理）
        return request.getRemoteAddr();
    }

    private com.shengyu.module.bpm.controller.admin.vo.dto.TaskRefuseDTO convertToRefuse(TaskApprovalDTO dto) {
        com.shengyu.module.bpm.controller.admin.vo.dto.TaskRefuseDTO refuse = new com.shengyu.module.bpm.controller.admin.vo.dto.TaskRefuseDTO();
        refuse.setTaskId(dto.getTaskId());
        refuse.setContent(dto.getContent());
        refuse.setBpmCreator(dto.getBpmCreator());
        return refuse;
    }

    // ==================== 请求体 ====================

    /** 发起流程请求 */
    @lombok.Data
    public static class OpenApiStartReq {
        @jakarta.validation.constraints.NotNull(message = "processId 不能为空")
        private Long processId;
        private String businessKey;
        @jakarta.validation.constraints.NotNull(message = "processForm 不能为空")
        private String processForm;
        @jakarta.validation.constraints.NotNull(message = "operatorId 不能为空")
        private Long operatorId;
        private String operatorName;
    }

    /** 任务审批请求 */
    @lombok.Data
    public static class OpenApiTaskReq {
        @jakarta.validation.constraints.NotNull(message = "taskId 不能为空")
        private Long taskId;
        private String opinion;
        private Map<String, Object> args;
        @jakarta.validation.constraints.NotNull(message = "operatorId 不能为空")
        private Long operatorId;
        private String operatorName;
    }
}
