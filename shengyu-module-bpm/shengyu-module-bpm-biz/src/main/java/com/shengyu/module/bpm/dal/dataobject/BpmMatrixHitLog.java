package com.shengyu.module.bpm.dal.dataobject;

import com.baomidou.mybatisplus.annotation.TableName;
import com.shengyu.framework.bpm.core.entity.BpmBaseDO;
import lombok.Data;
import lombok.EqualsAndHashCode;

/**
 * BPM 审批矩阵命中日志（每次解析记录命中矩阵/行/输出/耗时，供运维排查）
 */
@Data
@EqualsAndHashCode(callSuper = true)
@TableName("sy_bpm_matrix_hit_log")
public class BpmMatrixHitLog extends BpmBaseDO {

    private String matrixCode;

    private String targetOutputKey;

    /**
     * 是否命中：1 命中，0 未命中
     */
    private Integer matched;

    private Long rowId;

    private Integer rowPriority;

    private String actorIds;

    private String inputJson;

    private Integer durationMs;

    private String errorMsg;
}
