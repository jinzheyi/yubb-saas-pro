package com.shengyu.module.bpm.service.support;

import com.shengyu.framework.bpm.common.enums.InstanceState;
import com.shengyu.framework.bpm.core.model.NodeModel;
import com.shengyu.framework.bpm.core.model.ProcessModel;
import com.shengyu.framework.bpm.kernel.SyBpmEngineException;
import org.junit.jupiter.api.Test;

import java.util.Arrays;
import java.util.Collections;
import java.util.HashMap;
import java.util.Map;

import static org.junit.jupiter.api.Assertions.*;

/**
 * 验证 BpmSubFormSupport 与 BpmInstanceControlSupport 核心行为。
 *
 * @author 圣钰科技
 */
class BpmSubFormAndControlSupportTest {

    private final BpmSubFormSupport subFormSupport = new BpmSubFormSupport();
    private final BpmInstanceControlSupport controlSupport = new BpmInstanceControlSupport();

    private ProcessModel buildModelWithSubForms(Map<String, Object> extConfig) {
        NodeModel node = new NodeModel();
        node.setNodeKey("approve_1");
        node.setExtendConfig(extConfig);
        ProcessModel pm = new ProcessModel();
        pm.setNodeConfig(node);
        return pm;
    }

    @Test
    void subFormSupport_shouldValidateRequiredAndIsolateWriteBackByTemplate() {
        Map<String, Object> cfg1 = new HashMap<>();
        cfg1.put("templateId", "tpl_1");
        cfg1.put("templateName", "报价单");
        cfg1.put("requiredOnAgree", true);
        cfg1.put("writeBackMappings", Collections.singletonList(
                Map.of("subFieldKey", "total", "targetVarKey", "quoteTotal")));

        Map<String, Object> cfg2 = new HashMap<>();
        cfg2.put("templateId", "tpl_2");
        cfg2.put("templateName", "合同附件");
        cfg2.put("requiredOnAgree", false);
        cfg2.put("writeBackMappings", Collections.singletonList(
                Map.of("subFieldKey", "total", "targetVarKey", "quoteTotal")));

        ProcessModel pm = buildModelWithSubForms(Map.of("subFormConfigs", Arrays.asList(cfg1, cfg2)));

        assertThrows(RuntimeException.class, () -> subFormSupport.validateRequired(pm, "approve_1", ""));

        String snapshot = "{\"subForms\":["
                + "{\"templateId\":\"tpl_1\",\"formData\":{\"total\":880}},"
                + "{\"templateId\":\"tpl_2\",\"formData\":{\"total\":999}}"
                + "]}";
        assertDoesNotThrow(() -> subFormSupport.validateRequired(pm, "approve_1", snapshot));

        Map<String, Object> writeBack = subFormSupport.extractWriteBackArgs(pm, "approve_1", snapshot);
        assertEquals(880, writeBack.get("quoteTotal"), "冲突目标变量应保留先到子表单值");
    }

    @Test
    void instanceControlSupport_shouldDelegateToStateMachineAndGuardPermissions() {
        assertTrue(controlSupport.isActionable(InstanceState.active.getValue()));
        assertFalse(controlSupport.isActionable(InstanceState.suspend.getValue()));
        assertFalse(controlSupport.isActionable(InstanceState.complete.getValue()));

        assertDoesNotThrow(() -> controlSupport.assertTransition(
                InstanceState.active.getValue(), InstanceState.suspend.getValue(), 1L));
        assertThrows(SyBpmEngineException.class, () -> controlSupport.assertTransition(
                InstanceState.complete.getValue(), InstanceState.active.getValue(), 1L));

        assertDoesNotThrow(() -> controlSupport.assertCreatorOrAdmin(false, true, "提前放行"));
        assertThrows(RuntimeException.class, () -> controlSupport.assertCreatorOrAdmin(false, false, "提前放行"));
    }
}
