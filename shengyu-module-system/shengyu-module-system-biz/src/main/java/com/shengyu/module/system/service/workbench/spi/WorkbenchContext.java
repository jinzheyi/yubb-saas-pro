package com.shengyu.module.system.service.workbench.spi;

import lombok.Builder;
import lombok.Data;

import java.util.Map;

/**
 * 工作台应用聚合上下文
 *
 * @author 圣钰科技
 */
@Data
@Builder
public class WorkbenchContext {

    private Long tenantId;

    private Long userId;

    /** 是否租户超管/管理员（用于展示即将到期/已到期插件续费提示） */
    private boolean tenantAdmin;

    /** 实时角标统计映射（badgeKey -> count） */
    private Map<String, Long> badgeCounts;

}
