package com.shengyu.module.bpm.service.impl;

import com.baomidou.mybatisplus.core.conditions.query.LambdaQueryWrapper;
import com.baomidou.mybatisplus.core.toolkit.Wrappers;
import com.baomidou.mybatisplus.extension.plugins.pagination.Page;
import com.shengyu.framework.bpm.common.base.core.util.BpmBeanUtils;
import com.shengyu.module.bpm.controller.admin.vo.dto.BpmFormTemplateQueryDTO;
import com.shengyu.module.bpm.controller.admin.vo.vo.formtemplate.BpmFormTemplateVO;
import com.shengyu.module.bpm.controller.admin.vo.vo.formtemplate.FormTemplateUsageVO;
import com.shengyu.framework.bpm.core.core.BaseServiceImpl;
import com.shengyu.framework.bpm.core.entity.BpmProcess;
import com.shengyu.framework.bpm.core.entity.BpmProcessConfigure;
import com.shengyu.module.bpm.dal.dataobject.BpmFormTemplate;
import com.shengyu.framework.bpm.common.util.BpmAssert;
import com.shengyu.module.bpm.dal.mysql.BpmFormTemplateMapper;
import com.shengyu.module.bpm.dal.mysql.BpmProcessConfigureExtMapper;
import com.shengyu.module.bpm.dal.mysql.BpmProcessExtMapper;
import com.shengyu.module.bpm.service.IBpmFormTemplateService;
import com.shengyu.framework.bpm.common.util.BpmJacksonUtils;
import java.util.ArrayList;
import java.util.HashMap;
import java.util.HashSet;
import java.util.List;
import java.util.Map;
import java.util.Objects;
import java.util.Set;
import java.util.stream.Collectors;
import jakarta.annotation.Resource;
import org.springframework.stereotype.Service;

/**
 * 流程表单模板 服务实现
 *
 * @author 圣钰科技
 * @since 2024-05-19
 */
@Service
public class BpmFormTemplateServiceImpl extends BaseServiceImpl<BpmFormTemplateMapper, BpmFormTemplate> implements IBpmFormTemplateService {

    @Resource
    private BpmProcessConfigureExtMapper flwProcessConfigureExtMapper;
    @Resource
    private BpmProcessExtMapper flwProcessExtMapper;

    @Override
    public Page<BpmFormTemplateVO> page(Page<BpmFormTemplateQueryDTO> page, BpmFormTemplateQueryDTO flwFormTemplate) {
        BpmFormTemplateQueryDTO query = flwFormTemplate == null ? new BpmFormTemplateQueryDTO() : flwFormTemplate;
        String nameKeyword = query.getName();
        query.setName(null);
        LambdaQueryWrapper<BpmFormTemplate> lqw = Wrappers.lambdaQuery(
          BpmBeanUtils.toBean(query, BpmFormTemplate.class));
        if (org.springframework.util.StringUtils.hasText(nameKeyword)) {
            lqw.like(BpmFormTemplate::getName, nameKeyword.trim());
        }
        lqw.orderByDesc(BpmFormTemplate::getCreateTime);
        Page<BpmFormTemplateVO> result = BpmBeanUtils.copyPage(
          super.page(BpmBeanUtils.copyPage(page, BpmFormTemplate.class), lqw), BpmFormTemplateVO.class);
        if (!demoProtectionEnabled && result != null && result.getRecords() != null) {
            result.getRecords().forEach(item -> item.setIsPreset(false));
        }
        fillRefCount(result);
        return result;
    }

    @Override
    public Page<BpmFormTemplateVO> pageSimple(Page<BpmFormTemplateQueryDTO> page, BpmFormTemplateQueryDTO flwFormTemplate) {
        BpmFormTemplateQueryDTO query = flwFormTemplate == null ? new BpmFormTemplateQueryDTO() : flwFormTemplate;
        query.setStatus(1);
        String nameKeyword = query.getName();
        query.setName(null);
        LambdaQueryWrapper<BpmFormTemplate> lqw = Wrappers.lambdaQuery(
          BpmBeanUtils.toBean(query, BpmFormTemplate.class));
        if (org.springframework.util.StringUtils.hasText(nameKeyword)) {
            lqw.like(BpmFormTemplate::getName, nameKeyword.trim());
        }
        lqw.select(BpmFormTemplate::getId, BpmFormTemplate::getName, BpmFormTemplate::getCode);
        lqw.orderByDesc(BpmFormTemplate::getCreateTime);
        return BpmBeanUtils.copyPage(super.page(BpmBeanUtils.copyPage(page, BpmFormTemplate.class), lqw), BpmFormTemplateVO.class);
    }

