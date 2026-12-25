package com.shengyu.module.bpm.controller.admin.vo.dto;

import com.shengyu.framework.bpm.common.core.FileArgs;
import io.swagger.v3.oas.annotations.media.Schema;
import java.util.List;
import jakarta.validation.Valid;
import jakarta.validation.constraints.NotEmpty;
import jakarta.validation.constraints.NotNull;
import jakarta.validation.constraints.PositiveOrZero;
import lombok.Getter;
import lombok.Setter;

/**
 * @author 圣钰科技
 * @data: 2025-08-21  10:16
 * @Description: 手动传阅任务入参dto
 * @Version: 圣钰科技
 */
@Getter
@Setter
public class ManualCirculateDTO {

  @Schema(description = "流程实例ID")
  @NotNull(message = "流程实例ID不能为空")
  @PositiveOrZero
  private Long instanceId;

  @Schema(description = "流程任务ID，如果是审批节点进行传阅得时候传递此")
  private Long taskId;

  @Schema(description = "流程历史任务ID，在我收到得传阅中再进行传阅传阅此")
  private Long hisTaskId;

  @Schema(description = "可提交意")
  private Boolean allowOpinion = false;

  @Schema(description = "可传阅?")
  private Boolean allowCirculate = false;

  @Schema(description = "阅知后通知")
  private Boolean notifyMe = false;

  @Schema(description = "用户ID列表")
  @NotEmpty
  private List<String> userIdList;

  @Schema(description = "意见评论")
  private String content;

  @Schema(description = "附件数据。可以是图片、文档等相关数据")
  @Valid
  private List<FileArgs> fileArgs;

}

