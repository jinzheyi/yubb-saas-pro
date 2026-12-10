package com.shengyu.module.platform.api.tenant.dto.packages;

import com.shengyu.framework.common.enums.CommonStatusEnum;
import lombok.Data;

import java.util.Set;

/**
 * 租户套餐对象
 *
 * @author 圣钰科技
 * @since 2022/8/6
 */
@Data
public class TenantPackageRespDTO {

    /**
     * 套餐编号
     */
    private Long id;
    /**
     * 套餐名，唯一
     */
    private String name;
    /**
     * 租户套餐状态
     *
     * 枚举 {@link CommonStatusEnum}
     */
    private Integer status;
    /**
     * 备注
     */
    private String remark;
    /**
     * 关联的菜单编号
     */
    private Set<Long> menuIds;

}
