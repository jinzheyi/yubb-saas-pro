package com.shengyu.module.bpm.service.support;

import com.shengyu.framework.bpm.core.core.BpmContext;
import com.shengyu.framework.bpm.core.model.NodeModel;
import com.shengyu.framework.bpm.core.spring.adaptive.BpmJacksonHandler;
import com.shengyu.framework.common.util.json.JsonUtils;
import org.junit.jupiter.api.BeforeAll;
import org.junit.jupiter.api.Test;

import java.util.*;

import static org.junit.jupiter.api.Assertions.*;

/**
 * Phase 1B 后端业务模块 P0 权限脱敏与安全回归测试。
 */
class BpmPhase1BizRegressionTest {

    @BeforeAll
    static void init() {
        BpmContext.setBpmJsonHandler(new BpmJacksonHandler());
    }

    @Test
    @SuppressWarnings("unchecked")
    void sanitizeForReadRemovesHiddenFieldsAndSubTableHiddenColumns() {
        BpmFormPermissionSanitizer sanitizer = new BpmFormPermissionSanitizer();

        NodeModel node = new NodeModel();
        node.setNodeKey("approve_hr");
        Map<String, Object> ext = new HashMap<>();
        List<Map<String, Object>> formConfig = Arrays.asList(
                Map.of("id", "f_salary", "opera", "2"),
                Map.of("key", "secretRemark", "opera", "2"),
                Map.of("key", "colCost", "opera", "2"),
                Map.of("key", "reason", "opera", "0")
        );
        ext.put("formConfig", formConfig);
        node.setExtendConfig(ext);

        String formContent = """
                {
                  "formStructure": {
                    "list": [
                      {"id": "f_salary", "key": "salary"},
                      {"id": "f_reason", "key": "reason"}
                    ]
                  },
                  "formData": {
                    "salary": 50000,
                    "secretRemark": "高风险",
                    "reason": "请假3天",
                    "items": [
                      {"itemName": "电脑", "colCost": 8000}
                    ]
                  }
                }
                """;

        // 普通审批人读取：必须剔除隐藏字段 salary（通过 id->key 映射）、secretRemark 和子表隐藏列 colCost
        String sanitized = sanitizer.sanitizeForRead(formContent, node, false);
        Map<String, Object> parsed = JsonUtils.parseObject(sanitized, Map.class);
        Map<String, Object> formData = (Map<String, Object>) parsed.get("formData");
        assertFalse(formData.containsKey("salary"), "隐藏字段 salary 不得返回给普通审批人");
        assertFalse(formData.containsKey("secretRemark"), "隐藏字段 secretRemark 不得返回给普通审批人");
        assertEquals("请假3天", formData.get("reason"), "只读字段 reason 应保留");

        List<Map<String, Object>> items = (List<Map<String, Object>>) formData.get("items");
        assertEquals(1, items.size());
        assertFalse(items.get(0).containsKey("colCost"), "子表隐藏列 colCost 不得返回给普通审批人");
        assertEquals("电脑", items.get(0).get("itemName"));

        // 运维监控模式：保留原始完整数据
        String monitorResult = sanitizer.sanitizeForRead(formContent, node, true);
        assertEquals(formContent, monitorResult);
    }
}
