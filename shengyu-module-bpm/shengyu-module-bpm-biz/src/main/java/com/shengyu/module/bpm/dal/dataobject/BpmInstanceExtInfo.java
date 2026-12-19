package com.shengyu.module.bpm.dal.dataobject;

import com.baomidou.mybatisplus.annotation.TableName;
import com.shengyu.framework.bpm.core.entity.BpmBaseDO;
import lombok.Data;
import lombok.EqualsAndHashCode;

/**
 * BPM 流程实例扩展信息（流程标题 / 紧急程度）
 *
 * @author 圣钰科技
 */
@Data
@EqualsAndHashCode(callSuper = true)
@TableName("sy_bpm_instance_ext_info")
public class BpmInstanceExtInfo extends BpmBaseDO {

    /**
     * 流程实例ID
     */
    private Long instanceId;

    /**
     * 流程标题（默认取流程名称）
     */
    private String title;

    /**
     * 是否加急
     */
    private Boolean urgent;
}
