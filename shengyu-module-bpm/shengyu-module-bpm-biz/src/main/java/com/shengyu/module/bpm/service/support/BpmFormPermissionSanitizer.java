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
            return (isStartNode || isResubmit) ? incomingContent : null;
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
        // 兼容流程设计器仅保存字段 id（未保存 key）的 formConfig：
        // 从原 formStructure 中递归建立 id -> key 映射，确保 formData 按 key 提交的可编辑字段不会丢失。
        Map<String, String> idToKeyMap = buildFieldIdToKeyMap(existingMap.get("formStructure"));
        if (!idToKeyMap.isEmpty()) {
            Set<String> expandedKeys = new HashSet<>(editableFieldKeys);
            for (String editable : editableFieldKeys) {
                String mappedKey = idToKeyMap.get(editable);
                if (CharSequenceUtil.isNotBlank(mappedKey)) {
                    expandedKeys.add(mappedKey.trim());
                }
            }
            editableFieldKeys = expandedKeys;
        }
        Set<String> restrictedKeys = resolveRestrictedFieldKeys(nodeModel);
        if (!idToKeyMap.isEmpty() && !restrictedKeys.isEmpty()) {
            Set<String> expandedRestricted = new HashSet<>(restrictedKeys);
            for (String rk : restrictedKeys) {
                String mappedKey = idToKeyMap.get(rk);
                if (CharSequenceUtil.isNotBlank(mappedKey)) {
                    expandedRestricted.add(mappedKey.trim());
                }
            }
            restrictedKeys = expandedRestricted;
        }
        boolean changed = false;
        for (String fieldKey : editableFieldKeys) {
            if (incomingData.containsKey(fieldKey)) {
                Object incomingVal = incomingData.get(fieldKey);
                Object existingVal = mergedData.get(fieldKey);
                mergedData.put(fieldKey, sanitizeSubTableIfNeeded(existingVal, incomingVal, restrictedKeys));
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

    /**
     * 按节点表单权限对读取返回的 {@code formContent} JSON 做服务端脱敏：
     * 剔除明确标记为隐藏（{@code opera='2'}）的敏感字段值（含明细表列），防止明文泄露至 HTTP 响应。
     */
    @SuppressWarnings("unchecked")
    public String sanitizeForRead(String formContent, NodeModel nodeModel, boolean isMonitor) {
        if (isMonitor || CharSequenceUtil.isBlank(formContent) || nodeModel == null) {
            return formContent;
        }
        Set<String> hiddenKeys = resolveHiddenFieldKeys(nodeModel);
        if (hiddenKeys.isEmpty()) {
            return formContent;
        }
        Map<String, Object> root = parseJsonToMap(formContent);
        if (root == null || !(root.get("formData") instanceof Map)) {
            return formContent;
        }
        Map<String, String> idToKeyMap = buildFieldIdToKeyMap(root.get("formStructure"));
        if (!idToKeyMap.isEmpty()) {
            Set<String> expanded = new HashSet<>(hiddenKeys);
            for (String hk : hiddenKeys) {
                String mappedKey = idToKeyMap.get(hk);
                if (CharSequenceUtil.isNotBlank(mappedKey)) {
                    expanded.add(mappedKey.trim());
                }
            }
            hiddenKeys = expanded;
        }
        Map<String, Object> formData = new HashMap<>((Map<String, Object>) root.get("formData"));
        boolean modified = false;
        for (String hk : hiddenKeys) {
            if (formData.containsKey(hk)) {
                formData.remove(hk);
                modified = true;
            }
        }
        // 同时清理子表/明细表行内的隐藏列
        for (Map.Entry<String, Object> entry : formData.entrySet()) {
            if (entry.getValue() instanceof List<?> rows) {
                boolean subModified = false;
                List<Object> cleanedRows = new java.util.ArrayList<>(rows.size());
                for (Object rowObj : rows) {
                    if (rowObj instanceof Map<?, ?> rowMap) {
                        Map<Object, Object> copy = new HashMap<>(rowMap);
                        for (String hk : hiddenKeys) {
                            if (copy.containsKey(hk)) {
                                copy.remove(hk);
                                subModified = true;
                            }
                        }
                        cleanedRows.add(copy);
                    } else {
                        cleanedRows.add(rowObj);
                    }
                }
                if (subModified) {
                    entry.setValue(cleanedRows);
                    modified = true;
                }
            }
        }
        if (!modified) {
            return formContent;
        }
        root.put("formData", formData);
        return BpmJacksonUtils.toJSONString(root);
    }

    /**
     * 解析节点 {@code extendConfig.formConfig} 中明确标记为隐藏（{@code opera='2'}）的字段标识集合。
     */
    @SuppressWarnings("unchecked")
    public Set<String> resolveHiddenFieldKeys(NodeModel nodeModel) {
        Map<String, Object> ext = nodeModel != null ? nodeModel.getExtendConfig() : null;
        if (ext == null || ext.get("formConfig") == null) {
            return Collections.emptySet();
        }
        Object formConfigObj = ext.get("formConfig");
        Set<String> hidden = new HashSet<>();
        if (formConfigObj instanceof List) {
            for (Object itemObj : (List<?>) formConfigObj) {
                if (!(itemObj instanceof Map)) {
                    continue;
                }
                Map<String, Object> item = (Map<String, Object>) itemObj;
                if ("2".equals(String.valueOf(item.get("opera")))) {
                    Object key = item.get("key") != null ? item.get("key") : item.get("fieldKey");
                    if (key != null && CharSequenceUtil.isNotBlank(String.valueOf(key))) {
                        hidden.add(String.valueOf(key).trim());
                    }
                    Object id = item.get("id");
                    if (id != null && CharSequenceUtil.isNotBlank(String.valueOf(id))) {
                        hidden.add(String.valueOf(id).trim());
                    }
                }
            }
        } else if (formConfigObj instanceof Map) {
            ((Map<Object, Object>) formConfigObj).forEach((k, v) -> {
                if (k == null) {
                    return;
                }
                String opera = (v instanceof Map) ? String.valueOf(((Map<?, ?>) v).get("opera")) : String.valueOf(v);
                if ("2".equals(opera)) {
                    hidden.add(String.valueOf(k).trim());
                }
            });
        }
        return hidden;
    }

    /**
     * 过滤传入的流程变量 Map，仅保留当前节点可编辑字段（非发起节点禁止通过 args 覆写只读/网关变量）
     */
    public Map<String, Object> sanitizeArgs(Map<String, Object> incomingArgs, NodeModel nodeModel, boolean isStartNode) {
        if (incomingArgs == null || incomingArgs.isEmpty() || isStartNode) {
            return incomingArgs;
        }
        Set<String> editable = resolveEditableFieldKeys(nodeModel);
        if (editable.isEmpty()) {
            return Collections.emptyMap();
        }
        Map<String, Object> filtered = new HashMap<>();
        incomingArgs.forEach((k, v) -> {
            if (k != null && editable.contains(k)) {
                filtered.put(k, v);
            }
        });
        return filtered;
    }

    @SuppressWarnings("unchecked")
    private Object sanitizeSubTableIfNeeded(Object existingVal, Object incomingVal, Set<String> restrictedKeys) {
        if (restrictedKeys.isEmpty() || !(incomingVal instanceof List)) {
            return incomingVal;
        }
        List<?> incomingRows = (List<?>) incomingVal;
        List<?> existingRows = existingVal instanceof List ? (List<?>) existingVal : Collections.emptyList();
        List<Object> sanitizedRows = new java.util.ArrayList<>(incomingRows.size());
        for (int i = 0; i < incomingRows.size(); i++) {
            Object rowObj = incomingRows.get(i);
            if (!(rowObj instanceof Map)) {
                sanitizedRows.add(rowObj);
                continue;
            }
            Map<String, Object> row = new HashMap<>((Map<String, Object>) rowObj);
            Map<String, Object> existingRow = (i < existingRows.size() && existingRows.get(i) instanceof Map)
                    ? (Map<String, Object>) existingRows.get(i)
                    : Collections.emptyMap();
            for (String rk : restrictedKeys) {
                if (existingRow.containsKey(rk)) {
                    row.put(rk, existingRow.get(rk));
                } else {
                    row.remove(rk);
                }
            }
            sanitizedRows.add(row);
        }
        return sanitizedRows;
    }

    @SuppressWarnings("unchecked")
    private Set<String> resolveRestrictedFieldKeys(NodeModel nodeModel) {
        Map<String, Object> ext = nodeModel != null ? nodeModel.getExtendConfig() : null;
        if (ext == null || ext.get("formConfig") == null) {
            return Collections.emptySet();
        }
        Object formConfigObj = ext.get("formConfig");
        Set<String> restricted = new HashSet<>();
        if (formConfigObj instanceof List) {
            for (Object itemObj : (List<?>) formConfigObj) {
                if (!(itemObj instanceof Map)) {
                    continue;
                }
                Map<String, Object> item = (Map<String, Object>) itemObj;
                if (!"1".equals(String.valueOf(item.get("opera")))) {
                    Object key = item.get("key") != null ? item.get("key") : item.get("fieldKey");
                    if (key != null && CharSequenceUtil.isNotBlank(String.valueOf(key))) {
                        restricted.add(String.valueOf(key).trim());
                    }
                    Object id = item.get("id");
                    if (id != null && CharSequenceUtil.isNotBlank(String.valueOf(id))) {
                        restricted.add(String.valueOf(id).trim());
                    }
                }
            }
        } else if (formConfigObj instanceof Map) {
            ((Map<Object, Object>) formConfigObj).forEach((k, v) -> {
                if (k == null) {
                    return;
                }
                String opera = (v instanceof Map) ? String.valueOf(((Map<?, ?>) v).get("opera")) : String.valueOf(v);
                if (!"1".equals(opera)) {
                    restricted.add(String.valueOf(k).trim());
                }
            });
        }
        return restricted;
    }

    @SuppressWarnings("unchecked")
    private Map<String, String> buildFieldIdToKeyMap(Object formStructureObj) {
        if (!(formStructureObj instanceof Map)) {
            return Collections.emptyMap();
        }
        Map<String, String> idToKey = new HashMap<>();
        Map<String, Object> structure = (Map<String, Object>) formStructureObj;
        collectFieldIdToKey(structure.get("fields"), idToKey, 0);
        collectFieldIdToKey(structure.get("list"), idToKey, 0);
        return idToKey;
    }

    @SuppressWarnings("unchecked")
    private void collectFieldIdToKey(Object nodeObj, Map<String, String> idToKey, int depth) {
        if (nodeObj == null || depth > 12) {
            return;
        }
        if (nodeObj instanceof List) {
            for (Object item : (List<?>) nodeObj) {
                collectFieldIdToKey(item, idToKey, depth + 1);
            }
            return;
        }
        if (!(nodeObj instanceof Map)) {
            return;
        }
        Map<String, Object> node = (Map<String, Object>) nodeObj;
        Object idObj = node.get("id");
        Object keyObj = node.get("key");
        if (idObj != null && keyObj != null) {
            String id = String.valueOf(idObj).trim();
            String key = String.valueOf(keyObj).trim();
            if (CharSequenceUtil.isNotBlank(id) && CharSequenceUtil.isNotBlank(key)) {
                idToKey.put(id, key);
            }
        }
        collectFieldIdToKey(node.get("list"), idToKey, depth + 1);
        collectFieldIdToKey(node.get("columns"), idToKey, depth + 1);
        collectFieldIdToKey(node.get("rows"), idToKey, depth + 1);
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
