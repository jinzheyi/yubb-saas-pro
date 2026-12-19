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
     * 按数据源编码执行查询（运行态）。系统变量解析见 {@link #executeWithSystemContext}。
     */
    Object execute(String dsCode, Map<String, Object> params);

    /**
     * 按数据源编码执行查询（运行态，携带流程实例上下文）。
     *
     * @param processInstanceId 当前流程实例 ID；为空按「发起单」语义处理（发起人=当前登录用户）。
     *                          供 ${sys.startUserId} / ${sys.startUserNickname} / ${sys.processInstanceId} 等流程上下文变量解析
     */
    Object execute(String dsCode, Map<String, Object> params, Long processInstanceId);

    /**
     * 按数据源编码执行查询（运行态，调用方已备好流程上下文，如触发器动作持有 Execution 时免二次查库）。
     * sysContext 键名约定见 core 的 BpmSystemVars（startUserId / startUserNickname / processInstanceId 等）。
     */
    Object executeWithSystemContext(String dsCode, Map<String, Object> params, Map<String, Object> sysContext);

    /**
     * 设计态在线试跑（无流程上下文：${sys.startUserId} 等按「发起单」语义取当前登录用户）
     */
    Object testExecute(String dsType, String configJson, Map<String, Object> params);
}
