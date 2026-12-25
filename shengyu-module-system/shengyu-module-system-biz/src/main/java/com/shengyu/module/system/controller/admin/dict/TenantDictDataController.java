package com.shengyu.module.system.controller.admin.dict;

import static com.shengyu.framework.common.pojo.CommonResult.success;

import com.shengyu.framework.common.pojo.CommonResult;
import com.shengyu.framework.common.util.i18n.I18nFieldResolver;
import com.shengyu.framework.common.util.object.BeanUtils;
import com.shengyu.module.platform.api.dict.dto.DictDataRespDTO;
import com.shengyu.module.platform.api.dict.dto.DictDataSimpleRespDTO;
import com.shengyu.module.platform.api.dict.dto.DictTypeSimpleRespDTO;
import com.shengyu.module.system.controller.admin.dict.vo.data.DictDataSimpleRespVO;
import com.shengyu.module.system.controller.admin.dict.vo.data.DictTypeSimpleRespVO;
import com.shengyu.module.system.service.dict.DictDataApiService;
import io.swagger.v3.oas.annotations.Operation;
import io.swagger.v3.oas.annotations.tags.Tag;
import java.util.List;
import jakarta.annotation.Resource;
import org.springframework.validation.annotation.Validated;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RequestParam;
import org.springframework.web.bind.annotation.RestController;

@Tag(name = "管理后台 - 字典数据")
@RestController
@RequestMapping("/system/dict-data")
@Validated
public class TenantDictDataController {

    @Resource
    private DictDataApiService dictDataApiService;

    @GetMapping(value = {"/list-all-simple", "simple-list"})
    @Operation(summary = "获得全部字典数据列表", description = "一般用于管理后台缓存字典数据在本地")
    // 无需添加权限认证，因为前端全局都需要
    public CommonResult<List<DictDataSimpleRespVO>> getSimpleDictDataList() {
        List<DictDataSimpleRespDTO> list = dictDataApiService.getDictDataList();
        List<DictDataSimpleRespVO> result = BeanUtils.toBean(list, DictDataSimpleRespVO.class);
        for (int i = 0; i < list.size() && i < result.size(); i++) {
            result.get(i).setLabel(I18nFieldResolver.resolve(list.get(i).getLabel(), list.get(i).getLabelI18n()));
        }
        return success(result);
    }

    @GetMapping("/type-simple-list")
    @Operation(summary = "获得全部字典类型精简列表")
    public CommonResult<List<DictTypeSimpleRespVO>> getSimpleDictTypeList() {
        List<DictTypeSimpleRespDTO> list = dictDataApiService.getDictTypeList();
        return success(BeanUtils.toBean(list, DictTypeSimpleRespVO.class));
    }

    @GetMapping("/type")
    @Operation(summary = "根据字典类型获得启用的字典数据列表")
    public CommonResult<List<DictDataSimpleRespVO>> getDictDataListByType(@RequestParam("type") String type) {
        List<DictDataRespDTO> list = dictDataApiService.getEnabledDictDataListByType(type);
        List<DictDataSimpleRespVO> result = BeanUtils.toBean(list, DictDataSimpleRespVO.class);
        for (int i = 0; i < list.size() && i < result.size(); i++) {
            result.get(i).setLabel(I18nFieldResolver.resolve(list.get(i).getLabel(), list.get(i).getLabelI18n()));
        }
        return success(result);
    }

}
