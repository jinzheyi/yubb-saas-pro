package com.shengyu.module.infra.api.config;

import com.shengyu.module.infra.controller.platform.config.vo.ConfigSaveReqVO;
import com.shengyu.module.infra.dal.dataobject.config.ConfigDO;
import com.shengyu.module.infra.service.config.ConfigService;
import org.springframework.stereotype.Service;

import jakarta.annotation.Resource;

/**
 * 参数配置 API 实现类
 *
 * @author 圣钰科技
 */
@Service
public class ConfigApiImpl implements ConfigApi {

    @Resource
    private ConfigService configService;

    @Override
    public String getConfigValueByKey(String key) {
        ConfigDO config = configService.getConfigByKey(key);
        return config != null ? config.getValue() : null;
    }

    @Override
    public void saveOrUpdateConfig(String category, String name, String key, String value, Boolean visible, String remark) {
        ConfigDO existing = configService.getConfigByKey(key);
        ConfigSaveReqVO reqVO = new ConfigSaveReqVO();
        reqVO.setCategory(category);
        reqVO.setName(name);
        reqVO.setKey(key);
        reqVO.setValue(value);
        reqVO.setVisible(visible != null ? visible : Boolean.TRUE);
        reqVO.setRemark(remark);
        if (existing != null) {
            reqVO.setId(existing.getId());
            configService.updateConfig(reqVO);
        } else {
            configService.createConfig(reqVO);
        }
    }

}