    @org.springframework.beans.factory.annotation.Value("${shengyu.demo.protection-enabled:false}")
    private boolean demoProtectionEnabled;

    @Override
    public boolean updateById(BpmFormTemplate flwFormTemplate) {
        BpmAssert.isTrue(null == flwFormTemplate.getId(), "主键不存在无法更新");
        if (demoProtectionEnabled) {
            BpmFormTemplate existing = super.getById(flwFormTemplate.getId());
            BpmAssert.isTrue(existing != null && Boolean.TRUE.equals(existing.getIsPreset()),
                    "演示基线数据受保护，请复制或新建自己的数据进行测试");
        }
        return super.updateById(flwFormTemplate);
    }

    @Override
    public boolean removeNotBindByIds(List<Long> ids) {
        if (demoProtectionEnabled && ids != null && !ids.isEmpty()) {
            List<BpmFormTemplate> list = super.listByIds(ids);
            boolean hasPreset = list.stream().anyMatch(item -> Boolean.TRUE.equals(item.getIsPreset()));
            BpmAssert.isTrue(hasPreset, "演示基线数据受保护，请复制或新建自己的数据进行测试");
        }
        return super.remove(Wrappers.<BpmFormTemplate>lambdaQuery().in(BpmFormTemplate::getId, ids)
                .ne(BpmFormTemplate::getStatus, 3));
    }

    @Override
    public boolean existByFormCategoryIds(List<Long> formCategoryIds) {
        return lambdaQuery().in(BpmFormTemplate::getFormCategoryId, formCategoryIds).count() > 0;
    }

    @Override
    public BpmFormTemplate getByConfigure(String configureProcessForm) {
        Long id = null;
        if (null != configureProcessForm) {
            // 加载表单模板内容
            Map<String, Object> formMap = BpmJacksonUtils.readMap(configureProcessForm);
            if (null != formMap) {
                Object formIdObj = formMap.get("formId");
                if (null != formIdObj) {
                    id = Long.valueOf(String.valueOf(formIdObj));
                }
            }
        }
        BpmAssert.isTrue(null == id, "业务表单配置内容有误");
        BpmFormTemplate flwFormTemplate = this.checkById(id);
        if (null != flwFormTemplate && !Objects.equals(3, flwFormTemplate.getStatus())) {
            // 加载设置为绑定状态，该状态不允许删除，只能修改编
            BpmFormTemplate temp = new BpmFormTemplate();
            temp.setStatus(3);
            temp.setId(flwFormTemplate.getId());
            super.updateById(temp);
        }
        return flwFormTemplate;
    }

    @Override
    public boolean updateStatusById(Long id, Integer status) {
        BpmFormTemplate existing = super.getById(id);
        BpmAssert.isTrue(existing == null, "表单模板不存在");
        if (demoProtectionEnabled) {
            BpmAssert.isTrue(Boolean.TRUE.equals(existing.getIsPreset()),
                    "演示基线数据受保护，请复制或新建自己的数据进行测试");
        }
        BpmAssert.isTrue(Objects.equals(3, existing.getStatus()), "已绑定流程的表单模板不允许修改状态");
        BpmFormTemplate flwFormTemplate = new BpmFormTemplate();
        flwFormTemplate.setId(id);
        flwFormTemplate.setStatus(Objects.equals(status, 1) ? 1 : 0);
        return super.updateById(flwFormTemplate);
    }

    @Override
    public FormTemplateUsageVO getUsage(Long templateId) {
        FormTemplateUsageVO vo = new FormTemplateUsageVO();
        vo.setTemplateId(templateId);
        List<FormTemplateUsageVO.Reference> references = new ArrayList<>();
        if (templateId == null) {
            return vo;
        }
        Set<Long> idSet = new HashSet<>();
        idSet.add(templateId);
        List<BpmProcessConfigure> configures = flwProcessConfigureExtMapper.selectList(new LambdaQueryWrapper<>());
        Map<Long, BpmProcess> processMap = loadProcessMap(configures);
        Set<String> seen = new HashSet<>();
        for (BpmProcessConfigure configure : configures) {
            BpmProcess process = processMap.get(configure.getProcessId());
            if (process == null) {
                continue;
            }
            collectReferences(process, configure, idSet, null, references, seen);
        }
        references.sort((a, b) -> {
            int histCmp = Boolean.compare(Boolean.TRUE.equals(a.getIsHistory()), Boolean.TRUE.equals(b.getIsHistory()));
            if (histCmp != 0) {
                return histCmp;
            }
            int verA = a.getProcessVersion() == null ? 0 : a.getProcessVersion();
            int verB = b.getProcessVersion() == null ? 0 : b.getProcessVersion();
            return Integer.compare(verB, verA);
        });
        int activeCount = (int) references.stream().filter(r -> !Boolean.TRUE.equals(r.getIsHistory())).count();
        int historyCount = references.size() - activeCount;
        vo.setReferences(references);
        vo.setCount(references.size());
        vo.setActiveCount(activeCount);
        vo.setHistoryCount(historyCount);
        return vo;
    }

