package com.shengyu.module.bpm.service;

import com.baomidou.mybatisplus.extension.plugins.pagination.Page;
import com.shengyu.module.bpm.controller.admin.vo.dto.monitor.BpmProcessInstanceMonitorDTO;
import com.shengyu.module.bpm.controller.admin.vo.vo.BpmInstanceVO;
import com.shengyu.module.bpm.controller.admin.vo.vo.MonitorMetricsVO;
import com.shengyu.module.bpm.dal.dataobject.BpmAuditLog;
import java.util.List;

/**
 * 流程监控 服务类
 *
 * @author 圣钰科技
 * @since 2023-09-07
 */
public interface IBpmProcessMonitorService {

    /**
     * 流程实例分页列表
     */
    Page<BpmInstanceVO> pageInstance(Page<BpmInstanceVO> page, BpmProcessInstanceMonitorDTO dto);

    /**
     * 获取流程监控 SLA 与运行健康度统计
     */
    MonitorMetricsVO getMonitorMetrics();

    /**
     * 记录运维干预审计日志
     */
    void recordAuditLog(Long instanceId, Long taskId, String actionType, String reason, Object beforeObj, Object afterObj);

    /**
     * 查询指定流程实例的运维干预审计日志
     */
    List<BpmAuditLog> listAuditLogs(Long instanceId);

}
