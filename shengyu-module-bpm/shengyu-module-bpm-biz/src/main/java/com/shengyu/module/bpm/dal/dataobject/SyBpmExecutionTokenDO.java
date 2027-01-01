package com.shengyu.module.bpm.dal.dataobject;

import com.baomidou.mybatisplus.annotation.IdType;
import com.baomidou.mybatisplus.annotation.TableId;
import com.baomidou.mybatisplus.annotation.TableName;
import lombok.Data;

import java.time.LocalDateTime;

/**
 * SyBpm DAG 执行令牌表实体（对应 sy_bpm_execution_token）。
 *
 * @author 圣钰科技
 */
@Data
@TableName("sy_bpm_execution_token")
public class SyBpmExecutionTokenDO {

    @TableId(value = "token_id", type = IdType.INPUT)
    private String tokenId;

    private Long instanceId;
    private String parentTokenId;
    private String nodeKey;
    private String joinGroupId;
    private String scopeKind;
    private String status;
    private Long childInstanceId;
    private Long version;
    private String variablesJson;
    private Long tenantId;
    private LocalDateTime createTime;
    private LocalDateTime updateTime;
}
