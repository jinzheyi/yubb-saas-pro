package com.shengyu.module.bpm.framework.bpm;

import cn.hutool.core.collection.CollUtil;
import cn.hutool.core.util.StrUtil;
import com.baomidou.mybatisplus.core.conditions.query.LambdaQueryWrapper;
import com.shengyu.framework.bpm.common.util.BpmJacksonUtils;
import com.shengyu.framework.bpm.core.entity.BpmProcess;
import com.shengyu.framework.bpm.core.entity.BpmProcessConfigure;
import com.shengyu.framework.tenant.core.util.TenantUtils;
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
import com.shengyu.module.system.api.tenant.event.TrialTenantCreatedEvent;
import jakarta.annotation.Resource;
import lombok.extern.slf4j.Slf4j;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.jdbc.core.JdbcTemplate;
import org.springframework.stereotype.Component;
import org.springframework.transaction.event.TransactionPhase;
import org.springframework.transaction.event.TransactionalEventListener;

import java.util.ArrayList;
import java.util.Collections;
import java.util.LinkedHashMap;
import java.util.List;
import java.util.Map;

/**
 * 试用企业创建后自动克隆官方示例流程模型（请休假审批（公文示范））及其配套表单、数据源与日历，
 * 克隆后的数据 is_preset=false，试用客户可自由编辑与测试。
 *
 * @author 圣钰科技
 */
@Component
@Slf4j
public class TrialTenantDemoSeedListener {

    /** 演示基线模板租户（圣钰科技演示企业） */
    public static final long DEMO_TEMPLATE_TENANT_ID = 2038793695253614593L;
    public static final String DEMO_PROCESS_KEY = "demo_leave_approval";
    public static final String DEMO_FORM_CODE = "demo_leave_paper_form";

    @Resource
    private BpmProcessExtMapper bpmProcessExtMapper;
    @Resource
    private BpmProcessConfigureExtMapper bpmProcessConfigureExtMapper;
    @Resource
    private BpmFormTemplateMapper bpmFormTemplateMapper;
    @Resource
    private BpmFormCategoryMapper bpmFormCategoryMapper;
    @Resource
    private BpmProcessCategoryMapper bpmProcessCategoryMapper;
    @Resource
    private BpmDataSourceMapper bpmDataSourceMapper;
    @Resource
    private BpmWorkCalendarMapper bpmWorkCalendarMapper;

    @Autowired(required = false)
    private JdbcTemplate jdbcTemplate;

    @org.springframework.beans.factory.annotation.Value("${shengyu.demo.auto-seed-enabled:false}")
    private boolean demoAutoSeedEnabled;

    @TransactionalEventListener(phase = TransactionPhase.AFTER_COMMIT)
    public void onTrialTenantCreated(TrialTenantCreatedEvent event) {
        if (!demoAutoSeedEnabled || event == null || event.getTenantId() == null || event.getTenantId() <= 0
                || event.getTenantId().equals(DEMO_TEMPLATE_TENANT_ID)) {
            return;
        }
        try {
            seedDemoModelForTenant(event.getTenantId());
        } catch (Exception e) {
            log.error("[onTrialTenantCreated][自动克隆示例流程失败，不阻断企业创建: tenantId={}]",
                    event.getTenantId(), e);
        }
    }

