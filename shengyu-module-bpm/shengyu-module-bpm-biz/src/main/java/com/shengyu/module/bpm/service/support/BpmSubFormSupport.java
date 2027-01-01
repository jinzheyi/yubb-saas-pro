package com.shengyu.module.bpm.service.support;

import cn.hutool.core.text.CharSequenceUtil;
import com.shengyu.framework.bpm.common.util.BpmAssert;
import com.shengyu.framework.bpm.core.model.NodeModel;
import com.shengyu.framework.bpm.core.model.ProcessModel;
import com.shengyu.framework.common.util.json.JsonUtils;
import lombok.extern.slf4j.Slf4j;
import org.springframework.stereotype.Component;

import java.util.ArrayList;
import java.util.Collections;
import java.util.HashMap;
import java.util.HashSet;
import java.util.List;
import java.util.Map;
import java.util.Set;

/**
 * 审批节点附加子表单支持组件（单一职责）。
 *
 * <p>封装多子表单配置解析（{@code subFormConfigs} / {@code subFormConfig}）、
 * 快照解析、同意前必填校验与按模板隔离的变量回写提取（防字段串写与冲突覆盖）。</p>
 *
 * @author 圣钰科技
 */
@Slf4j
@Component
public class BpmSubFormSupport {

    /**
     * 校验节点附加子表单是否必填（{@code requiredOnAgree=true} 时，同意必须携带对应模板数据）。
     */
    public void validateRequired(ProcessModel processModel, String taskKey, String nodeSubFormData) {
        List<Map<String, Object>> configs = resolveConfigs(processModel, taskKey);
        if (configs.isEmpty()) {
            return;
        }
        Set<String> filledTemplateIds = new HashSet<>();
        Map<String, Object> snapshot = parseSnapshot(nodeSubFormData);
        if (snapshot != null) {
            Object subForms = snapshot.get("subForms");
            if (subForms instanceof List) {
                for (Object sf : (List<?>) subForms) {
                    if (sf instanceof Map && ((Map<?, ?>) sf).get("templateId") != null) {
                        filledTemplateIds.add(String.valueOf(((Map<?, ?>) sf).get("templateId")));
                    }
                }
            } else if (snapshot.get("templateId") != null) {
                filledTemplateIds.add(String.valueOf(snapshot.get("templateId")));
            }
        }
        for (Map<String, Object> cfg : configs) {
            Object required = cfg.get("requiredOnAgree");
            if (!(Boolean.TRUE.equals(required) || "true".equalsIgnoreCase(String.valueOf(required)))) {
                continue;
            }
            String tplId = cfg.get("templateId") != null ? String.valueOf(cfg.get("templateId")) : "";
            String tplName = cfg.get("templateName") != null ? String.valueOf(cfg.get("templateName")) : tplId;
            if (CharSequenceUtil.isBlank(nodeSubFormData) || !filledTemplateIds.contains(tplId)) {
                BpmAssert.isTrue(true, "当前节点配置了必填子表单「" + tplName + "」，请填写后再提交");
            }
        }
    }

    /**
     * 解析节点挂载的子表单配置列表：优先 {@code subFormConfigs}（多挂载），兼容 {@code subFormConfig}（单挂载）。
     */
    @SuppressWarnings("unchecked")
    public List<Map<String, Object>> resolveConfigs(ProcessModel processModel, String taskKey) {
        List<Map<String, Object>> configs = new ArrayList<>();
        NodeModel nodeModel = processModel != null ? processModel.getNode(taskKey) : null;
        if (nodeModel == null || nodeModel.getExtendConfig() == null) {
            return configs;
        }
        Object multi = nodeModel.getExtendConfig().get("subFormConfigs");
        if (multi instanceof List) {
            for (Object o : (List<?>) multi) {
                if (o instanceof Map) {
                    configs.add((Map<String, Object>) o);
                }
            }
        }
        if (configs.isEmpty()) {
            Object single = nodeModel.getExtendConfig().get("subFormConfig");
            if (single instanceof Map) {
                configs.add((Map<String, Object>) single);
            }
        }
        return configs;
    }

