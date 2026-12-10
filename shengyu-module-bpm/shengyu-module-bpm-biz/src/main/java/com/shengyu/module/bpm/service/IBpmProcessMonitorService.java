package com.shengyu.module.bpm.service;

import com.baomidou.mybatisplus.extension.plugins.pagination.Page;
import com.shengyu.module.bpm.controller.admin.vo.dto.monitor.BpmProcessInstanceMonitorDTO;
import com.shengyu.module.bpm.controller.admin.vo.vo.BpmInstanceVO;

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

}
