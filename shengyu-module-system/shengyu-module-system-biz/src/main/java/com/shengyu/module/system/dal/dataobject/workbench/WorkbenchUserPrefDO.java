package com.shengyu.module.system.dal.dataobject.workbench;

import com.baomidou.mybatisplus.annotation.KeySequence;
import com.baomidou.mybatisplus.annotation.TableId;
import com.baomidou.mybatisplus.annotation.TableName;
import com.shengyu.framework.tenant.core.db.TenantBaseDO;
import lombok.Data;
import lombok.EqualsAndHashCode;

/**
 * 员工工作台个性化配置 DO
 *
 * @author 圣钰科技
 */
@TableName("system_workbench_user_pref")
@KeySequence("system_workbench_user_pref_seq")
@Data
@EqualsAndHashCode(callSuper = true)
public class WorkbenchUserPrefDO extends TenantBaseDO {

    @TableId
    private Long id;

    /** 用户 ID */
    private Long userId;

    /** 用户自定义常用应用编码有序 JSON 数组 */
    private String commonAppCodes;

    /** 视图模式 (GRID / LIST) */
    private String layoutMode;

    /** 折叠的分组编码 JSON 数组 */
    private String collapsedGroups;

}