    @Override
    public Map<Long, Integer> countReferences(List<Long> templateIds) {
        Map<Long, Integer> counter = new HashMap<>();
        if (templateIds == null || templateIds.isEmpty()) {
            return counter;
        }
        Set<Long> idSet = new HashSet<>(templateIds);
        List<BpmProcessConfigure> configures = flwProcessConfigureExtMapper.selectList(new LambdaQueryWrapper<>());
        if (configures.isEmpty()) {
            return counter;
        }
        Map<Long, BpmProcess> processMap = loadProcessMap(configures);
        Set<String> seen = new HashSet<>();
        for (BpmProcessConfigure configure : configures) {
            BpmProcess process = processMap.get(configure.getProcessId());
            if (process == null) {
                continue;
            }
            collectReferences(process, configure, idSet, counter, null, seen);
        }
        return counter;
    }

    private void fillRefCount(Page<BpmFormTemplateVO> page) {
        if (page == null || page.getRecords() == null || page.getRecords().isEmpty()) {
            return;
        }
        List<Long> ids = page.getRecords().stream()
          .map(BpmFormTemplateVO::getId)
          .filter(Objects::nonNull)
          .collect(Collectors.toList());
        if (ids.isEmpty()) {
            return;
        }
        Map<Long, Integer> counts = countReferences(ids);
        Map<Long, Integer> activeCounts = new HashMap<>();
        Map<Long, Integer> historyCounts = new HashMap<>();
        List<BpmProcessConfigure> configures = flwProcessConfigureExtMapper.selectList(new LambdaQueryWrapper<>());
        if (!configures.isEmpty()) {
            Map<Long, BpmProcess> processMap = loadProcessMap(configures);
            Set<Long> idSet = new HashSet<>(ids);
            Set<String> seen = new HashSet<>();
            for (BpmProcessConfigure configure : configures) {
                BpmProcess process = processMap.get(configure.getProcessId());
                if (process == null) {
                    continue;
                }
                Map<Long, Integer> targetCounter = Objects.equals(2, process.getProcessState())
                        ? historyCounts : activeCounts;
                collectReferences(process, configure, idSet, targetCounter, null, seen);
            }
        }
        page.getRecords().forEach(vo -> {
            vo.setRefCount(counts.getOrDefault(vo.getId(), 0));
            vo.setActiveRefCount(activeCounts.getOrDefault(vo.getId(), 0));
            vo.setHistoryRefCount(historyCounts.getOrDefault(vo.getId(), 0));
        });
    }

    private Map<Long, BpmProcess> loadProcessMap(List<BpmProcessConfigure> configures) {
        Map<Long, BpmProcess> processMap = new HashMap<>();
        List<Long> processIds = configures.stream()
          .map(BpmProcessConfigure::getProcessId)
          .filter(Objects::nonNull)
          .distinct()
          .collect(Collectors.toList());
        if (processIds.isEmpty()) {
            return processMap;
        }
        try {
            List<BpmProcess> processes = flwProcessExtMapper.selectBatchIds(processIds);
            if (processes != null) {
                processes.forEach(process -> processMap.put(process.getId(), process));
            }
        } catch (Exception e) {
            // 忽略查询异常，返回空映射（引用统计降级为空）
        }
        return processMap;
    }

    private void collectReferences(BpmProcess process, BpmProcessConfigure configure, Set<Long> templateIds,
        Map<Long, Integer> counter, List<FormTemplateUsageVO.Reference> references, Set<String> seen) {
        // 1. 主表单 / 业务表单（仅业务关联流程 processType=business 才绑定表单模板 formId；自主审批使用内嵌 formStructure）
        if (com.shengyu.framework.bpm.common.enums.ProcessType.business.eq(process.getProcessType())) {
            Long mainFormId = extractMainFormId(configure.getProcessForm());
            if (mainFormId != null && templateIds.contains(mainFormId)) {
                recordReference(mainFormId, process, "主表单", counter, references, seen);
            }
        }
        // 2. 流程模型节点上的附加子表单（actionUrl / subFormConfig.templateId）
        Map<String, Object> model = readJsonMap(process.getModelContent());
        if (model != null) {
            collectSubFormReferences(model, templateIds, process, counter, references, seen, null);
        }
    }

