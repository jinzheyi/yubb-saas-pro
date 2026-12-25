package com.shengyu.module.system.service.dict;

import com.shengyu.module.platform.api.dict.DictDataApi;
import com.shengyu.module.platform.api.dict.dto.DictDataRespDTO;
import com.shengyu.module.platform.api.dict.dto.DictDataSimpleRespDTO;
import com.shengyu.module.platform.api.dict.dto.DictTypeSimpleRespDTO;
import lombok.extern.slf4j.Slf4j;
import org.springframework.stereotype.Service;

import jakarta.annotation.Resource;
import java.util.List;

/**
 * 字典数据 Service 实现类
 *
 * @author 圣钰科技
 */
@Service
@Slf4j
public class DictDataApiServiceImpl implements DictDataApiService {

    @Resource
    private DictDataApi dictDataApi;

    @Override
    public List<DictDataSimpleRespDTO> getDictDataList() {
        return dictDataApi.getDictDataList();
    }

    @Override
    public List<DictDataRespDTO> getEnabledDictDataListByType(String dictType) {
        return dictDataApi.getEnabledDictDataListByType(dictType);
    }

    @Override
    public List<DictTypeSimpleRespDTO> getDictTypeList() {
        return dictDataApi.getDictTypeList();
    }

}