    /**
     * 将演示基线租户中的示例流程模型及相关配套资源克隆到目标租户。
     */
    public void seedDemoModelForTenant(Long targetTenantId) {
        if (targetTenantId == null || targetTenantId.equals(DEMO_TEMPLATE_TENANT_ID)) {
            return;
        }
        DemoSeedSnapshot snapshot = loadDemoSeedSnapshot();
        if (snapshot == null || snapshot.process == null) {
            log.warn("[seedDemoModelForTenant][未找到演示基线流程 {}，跳过克隆: tenantId={}]",
                    DEMO_PROCESS_KEY, targetTenantId);
            return;
        }

        TenantUtils.execute(targetTenantId, () -> {
            // 幂等检查：若目标租户已存在同名流程模型则跳过
            Long exists = bpmProcessExtMapper.selectCount(new LambdaQueryWrapper<BpmProcess>()
                    .eq(BpmProcess::getProcessKey, DEMO_PROCESS_KEY));
            if (exists != null && exists > 0) {
                return;
            }

            AdminAnchor adminAnchor = resolveTargetTenantAdmin(targetTenantId);

            // 1. 克隆数据源
            cloneDatasources(targetTenantId, snapshot.datasources);

            // 2. 克隆工作日历
            cloneWorkCalendars(targetTenantId, snapshot.workCalendars);

            // 3. 克隆表单分类与表单模板
            Long newFormCategoryId = ensureFormCategory(targetTenantId, snapshot.formCategory);
            Long newFormId = cloneFormTemplate(targetTenantId, snapshot.formTemplate, newFormCategoryId);

            // 4. 克隆流程分类
            Long newProcessCategoryId = ensureProcessCategory(targetTenantId, snapshot.processCategory);

            // 5. 克隆流程模型（重写节点审批人为目标租户管理员，避免跨租户悬空用户ID）
            BpmProcess newProcess = new BpmProcess();
            newProcess.setTenantId(targetTenantId);
            newProcess.setProcessKey(snapshot.process.getProcessKey());
            newProcess.setProcessName(snapshot.process.getProcessName());
            newProcess.setProcessIcon(snapshot.process.getProcessIcon());
            newProcess.setProcessType(snapshot.process.getProcessType());
            newProcess.setProcessVersion(1);
            newProcess.setInstanceUrl(snapshot.process.getInstanceUrl());
            newProcess.setRemark(snapshot.process.getRemark());
            newProcess.setUseScope(snapshot.process.getUseScope());
            newProcess.setProcessState(snapshot.process.getProcessState());
            newProcess.setSort(snapshot.process.getSort());
            newProcess.setIsPreset(Boolean.FALSE);
            newProcess.setModelContent(rewriteModelAssignees(snapshot.process.getModelContent(), adminAnchor));
            bpmProcessExtMapper.insert(newProcess);

            // 6. 克隆流程配置并绑定新表单ID与新分类ID
            if (snapshot.configure != null) {
                BpmProcessConfigure newConfigure = new BpmProcessConfigure();
                newConfigure.setTenantId(targetTenantId);
                newConfigure.setProcessId(newProcess.getId());
                newConfigure.setCategoryId(newProcessCategoryId != null
                        ? newProcessCategoryId : snapshot.configure.getCategoryId());
                newConfigure.setProcessSetting(snapshot.configure.getProcessSetting());
                newConfigure.setProcessForm(rewriteProcessFormId(snapshot.configure.getProcessForm(), newFormId));
                bpmProcessConfigureExtMapper.insert(newConfigure);
            }

            log.info("[seedDemoModelForTenant][已为试用企业克隆示例流程: tenantId={}, processId={}, formId={}]",
                    targetTenantId, newProcess.getId(), newFormId);
        });
    }

    private DemoSeedSnapshot loadDemoSeedSnapshot() {
        return TenantUtils.execute(DEMO_TEMPLATE_TENANT_ID, () -> {
            BpmProcess process = bpmProcessExtMapper.selectOne(new LambdaQueryWrapper<BpmProcess>()
                    .eq(BpmProcess::getProcessKey, DEMO_PROCESS_KEY)
                    .eq(BpmProcess::getProcessState, 1)
                    .orderByDesc(BpmProcess::getProcessVersion)
                    .last("LIMIT 1"));
            if (process == null) {
                return null;
            }
            BpmProcessConfigure configure = bpmProcessConfigureExtMapper.selectOne(
                    new LambdaQueryWrapper<BpmProcessConfigure>()
                            .eq(BpmProcessConfigure::getProcessId, process.getId())
                            .last("LIMIT 1"));
            BpmFormTemplate formTemplate = bpmFormTemplateMapper.selectOne(new LambdaQueryWrapper<BpmFormTemplate>()
                    .eq(BpmFormTemplate::getCode, DEMO_FORM_CODE)
                    .last("LIMIT 1"));
            BpmFormCategory formCategory = formTemplate != null && formTemplate.getFormCategoryId() != null
                    ? bpmFormCategoryMapper.selectById(formTemplate.getFormCategoryId())
                    : null;
            BpmProcessCategory processCategory = configure != null && configure.getCategoryId() != null
                    ? bpmProcessCategoryMapper.selectById(configure.getCategoryId())
                    : null;
            List<BpmDataSourceDO> datasources = bpmDataSourceMapper.selectList(new LambdaQueryWrapper<BpmDataSourceDO>()
                    .eq(BpmDataSourceDO::getIsPreset, Boolean.TRUE));
            List<BpmWorkCalendar> workCalendars = bpmWorkCalendarMapper.selectList(new LambdaQueryWrapper<BpmWorkCalendar>()
                    .eq(BpmWorkCalendar::getIsPreset, Boolean.TRUE));
            return new DemoSeedSnapshot(process, configure, formTemplate, formCategory,
                    processCategory, datasources, workCalendars);
        });
    }

