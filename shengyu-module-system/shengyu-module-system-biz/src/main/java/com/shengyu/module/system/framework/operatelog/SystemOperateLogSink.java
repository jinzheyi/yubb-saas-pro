package com.shengyu.module.system.framework.operatelog;

import cn.hutool.core.bean.BeanUtil;
import com.shengyu.framework.common.enums.UserTypeEnum;
import com.shengyu.framework.operatelog.core.service.OperateLog;
import com.shengyu.framework.operatelog.core.service.OperateLogSink;
import com.shengyu.module.system.api.logger.OperateLogApi;
import com.shengyu.module.system.api.logger.dto.OperateLogCreateReqDTO;
import lombok.RequiredArgsConstructor;
import org.springframework.stereotype.Component;

/**
 * system 侧操作日志适配器。
 */
@Component
@RequiredArgsConstructor
public class SystemOperateLogSink implements OperateLogSink {

    private final OperateLogApi operateLogApi;

    @Override
    public boolean supports(OperateLog operateLog) {
        return UserTypeEnum.ADMIN.getValue().equals(operateLog.getTerrace());
    }

    @Override
    public void append(OperateLog operateLog) {
        operateLogApi.createOperateLog(BeanUtil.toBean(operateLog, OperateLogCreateReqDTO.class));
    }

}
