package com.shengyu.module.bpm.service;

import com.baomidou.mybatisplus.extension.plugins.pagination.Page;
import com.shengyu.module.bpm.controller.admin.vo.dto.BpmOpenAppSaveDTO;
import com.shengyu.module.bpm.dal.dataobject.BpmOpenApp;

/**
 * 流程 OpenAPI 应用 Service
 */
public interface IBpmOpenAppService {

    Page<BpmOpenApp> page(String name, Integer pageNo, Integer pageSize);

    BpmOpenApp getById(Long id);

    BpmOpenApp getByAppKey(String appKey);

    Long save(BpmOpenAppSaveDTO dto);

    /** 重置密钥，返回新 AppSecret */
    String resetSecret(Long id);

    void delete(Long id);
}