    private void cloneDatasources(Long targetTenantId, List<BpmDataSourceDO> datasources) {
        if (CollUtil.isEmpty(datasources)) {
            return;
        }
        for (BpmDataSourceDO src : datasources) {
            Long count = bpmDataSourceMapper.selectCount(new LambdaQueryWrapper<BpmDataSourceDO>()
                    .eq(BpmDataSourceDO::getDsCode, src.getDsCode()));
            if (count != null && count > 0) {
                continue;
            }
            BpmDataSourceDO copy = new BpmDataSourceDO();
            copy.setTenantId(targetTenantId);
            copy.setDsCode(src.getDsCode());
            copy.setDsName(src.getDsName());
            copy.setDsType(src.getDsType());
            copy.setConfigJson(src.getConfigJson());
            copy.setParamSchema(src.getParamSchema());
            copy.setResultSchema(src.getResultSchema());
            copy.setStatus(src.getStatus());
            copy.setRemark(src.getRemark());
            copy.setIsPreset(Boolean.FALSE);
            bpmDataSourceMapper.insert(copy);
        }
    }

    private void cloneWorkCalendars(Long targetTenantId, List<BpmWorkCalendar> calendars) {
        if (CollUtil.isEmpty(calendars)) {
            return;
        }
        for (BpmWorkCalendar src : calendars) {
            Long count = bpmWorkCalendarMapper.selectCount(new LambdaQueryWrapper<BpmWorkCalendar>()
                    .eq(BpmWorkCalendar::getCalendarDate, src.getCalendarDate()));
            if (count != null && count > 0) {
                continue;
            }
            BpmWorkCalendar copy = new BpmWorkCalendar();
            copy.setTenantId(targetTenantId);
            copy.setCalendarDate(src.getCalendarDate());
            copy.setDayType(src.getDayType());
            copy.setName(src.getName());
            copy.setRemark(src.getRemark());
            copy.setIsPreset(Boolean.FALSE);
            bpmWorkCalendarMapper.insert(copy);
        }
    }

    private Long ensureFormCategory(Long targetTenantId, BpmFormCategory src) {
        String name = src != null && StrUtil.isNotBlank(src.getName()) ? src.getName() : "行政人事表单";
        BpmFormCategory existing = bpmFormCategoryMapper.selectOne(new LambdaQueryWrapper<BpmFormCategory>()
                .eq(BpmFormCategory::getName, name)
                .last("LIMIT 1"));
        if (existing != null) {
            return existing.getId();
        }
        BpmFormCategory copy = new BpmFormCategory();
        copy.setTenantId(targetTenantId);
        copy.setPid(0L);
        copy.setName(name);
        copy.setRemark(src != null ? src.getRemark() : null);
        copy.setStatus(src != null && src.getStatus() != null ? src.getStatus() : (short) 1);
        copy.setSort(src != null && src.getSort() != null ? src.getSort() : (short) 1);
        bpmFormCategoryMapper.insert(copy);
        return copy.getId();
    }

    private Long cloneFormTemplate(Long targetTenantId, BpmFormTemplate src, Long formCategoryId) {
        if (src == null) {
            return null;
        }
        BpmFormTemplate existing = bpmFormTemplateMapper.selectOne(new LambdaQueryWrapper<BpmFormTemplate>()
                .eq(BpmFormTemplate::getCode, src.getCode())
                .last("LIMIT 1"));
        if (existing != null) {
            return existing.getId();
        }
        BpmFormTemplate copy = new BpmFormTemplate();
        copy.setTenantId(targetTenantId);
        copy.setFormCategoryId(formCategoryId != null ? formCategoryId : 0L);
        copy.setName(src.getName());
        copy.setCode(src.getCode());
        copy.setType(src.getType());
        copy.setPcUrl(src.getPcUrl());
        copy.setAppUrl(src.getAppUrl());
        copy.setContent(src.getContent());
        copy.setRemark(src.getRemark());
        copy.setStatus(src.getStatus());
        copy.setSort(src.getSort());
        copy.setIsPreset(Boolean.FALSE);
        bpmFormTemplateMapper.insert(copy);
        return copy.getId();
    }

    private Long ensureProcessCategory(Long targetTenantId, BpmProcessCategory src) {
        String name = src != null && StrUtil.isNotBlank(src.getName()) ? src.getName() : "行政人事流程";
        BpmProcessCategory existing = bpmProcessCategoryMapper.selectOne(new LambdaQueryWrapper<BpmProcessCategory>()
                .eq(BpmProcessCategory::getName, name)
                .last("LIMIT 1"));
        if (existing != null) {
            return existing.getId();
        }
        BpmProcessCategory copy = new BpmProcessCategory();
        copy.setTenantId(targetTenantId);
        copy.setParentId(0L);
        copy.setName(name);
        copy.setRemark(src != null ? src.getRemark() : null);
        copy.setSort(src != null && src.getSort() != null ? src.getSort() : 1);
        bpmProcessCategoryMapper.insert(copy);
        return copy.getId();
    }

