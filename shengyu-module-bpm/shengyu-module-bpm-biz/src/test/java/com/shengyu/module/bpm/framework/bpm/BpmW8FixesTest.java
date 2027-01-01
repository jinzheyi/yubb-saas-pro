package com.shengyu.module.bpm.framework.bpm;

import com.shengyu.framework.bpm.common.enums.NodeSetType;
import com.shengyu.framework.bpm.common.enums.PerformType;
import com.shengyu.framework.bpm.common.enums.TaskType;
import com.shengyu.framework.bpm.core.core.BpmContext;
import com.shengyu.framework.bpm.core.core.BpmCreator;
import com.shengyu.framework.bpm.core.core.Execution;
import com.shengyu.framework.bpm.core.entity.BpmProcess;
import com.shengyu.framework.bpm.core.entity.BpmProcessConfigure;
import com.shengyu.framework.bpm.core.entity.BpmTaskActor;
import com.shengyu.framework.bpm.core.model.NodeAssignee;
import com.shengyu.framework.bpm.core.model.NodeModel;
import com.shengyu.framework.bpm.core.spring.adaptive.BpmJacksonHandler;
import com.shengyu.module.bpm.controller.admin.vo.vo.formtemplate.FormTemplateUsageVO;
import com.shengyu.module.bpm.dal.mysql.BpmProcessConfigureExtMapper;
import com.shengyu.module.bpm.dal.mysql.BpmProcessExtMapper;
import com.shengyu.module.bpm.service.impl.BpmFormTemplateServiceImpl;
import com.shengyu.module.system.api.user.AdminUserApi;
import com.shengyu.module.system.api.user.dto.AdminUserRespDTO;
import org.junit.jupiter.api.BeforeAll;
import org.junit.jupiter.api.BeforeEach;
import org.junit.jupiter.api.Test;
import org.springframework.test.util.ReflectionTestUtils;

import java.util.Arrays;
import java.util.Collections;
import java.util.List;
import java.util.Map;

import static org.junit.jupiter.api.Assertions.assertEquals;
import static org.junit.jupiter.api.Assertions.assertTrue;
import static org.mockito.ArgumentMatchers.any;
import static org.mockito.ArgumentMatchers.anyCollection;
import static org.mockito.Mockito.mock;
import static org.mockito.Mockito.when;

/**
 * W8 回归单测：
 * 1. 票签（examineMode=4）指定成员审批人保留成员权重；
 * 2. 抄送节点配置角色/部门时展开为具体用户；
 * 3. 表单模板引用统计（主表单 + 节点附加子表单，且同节点 actionUrl/subFormConfig 去重）。
 */
class BpmW8FixesTest {

    private BpmTaskActorProvider provider;
    private BpmSystemUserHelper userHelper;
    private AdminUserApi adminUserApi;

    @BeforeAll
    static void init() {
        BpmContext.setBpmJsonHandler(new BpmJacksonHandler());
    }

    @BeforeEach
    void setUp() {
        provider = new BpmTaskActorProvider();
        userHelper = mock(BpmSystemUserHelper.class);
        adminUserApi = mock(AdminUserApi.class);
        ReflectionTestUtils.setField(provider, "bpmSystemUserHelper", userHelper);
        ReflectionTestUtils.setField(provider, "adminUserApi", adminUserApi);
    }

    private NodeAssignee assignee(String id, String name, Integer weight) {
        NodeAssignee assignee = new NodeAssignee();
        assignee.setId(id);
        assignee.setName(name);
        assignee.setWeight(weight);
        return assignee;
    }

    @Test
    void voteSignKeepsAssigneeWeightsForSpecifyMembers() {
        NodeModel node = new NodeModel();
        node.setType(TaskType.approval.getValue());
        node.setSetType(1);
        node.setExamineMode(PerformType.voteSign.getValue());
        node.setNodeAssigneeList(Arrays.asList(assignee("1", "张三", 60), assignee("2", "李四", 40)));

        Execution execution = mock(Execution.class);
        when(execution.getBpmCreator()).thenReturn(BpmCreator.of("1", "1", "张三"));
        List<BpmTaskActor> actors = provider.getTaskActors(node, execution);
        assertEquals(2, actors.size());
        assertEquals(Integer.valueOf(60), actors.get(0).getWeight());
        assertEquals(Integer.valueOf(40), actors.get(1).getWeight());
    }

