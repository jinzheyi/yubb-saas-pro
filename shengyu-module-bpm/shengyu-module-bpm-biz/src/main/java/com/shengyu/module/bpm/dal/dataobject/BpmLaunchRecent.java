package com.shengyu.module.bpm.dal.dataobject;

import com.baomidou.mybatisplus.annotation.TableName;
import com.shengyu.framework.bpm.core.entity.BpmBaseDO;
import lombok.Data;
import lombok.EqualsAndHashCode;

import java.util.Date;

/**
 * BPM 流程最近发起记录
 *
 * @author 圣钰科技
 */
@Data
@EqualsAndHashCode(callSuper = true)
@TableName("sy_bpm_launch_recent")
public class BpmLaunchRecent extends BpmBaseDO {

    /**
     * 用户编号
     */
    private Long userId;

    /**
     * 流程模型编号
     */
    private Long processId;

    /**
     * 最近一次发起时间
     */
    private Date lastLaunchTime;
}
