package com.shengyu.module.bpm.framework.bpm;

import com.shengyu.framework.bpm.core.BpmDataTransfer;
import com.shengyu.framework.bpm.common.util.BpmAssert;
import com.shengyu.framework.bpm.common.util.BpmJacksonUtils;
import java.util.ArrayList;
import java.util.Collection;
import java.util.HashMap;
import java.util.List;
import java.util.Map;
import lombok.Getter;
import lombok.Setter;
import cn.hutool.core.map.MapUtil;

@Getter
@Setter
public class BpmFormHelper {
    private Map<String, Object> formData;
    // NaiveUi 表单情况
    private Object schema;

    /**
     * 校验 processForm：必须是合法的 JSON 格式字符串，且不能是空对象 {}
     *
     * @param processForm 表单 JSON 字符串
     */
    public static void validateProcessForm(String processForm) {
        BpmAssert.isTrue(null == processForm || processForm.trim().isEmpty(), "流程表单数据不能为空");
        Map<String, Object> formMap;
        try {
            formMap = BpmJacksonUtils.readValue(processForm, Map.class);
        } catch (Exception e) {
            BpmAssert.isTrue(true, "流程表单必须是有效的 JSON 格式字符串");
            return;
        }
        BpmAssert.isTrue(null == formMap || formMap.isEmpty(), "流程表单必须是有效的非空 JSON 对象字符串，不能为 {}");
    }

    public static void argsTransfer(String formContent) {
        BpmDataTransfer.put("bpmFormArgs", convertArgs(formContent));
    }

    public static Map<String, Object> flowArgs(Map<String, Object> args) {
        Map<String, Object> formArgs = BpmDataTransfer.get("bpmFormArgs");
        if (null == formArgs) {
            formArgs = new HashMap<>();
        }
        if (MapUtil.isNotEmpty(args)) {
            formArgs.putAll(args);
        }
        return formArgs;
    }

    public static Map<String, Object> convertArgs(String formContent) {
        Map<String, Object> args = new HashMap<>();
        if (null != formContent) {
            BpmFormHelper flowForm = BpmJacksonUtils.readValue(formContent, BpmFormHelper.class);
            if (null != flowForm) {
                Map<String, Object> formData = flowForm.getFormData();
                if (null == formData) {
                    // 不存在情况直接返回
                    return args;
                }
                if (null != flowForm.getSchema()) {
                    // 直接解析
                    args.putAll(formData);
                } else {
                    // elementUi 表单
                    for (Map.Entry<String, Object> entry : formData.entrySet()) {
                        String key = entry.getKey();
                        Object value = entry.getValue();
                        if (value instanceof Map) {
                            // 复杂表单返回值情况
                            Map<String, Object> valueMap = (Map<String, Object>) value;
                            Object val2 = valueMap.get("value");
                            if (val2 instanceof Collection) {
                                // 自定义多选组件情况
                                List<String> ids = new ArrayList<>();
                                Object typeObj = valueMap.get("type");
                                String key2 = typeObj != null ? String.valueOf(typeObj) : "";
                                boolean isSimpleList = key2.contains("selectDepart_")
                                  || key2.contains("select_")
                                  || key2.contains("checkbox_");
                                for (Object elem : (Collection<?>) val2) {
                                    if (elem == null) {
                                        continue;
                                    }
                                    if (isSimpleList) {
                                        ids.add(String.valueOf(elem));
                                    } else if (elem instanceof Map) {
                                        Object idVal = ((Map<?, ?>) elem).get("id");
                                        if (idVal != null) {
                                            ids.add(String.valueOf(idVal));
                                        }
                                    } else {
                                        ids.add(String.valueOf(elem));
                                    }
                                }
                                int idsLength = ids.size();
                                if (idsLength > 0) {
                                    args.put(key, idsLength > 1 ? ids : ids.get(0));
                                }
                            } else {
                                args.put(key, val2);
                            }
                        } else {
                            // 兼容旧表单情况
                            args.putIfAbsent(key, value);
                        }
                    }
                }
            }
        }
        return args;
    }

}
