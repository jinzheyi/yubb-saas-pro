package com.shengyu.module.system.enums.plug;

import cn.hutool.core.util.ArrayUtil;
import lombok.AllArgsConstructor;
import lombok.Getter;

import java.util.Objects;

/**
 * 插件订阅状态机枚举
 *
 * 与 plug_tenant.status（租户自上下架）、enable（平台广播停用）三字段各司其职：
 * 本枚举只表达「授权生命周期」，流转规则：
 *   ACTIVE → EXPIRING（到期前 7 天，PlugExpireRemindJob）
 *   EXPIRING / ACTIVE → EXPIRED（到期，PlugExpireJob）
 *   ACTIVE / EXPIRING / EXPIRED → ACTIVE（审批通过新购或续订）
 *   SUSPENDED（人工挂起，当前仅存量迁移产生，恢复走续订）
 *
 * @author 圣钰科技
 */
@Getter
@AllArgsConstructor
public enum PlugSubscribeStatusEnum {

    /**
     * 有效
     */
    ACTIVE(0, "有效"),
    /**
     * 即将到期（到期前 7 天内）
     */
    EXPIRING(1, "即将到期"),
    /**
     * 已到期
     */
    EXPIRED(2, "已到期"),
    /**
     * 已挂起（人工操作）
     */
    SUSPENDED(3, "已挂起"),
    ;

    private final Integer status;
    private final String name;

    /**
     * 该状态下的授权是否仍然可用（实时可用性仍需结合 expire_time 判断）
     */
    public static boolean isUsable(Integer status) {
        return Objects.equals(ACTIVE.status, status) || Objects.equals(EXPIRING.status, status);
    }

    public static PlugSubscribeStatusEnum of(Integer status) {
        return ArrayUtil.firstMatch(e -> e.getStatus().equals(status), values());
    }

}
