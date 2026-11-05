package com.shengyu.module.platform.framework.operatelog;

import cn.hutool.core.bean.BeanUtil;
import com.shengyu.framework.common.enums.UserTypeEnum;
import com.shengyu.framework.operatelog.core.service.OperateLog;
import com.shengyu.framework.operatelog.core.service.OperateLogSink;
import com.shengyu.module.platform.api.logger.PlatformOperateLogApi;
import com.shengyu.module.platform.api.logger.dto.PlatformOperateLogCreateReqDTO;
import lombok.RequiredArgsConstructor;
import org.springframework.stereotype.Component;

/**
 * platform 侧操作日志适配器。
 */
@Component
@RequiredArgsConstructor
public class PlatformOperateLogSink implements OperateLogSink {

    private final PlatformOperateLogApi operateLogApi;

    @Override
    public boolean supports(OperateLog operateLog) {
        return UserTypeEnum.PLATFORM.getValue().equals(operateLog.getTerrace());
    }

    @Override
    public void append(OperateLog operateLog) {
        operateLogApi.createOperateLog(BeanUtil.toBean(operateLog, PlatformOperateLogCreateReqDTO.class));
    }

}
