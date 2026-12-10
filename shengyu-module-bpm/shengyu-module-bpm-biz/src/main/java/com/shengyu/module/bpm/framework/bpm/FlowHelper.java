package com.shengyu.module.bpm.framework.bpm;

import com.shengyu.framework.bpm.core.BpmConstants;
import com.shengyu.framework.bpm.core.FlowDataTransfer;
import com.shengyu.framework.bpm.core.core.BpmCreator;
import com.shengyu.framework.bpm.core.entity.BpmTaskActor;
import com.shengyu.framework.bpm.core.model.ApprovalContent;
import com.shengyu.framework.security.core.LoginUser;
import com.shengyu.framework.security.core.util.SecurityFrameworkUtils;
import com.shengyu.framework.tenant.core.context.TenantContextHolder;

import java.util.Objects;

/**
 * 工作流上下文辅助类
 *
 * @author 圣钰科技
 */
public class FlowHelper {

    public static BpmCreator getBpmCreator() {
        LoginUser loginUser = SecurityFrameworkUtils.getLoginUser();
        Long tenantId = TenantContextHolder.getTenantId();
        if (Objects.nonNull(loginUser)) {
            return BpmCreator.of(tenantId, String.valueOf(loginUser.getId()), loginUser.getNickname());
        }
        return BpmCreator.ADMIN;
    }

    public static BpmTaskActor getBpmTaskActor() {
        LoginUser loginUser = SecurityFrameworkUtils.getLoginUser();
        Long tenantId = TenantContextHolder.getTenantId();
        String tenantStr = tenantId != null ? String.valueOf(tenantId) : null;
        if (Objects.nonNull(loginUser)) {
            return BpmTaskActor.ofUser(tenantStr, String.valueOf(loginUser.getId()), loginUser.getNickname());
        }
        return BpmTaskActor.ofUser(tenantStr, BpmCreator.ADMIN.getCreateId(), BpmCreator.ADMIN.getCreateBy());
    }

    public static void setProcessApprovalOpinion(ApprovalContent approvalContent) {
        FlowDataTransfer.put(BpmConstants.PROCESS_APPROVAL_OPINION, approvalContent);
    }

    public static ApprovalContent getProcessApprovalOpinion() {
        return FlowDataTransfer.get(BpmConstants.PROCESS_APPROVAL_OPINION);
    }

    public static void removeProcessApprovalOpinion() {
        FlowDataTransfer.removeByKey(BpmConstants.PROCESS_APPROVAL_OPINION);
    }
}
