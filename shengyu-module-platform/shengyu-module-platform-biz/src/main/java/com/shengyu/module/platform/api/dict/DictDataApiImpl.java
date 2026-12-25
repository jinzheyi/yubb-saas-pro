package com.shengyu.module.platform.api.dict;

import com.shengyu.framework.common.util.object.BeanUtils;
import com.shengyu.module.platform.api.dict.dto.DictDataRespDTO;
import com.shengyu.module.platform.api.dict.dto.DictDataSimpleRespDTO;
import com.shengyu.module.platform.api.dict.dto.DictTypeSimpleRespDTO;
import com.shengyu.module.platform.dal.dataobject.dict.DictDataDO;
import com.shengyu.module.platform.dal.dataobject.dict.DictTypeDO;
import com.shengyu.module.platform.service.dict.DictDataService;
import com.shengyu.module.platform.service.dict.DictTypeService;
import java.util.Collection;
import java.util.List;
import jakarta.annotation.Resource;
import org.springframework.stereotype.Service;

/**
 * 字典数据 API 实现类
 *
 * @author 圣钰科技
 */
@Service
public class DictDataApiImpl implements DictDataApi {

    @Resource
    private DictDataService dictDataService;
    @Resource
    private DictTypeService dictTypeService;

    @Override
    public void validateDictDataList(String dictType, Collection<String> values) {
        dictDataService.validateDictDataList(dictType, values);
    }

    @Override
    public DictDataRespDTO getDictData(String dictType, String value) {
        DictDataDO dictData = dictDataService.getDictData(dictType, value);
        return BeanUtils.toBean(dictData, DictDataRespDTO.class);
    }

    @Override
    public DictDataRespDTO parseDictData(String dictType, String label) {
        DictDataDO dictData = dictDataService.parseDictData(dictType, label);
        return BeanUtils.toBean(dictData, DictDataRespDTO.class);
    }

    @Override
    public List<DictDataSimpleRespDTO> getDictDataList() {
        List<DictDataDO> dictDataDOS = dictDataService.getDictDataList();
        return BeanUtils.toBean(dictDataDOS, DictDataSimpleRespDTO.class);
    }

    @Override
    public List<DictDataRespDTO> getDictDataList(String dictType) {
        List<DictDataDO> list = dictDataService.getDictDataListByDictType(dictType);
        return BeanUtils.toBean(list, DictDataRespDTO.class);
    }

    @Override
    public List<DictDataRespDTO> getEnabledDictDataListByType(String dictType) {
        List<DictDataDO> dictDataDOList = dictDataService.getEnabledDictDataListByType(dictType);
        return BeanUtils.toBean(dictDataDOList, DictDataRespDTO.class);
    }

    @Override
    public List<DictTypeSimpleRespDTO> getDictTypeList() {
        List<DictTypeDO> list = dictTypeService.getDictTypeList();
        return BeanUtils.toBean(list, DictTypeSimpleRespDTO.class);
    }

}
