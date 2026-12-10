package com.shengyu.module.bpm.controller.admin.vo.dto;

import io.swagger.v3.oas.annotations.media.Schema;
import com.shengyu.module.bpm.dal.dataobject.BpmProcessPermission;

import lombok.Getter;
import lombok.Setter;

/**
 * 流程定义权限DTO
 *
 * @author 圣钰科技
 * @since 2023-09-07
 */
@Getter
@Setter
public class BpmProcessPermissionDTO {

    @Schema(description = "用户ID")
    private String userId;

    @Schema(description = "用户名")
    private String userName;

    @Schema(description = "允许编辑/停用/删除审批 0，否 1，是")
    private Integer operateApproval;

    @Schema(description = "允许添加/移除审批负责人 0，否 1，是")
    private Integer operateOwner;

    @Schema(description = "允许审批数据查询与操作 0，否 1，是")
    private Integer operateData;

    public static BpmProcessPermissionDTO of(BpmProcessPermission flwProcessPermission) {
        BpmProcessPermissionDTO dto = new BpmProcessPermissionDTO();
        dto.setUserId(flwProcessPermission.getUserId());
        dto.setUserName(flwProcessPermission.getUserName());
        dto.setOperateApproval(flwProcessPermission.getOperateApproval());
        dto.setOperateOwner(flwProcessPermission.getOperateOwner());
        dto.setOperateData(flwProcessPermission.getOperateData());
        return dto;
    }

    public BpmProcessPermission toBpmProcessPermission(Long processId) {
        BpmProcessPermission fpp = new BpmProcessPermission();
        fpp.setProcessId(processId);
        fpp.setUserId(this.userId);
        fpp.setUserName(this.userName);
        fpp.setOperateApproval(this.operateApproval);
        fpp.setOperateOwner(this.operateOwner);
        fpp.setOperateData(this.operateData);
        return fpp;
    }

}
