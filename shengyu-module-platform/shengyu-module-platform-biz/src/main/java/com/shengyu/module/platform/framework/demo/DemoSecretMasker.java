package com.shengyu.module.platform.framework.demo;

import cn.hutool.core.util.StrUtil;
import org.springframework.beans.factory.annotation.Value;
import org.springframework.stereotype.Component;

import java.util.Collection;
import java.util.function.BiConsumer;
import java.util.function.Function;

/**
 * 演示模式下的平台敏感凭证脱敏器（当 shengyu.demo=true 时掩码各类密钥字段）
 */
@Component
public class DemoSecretMasker {

    private static final String MASK = "******";

    @Value("${shengyu.demo:false}")
    private boolean demoEnabled;

    public boolean isDemoEnabled() {
        return demoEnabled;
    }

    public String mask(String value) {
        if (!demoEnabled || StrUtil.isBlank(value)) {
            return value;
        }
        return MASK;
    }

    public <T> T maskField(T target, Function<T, String> getter, BiConsumer<T, String> setter) {
        if (demoEnabled && target != null) {
            String raw = getter.apply(target);
            if (StrUtil.isNotBlank(raw)) {
                setter.accept(target, MASK);
            }
        }
        return target;
    }

    public <T> Collection<T> maskFields(Collection<T> list, Function<T, String> getter, BiConsumer<T, String> setter) {
        if (demoEnabled && list != null) {
            list.forEach(item -> maskField(item, getter, setter));
        }
        return list;
    }
}