    private Long extractMainFormId(String processForm) {
        Map<String, Object> map = readJsonMap(processForm);
        if (map == null) {
            return null;
        }
        Long formId = parseLongValue(map.get("formId"));
        if (formId == null) {
            formId = parseLongValue(map.get("formTemplateId"));
        }
        return formId;
    }

    private Map<String, Object> readJsonMap(String json) {
        if (!org.springframework.util.StringUtils.hasText(json)) {
            return null;
        }
        try {
            return BpmJacksonUtils.readMap(json);
        } catch (Exception e) {
            return null;
        }
    }

    private Long parseLongValue(Object value) {
        if (value == null) {
            return null;
        }
        if (value instanceof Number) {
            return ((Number) value).longValue();
        }
        String text = String.valueOf(value).trim();
        if (text.isEmpty()) {
            return null;
        }
        try {
            return Long.valueOf(text);
        } catch (NumberFormatException e) {
            return null;
        }
    }

    private void collectSubFormReferences(Object node, Set<Long> templateIds, BpmProcess process,
        Map<Long, Integer> counter, List<FormTemplateUsageVO.Reference> references, Set<String> seen, String inheritedNodeName) {
        if (node instanceof Map) {
            Map<?, ?> map = (Map<?, ?>) node;
            String nodeName = map.get("nodeName") == null ? inheritedNodeName : String.valueOf(map.get("nodeName"));
            if (nodeName != null && nodeName.trim().isEmpty()) {
                nodeName = inheritedNodeName;
            }
            // 当前节点对象自身引用的子表单模板（去重）
            Set<Long> localTemplateIds = new HashSet<>();
            Long actionTemplateId = parseActionUrlTemplateId(map.get("actionUrl"));
            if (actionTemplateId != null) {
                localTemplateIds.add(actionTemplateId);
            }
            Long directTemplateId = parseLongValue(map.get("templateId"));
            if (directTemplateId != null) {
                localTemplateIds.add(directTemplateId);
            }
            Object subFormConfig = map.get("subFormConfig");
            if (subFormConfig instanceof Map) {
                Long subTemplateId = parseLongValue(((Map<?, ?>) subFormConfig).get("templateId"));
                if (subTemplateId != null) {
                    localTemplateIds.add(subTemplateId);
                }
            }
            for (Long templateId : localTemplateIds) {
                if (templateIds.contains(templateId)) {
                    String location = (nodeName != null && !nodeName.trim().isEmpty())
                      ? "节点「" + nodeName.trim() + "」附加子表单"
                      : "节点附加子表单";
                    recordReference(templateId, process, location, counter, references, seen);
                }
            }
            for (Map.Entry<?, ?> entry : map.entrySet()) {
                Object key = entry.getKey();
                if ("actionUrl".equals(key) || "templateId".equals(key) || "subFormConfig".equals(key)) {
                    continue;
                }
                collectSubFormReferences(entry.getValue(), templateIds, process, counter, references, seen, nodeName);
            }
        } else if (node instanceof List) {
            for (Object item : (List<?>) node) {
                collectSubFormReferences(item, templateIds, process, counter, references, seen, inheritedNodeName);
            }
        }
    }

    private Long parseActionUrlTemplateId(Object actionUrl) {
        if (actionUrl == null) {
            return null;
        }
        if (actionUrl instanceof String) {
            String text = ((String) actionUrl).trim();
            if (text.isEmpty()) {
                return null;
            }
            int idx = text.indexOf(':');
            return parseLongValue(idx > 0 ? text.substring(0, idx) : text);
        }
        if (actionUrl instanceof List) {
            for (Object item : (List<?>) actionUrl) {
                Long id = null;
                if (item instanceof Map) {
                    id = parseLongValue(((Map<?, ?>) item).get("id"));
                } else if (item instanceof String) {
                    id = parseActionUrlTemplateId(item);
                }
                if (id != null) {
                    return id;
                }
            }
        }
        return null;
    }

    private void recordReference(Long templateId, BpmProcess process, String location,
        Map<Long, Integer> counter, List<FormTemplateUsageVO.Reference> references, Set<String> seen) {
        String dedupKey = process.getId() + "|" + templateId + "|" + location;
        if (!seen.add(dedupKey)) {
            return;
        }
        if (counter != null) {
            counter.merge(templateId, 1, Integer::sum);
        }
        if (references != null) {
            FormTemplateUsageVO.Reference ref = new FormTemplateUsageVO.Reference();
            ref.setProcessId(process.getId());
            ref.setProcessName(process.getProcessName());
            ref.setProcessKey(process.getProcessKey());
            ref.setProcessVersion(process.getProcessVersion());
            ref.setProcessState(process.getProcessState());
            ref.setIsHistory(Objects.equals(2, process.getProcessState()));
            ref.setLocation(location);
            references.add(ref);
        }
    }
}

