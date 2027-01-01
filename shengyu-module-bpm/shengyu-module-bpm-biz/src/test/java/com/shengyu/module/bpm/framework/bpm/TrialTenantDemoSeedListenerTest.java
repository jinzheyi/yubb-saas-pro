package com.shengyu.module.bpm.framework.bpm;

import com.baomidou.mybatisplus.core.metadata.TableInfoHelper;
import com.shengyu.framework.bpm.common.util.BpmJacksonUtils;
import com.shengyu.framework.bpm.core.entity.BpmProcess;
import com.shengyu.framework.bpm.core.entity.BpmProcessConfigure;
import com.shengyu.module.bpm.dal.dataobject.BpmDataSourceDO;
import com.shengyu.module.bpm.dal.dataobject.BpmFormCategory;
import com.shengyu.module.bpm.dal.dataobject.BpmFormTemplate;
import com.shengyu.module.bpm.dal.dataobject.BpmProcessCategory;
import com.shengyu.module.bpm.dal.dataobject.BpmWorkCalendar;
import com.shengyu.module.bpm.dal.mysql.BpmDataSourceMapper;
import com.shengyu.module.bpm.dal.mysql.BpmFormCategoryMapper;
import com.shengyu.module.bpm.dal.mysql.BpmFormTemplateMapper;
import com.shengyu.module.bpm.dal.mysql.BpmProcessCategoryMapper;
import com.shengyu.module.bpm.dal.mysql.BpmProcessConfigureExtMapper;
import com.shengyu.module.bpm.dal.mysql.BpmProcessExtMapper;
import com.shengyu.module.bpm.dal.mysql.BpmWorkCalendarMapper;
import org.apache.ibatis.builder.MapperBuilderAssistant;
import org.apache.ibatis.session.Configuration;
import org.junit.jupiter.api.BeforeAll;
import org.junit.jupiter.api.Test;
import org.springframework.test.util.ReflectionTestUtils;

import java.util.Collections;
import java.util.List;
import java.util.Map;

import static org.junit.jupiter.api.Assertions.*;
import static org.mockito.ArgumentMatchers.any;
import static org.mockito.Mockito.*;

/**
 * 试用企业创建后自动克隆官方示例流程模型单元测试
 */
class TrialTenantDemoSeedListenerTest {

    @BeforeAll
    static void initTableInfo() {
        Configuration config = new Configuration();
        TableInfoHelper.initTableInfo(new MapperBuilderAssistant(config, ""), BpmProcess.class);
        TableInfoHelper.initTableInfo(new MapperBuilderAssistant(config, ""), BpmProcessConfigure.class);
        TableInfoHelper.initTableInfo(new MapperBuilderAssistant(config, ""), BpmFormTemplate.class);
        TableInfoHelper.initTableInfo(new MapperBuilderAssistant(config, ""), BpmFormCategory.class);
        TableInfoHelper.initTableInfo(new MapperBuilderAssistant(config, ""), BpmProcessCategory.class);
        TableInfoHelper.initTableInfo(new MapperBuilderAssistant(config, ""), BpmDataSourceDO.class);
        TableInfoHelper.initTableInfo(new MapperBuilderAssistant(config, ""), BpmWorkCalendar.class);
    }

    @Test
    void testRewriteModelAssigneesReplacesDemoUsers() {
        String rawModel = "{\"key\":\"demo_leave_approval\",\"name\":\"请休假审批\",\"nodeConfig\":{"
                + "\"nodeName\":\"发起人\",\"type\":0,\"nodeAssigneeList\":[],"
                + "\"childNode\":{\"nodeName\":\"部门负责人\",\"type\":1,"
                + "\"nodeAssigneeList\":[{\"id\":\"93000102\",\"name\":\"陈明\"}]}}}";
        TrialTenantDemoSeedListener.AdminAnchor anchor =
                new TrialTenantDemoSeedListener.AdminAnchor("10001", "张三");

        String rewritten = TrialTenantDemoSeedListener.rewriteModelAssignees(rawModel, anchor);
        Map<String, Object> root = BpmJacksonUtils.readMap(rewritten);
        @SuppressWarnings("unchecked")
        Map<String, Object> startNode = (Map<String, Object>) root.get("nodeConfig");
        @SuppressWarnings("unchecked")
        Map<String, Object> childNode = (Map<String, Object>) startNode.get("childNode");
        @SuppressWarnings("unchecked")
        List<Map<String, Object>> assignees = (List<Map<String, Object>>) childNode.get("nodeAssigneeList");

        assertEquals(1, assignees.size());
        assertEquals("10001", assignees.get(0).get("id"));
        assertEquals("张三", assignees.get(0).get("name"));
    }

