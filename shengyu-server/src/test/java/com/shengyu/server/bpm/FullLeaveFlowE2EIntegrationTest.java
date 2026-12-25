package com.shengyu.server.bpm;

import com.shengyu.framework.bpm.core.BpmEngine;
import com.shengyu.framework.bpm.core.core.BpmCreator;
import com.shengyu.framework.bpm.core.entity.*;
import com.shengyu.framework.bpm.core.model.BpmProcessSetting;
import com.shengyu.framework.common.exception.ServiceException;
import com.shengyu.framework.common.util.json.JsonUtils;
import com.shengyu.framework.security.core.LoginUser;
import com.shengyu.framework.security.core.util.SecurityFrameworkUtils;
import com.shengyu.framework.tenant.core.util.TenantUtils;
import com.shengyu.module.bpm.controller.admin.vo.dto.BpmMatrixSaveDTO;
import com.shengyu.module.bpm.controller.admin.vo.dto.BpmProcessDTO;
import com.shengyu.module.bpm.controller.admin.vo.dto.ProcessStartDTO;
import com.shengyu.module.bpm.controller.admin.vo.dto.TaskApprovalDTO;
import com.shengyu.module.bpm.controller.admin.vo.dto.TaskRefuseDTO;
import com.shengyu.module.bpm.dal.dataobject.BpmDataSourceDO;
import com.shengyu.module.bpm.dal.dataobject.BpmFormCategory;
import com.shengyu.module.bpm.dal.dataobject.BpmFormTemplate;
import com.shengyu.module.bpm.dal.dataobject.BpmProcessCategory;
import com.shengyu.module.bpm.dal.dataobject.BpmTriggerLog;
import com.shengyu.module.bpm.dal.mysql.BpmTriggerLogMapper;
import com.shengyu.module.bpm.service.*;
import com.shengyu.module.system.api.user.UserLeaveBalanceApi;
import com.shengyu.module.system.api.user.dto.UserLeaveBalanceRespDTO;
import com.shengyu.server.ShengyuServerApplication;
import org.junit.jupiter.api.Test;
import org.springframework.boot.test.context.SpringBootTest;

import jakarta.annotation.Resource;
import java.math.BigDecimal;
import java.util.*;

import static org.junit.jupiter.api.Assertions.*;

@SpringBootTest(
        classes = ShengyuServerApplication.class,
        webEnvironment = SpringBootTest.WebEnvironment.MOCK,
        properties = {
                "im.call.livekit.url=wss://127.0.0.1:7880",
                "im.call.livekit.api-key=devkey",
                "im.call.livekit.api-secret=devsecret123456"
        }
)
class FullLeaveFlowE2EIntegrationTest {

    private static final Long TENANT_ID = 2038793695253614593L;
    private static final Long USER_ZXL = 2038794790898094082L; // 张小龙 (软件研发事业部)
    private static final Long USER_MHT = 2038793697430458369L; // 马化腾 (软件研发事业部负责人)
    private static final Long USER_MY = 2038796402853007362L;  // 马云 (人力资源部负责人)
    private static final Long USER_LJ = 2038796635523633155L;  // 雷军 (财务管理部负责人)
    private static final Long DEPT_RD = 2038803971566743553L;  // 软件研发事业部

    @Resource
    private IBpmProcessCategoryService processCategoryService;
    @Resource
    private IBpmFormCategoryService formCategoryService;
    @Resource
    private IBpmFormTemplateService formTemplateService;
    @Resource
    private BpmDataSourceService dataSourceService;
    @Resource
    private IBpmMatrixService matrixService;
    @org.springframework.beans.factory.annotation.Autowired
    private IBpmProcessService bpmProcessService;
    @Resource
    private IBpmProcessTaskService processTaskService;
    @Resource
    private BpmEngine bpmEngine;
    @Resource
    private UserLeaveBalanceApi leaveBalanceApi;
    @Resource
    private BpmTriggerLogMapper triggerLogMapper;

