package com.shengyu.framework.dict.core;

import cn.hutool.core.collection.CollUtil;
import com.google.common.cache.CacheLoader;
import com.google.common.cache.LoadingCache;
import com.shengyu.framework.common.util.cache.CacheUtils;
import lombok.SneakyThrows;
import lombok.extern.slf4j.Slf4j;

import java.time.Duration;
import java.util.List;
import java.util.Objects;

import static com.shengyu.framework.common.util.collection.CollectionUtils.convertList;

/**
 * 字典工具类
 *
 * @author 芋道源码
 */
@Slf4j
public class DictFrameworkUtils {

    private static DictionaryProvider dictionaryProvider;

    /**
     * 针对 dictType 的字段数据缓存
     */
    private static final LoadingCache<String, List<DictionaryItem>> GET_DICT_DATA_CACHE = CacheUtils.buildAsyncReloadingCache(
            Duration.ofMinutes(1L), // 过期时间 1 分钟
            new CacheLoader<String, List<DictionaryItem>>() {

                @Override
                public List<DictionaryItem> load(String dictType) {
                    return dictionaryProvider.getDictionaryItems(dictType);
                }

            });

    public static void init(DictionaryProvider dictionaryProvider) {
        DictFrameworkUtils.dictionaryProvider = dictionaryProvider;
        log.info("[init][初始化 DictFrameworkUtils 成功]");
    }

    public static void clearCache() {
        GET_DICT_DATA_CACHE.invalidateAll();
    }

    @SneakyThrows
    public static String parseDictDataLabel(String dictType, Integer value) {
        if (value == null) {
            return null;
        }
        return parseDictDataLabel(dictType, String.valueOf(value));
    }

    @SneakyThrows
    public static String parseDictDataLabel(String dictType, String value) {
        List<DictionaryItem> dictDatas = GET_DICT_DATA_CACHE.get(dictType);
        DictionaryItem dictData = CollUtil.findOne(dictDatas, data -> Objects.equals(data.getValue(), value));
        return dictData != null ? dictData.getLabel(): null;
    }

    @SneakyThrows
    public static List<String> getDictDataLabelList(String dictType) {
        List<DictionaryItem> dictDatas = GET_DICT_DATA_CACHE.get(dictType);
        return convertList(dictDatas, DictionaryItem::getLabel);
    }

    @SneakyThrows
    public static String parseDictDataValue(String dictType, String label) {
        List<DictionaryItem> dictDatas = GET_DICT_DATA_CACHE.get(dictType);
        DictionaryItem dictData = CollUtil.findOne(dictDatas, data -> Objects.equals(data.getLabel(), label));
        return dictData!= null ? dictData.getValue(): null;
    }

    @SneakyThrows
    public static List<String> getDictDataValueList(String dictType) {
        List<DictionaryItem> dictDatas = GET_DICT_DATA_CACHE.get(dictType);
        return convertList(dictDatas, DictionaryItem::getValue);
    }
}
