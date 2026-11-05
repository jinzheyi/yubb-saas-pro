package com.shengyu.module.platform.framework.dict;

import com.shengyu.framework.dict.core.DictionaryItem;
import com.shengyu.framework.dict.core.DictionaryProvider;
import com.shengyu.module.platform.api.dict.DictDataApi;
import lombok.RequiredArgsConstructor;
import org.springframework.stereotype.Component;

import java.util.List;
import java.util.stream.Collectors;

/**
 * platform 对核心字典查询端口的适配器。
 */
@Component
@RequiredArgsConstructor
public class PlatformDictionaryProvider implements DictionaryProvider {

    private final DictDataApi dictDataApi;

    @Override
    public List<DictionaryItem> getDictionaryItems(String dictType) {
        return dictDataApi.getDictDataList(dictType).stream()
                .map(item -> new DictionaryItem(item.getLabel(), item.getValue()))
                .collect(Collectors.toList());
    }

}