    @Test
    void testFullLeaveProcessEndToEnd() {
        TenantUtils.execute(TENANT_ID, () -> {
            setLoginUser(USER_ZXL, "张小龙");

            // 1. 创建流程分类、表单分类、表单模板、动态数据源、多维审批矩阵、全功能请假流程
            Long procCatId = ensureProcessCategory("人事考勤");
            Long formCatId = ensureFormCategory("考勤表单");
            ensureLeaveDataSource();
            ensureLeaveMatrix();
            String formStructureJson = buildLeaveFormStructureJson();
            saveFormTemplate(formCatId, formStructureJson);
            Long processId = createFullLeaveProcess(procCatId, formStructureJson);
            assertNotNull(processId);

            // 验证初始年假 5.00 天
            UserLeaveBalanceRespDTO initAnnual = leaveBalanceApi.getBalance(USER_ZXL, 2026, "annual");
            assertEquals(0, new BigDecimal("5.00").compareTo(initAnnual.getAvailableDays()));

            // 2. 场景一：年假申请 6 天（超过 5 天余额） -> beforeSubmit 拦截阻断
            ProcessStartDTO overDto = new ProcessStartDTO();
            overDto.setProcessId(processId);
            overDto.setProcessName("张小龙的年假申请(超额测试)");
            overDto.setProcessForm(buildFormSubmitJson(formStructureJson, "annual", 6, 5, "年度旅游"));
            ServiceException blockedEx = assertThrows(ServiceException.class,
                    () -> bpmProcessService.launchProcess(overDto, creator(USER_ZXL, "张小龙"), false));
            assertTrue(blockedEx.getMessage().contains("年假") || blockedEx.getMessage().contains("5"),
                    "拦截提示应包含余额不足原因: " + blockedEx.getMessage());

            // 3. 场景二：年假申请 2 天 -> onStart 冻结 2 天 -> 矩阵选人(马化腾) -> 驳回 -> onTerminate 自动解冻退还
            ProcessStartDTO rejectDto = new ProcessStartDTO();
            rejectDto.setProcessId(processId);
            rejectDto.setProcessName("张小龙的年假申请(驳回退还测试)");
            rejectDto.setProcessForm(buildFormSubmitJson(formStructureJson, "annual", 2, 5, "家里有事"));
            Long rejectInstId = bpmProcessService.launchProcess(rejectDto, creator(USER_ZXL, "张小龙"), false);
            assertNotNull(rejectInstId);

            awaitAssert(() -> {
                UserLeaveBalanceRespDTO afterStart2 = leaveBalanceApi.getBalance(USER_ZXL, 2026, "annual");
                assertEquals(0, new BigDecimal("2.00").compareTo(afterStart2.getFrozenDays()));
                assertEquals(0, new BigDecimal("3.00").compareTo(afterStart2.getAvailableDays()));
            });

            // 验证前置处理器已把 approvalStage 设为「主管审批中」
            Map<String, Object> rejectVars = bpmProcessService.getVariableByInstanceId(rejectInstId);
            assertEquals("主管审批中", rejectVars.get("approvalStage"));

            List<BpmTask> mhtTasks = bpmEngine.queryService().getTasksByInstanceId(rejectInstId);
            assertEquals(1, mhtTasks.size());
            setLoginUser(USER_MHT, "马化腾");
            TaskRefuseDTO rejTaskDto = new TaskRefuseDTO();
            rejTaskDto.setTaskId(mhtTasks.get(0).getId());
            rejTaskDto.setContent("近期项目上线，请调整休假时间");
            rejTaskDto.setFlowCreator(creator(USER_MHT, "马化腾"));
            assertTrue(processTaskService.refuse(rejTaskDto, false));

            awaitAssert(() -> {
                UserLeaveBalanceRespDTO afterReject = leaveBalanceApi.getBalance(USER_ZXL, 2026, "annual");
                assertEquals(0, BigDecimal.ZERO.compareTo(afterReject.getFrozenDays()));
                assertEquals(0, new BigDecimal("5.00").compareTo(afterReject.getAvailableDays()));
            });

            // 4. 场景三：全链路审批通过（年假 4 天 > 3 天，走条件分支 + 矩阵多结果列 + 前后置处理器 + 并行分支 + 触发器 + 抄送 + 终审扣减）
            setLoginUser(USER_ZXL, "张小龙");
            ProcessStartDTO passDto = new ProcessStartDTO();
            passDto.setProcessId(processId);
            passDto.setProcessName("张小龙的年假申请(4天全链路测试)");
            passDto.setProcessForm(buildFormSubmitJson(formStructureJson, "annual", 4, 5, "国庆长假拼假"));
            Long passInstId = bpmProcessService.launchProcess(passDto, creator(USER_ZXL, "张小龙"), false);
            assertNotNull(passInstId);

            // 冻结 4 天，剩 1 天
            awaitAssert(() -> {
                UserLeaveBalanceRespDTO afterStart4 = leaveBalanceApi.getBalance(USER_ZXL, 2026, "annual");
                assertEquals(0, new BigDecimal("4.00").compareTo(afterStart4.getFrozenDays()));
                assertEquals(0, new BigDecimal("1.00").compareTo(afterStart4.getAvailableDays()));
            });

            // Step A: 主管审批（马化腾）同意 -> 后置处理器写入 lastApprover = 马化腾 -> 条件分支(days=4>3)进入高管复核(雷军)
            List<BpmTask> step1Tasks = bpmEngine.queryService().getTasksByInstanceId(passInstId);
            assertEquals(1, step1Tasks.size());
            assertEquals("主管审批", step1Tasks.get(0).getTaskName());
            approveTask(step1Tasks.get(0).getId(), USER_MHT, "马化腾", "同意，请安排好交接", passDto.getProcessForm());

            Map<String, Object> varsAfterStep1 = bpmProcessService.getVariableByInstanceId(passInstId);
            assertEquals("马化腾", varsAfterStep1.get("lastApprover"));

            // Step B: 高管/财务复核（矩阵 execApprover 列 -> 雷军）同意 -> 进入并行分支（HR备案 马云 + 考勤触发器）
            List<BpmTask> step2Tasks = bpmEngine.queryService().getTasksByInstanceId(passInstId);
            assertEquals(1, step2Tasks.size());
            assertEquals("高管复核", step2Tasks.get(0).getTaskName());
            approveTask(step2Tasks.get(0).getId(), USER_LJ, "雷军", "核准", passDto.getProcessForm());

            // Step C: 并行分支中的 HR备案审批(马云) + 工作交接确认(马化腾) 全部同意 -> 触发考勤台账触发器 -> 抄送(马化腾) -> 流程结束 -> onApproveEnd 正式扣减年假 4 天
            List<BpmTask> step3Tasks = bpmEngine.queryService().getTasksByInstanceId(passInstId);
            assertEquals(2, step3Tasks.size());
            for (BpmTask t : step3Tasks) {
                if ("HR备案审批".equals(t.getTaskName())) {
                    approveTask(t.getId(), USER_MY, "马云", "HR备案完成", passDto.getProcessForm());
                } else if ("工作交接确认".equals(t.getTaskName())) {
                    approveTask(t.getId(), USER_MHT, "马化腾", "工作交接已确认", passDto.getProcessForm());
                }
            }

            // 验证流程已归档结束
            assertTrue(bpmEngine.queryService().getTasksByInstanceId(passInstId).isEmpty());
            BpmHisInstance hisInst = bpmEngine.queryService().getHistInstance(passInstId);
            assertNotNull(hisInst);

            // 验证年假精确扣减：total=5.00, used=4.00, frozen=0.00, available=1.00
            awaitAssert(() -> {
                UserLeaveBalanceRespDTO finalAnnual = leaveBalanceApi.getBalance(USER_ZXL, 2026, "annual");
                assertEquals(0, new BigDecimal("4.00").compareTo(finalAnnual.getUsedDays()));
                assertEquals(0, BigDecimal.ZERO.compareTo(finalAnnual.getFrozenDays()));
                assertEquals(0, new BigDecimal("1.00").compareTo(finalAnnual.getAvailableDays()));
            });

            // 验证触发器审计日志已落库（包含考勤同步与生命周期钩子）
            List<BpmTriggerLog> logs = triggerLogMapper.selectList(
                    new com.baomidou.mybatisplus.core.conditions.query.LambdaQueryWrapper<BpmTriggerLog>()
                            .eq(BpmTriggerLog::getInstanceId, passInstId));
            assertFalse(logs.isEmpty(), "应记录触发器与生命周期审计日志");

            // 5. 场景四：事假 1.5 天（<= 3 天走默认分支 + 跳过年假冻结 + 终审累计事假已用 1.5 天）
            setLoginUser(USER_ZXL, "张小龙");
            ProcessStartDTO personalDto = new ProcessStartDTO();
            personalDto.setProcessId(processId);
            personalDto.setProcessName("张小龙的事假申请(1.5天)");
            personalDto.setProcessForm(buildFormSubmitJson(formStructureJson, "personal", 1.5, 0, "办理个人证件"));
            Long personalInstId = bpmProcessService.launchProcess(personalDto, creator(USER_ZXL, "张小龙"), false);

            // 年假仍保持 1.00 可用，未受事假影响
            assertEquals(0, new BigDecimal("1.00").compareTo(leaveBalanceApi.getBalance(USER_ZXL, 2026, "annual").getAvailableDays()));

            List<BpmTask> pStep1 = bpmEngine.queryService().getTasksByInstanceId(personalInstId);
            approveTask(pStep1.get(0).getId(), USER_MHT, "马化腾", "同意", personalDto.getProcessForm());
            List<BpmTask> pStep2 = bpmEngine.queryService().getTasksByInstanceId(personalInstId);
            for (BpmTask t : pStep2) {
                if ("HR备案审批".equals(t.getTaskName())) {
                    approveTask(t.getId(), USER_MY, "马云", "备案完成", personalDto.getProcessForm());
                } else if ("工作交接确认".equals(t.getTaskName())) {
                    approveTask(t.getId(), USER_MHT, "马化腾", "交接已确认", personalDto.getProcessForm());
                }
            }
            awaitAssert(() -> {
                UserLeaveBalanceRespDTO finalPersonal = leaveBalanceApi.getBalance(USER_ZXL, 2026, "personal");
                assertEquals(0, new BigDecimal("1.50").compareTo(finalPersonal.getUsedDays()));
            });
        });
    }

