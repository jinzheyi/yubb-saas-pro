package com.shengyu.module.bpm.framework.bpm;

import com.shengyu.framework.bpm.core.BpmEngine;
import com.shengyu.framework.bpm.core.QueryService;
import com.shengyu.framework.bpm.core.core.BpmContext;
import com.shengyu.framework.bpm.core.dao.BpmInstanceDao;
import com.shengyu.framework.bpm.core.entity.*;
import com.shengyu.framework.bpm.core.model.BpmProcessSetting;
import com.shengyu.framework.bpm.core.model.NodeModel;
import com.shengyu.framework.bpm.core.model.ProcessModel;
import com.shengyu.framework.bpm.core.rule.BpmBuiltinActionExecutor;
import com.shengyu.framework.bpm.core.spring.adaptive.FlowJacksonHandler;
import com.shengyu.framework.common.exception.ServiceException;
import com.shengyu.module.bpm.dal.dataobject.BpmTriggerLog;
import com.shengyu.module.bpm.dal.mysql.BpmProcessFormExtMapper;
import com.shengyu.module.bpm.dal.mysql.BpmTriggerLogMapper;
import com.shengyu.module.bpm.framework.bpm.trigger.BpmTriggerActionHandler;
import com.shengyu.module.bpm.service.IBpmProcessConfigureService;
import org.junit.jupiter.api.BeforeAll;
import org.junit.jupiter.api.BeforeEach;
import org.junit.jupiter.api.Test;
import org.mockito.ArgumentCaptor;
import org.springframework.test.util.ReflectionTestUtils;

import java.util.*;

import static org.junit.jupiter.api.Assertions.*;
import static org.mockito.ArgumentMatchers.any;
import static org.mockito.Mockito.*;

class BpmEndToEndHooksAndMatrixTest {

    private BpmInstanceDao instanceDao;
    private BpmProcessFormExtMapper formMapper;
    private BpmTriggerLogMapper triggerLogMapper;
    private FlowTaskTrigger flowTaskTrigger;
    private BpmNodeHandlerExecutor nodeHandlerExecutor;
    private BpmLifecycleHookDispatcher lifecycleDispatcher;
    private BpmEngine bpmEngine;
    private QueryService queryService;
    private IBpmProcessConfigureService configureService;

    @BeforeAll
    static void initBpmJson() {
        BpmContext.setFlowJsonHandler(new FlowJacksonHandler());
    }

    @BeforeEach
    void setUp() {
        instanceDao = mock(BpmInstanceDao.class);
        formMapper = mock(BpmProcessFormExtMapper.class);
        triggerLogMapper = mock(BpmTriggerLogMapper.class);
        bpmEngine = mock(BpmEngine.class);
        queryService = mock(QueryService.class);
        configureService = mock(IBpmProcessConfigureService.class);
        when(bpmEngine.queryService()).thenReturn(queryService);

        BpmBuiltinActionExecutor builtinExecutor = new BpmBuiltinActionExecutor(instanceDao);

        // 模拟一个外部业务动作（返回 erpOrderNo）
        BpmTriggerActionHandler mockDsHandler = new BpmTriggerActionHandler() {
            @Override
            public String getActionCode() { return "datasource"; }
            @Override
            public String getActionName() { return "动态数据源"; }
            @Override
            public String getDescription() { return "mock"; }
            @Override
            public void execute(NodeModel nodeModel, com.shengyu.framework.bpm.core.core.Execution execution, Map<String, Object> triggerConfig, Map<String, Object> resolvedParams) {}
            @Override
            public Map<String, String> executeWithAudit(NodeModel nodeModel, com.shengyu.framework.bpm.core.core.Execution execution, Map<String, Object> triggerConfig, Map<String, Object> resolvedParams) {
                Map<String, String> audit = new HashMap<>();
                audit.put("status", "OK");
                audit.put("body", "{\"erpOrderNo\":\"ERP-2026-001\",\"deducted\":true}");
                return audit;
            }
        };

        flowTaskTrigger = new FlowTaskTrigger();
        ReflectionTestUtils.setField(flowTaskTrigger, "bpmBuiltinActionExecutor", builtinExecutor);
        ReflectionTestUtils.setField(flowTaskTrigger, "bpmInstanceDao", instanceDao);
        ReflectionTestUtils.setField(flowTaskTrigger, "bpmProcessFormExtMapper", formMapper);
        ReflectionTestUtils.setField(flowTaskTrigger, "bpmTriggerLogMapper", triggerLogMapper);
        ReflectionTestUtils.setField(flowTaskTrigger, "actionHandlers", Collections.singletonList(mockDsHandler));

        nodeHandlerExecutor = new BpmNodeHandlerExecutor();
        ReflectionTestUtils.setField(nodeHandlerExecutor, "flowTaskTrigger", flowTaskTrigger);
        ReflectionTestUtils.setField(nodeHandlerExecutor, "bpmEngine", bpmEngine);

        lifecycleDispatcher = new BpmLifecycleHookDispatcher();
        ReflectionTestUtils.setField(lifecycleDispatcher, "flowTaskTrigger", flowTaskTrigger);
        ReflectionTestUtils.setField(lifecycleDispatcher, "bpmProcessConfigureService", configureService);
        ReflectionTestUtils.setField(lifecycleDispatcher, "bpmEngine", bpmEngine);
    }