    private AdminAnchor resolveTargetTenantAdmin(Long targetTenantId) {
        if (jdbcTemplate == null) {
            return null;
        }
        try {
            List<Map<String, Object>> rows = jdbcTemplate.queryForList(
                    "SELECT id, nickname FROM system_users WHERE tenant_id = ? AND deleted = 0 ORDER BY id ASC LIMIT 1",
                    targetTenantId);
            if (CollUtil.isNotEmpty(rows)) {
                Object idObj = rows.get(0).get("id");
                Object nickObj = rows.get(0).get("nickname");
                if (idObj != null) {
                    return new AdminAnchor(String.valueOf(idObj),
                            nickObj != null ? String.valueOf(nickObj) : "企业管理员");
                }
            }
        } catch (Exception e) {
            log.warn("[resolveTargetTenantAdmin][查询目标租户管理员失败: tenantId={}]", targetTenantId, e);
        }
        return null;
    }

    static String rewriteProcessFormId(String processForm, Long newFormId) {
        if (StrUtil.isBlank(processForm) || newFormId == null) {
            return processForm;
        }
        Map<String, Object> map = BpmJacksonUtils.readMap(processForm);
        if (map == null) {
            return processForm;
        }
        map.put("formId", newFormId);
        return BpmJacksonUtils.toJson(map);
    }

    @SuppressWarnings("unchecked")
    static String rewriteModelAssignees(String modelContent, AdminAnchor adminAnchor) {
        if (StrUtil.isBlank(modelContent) || adminAnchor == null) {
            return modelContent;
        }
        Map<String, Object> root = BpmJacksonUtils.readMap(modelContent);
        if (root == null) {
            return modelContent;
        }
        Object nodeConfig = root.get("nodeConfig");
        if (nodeConfig instanceof Map) {
            rewriteNodeRecursive((Map<String, Object>) nodeConfig, adminAnchor);
        }
        return BpmJacksonUtils.toJson(root);
    }

    @SuppressWarnings("unchecked")
    private static void rewriteNodeRecursive(Map<String, Object> node, AdminAnchor adminAnchor) {
        if (node == null) {
            return;
        }
        Object typeObj = node.get("type");
        int type = typeObj instanceof Number ? ((Number) typeObj).intValue() : -1;
        // type 1-审批节点, 2-抄送节点：若原本绑定了演示租户的具体用户，替换为当前试用企业创建人以便开箱即测
        if ((type == 1 || type == 2) && node.get("nodeAssigneeList") instanceof List<?> assignees
                && !assignees.isEmpty()) {
            Map<String, Object> replacement = new LinkedHashMap<>();
            replacement.put("id", adminAnchor.userId);
            replacement.put("name", adminAnchor.nickname);
            node.put("nodeAssigneeList", Collections.singletonList(replacement));
        }
        if (node.get("childNode") instanceof Map) {
            rewriteNodeRecursive((Map<String, Object>) node.get("childNode"), adminAnchor);
        }
        if (node.get("conditionNodes") instanceof List<?> conditionNodes) {
            for (Object branch : conditionNodes) {
                if (branch instanceof Map) {
                    rewriteNodeRecursive((Map<String, Object>) branch, adminAnchor);
                }
            }
        }
        if (node.get("parallelNodes") instanceof List<?> parallelNodes) {
            for (Object branch : parallelNodes) {
                if (branch instanceof Map) {
                    rewriteNodeRecursive((Map<String, Object>) branch, adminAnchor);
                }
            }
        }
    }

    static class AdminAnchor {
        final String userId;
        final String nickname;

        AdminAnchor(String userId, String nickname) {
            this.userId = userId;
            this.nickname = nickname;
        }
    }

    private static class DemoSeedSnapshot {
        final BpmProcess process;
        final BpmProcessConfigure configure;
        final BpmFormTemplate formTemplate;
        final BpmFormCategory formCategory;
        final BpmProcessCategory processCategory;
        final List<BpmDataSourceDO> datasources;
        final List<BpmWorkCalendar> workCalendars;

        DemoSeedSnapshot(BpmProcess process,
                         BpmProcessConfigure configure,
                         BpmFormTemplate formTemplate,
                         BpmFormCategory formCategory,
                         BpmProcessCategory processCategory,
                         List<BpmDataSourceDO> datasources,
                         List<BpmWorkCalendar> workCalendars) {
            this.process = process;
            this.configure = configure;
            this.formTemplate = formTemplate;
            this.formCategory = formCategory;
            this.processCategory = processCategory;
            this.datasources = datasources != null ? datasources : new ArrayList<>();
            this.workCalendars = workCalendars != null ? workCalendars : new ArrayList<>();
        }
    }
}