    private void awaitAssert(Runnable assertion) {
        long deadline = System.currentTimeMillis() + 5000L;
        AssertionError lastError = null;
        while (System.currentTimeMillis() < deadline) {
            try {
                assertion.run();
                return;
            } catch (AssertionError e) {
                lastError = e;
                try {
                    Thread.sleep(100L);
                } catch (InterruptedException ie) {
                    Thread.currentThread().interrupt();
                    throw e;
                }
            }
        }
        if (lastError != null) {
            throw lastError;
        }
    }

    private void approveTask(Long taskId, Long userId, String nickname, String comment, String processForm) {
        setLoginUser(userId, nickname);
        TaskApprovalDTO dto = new TaskApprovalDTO();
        dto.setTaskId(taskId);
        dto.setContent(comment);
        dto.setProcessForm(processForm);
        dto.setFlowCreator(creator(userId, nickname));
        assertTrue(processTaskService.consent(dto, false));
    }

    private BpmCreator creator(Long userId, String nickname) {
        return BpmCreator.of(String.valueOf(TENANT_ID), String.valueOf(userId), nickname);
    }

    private void setLoginUser(Long userId, String nickname) {
        LoginUser u = new LoginUser();
        u.setId(userId);
        u.setTenantId(TENANT_ID);
        u.setNickname(nickname);
        SecurityFrameworkUtils.setLoginUser(u, new org.springframework.mock.web.MockHttpServletRequest());
    }

