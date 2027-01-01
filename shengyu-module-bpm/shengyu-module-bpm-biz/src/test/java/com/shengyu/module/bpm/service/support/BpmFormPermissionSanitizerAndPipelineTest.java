package com.shengyu.module.bpm.service.support;

import com.shengyu.framework.bpm.core.model.NodeModel;
import com.shengyu.framework.common.util.json.JsonUtils;
import com.shengyu.module.bpm.framework.bpm.BpmTaskSubmitGuard;
import org.junit.jupiter.api.Test;
import org.springframework.test.util.ReflectionTestUtils;

import java.util.Arrays;
import java.util.Collections;
import java.util.HashMap;
import java.util.Map;

import static org.junit.jupiter.api.Assertions.*;
import static org.mockito.Mockito.*;

/**
 * 验证 BpmFormPermissionSanitizer 与 BpmTaskCommandPipeline 核心安全与并发行为。
 *
 * @author 圣钰科技
 */
class BpmFormPermissionSanitizerAndPipelineTest {

    private final BpmFormPermissionSanitizer sanitizer = new BpmFormPermissionSanitizer();

    @Test
    @SuppressWarnings("unchecked")
    void sanitize_shouldPreserveStructureAndOnlyMergeEditableFields() {
        String existing = "{\"formStructure\":{\"fields\":[{\"key\":\"amount\"},{\"key\":\"remark\"},{\"key\":\"secret\"}]},\"formData\":{\"amount\":100,\"remark\":\"old\",\"secret\":\"keep\"}}";
        String incoming = "{\"formStructure\":{\"fields\":[]},\"formData\":{\"amount\":999999,\"remark\":\"updated\",\"secret\":\"tampered\"}}";

        NodeModel node = new NodeModel();
        Map<String, Object> ext = new HashMap<>();
        ext.put("formConfig", Arrays.asList(
                Map.of("key", "amount", "opera", "0"),
                Map.of("key", "remark", "opera", "1"),
                Map.of("key", "secret", "opera", "2")
        ));
        node.setExtendConfig(ext);

        String result = sanitizer.sanitize(existing, incoming, node, false, false);
        assertNotNull(result);
        Map<String, Object> parsed = JsonUtils.parseObject(result, Map.class);
        Map<String, Object> data = (Map<String, Object>) parsed.get("formData");
        Map<String, Object> structure = (Map<String, Object>) parsed.get("formStructure");

        assertEquals(3, ((java.util.List<?>) structure.get("fields")).size(), "原 formStructure 不得被篡改");
        assertEquals(100, data.get("amount"), "只读字段不得被修改");
        assertEquals("updated", data.get("remark"), "可编辑字段应允许更新");
        assertEquals("keep", data.get("secret"), "隐藏字段不得被修改");
    }

    @Test
    void sanitize_shouldIgnoreAllFormDataWhenApprovalNodeHasNoEditableFields() {
        String existing = "{\"formStructure\":{},\"formData\":{\"amount\":100}}";
        String incoming = "{\"formStructure\":{},\"formData\":{\"amount\":999}}";
        NodeModel node = new NodeModel();
        node.setExtendConfig(Collections.emptyMap());

        assertNull(sanitizer.sanitize(existing, incoming, node, false, false));
    }

    @Test
    @SuppressWarnings("unchecked")
    void sanitize_shouldAllowFullDataUpdateOnStartOrResubmitButPreserveStructure() {
        String existing = "{\"formStructure\":{\"version\":1},\"formData\":{\"amount\":100}}";
        String incoming = "{\"formStructure\":{\"version\":999},\"formData\":{\"amount\":250}}";

        String result = sanitizer.sanitize(existing, incoming, new NodeModel(), true, false);
        assertNotNull(result);
        Map<String, Object> parsed = JsonUtils.parseObject(result, Map.class);
        assertEquals(1, ((Map<String, Object>) parsed.get("formStructure")).get("version"));
        assertEquals(250, ((Map<String, Object>) parsed.get("formData")).get("amount"));
    }

    @Test
    @SuppressWarnings("unchecked")
    void sanitize_shouldResolveFieldKeyFromStructureWhenFormConfigOnlyHasId() {
        String existing = "{\"formStructure\":{\"fields\":[{\"id\":\"f_reason\",\"key\":\"reason\"},{\"id\":\"f_actual_taken\",\"key\":\"actualTaken\"}]},\"formData\":{\"reason\":\"leave\",\"actualTaken\":\"\"}}";
        String incoming = "{\"formStructure\":{\"fields\":[]},\"formData\":{\"reason\":\"tampered\",\"actualTaken\":\"1\"}}";

        NodeModel node = new NodeModel();
        Map<String, Object> ext = new HashMap<>();
        ext.put("formConfig", Arrays.asList(
                Map.of("id", "f_reason", "opera", "0"),
                Map.of("id", "f_actual_taken", "opera", "1")
        ));
        node.setExtendConfig(ext);

        String result = sanitizer.sanitize(existing, incoming, node, false, false);
        assertNotNull(result);
        Map<String, Object> parsed = JsonUtils.parseObject(result, Map.class);
        Map<String, Object> data = (Map<String, Object>) parsed.get("formData");

        assertEquals("leave", data.get("reason"), "只读字段不得被修改");
        assertEquals("1", data.get("actualTaken"), "仅配置 id 的可编辑字段应通过 formStructure 映射到 key 并保留值");
    }

    @Test
    void pipeline_shouldAlwaysReleaseGuardEvenWhenCommandThrows() {
        BpmTaskSubmitGuard guard = mock(BpmTaskSubmitGuard.class);
        BpmTaskCommandPipeline pipeline = new BpmTaskCommandPipeline();
        ReflectionTestUtils.setField(pipeline, "taskSubmitGuard", guard);

        assertThrows(IllegalStateException.class, () -> pipeline.executeGuarded(88L, () -> {
            throw new IllegalStateException("boom");
        }));

        verify(guard, times(1)).acquire(88L);
        verify(guard, times(1)).releaseIfNoTransaction(88L);
    }
}
