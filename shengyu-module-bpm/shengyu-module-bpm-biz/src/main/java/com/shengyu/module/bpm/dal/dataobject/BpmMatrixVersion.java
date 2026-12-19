package com.shengyu.module.bpm.dal.dataobject;

import com.baomidou.mybatisplus.annotation.TableName;
import com.shengyu.framework.bpm.core.entity.BpmBaseDO;
import lombok.Data;
import lombok.EqualsAndHashCode;

/**
 * BPM 审批矩阵版本快照
 */
@Data
@EqualsAndHashCode(callSuper = true)
@TableName("sy_bpm_matrix_version")
public class BpmMatrixVersion extends BpmBaseDO {

    private Long matrixId;

    private String matrixCode;

    private Integer versionNo;

    private String snapshotJson;

    private String changeSummary;
}