    @Test
    void ccRoleAndDeptExpandToUsers() {
        AdminUserRespDTO u1 = new AdminUserRespDTO();
        u1.setId(101L);
        u1.setNickname("张三");
        AdminUserRespDTO u2 = new AdminUserRespDTO();
        u2.setId(102L);
        u2.setNickname("李四");

        NodeModel roleNode = new NodeModel();
        roleNode.setType(TaskType.cc.getValue());
        roleNode.setSetType(3);
        roleNode.setNodeAssigneeList(Collections.singletonList(assignee("9", "财务角色", null)));
        when(userHelper.getUserIdsByRoleIds(anyCollection())).thenReturn(Arrays.asList("101", "102"));
        when(userHelper.getUserList(anyCollection())).thenReturn(Arrays.asList(u1, u2));
        List<NodeAssignee> roleUsers = provider.getNodeAssigneeList(roleNode, null);
        assertEquals(2, roleUsers.size());
        assertEquals("101", roleUsers.get(0).getId());
        assertEquals("张三", roleUsers.get(0).getName());

        NodeModel deptNode = new NodeModel();
        deptNode.setType(TaskType.cc.getValue());
        deptNode.setSetType(7);
        deptNode.setNodeAssigneeList(Collections.singletonList(assignee("7", "研发部", null)));
        when(userHelper.parseLong("7")).thenReturn(7L);
        when(adminUserApi.getUserListByDeptIds(anyCollection())).thenReturn(Collections.singletonList(u1));
        List<NodeAssignee> deptUsers = provider.getNodeAssigneeList(deptNode, null);
        assertEquals(1, deptUsers.size());
        assertEquals("101", deptUsers.get(0).getId());
    }

    @Test
    void formTemplateUsageCountsMainFormAndNodeSubForm() {
        BpmFormTemplateServiceImpl service = new BpmFormTemplateServiceImpl();
        BpmProcessConfigureExtMapper configureMapper = mock(BpmProcessConfigureExtMapper.class);
        BpmProcessExtMapper processMapper = mock(BpmProcessExtMapper.class);
        ReflectionTestUtils.setField(service, "flwProcessConfigureExtMapper", configureMapper);
        ReflectionTestUtils.setField(service, "flwProcessExtMapper", processMapper);

        BpmProcess process = new BpmProcess();
        process.setId(1L);
        process.setProcessKey("leave");
        process.setProcessName("请假流程");
        process.setProcessVersion(2);
        process.setProcessState(1);
        process.setProcessType("business");
        process.setModelContent(
          "{\"nodeConfig\":{\"nodeName\":\"发起人\",\"type\":0,\"nodeKey\":\"start\",\"childNode\":"
            + "{\"nodeName\":\"审批人\",\"type\":1,\"nodeKey\":\"n1\",\"actionUrl\":\"200:请假明细子表单\","
            + "\"extendConfig\":{\"subFormConfig\":{\"templateId\":200}},"
            + "\"childNode\":{\"nodeName\":\"结束\",\"type\":-1,\"nodeKey\":\"end\"}}}}");
        BpmProcessConfigure configure = new BpmProcessConfigure();
        configure.setProcessId(1L);
        configure.setProcessForm("{\"formId\":100,\"formName\":\"请假表单\"}");
        when(configureMapper.selectList(any())).thenReturn(Collections.singletonList(configure));
        when(processMapper.selectBatchIds(any())).thenReturn(Collections.singletonList(process));

        FormTemplateUsageVO mainUsage = service.getUsage(100L);
        assertEquals(Integer.valueOf(1), mainUsage.getCount());
        assertEquals("主表单", mainUsage.getReferences().get(0).getLocation());
        assertEquals("请假流程", mainUsage.getReferences().get(0).getProcessName());

        FormTemplateUsageVO subUsage = service.getUsage(200L);
        assertEquals(Integer.valueOf(1), subUsage.getCount(), "同一节点 actionUrl 与 subFormConfig.templateId 应去重");
        assertTrue(subUsage.getReferences().get(0).getLocation().contains("审批人"),
          subUsage.getReferences().get(0).getLocation());

        Map<Long, Integer> counts = service.countReferences(Arrays.asList(100L, 200L));
        assertEquals(Integer.valueOf(1), counts.get(100L));
        assertEquals(Integer.valueOf(1), counts.get(200L));
    }
}
