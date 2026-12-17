package com.shengyu.module.bpm.service;

import com.baomidou.mybatisplus.extension.plugins.pagination.Page;
import com.shengyu.module.bpm.dal.dataobject.BpmDataSourceDO;

import java.util.List;
import java.util.Map;

/**
 * BPM 动态数据源管理与执行服务
 */
public interface BpmDataSourceService {

    Page<BpmDataSourceDO> getPage(Integer page, Integer pageSize, String keyword, String dsType);

    List<BpmDataSourceDO> getSimpleList();

    Long create(BpmDataSourceDO dataSource);

    void update(BpmDataSourceDO dataSource);

    void delete(Long id);

    /**
     * 按数据源编码执行查询（运行态）
     */
    Object execute(String dsCode, Map<String, Object> params);

    /**
     * 设计态在线试跑
     */
    Object testExecute(String dsType, String configJson, Map<String, Object> params);
}
