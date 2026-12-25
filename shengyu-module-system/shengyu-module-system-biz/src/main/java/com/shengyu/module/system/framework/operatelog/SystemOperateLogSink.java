package com.shengyu.module.system.framework.operatelog;

import cn.hutool.core.bean.BeanUtil;
import com.shengyu.framework.common.enums.UserTypeEnum;
import com.shengyu.framework.operatelog.core.service.OperateLog;
import com.shengyu.framework.operatelog.core.service.OperateLogSink;
import com.shengyu.framework.tenant.core.util.TenantUtils;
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
        OperateLogCreateReqDTO reqDTO = BeanUtil.toBean(operateLog, OperateLogCreateReqDTO.class);
        if (operateLog.getTenantId() != null) {
            // 异步操作日志线程（@Async）不具备请求线程的租户上下文与动态数据源栈，必须通过 TenantUtils.execute 同步切换
            TenantUtils.execute(operateLog.getTenantId(), () -> operateLogApi.createOperateLog(reqDTO));
        } else {
            operateLogApi.createOperateLog(reqDTO);
        }
    }

}
