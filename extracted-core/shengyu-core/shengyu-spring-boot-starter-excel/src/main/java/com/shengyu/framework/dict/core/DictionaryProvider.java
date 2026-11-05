package com.shengyu.framework.dict.core;

import java.util.List;

/**
 * 字典查询端口。
 */
@FunctionalInterface
public interface DictionaryProvider {

    /**
     * 返回指定字典类型的可用字典项。
     *
     * @param dictType 字典类型
     * @return 字典项
     */
    List<DictionaryItem> getDictionaryItems(String dictType);

}