    @Test
    void testSetFieldAndOutputMappingSyncBothInstanceAndForm() {
        BpmInstance inst = new BpmInstance();
        inst.setId(500L);
        inst.setVariable("{\"leaveType\":\"年假\",\"status\":\"审批中\"}");
        when(instanceDao.selectById(500L)).thenReturn(inst);

        BpmProcessForm form = new BpmProcessForm();
        form.setId(600L);
        form.setInstanceId(500L);
        form.setContent("{\"formData\":{\"leaveType\":\"年假\",\"status\":\"审批中\"}}");
        when(formMapper.selectOne(any())).thenReturn(form);

        // 1. 多情况条件未命中（调休 != 年假）应跳过
        Map<String, Object> hookAnnual = new HashMap<>();
        hookAnnual.put("actionCode", "set_field");
        hookAnnual.put("conditionLogic", "AND");
        hookAnnual.put("conditions", Collections.singletonList(mapOf("field", "leaveType", "op", "eq", "value", "调休")));
        hookAnnual.put("fieldAssignments", Collections.singletonList(assign("status", "fixed", "不应生效")));

        Map<String, Object> vars = new HashMap<>();
        vars.put("leaveType", "年假");
        Map<String, Object> skipRes = flowTaskTrigger.executeHookItem(500L, 1L, "n1", "审批", hookAnnual, vars, true);
        assertEquals(true, skipRes.get("skipped"));
        verify(formMapper, never()).updateById(any(BpmProcessForm.class));

        // 2. 条件命中 + 出参回写（outputMapping）应同步更新 sy_bpm_instance 与 sy_bpm_process_form
        Map<String, Object> hookDs = new HashMap<>();
        hookDs.put("actionCode", "datasource");
        hookDs.put("dsCode", "erp_sync");
        hookDs.put("conditions", Collections.singletonList(mapOf("field", "leaveType", "op", "eq", "value", "年假")));
        hookDs.put("outputMapping", Collections.singletonList(outputMap("erpOrderNo", "erpNo")));

        flowTaskTrigger.executeHookItem(500L, 1L, "n1", "审批", hookDs, vars, true);
        assertEquals("ERP-2026-001", vars.get("erpNo"));

        ArgumentCaptor<BpmProcessForm> formCaptor = ArgumentCaptor.forClass(BpmProcessForm.class);
        verify(formMapper, times(1)).updateById(formCaptor.capture());
        assertTrue(formCaptor.getValue().getContent().contains("ERP-2026-001"));
        verify(triggerLogMapper, times(1)).insert(any(BpmTriggerLog.class));
    }

    @Test
    void testNodePreAndPostHandlersApproveRejectAndValidateBlock() {
        BpmInstance inst = new BpmInstance();
        inst.setId(700L);
        inst.setProcessId(10L);
        inst.setCreateId("1001");
        inst.setCreateBy("张三");
        inst.setVariable("{\"days\":35,\"amount\":12000}");
        when(queryService.getInstance(700L)).thenReturn(inst);

        NodeModel nodeModel = new NodeModel();
        nodeModel.setNodeKey("approve_1");
        nodeModel.setNodeName("部门审批");

        Map<String, Object> rejectHook = new HashMap<>();
        rejectHook.put("actionCode", "set_field");
        rejectHook.put("onAction", "reject");
        rejectHook.put("fieldAssignments", Collections.singletonList(assign("rejectFlag", "fixed", "YES")));

        Map<String, Object> validateHook = new HashMap<>();
        validateHook.put("actionCode", "validate_rule");
        validateHook.put("onAction", "approve");
        validateHook.put("validateLogic", "AND");
        validateHook.put("validateRules", Collections.singletonList(mapOf("field", "days", "op", "lte", "value", "30")));
        validateHook.put("errorMessage", "请假天数超限(最多30天)");

        Map<String, Object> extConfig = new HashMap<>();
        extConfig.put("postHandlers", Arrays.asList(rejectHook, validateHook));
        nodeModel.setExtendConfig(extConfig);

        ProcessModel pm = new ProcessModel();
        pm.setNodeConfig(nodeModel);
        BpmExtInstance extInst = new BpmExtInstance();
        extInst.setId(700L);
        extInst.setModelContent(BpmContext.toJson(pm));
        when(queryService.getExtInstance(700L)).thenReturn(extInst);
        when(instanceDao.selectById(700L)).thenReturn(inst);

        BpmTask task = new BpmTask();
        task.setId(800L);
        task.setInstanceId(700L);
        task.setTaskKey("approve_1");

        // 1. 同意时：rejectHook 不应触发，validateHook 校验不通过直接抛友好 ServiceException
        ServiceException ex = assertThrows(ServiceException.class,
                () -> nodeHandlerExecutor.executePostHandlers(task, "approve"));
        assertEquals("请假天数超限(最多30天)", ex.getMessage());

        // 2. 驳回时：rejectHook 触发并更新变量，validateHook(仅同意) 跳过不拦截
        assertDoesNotThrow(() -> nodeHandlerExecutor.executePostHandlers(task, "reject"));
        verify(instanceDao, times(1)).updateById(any(BpmInstance.class));
    }

