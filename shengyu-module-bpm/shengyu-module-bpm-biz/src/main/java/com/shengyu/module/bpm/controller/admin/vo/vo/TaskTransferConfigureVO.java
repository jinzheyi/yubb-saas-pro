package com.shengyu.module.bpm.controller.admin.vo.vo;

import com.shengyu.module.bpm.dal.dataobject.BpmTransferConfigure;
import io.swagger.v3.oas.annotations.media.Schema;
import lombok.Getter;
import lombok.Setter;

/**
 * 流程转办配置VO
 *
 * @author 圣钰科技
 * @since 2025-08-17
 */
@Getter
@Setter
public class TaskTransferConfigureVO extends BpmTransferConfigure {

    @Schema(description = "用户名称")
    private String userName;

    @Schema(description = "转办人员")
    private String transferName;

}