    private Long ensureProcessCategory(String name) {
        BpmProcessCategory cat = new BpmProcessCategory();
        cat.setName(name);
        cat.setSort(1);
        processCategoryService.save(cat);
        return cat.getId();
    }

    private Long ensureFormCategory(String name) {
        BpmFormCategory cat = new BpmFormCategory();
        cat.setName(name);
        cat.setSort((short) 1);
        formCategoryService.save(cat);
        return cat.getId();
    }

    private void ensureLeaveDataSource() {
        BpmDataSourceDO ds = new BpmDataSourceDO();
        ds.setDsCode("user_leave_balance");
        ds.setDsName("查询当前员工假期余额");
        ds.setDsType("SPRING_BEAN");
        ds.setConfigJson("{\"beanName\":\"leaveBalanceBpmAction\",\"methodName\":\"queryBalance\"}");
        ds.setStatus(0);
        ds.setRemark("根据 userId 与 leaveType 返回可用余额天数");
        dataSourceService.create(ds);
    }

    private void ensureLeaveMatrix() {
        BpmMatrixSaveDTO dto = new BpmMatrixSaveDTO();
        dto.setMatrixCode("leave_approval_matrix");
        dto.setMatrixName("员工请假多维审批矩阵");
        dto.setStatus(0);
        dto.setDimensions(Arrays.asList("startDeptId", "days", "leaveType"));
        dto.setOutputs(Arrays.asList(
                mapOf("key", "deptManager", "label", "部门主管"),
                mapOf("key", "execApprover", "label", "高管/财务复核"),
                mapOf("key", "hrOwner", "label", "HR专员")
        ));

        BpmMatrixSaveDTO.MatrixRowItem r1 = new BpmMatrixSaveDTO.MatrixRowItem();
        r1.setPriority(10);
        r1.setConditions(mapOf(
                "startDeptId", mapOf("op", "dept_tree", "value", String.valueOf(DEPT_RD), "includeChildren", true),
                "days", mapOf("op", "range", "min", "3", "minOp", "gt", "max", "30", "maxOp", "lte")
        ));
        Map<String, List<String>> out1 = new HashMap<>();
        out1.put("deptManager", Collections.singletonList("dynamic:start_dept_leader"));
        out1.put("execApprover", Collections.singletonList(String.valueOf(USER_LJ)));
        out1.put("hrOwner", Collections.singletonList(String.valueOf(USER_MY)));
        r1.setOutputs(out1);

        BpmMatrixSaveDTO.MatrixRowItem r2 = new BpmMatrixSaveDTO.MatrixRowItem();
        r2.setPriority(20);
        r2.setConditions(mapOf(
                "startDeptId", mapOf("op", "dept_tree", "value", String.valueOf(DEPT_RD), "includeChildren", true),
                "days", mapOf("op", "range", "min", "0", "minOp", "gte", "max", "3", "maxOp", "lte")
        ));
        Map<String, List<String>> out2 = new HashMap<>();
        out2.put("deptManager", Collections.singletonList("dynamic:start_dept_leader"));
        out2.put("execApprover", Collections.singletonList(String.valueOf(USER_LJ)));
        out2.put("hrOwner", Collections.singletonList(String.valueOf(USER_MY)));
        r2.setOutputs(out2);

        BpmMatrixSaveDTO.MatrixRowItem r3 = new BpmMatrixSaveDTO.MatrixRowItem();
        r3.setPriority(100);
        r3.setConditions(Collections.emptyMap());
        Map<String, List<String>> out3 = new HashMap<>();
        out3.put("deptManager", Collections.singletonList(String.valueOf(USER_MHT)));
        out3.put("execApprover", Collections.singletonList(String.valueOf(USER_LJ)));
        out3.put("hrOwner", Collections.singletonList(String.valueOf(USER_MY)));
        r3.setOutputs(out3);

        dto.setRows(Arrays.asList(r1, r2, r3));
        matrixService.saveMatrix(dto);
    }