    @Test
    void testRewriteProcessFormIdUpdatesBoundFormId() {
        String rawForm = "{\"formId\":99300101,\"formName\":\"请休假审批表(公文版)\"}";
        String updated = TrialTenantDemoSeedListener.rewriteProcessFormId(rawForm, 888888L);
        Map<String, Object> map = BpmJacksonUtils.readMap(updated);
        assertEquals("888888", String.valueOf(map.get("formId")));
    }

    @Test
    void testSeedDemoModelForTenantClonesProcessAndSkipsWhenAlreadyPresent() {
        BpmProcessExtMapper processMapper = mock(BpmProcessExtMapper.class);
        BpmProcessConfigureExtMapper configureMapper = mock(BpmProcessConfigureExtMapper.class);
        BpmFormTemplateMapper formTemplateMapper = mock(BpmFormTemplateMapper.class);
        BpmFormCategoryMapper formCategoryMapper = mock(BpmFormCategoryMapper.class);
        BpmProcessCategoryMapper processCategoryMapper = mock(BpmProcessCategoryMapper.class);
        BpmDataSourceMapper dataSourceMapper = mock(BpmDataSourceMapper.class);
        BpmWorkCalendarMapper workCalendarMapper = mock(BpmWorkCalendarMapper.class);

        TrialTenantDemoSeedListener listener = new TrialTenantDemoSeedListener();
        ReflectionTestUtils.setField(listener, "bpmProcessExtMapper", processMapper);
        ReflectionTestUtils.setField(listener, "bpmProcessConfigureExtMapper", configureMapper);
        ReflectionTestUtils.setField(listener, "bpmFormTemplateMapper", formTemplateMapper);
        ReflectionTestUtils.setField(listener, "bpmFormCategoryMapper", formCategoryMapper);
        ReflectionTestUtils.setField(listener, "bpmProcessCategoryMapper", processCategoryMapper);
        ReflectionTestUtils.setField(listener, "bpmDataSourceMapper", dataSourceMapper);
        ReflectionTestUtils.setField(listener, "bpmWorkCalendarMapper", workCalendarMapper);

        BpmProcess demoProcess = new BpmProcess();
        demoProcess.setId(99400101L);
        demoProcess.setProcessKey("demo_leave_approval");
        demoProcess.setProcessName("请休假审批（公文示范）");
        demoProcess.setProcessType("main");
        demoProcess.setProcessState(1);
        demoProcess.setModelContent("{\"key\":\"demo_leave_approval\",\"nodeConfig\":{\"type\":0}}");

        BpmProcessConfigure demoConfigure = new BpmProcessConfigure();
        demoConfigure.setId(99500101L);
        demoConfigure.setProcessId(99400101L);
        demoConfigure.setCategoryId(99200201L);
        demoConfigure.setProcessForm("{\"formId\":99300101}");

        BpmFormTemplate demoForm = new BpmFormTemplate();
        demoForm.setId(99300101L);
        demoForm.setCode("demo_leave_paper_form");
        demoForm.setName("请休假审批表(公文版)");
        demoForm.setStatus(3);

        when(processMapper.selectOne(any())).thenReturn(demoProcess);
        when(configureMapper.selectOne(any())).thenReturn(demoConfigure);
        when(formTemplateMapper.selectOne(any())).thenReturn(demoForm, (BpmFormTemplate) null);
        when(dataSourceMapper.selectList(any())).thenReturn(Collections.emptyList());
        when(workCalendarMapper.selectList(any())).thenReturn(Collections.emptyList());
        when(processMapper.selectCount(any())).thenReturn(0L);

        doAnswer(inv -> {
            BpmFormTemplate f = inv.getArgument(0);
            f.setId(777001L);
            return 1;
        }).when(formTemplateMapper).insert(any(BpmFormTemplate.class));
        doAnswer(inv -> {
            BpmProcess p = inv.getArgument(0);
            p.setId(777002L);
            return 1;
        }).when(processMapper).insert(any(BpmProcess.class));

        listener.seedDemoModelForTenant(3000001L);

        verify(processMapper).insert(argThat((BpmProcess p) ->
                Boolean.FALSE.equals(p.getIsPreset())
                        && "demo_leave_approval".equals(p.getProcessKey())
                        && Long.valueOf(3000001L).equals(p.getTenantId())));
        verify(configureMapper).insert(argThat((BpmProcessConfigure c) ->
                Long.valueOf(777002L).equals(c.getProcessId())
                        && c.getProcessForm().contains("777001")));
    }
}
