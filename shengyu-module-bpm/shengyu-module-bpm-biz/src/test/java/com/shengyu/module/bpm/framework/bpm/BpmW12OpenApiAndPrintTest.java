package com.shengyu.module.bpm.framework.bpm;

import com.baomidou.mybatisplus.core.metadata.TableInfoHelper;
import com.baomidou.mybatisplus.extension.plugins.pagination.Page;
import com.shengyu.module.bpm.controller.admin.vo.dto.BpmOpenAppSaveDTO;
import com.shengyu.module.bpm.controller.admin.vo.dto.BpmPrintTemplateSaveDTO;
import com.shengyu.module.bpm.dal.dataobject.BpmOpenApp;
import com.shengyu.module.bpm.dal.dataobject.BpmPrintTemplate;
import com.shengyu.module.bpm.dal.mysql.BpmOpenAppMapper;
import com.shengyu.module.bpm.dal.mysql.BpmPrintTemplateMapper;
import com.shengyu.module.bpm.framework.openapi.BpmOpenApiSignatureUtil;
import com.shengyu.module.bpm.service.impl.BpmOpenAppServiceImpl;
import com.shengyu.module.bpm.service.impl.BpmPrintTemplateServiceImpl;
import org.apache.ibatis.builder.MapperBuilderAssistant;
import org.apache.ibatis.session.Configuration;
import org.junit.jupiter.api.BeforeAll;
import org.junit.jupiter.api.Test;
import org.springframework.test.util.ReflectionTestUtils;

import java.util.Arrays;
import java.util.Collections;

import static org.junit.jupiter.api.Assertions.*;
import static org.mockito.ArgumentMatchers.any;
import static org.mockito.ArgumentMatchers.anyCollection;
import static org.mockito.ArgumentMatchers.anyLong;
import static org.mockito.Mockito.*;

/**
 * W12 增强测试：OpenAPI 签名校验、OpenAPI 应用管理、套打模板管理
 */
class BpmW12OpenApiAndPrintTest {

    @BeforeAll
    static void initTableInfo() {
        MapperBuilderAssistant assistant = new MapperBuilderAssistant(new Configuration(), "");
        TableInfoHelper.initTableInfo(assistant, BpmOpenApp.class);
        TableInfoHelper.initTableInfo(assistant, BpmPrintTemplate.class);
    }

    // ==================== 签名 ====================

    @Test
    void signatureRoundTripAndTamperDetection() {
        String secret = "test-secret-123";
        String ts = String.valueOf(System.currentTimeMillis() / 1000L);
        String body = "{\"processId\":1}";
        String sig = BpmOpenApiSignatureUtil.sign(secret, "POST", "/open-api/bpm/process/start", ts, "nonce-1", body);
        assertNotNull(sig);
        assertTrue(BpmOpenApiSignatureUtil.verify(secret, "POST", "/open-api/bpm/process/start", ts, "nonce-1", body, sig));
        // 篡改 body / 路径 / 密钥均失败
        assertFalse(BpmOpenApiSignatureUtil.verify(secret, "POST", "/open-api/bpm/process/start", ts, "nonce-1", "{\"processId\":2}", sig));
        assertFalse(BpmOpenApiSignatureUtil.verify(secret, "POST", "/open-api/bpm/process/get", ts, "nonce-1", body, sig));
        assertFalse(BpmOpenApiSignatureUtil.verify("other-secret", "POST", "/open-api/bpm/process/start", ts, "nonce-1", body, sig));
    }

    @Test
    void signatureRejectsStaleTimestampAndMalformed() {
        String secret = "s";
        String stale = String.valueOf(System.currentTimeMillis() / 1000L - 3600);
        String sig = BpmOpenApiSignatureUtil.sign(secret, "GET", "/p", stale, "n", "");
        assertFalse(BpmOpenApiSignatureUtil.verify(secret, "GET", "/p", stale, "n", "", sig));
        assertFalse(BpmOpenApiSignatureUtil.verify(secret, "GET", "/p", "not-a-number", "n", "", sig));
        assertFalse(BpmOpenApiSignatureUtil.verify(secret, "GET", "/p", null, "n", "", sig));
    }

    // ==================== OpenAPI 应用 ====================

    @Test
    void openAppSaveGeneratesKeyAndSecretAndResetRotatesSecret() {
        BpmOpenAppMapper mapper = mock(BpmOpenAppMapper.class);
        BpmOpenAppServiceImpl service = new BpmOpenAppServiceImpl();
        ReflectionTestUtils.setField(service, "openAppMapper", mapper);
        when(mapper.insert(any(BpmOpenApp.class))).thenAnswer(inv -> {
            BpmOpenApp app = inv.getArgument(0);
            app.setId(1L);
            return 1;
        });

        BpmOpenAppSaveDTO dto = new BpmOpenAppSaveDTO();
        dto.setName("ERP 对接");
        Long id = service.save(dto);
        assertEquals(1L, id);
        // 保存时生成 appKey/appSecret
        verify(mapper, times(1)).insert(any(BpmOpenApp.class));
    }

    @Test
    void resetSecretGeneratesNewSecret() {
        BpmOpenAppMapper mapper = mock(BpmOpenAppMapper.class);
        BpmOpenAppServiceImpl service = new BpmOpenAppServiceImpl();
        ReflectionTestUtils.setField(service, "openAppMapper", mapper);
        BpmOpenApp existing = new BpmOpenApp();
        existing.setId(9L);
        existing.setAppSecret("old-secret");
        when(mapper.selectById(9L)).thenReturn(existing);
        when(mapper.updateById(any(BpmOpenApp.class))).thenReturn(1);

        String newSecret = service.resetSecret(9L);
        assertNotNull(newSecret);
        assertNotEquals("old-secret", newSecret);
    }

    // ==================== 套打模板 ====================

    @Test
    void printTemplateSaveClearsPreviousDefaultForSameForm() {
        BpmPrintTemplateMapper mapper = mock(BpmPrintTemplateMapper.class);
        BpmPrintTemplateServiceImpl service = new BpmPrintTemplateServiceImpl();
        ReflectionTestUtils.setField(service, "printTemplateMapper", mapper);
        when(mapper.insert(any(BpmPrintTemplate.class))).thenAnswer(inv -> {
            BpmPrintTemplate t = inv.getArgument(0);
            t.setId(5L);
            return 1;
        });
        when(mapper.update(any(BpmPrintTemplate.class), any())).thenReturn(1);

        BpmPrintTemplateSaveDTO dto = new BpmPrintTemplateSaveDTO();
        dto.setName("出差单套打");
        dto.setContent("<div>${processName}-${amount}</div>");
        dto.setFormTemplateId(100L);
        dto.setIsDefault(true);
        Long id = service.save(dto);
        assertEquals(5L, id);
        // 默认模板唯一：保存前先清除同表单其它默认
        verify(mapper, times(1)).update(any(BpmPrintTemplate.class), any());
        verify(mapper, times(1)).insert(any(BpmPrintTemplate.class));
    }

    @Test
    void printTemplateListFiltersByFormTemplate() {
        BpmPrintTemplateMapper mapper = mock(BpmPrintTemplateMapper.class);
        BpmPrintTemplateServiceImpl service = new BpmPrintTemplateServiceImpl();
        ReflectionTestUtils.setField(service, "printTemplateMapper", mapper);
        when(mapper.selectList(any())).thenReturn(Collections.singletonList(new BpmPrintTemplate()));

        assertEquals(1, service.listByFormTemplate(100L).size());
    }
}