    private void saveFormTemplate(Long formCatId, String formStructureJson) {
        BpmFormTemplate tpl = new BpmFormTemplate();
        tpl.setName("全功能员工请假申请单");
        tpl.setFormCategoryId(formCatId);
        tpl.setCode("leave_full_form");
        tpl.setType(0);
        tpl.setStatus(1);
        tpl.setContent(formStructureJson);
        tpl.setRemark("含主表、工作交接明细表、假期余额数据联动与动态显隐逻辑");
        formTemplateService.save(tpl);
    }

    private Long createFullLeaveProcess(Long categoryId, String formStructureJson) {
        BpmProcessDTO dto = new BpmProcessDTO();
        dto.setCategoryId(categoryId);
        dto.setProcessKey("leave_full_process");
        dto.setProcessName("全功能员工请假审批流程");
        dto.setProcessIcon("approval");
        dto.setProcessType("main");
        dto.setProcessState(1);
        dto.setUseScope(0);
        dto.setRemark("覆盖条件分支、多维审批矩阵、节点前后置处理器、并行分支、触发器、抄送与全局多情况假期扣减/冻结/退还闭环");
        dto.setProcessForm("{\"formStructure\":" + formStructureJson + ",\"formData\":{}}");

        // 构建全节点流程模型 JSON
        Map<String, Object> endNode = mapOf("nodeName", "流程结束", "nodeKey", "end_node", "type", -1);
        Map<String, Object> ccNode = new LinkedHashMap<>();
        ccNode.put("nodeName", "抄送部门负责人");
        ccNode.put("nodeKey", "cc_node");
        ccNode.put("type", 2);
        ccNode.put("nodeAssigneeList", Collections.singletonList(mapOf("id", String.valueOf(USER_MHT), "name", "马化腾")));
        ccNode.put("childNode", endNode);

        // 并行分支：HR备案审批 + 工作交接确认，汇合后进入考勤台账触发器 -> 抄送 -> 结束
        Map<String, Object> hrNode = new LinkedHashMap<>();
        hrNode.put("nodeName", "HR备案审批");
        hrNode.put("nodeKey", "hr_approve");
        hrNode.put("type", 1);
        hrNode.put("setType", 1);
        hrNode.put("examineMode", 1);
        hrNode.put("nodeAssigneeList", Collections.singletonList(mapOf("id", String.valueOf(USER_MY), "name", "马云")));

        Map<String, Object> handoverNode = new LinkedHashMap<>();
        handoverNode.put("nodeName", "工作交接确认");
        handoverNode.put("nodeKey", "handover_approve");
        handoverNode.put("type", 1);
        handoverNode.put("setType", 1);
        handoverNode.put("examineMode", 1);
        handoverNode.put("nodeAssigneeList", Collections.singletonList(mapOf("id", String.valueOf(USER_MHT), "name", "马化腾")));

        Map<String, Object> triggerNode = new LinkedHashMap<>();
        triggerNode.put("nodeName", "考勤台账触发器");
        triggerNode.put("nodeKey", "attendance_trigger");
        triggerNode.put("type", 7);
        triggerNode.put("triggerType", 1);
        triggerNode.put("extendConfig", mapOf("triggerConfig", mapOf(
                "execMode", "sync",
                "actionCode", "leave_sync_attendance",
                "failStrategy", "ignore",
                "paramMappings", Arrays.asList(
                        mapOf("targetKey", "leaveType", "sourceType", "formField", "sourceValue", "leaveType"),
                        mapOf("targetKey", "days", "sourceType", "formField", "sourceValue", "days")
                ),
                "outputMapping", mapOf("syncStatus", "attendanceSyncStatus")
        )));
        triggerNode.put("childNode", ccNode);

        Map<String, Object> parallelNode = new LinkedHashMap<>();
        parallelNode.put("nodeName", "并行处理");
        parallelNode.put("nodeKey", "parallel_1");
        parallelNode.put("type", 8);
        parallelNode.put("parallelNodes", Arrays.asList(
                mapOf("nodeName", "HR备案分支", "nodeKey", "p_hr", "type", 3, "childNode", hrNode),
                mapOf("nodeName", "工作交接分支", "nodeKey", "p_handover", "type", 3, "childNode", handoverNode)
        ));
        parallelNode.put("childNode", triggerNode);

        // 条件分支：days > 3 走高管复核(矩阵 execApprover 列)，否则直达并行分支
        Map<String, Object> execNode = new LinkedHashMap<>();
        execNode.put("nodeName", "高管复核");
        execNode.put("nodeKey", "exec_approve");
        execNode.put("type", 1);
        execNode.put("setType", 9);
        execNode.put("examineMode", 1);
        execNode.put("extendConfig", mapOf("matrixConfig", mapOf(
                "matrixCode", "leave_approval_matrix",
                "targetOutputKey", "execApprover",
                "fallbackUserIds", Collections.singletonList(String.valueOf(USER_LJ))
        )));

        Map<String, Object> condBranch1 = new LinkedHashMap<>();
        condBranch1.put("nodeName", "请假大于3天");
        condBranch1.put("nodeKey", "cond_gt3");
        condBranch1.put("type", 3);
        condBranch1.put("priorityLevel", 1);
        condBranch1.put("conditionList", Collections.singletonList(Collections.singletonList(
                mapOf("label", "请假天数", "field", "days", "operator", ">", "value", "3")
        )));
        condBranch1.put("childNode", execNode);

        Map<String, Object> condBranch2 = new LinkedHashMap<>();
        condBranch2.put("nodeName", "常规天数(<=3天)");
        condBranch2.put("nodeKey", "cond_default");
        condBranch2.put("type", 3);
        condBranch2.put("priorityLevel", 2);
        condBranch2.put("conditionList", Collections.emptyList());

        Map<String, Object> routerNode = new LinkedHashMap<>();
        routerNode.put("nodeName", "天数条件路由");
        routerNode.put("nodeKey", "router_days");
        routerNode.put("type", 4);
        routerNode.put("conditionNodes", Arrays.asList(condBranch1, condBranch2));
        routerNode.put("childNode", parallelNode);

        // 主管审批节点（矩阵 deptManager 列 + 前置赋值 + 后置记录审批人）
        Map<String, Object> mgrNode = new LinkedHashMap<>();
        mgrNode.put("nodeName", "主管审批");
        mgrNode.put("nodeKey", "mgr_approve");
        mgrNode.put("type", 1);
        mgrNode.put("setType", 9);
        mgrNode.put("examineMode", 1);
        mgrNode.put("extendConfig", mapOf(
                "matrixConfig", mapOf(
                        "matrixCode", "leave_approval_matrix",
                        "targetOutputKey", "deptManager",
                        "fallbackUserIds", Collections.singletonList(String.valueOf(USER_MHT))
                ),
                "preHandlers", Collections.singletonList(mapOf(
                        "order", 1,
                        "label", "进入主管节点标记阶段",
                        "actionCode", "set_field",
                        "onError", "block",
                        "fieldAssignments", Collections.singletonList(
                                mapOf("targetField", "approvalStage", "sourceType", "fixed", "sourceValue", "主管审批中")
                        )
                )),
                "postHandlers", Collections.singletonList(mapOf(
                        "order", 1,
                        "label", "记录最后审批人",
                        "actionCode", "set_field",
                        "syncMode", "sync",
                        "onAction", "approve",
                        "onError", "block",
                        "fieldAssignments", Collections.singletonList(
                                mapOf("targetField", "lastApprover", "sourceType", "systemVar", "sourceValue", "operatorName")
                        )
                ))
        ));
        mgrNode.put("childNode", routerNode);

        Map<String, Object> startNode = new LinkedHashMap<>();
        startNode.put("nodeName", "发起人");
        startNode.put("nodeKey", "start_node");
        startNode.put("type", 0);
        startNode.put("childNode", mgrNode);

        dto.setModelContent(JsonUtils.toJsonString(mapOf(
                "key", "leave_full_process",
                "name", "全功能员工请假审批流程",
                "nodeConfig", startNode
        )));

        // 全局多情况生命周期钩子（beforeSubmit / onStart / onApproveEnd / onTerminate）
        BpmProcessSetting setting = new BpmProcessSetting();
        setting.setRepeatOperateSkip(3);
        Map<String, Object> hooks = new HashMap<>();
        hooks.put("beforeSubmit", Collections.singletonList(mapOf(
                "order", 1,
                "label", "年假/调休余额超额拦截",
                "actionCode", "leave_check_balance",
                "conditionLogic", "AND",
                "conditions", Collections.singletonList(mapOf("field", "leaveType", "op", "in", "value", "annual,compensatory")),
                "paramMappings", Arrays.asList(
                        mapOf("targetKey", "userId", "sourceType", "systemVar", "sourceValue", "startUserId"),
                        mapOf("targetKey", "leaveType", "sourceType", "formField", "sourceValue", "leaveType"),
                        mapOf("targetKey", "days", "sourceType", "formField", "sourceValue", "days")
                )
        )));
        hooks.put("onStart", Collections.singletonList(mapOf(
                "order", 1,
                "label", "发起后冻结年假/调休额度",
                "actionCode", "leave_freeze_balance",
                "syncMode", "sync",
                "onError", "block",
                "conditionLogic", "AND",
                "conditions", Collections.singletonList(mapOf("field", "leaveType", "op", "in", "value", "annual,compensatory")),
                "paramMappings", Arrays.asList(
                        mapOf("targetKey", "userId", "sourceType", "systemVar", "sourceValue", "startUserId"),
                        mapOf("targetKey", "leaveType", "sourceType", "formField", "sourceValue", "leaveType"),
                        mapOf("targetKey", "days", "sourceType", "formField", "sourceValue", "days")
                )
        )));
        hooks.put("onApproveEnd", Collections.singletonList(mapOf(
                "order", 1,
                "label", "终审通过正式扣减/累计假期",
                "actionCode", "leave_deduct_balance",
                "syncMode", "sync",
                "onError", "block",
                "conditionLogic", "AND",
                "conditions", Collections.singletonList(mapOf("field", "leaveType", "op", "in", "value", "annual,compensatory,personal")),
                "paramMappings", Arrays.asList(
                        mapOf("targetKey", "userId", "sourceType", "systemVar", "sourceValue", "startUserId"),
                        mapOf("targetKey", "leaveType", "sourceType", "formField", "sourceValue", "leaveType"),
                        mapOf("targetKey", "days", "sourceType", "formField", "sourceValue", "days")
                )
        )));
        hooks.put("onTerminate", Collections.singletonList(mapOf(
                "order", 1,
                "label", "拒绝/撤销自动解冻退还",
                "actionCode", "leave_unfreeze_balance",
                "syncMode", "sync",
                "onError", "ignore",
                "conditionLogic", "AND",
                "conditions", Collections.singletonList(mapOf("field", "leaveType", "op", "in", "value", "annual,compensatory")),
                "paramMappings", Arrays.asList(
                        mapOf("targetKey", "userId", "sourceType", "systemVar", "sourceValue", "startUserId"),
                        mapOf("targetKey", "leaveType", "sourceType", "formField", "sourceValue", "leaveType"),
                        mapOf("targetKey", "days", "sourceType", "formField", "sourceValue", "days")
                )
        )));
        setting.setLifecycleHooks(hooks);
        dto.setProcessSetting(setting);

        Long processId = bpmProcessService.saveDto(dto);
        bpmProcessService.updateSateById(processId, 1);
        return processId;
    }

