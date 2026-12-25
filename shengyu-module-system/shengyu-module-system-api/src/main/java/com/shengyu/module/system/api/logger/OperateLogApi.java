package com.shengyu.module.system.api.logger;

import com.shengyu.module.system.api.logger.dto.OperateLogCreateReqDTO;

import jakarta.validation.Valid;

/**
 * 操作日志 API 接口
 *
 * @author 圣钰科技
 */
public interface OperateLogApi {

    /**
     * 创建操作日志
     *
     * @param createReqDTO 请求
     */
    void createOperateLog(@Valid OperateLogCreateReqDTO createReqDTO);

}
