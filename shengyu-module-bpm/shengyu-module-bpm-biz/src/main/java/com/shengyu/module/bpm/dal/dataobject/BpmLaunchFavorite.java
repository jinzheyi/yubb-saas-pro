package com.shengyu.module.bpm.dal.dataobject;

import com.baomidou.mybatisplus.annotation.TableName;
import com.shengyu.framework.bpm.core.entity.BpmBaseDO;
import lombok.Data;
import lombok.EqualsAndHashCode;

/**
 * BPM 流程发起收藏
 *
 * @author 圣钰科技
 */
@Data
@EqualsAndHashCode(callSuper = true)
@TableName("sy_bpm_launch_favorite")
public class BpmLaunchFavorite extends BpmBaseDO {

    /**
     * 用户编号
     */
    private Long userId;

    /**
     * 流程模型编号
     */
    private Long processId;
}
