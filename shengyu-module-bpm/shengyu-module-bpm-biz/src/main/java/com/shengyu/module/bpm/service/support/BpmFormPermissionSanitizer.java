package com.shengyu.module.bpm.service.support;

import cn.hutool.core.text.CharSequenceUtil;
import com.shengyu.framework.bpm.common.util.BpmJacksonUtils;
import com.shengyu.framework.bpm.core.model.NodeModel;
import com.shengyu.framework.common.util.json.JsonUtils;
import org.springframework.stereotype.Component;

import java.util.Collections;
import java.util.HashMap;
import java.util.HashSet;
import java.util.List;
import java.util.Map;
import java.util.Set;

/**
 * 流程表单字段级权限清洗器（单一职责组件）。
 *
 * <p>核心安全不变量：
 * <ol>
 *   <li>始终保留数据库原 {@code formStructure}，禁止审批人篡改表单结构；</li>
 *   <li>发起节点或重新提交允许更新 {@code formData}；</li>
 *   <li>普通审批节点仅允许合并 {@code extendConfig.formConfig} 中明确标记为可编辑（{@code opera='1'}）的字段，
 *       只读（{@code '0'}）与隐藏（{@code '2'}）字段一律忽略。</li>
 * </ol>
 * </p>
 *
 * @author 圣钰科技
 */
@Component
public class BpmFormPermissionSanitizer {

    /**
     * 按节点表单权限清洗客户端提交的 {@code processForm} JSON。
     *
     * @param existingContent 数据库中已持久化的原表单 JSON
     * @param incomingContent 客户端提交的新表单 JSON
     * @param nodeModel       当前审批节点模型（可为空）
     * @param isStartNode     是否为发起人节点
     * @param isResubmit      是否为重新提交
     * @return 清洗后的可保存表单 JSON；若无任何允许变更的字段则返回 {@code null}
     */
    @SuppressWarnings("unchecked")
    public String sanitize(String existingContent,
                           String incomingContent,
                           NodeModel nodeModel,
                           boolean isStartNode,
                           boolean isResubmit) {
        if (CharSequenceUtil.isBlank(incomingContent)) {
            return null;
        }
        if (CharSequenceUtil.isBlank(existingContent)) {
            return incomingContent;
        }
        Map<String, Object> existingMap = parseJsonToMap(existingContent);
        Map<String, Object> incomingMap = parseJsonToMap(incomingContent);
        if (existingMap == null || incomingMap == null) {
            return null;
        }
        Object incomingDataObj = incomingMap.get("formData");
        if (!(incomingDataObj instanceof Map)) {
            return null;
        }
        Map<String, Object> incomingData = (Map<String, Object>) incomingDataObj;
        Map<String, Object> mergedData = new HashMap<>();
        Object existingDataObj = existingMap.get("formData");
        if (existingDataObj instanceof Map) {
            mergedData.putAll((Map<String, Object>) existingDataObj);
        }
        if (isStartNode || isResubmit) {
            mergedData.putAll(incomingData);
            existingMap.put("formData", mergedData);
            return BpmJacksonUtils.toJSONString(existingMap);
        }
        Set<String> editableFieldKeys = resolveEditableFieldKeys(nodeModel);
        if (editableFieldKeys.isEmpty()) {
            return null;
        }
        boolean changed = false;
        for (String fieldKey : editableFieldKeys) {
            if (incomingData.containsKey(fieldKey)) {
                mergedData.put(fieldKey, incomingData.get(fieldKey));
                changed = true;
            }
        }
        if (!changed) {
            return null;
        }
        existingMap.put("formData", mergedData);
        return BpmJacksonUtils.toJSONString(existingMap);
    }

    /**
     * 解析节点 {@code extendConfig.formConfig} 中明确标记为可编辑（{@code opera='1'}）的字段标识集合。
     */
    @SuppressWarnings("unchecked")
    public Set<String> resolveEditableFieldKeys(NodeModel nodeModel) {
        Map<String, Object> ext = nodeModel != null ? nodeModel.getExtendConfig() : null;
        if (ext == null) {
            return Collections.emptySet();
        }
        Object formConfigObj = ext.get("formConfig");
        if (formConfigObj == null) {
            return Collections.emptySet();
        }
        Set<String> keys = new HashSet<>();
        if (formConfigObj instanceof List) {
            for (Object itemObj : (List<?>) formConfigObj) {
                if (!(itemObj instanceof Map)) {
                    continue;
                }
                Map<String, Object> item = (Map<String, Object>) itemObj;
                if ("1".equals(String.valueOf(item.get("opera")))) {
                    Object key = item.get("key") != null ? item.get("key") : item.get("fieldKey");
                    if (key != null && CharSequenceUtil.isNotBlank(String.valueOf(key))) {
                        keys.add(String.valueOf(key).trim());
                    }
                    Object id = item.get("id");
                    if (id != null && CharSequenceUtil.isNotBlank(String.valueOf(id))) {
                        keys.add(String.valueOf(id).trim());
                    }
                }
            }
        } else if (formConfigObj instanceof Map) {
            ((Map<Object, Object>) formConfigObj).forEach((k, v) -> {
                if (k == null) {
                    return;
                }
                if (v instanceof Map) {
                    if ("1".equals(String.valueOf(((Map<?, ?>) v).get("opera")))) {
                        keys.add(String.valueOf(k).trim());
                    }
                } else if ("1".equals(String.valueOf(v))) {
                    keys.add(String.valueOf(k).trim());
                }
            });
        }
        return keys;
    }

    @SuppressWarnings("unchecked")
    private Map<String, Object> parseJsonToMap(String json) {
        try {
            Object parsed = JsonUtils.parseObject(json, Map.class);
            return parsed instanceof Map ? (Map<String, Object>) parsed : null;
        } catch (Exception e) {
            return null;
        }
    }
}
