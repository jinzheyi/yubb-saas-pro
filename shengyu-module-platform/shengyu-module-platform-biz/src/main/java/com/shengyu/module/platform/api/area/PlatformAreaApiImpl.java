package com.shengyu.module.platform.api.area;

import com.shengyu.framework.common.util.object.BeanUtils;
import com.shengyu.module.platform.api.area.dto.AreaNodeRespDTO;
import com.shengyu.module.platform.controller.platform.area.vo.AreaNodeRespVO;
import com.shengyu.module.platform.service.area.PlatformAreaService;
import org.springframework.stereotype.Service;
import org.springframework.validation.annotation.Validated;

import jakarta.annotation.Resource;
import java.util.List;

/**
 * 地区 API 实现类
 *
 * @author 圣钰科技
 */
@Service
@Validated
public class PlatformAreaApiImpl implements PlatformAreaApi {

    @Resource
    private PlatformAreaService areaService;

    @Override
    public List<AreaNodeRespDTO> getAreaTree() {
        List<AreaNodeRespVO> tree = areaService.getAreaTree();
        return BeanUtils.toBean(tree, AreaNodeRespDTO.class);
    }

}
