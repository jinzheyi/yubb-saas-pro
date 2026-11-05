package com.shengyu.framework.dict.config;

import com.shengyu.framework.dict.core.DictFrameworkUtils;
import com.shengyu.framework.dict.core.DictionaryProvider;
import org.springframework.boot.autoconfigure.AutoConfiguration;
import org.springframework.boot.autoconfigure.condition.ConditionalOnBean;
import org.springframework.context.annotation.Bean;

@AutoConfiguration
public class ShengyuDictAutoConfiguration {

    @Bean
    @ConditionalOnBean(DictionaryProvider.class)
    @SuppressWarnings("InstantiationOfUtilityClass")
    public DictFrameworkUtils dictUtils(DictionaryProvider dictionaryProvider) {
        DictFrameworkUtils.init(dictionaryProvider);
        return new DictFrameworkUtils();
    }

}