    /**
     * 判断节点是否挂载了至少一个附加子表单。
     */
    public boolean hasSubFormConfig(NodeModel nodeModel) {
        if (nodeModel == null || nodeModel.getExtendConfig() == null) {
            return false;
        }
        Object multi = nodeModel.getExtendConfig().get("subFormConfigs");
        if (multi instanceof List) {
            for (Object o : (List<?>) multi) {
                if (o instanceof Map) {
                    Object templateId = ((Map<?, ?>) o).get("templateId");
                    if (templateId != null && CharSequenceUtil.isNotBlank(String.valueOf(templateId))) {
                        return true;
                    }
                }
            }
        }
        Object cfgObj = nodeModel.getExtendConfig().get("subFormConfig");
        if (cfgObj instanceof Map) {
            Object templateId = ((Map<?, ?>) cfgObj).get("templateId");
            if (templateId != null && CharSequenceUtil.isNotBlank(String.valueOf(templateId))) {
                return true;
            }
        }
        Object legacy = nodeModel.getExtendConfig().get("subFormTemplateId");
        return legacy != null && CharSequenceUtil.isNotBlank(String.valueOf(legacy));
    }

    /**
     * 解析子表单快照 JSON：新格式 {@code {subForms:[{templateId,formData}...]}} 或旧格式 {@code {templateId,formData}}。
     */
    @SuppressWarnings("unchecked")
    public Map<String, Object> parseSnapshot(String nodeSubFormData) {
        if (CharSequenceUtil.isBlank(nodeSubFormData)) {
            return null;
        }
        try {
            return JsonUtils.parseObject(nodeSubFormData, Map.class);
        } catch (Exception e) {
            log.warn("[BpmSubFormSupport] 解析子表单快照失败", e);
            return null;
        }
    }

    /**
     * 按 {@code templateId} 隔离提取子表单回写流程变量映射，冲突时保留先到值并告警。
     */
    @SuppressWarnings("unchecked")
    public Map<String, Object> extractWriteBackArgs(ProcessModel processModel, String taskKey, String nodeSubFormData) {
        if (processModel == null || CharSequenceUtil.isBlank(nodeSubFormData)) {
            return Collections.emptyMap();
        }
        try {
            List<Map<String, Object>> configs = resolveConfigs(processModel, taskKey);
            if (configs.isEmpty()) {
                return Collections.emptyMap();
            }
            Map<String, Object> snapshotMap = parseSnapshot(nodeSubFormData);
            if (snapshotMap == null) {
                return Collections.emptyMap();
            }
            Map<String, Map<String, Object>> formDataByTemplate = new HashMap<>();
            Object subForms = snapshotMap.get("subForms");
            if (subForms instanceof List) {
                for (Object sf : (List<?>) subForms) {
                    if (!(sf instanceof Map)) {
                        continue;
                    }
                    Map<String, Object> item = (Map<String, Object>) sf;
                    String tplId = item.get("templateId") != null ? String.valueOf(item.get("templateId")) : "";
                    Object rawFormData = item.get("formData");
                    if (rawFormData instanceof Map) {
                        formDataByTemplate.put(tplId, (Map<String, Object>) rawFormData);
                    }
                }
            } else if (snapshotMap.get("formData") instanceof Map) {
                String tplId = snapshotMap.get("templateId") != null ? String.valueOf(snapshotMap.get("templateId")) : "";
                formDataByTemplate.put(tplId, (Map<String, Object>) snapshotMap.get("formData"));
            }
            Map<String, Object> writeBackArgs = new HashMap<>();
            for (Map<String, Object> cfg : configs) {
                Object mappingsObj = cfg.get("writeBackMappings");
                if (!(mappingsObj instanceof List)) {
                    continue;
                }
                String tplId = cfg.get("templateId") != null ? String.valueOf(cfg.get("templateId")) : "";
                Map<String, Object> subFormValues = formDataByTemplate.get(tplId);
                if (subFormValues == null && formDataByTemplate.size() == 1 && configs.size() == 1) {
                    subFormValues = formDataByTemplate.values().iterator().next();
                }
                if (subFormValues == null) {
                    continue;
                }
                for (Object rowObj : (List<?>) mappingsObj) {
                    if (!(rowObj instanceof Map)) {
                        continue;
                    }
                    Map<String, Object> row = (Map<String, Object>) rowObj;
                    Object subKey = row.get("subFieldKey");
                    Object targetKey = row.get("targetVarKey");
                    if (subKey != null && targetKey != null && subFormValues.containsKey(String.valueOf(subKey))) {
                        String target = String.valueOf(targetKey);
                        if (writeBackArgs.containsKey(target)) {
                            log.warn("[BpmSubFormSupport] 回写目标变量 {} 被多个子表单映射，保留先到值", target);
                            continue;
                        }
                        writeBackArgs.put(target, subFormValues.get(String.valueOf(subKey)));
                    }
                }
            }
            return writeBackArgs;
        } catch (Exception e) {
            log.warn("[BpmSubFormSupport] 提取子表单回写变量失败", e);
            return Collections.emptyMap();
        }
    }
}