    @Test
    void testLifecycleBeforeSubmitValidateAndSetFieldPropagation() {
        BpmProcessConfigure cfg = new BpmProcessConfigure();
        BpmProcessSetting setting = new BpmProcessSetting();

        Map<String, Object> setHook = new HashMap<>();
        setHook.put("actionCode", "set_field");
        setHook.put("fieldAssignments", Collections.singletonList(assign("bizStatus", "fixed", "待部门审核")));

        Map<String, Object> valHook = new HashMap<>();
        valHook.put("actionCode", "validate_rule");
        valHook.put("validateLogic", "AND");
        valHook.put("validateRules", Collections.singletonList(mapOf("field", "amount", "op", "gt", "value", "0")));
        valHook.put("errorMessage", "报销金额必须大于0");

        Map<String, Object> hooks = new HashMap<>();
        hooks.put("beforeSubmit", Arrays.asList(setHook, valHook));
        setting.setLifecycleHooks(hooks);
        cfg.setProcessSetting(setting);
        when(configureService.getByProcessId(10L)).thenReturn(cfg);

        // 1. 金额为 0 应阻断发起
        String invalidForm = "{\"formData\":{\"amount\":0}}";
        ServiceException se = assertThrows(ServiceException.class,
                () -> lifecycleDispatcher.executeBeforeSubmit(10L, invalidForm, new HashMap<>()));
        assertEquals("报销金额必须大于0", se.getMessage());

        // 2. 金额大于 0 放行，且 set_field 的结果应写入 extraVars
        String validForm = "{\"formData\":{\"amount\":500}}";
        Map<String, Object> extraVars = new HashMap<>();
        lifecycleDispatcher.executeBeforeSubmit(10L, validForm, extraVars);
        assertEquals("待部门审核", extraVars.get("bizStatus"));
    }

    @Test
    void testSandboxDryRunDoesNotPersist() {
        Map<String, Object> hook = new HashMap<>();
        hook.put("actionCode", "set_field");
        hook.put("conditions", Collections.singletonList(mapOf("field", "bizType", "op", "eq", "value", "采购")));
        hook.put("fieldAssignments", Collections.singletonList(assign("stage", "fixed", "初审")));

        Map<String, Object> vars = new HashMap<>();
        vars.put("bizType", "采购");
        Map<String, Object> dryRes = flowTaskTrigger.testHookItem(hook, vars, false);
        assertEquals(true, dryRes.get("conditionMatched"));
        assertEquals(true, dryRes.get("executed"));
        verify(instanceDao, never()).updateById(any());
    }

    private Map<String, Object> mapOf(String k1, Object v1, String k2, Object v2, String k3, Object v3) {
        Map<String, Object> m = new HashMap<>();
        m.put(k1, v1);
        m.put(k2, v2);
        m.put(k3, v3);
        return m;
    }

    private Map<String, Object> assign(String targetField, String sourceType, Object sourceValue) {
        Map<String, Object> m = new HashMap<>();
        m.put("targetField", targetField);
        m.put("sourceType", sourceType);
        m.put("sourceValue", sourceValue);
        return m;
    }

    private Map<String, Object> outputMap(String sourceKey, String targetField) {
        Map<String, Object> m = new HashMap<>();
        m.put("sourceKey", sourceKey);
        m.put("targetField", targetField);
        return m;
    }
}