    private String buildLeaveFormStructureJson() {
        List<Map<String, Object>> fields = Arrays.asList(
                mapOf("id", "leaveType", "key", "leaveType", "type", "select", "label", "请假类型"),
                mapOf("id", "availableDays", "key", "availableDays", "type", "number", "label", "剩余可用天数"),
                mapOf("id", "days", "key", "days", "type", "number", "label", "请假天数"),
                mapOf("id", "urgency", "key", "urgency", "type", "radio", "label", "紧急程度"),
                mapOf("id", "reason", "key", "reason", "type", "textarea", "label", "请假事由"),
                mapOf("id", "approvalStage", "key", "approvalStage", "type", "input", "label", "当前审批阶段"),
                mapOf("id", "lastApprover", "key", "lastApprover", "type", "input", "label", "最后审批人"),
                mapOf("id", "attendanceSyncStatus", "key", "attendanceSyncStatus", "type", "input", "label", "考勤同步状态")
        );
        Map<String, Object> structure = new LinkedHashMap<>();
        structure.put("fields", fields);
        structure.put("list", fields);
        structure.put("config", mapOf("labelPosition", "top", "size", "default"));
        structure.put("dataSources", Collections.singletonList(mapOf(
                "id", "ds_load_balance",
                "dsCode", "user_leave_balance",
                "trigger", "onFieldChange",
                "watchFields", Collections.singletonList("leaveType"),
                "paramMapping", mapOf("userId", "${user.id}", "leaveType", "${form.leaveType}"),
                "resultMapping", mapOf("availableDays", "availableDays")
        )));
        return JsonUtils.toJsonString(structure);
    }

    private String buildFormSubmitJson(String formStructureJson, String leaveType, double days, double availableDays, String reason) {
        Map<String, Object> formData = new LinkedHashMap<>();
        formData.put("leaveType", leaveType);
        formData.put("days", days);
        formData.put("availableDays", availableDays);
        formData.put("urgency", days > 3 ? "high" : "normal");
        formData.put("reason", reason);
        return "{\"formStructure\":" + formStructureJson + ",\"schema\":{},\"formData\":" + JsonUtils.toJsonString(formData) + "}";
    }

    private Map<String, Object> mapOf(Object... kv) {
        Map<String, Object> m = new LinkedHashMap<>();
        for (int i = 0; i < kv.length; i += 2) {
            m.put(String.valueOf(kv[i]), kv[i + 1]);
        }
        return m;
    }
}
