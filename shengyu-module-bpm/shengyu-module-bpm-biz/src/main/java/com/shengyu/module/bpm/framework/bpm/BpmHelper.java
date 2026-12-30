package com.shengyu.module.bpm.framework.bpm;

import com.shengyu.framework.bpm.core.BpmConstants;
import com.shengyu.framework.bpm.core.BpmDataTransfer;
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
public class BpmHelper {

    public static BpmCreator getBpmCreator() {
        LoginUser loginUser = SecurityFrameworkUtils.getLoginUser();
        Long tenantId = TenantContextHolder.getTenantId();
        if (Objects.nonNull(loginUser)) {
            String nick = loginUser.getNickname() != null ? loginUser.getNickname() : "";
            return BpmCreator.of(tenantId, String.valueOf(loginUser.getId()), nick);
        }
        return BpmCreator.ADMIN;
    }

    public static BpmTaskActor getBpmTaskActor() {
        LoginUser loginUser = SecurityFrameworkUtils.getLoginUser();
        Long tenantId = TenantContextHolder.getTenantId();
        String tenantStr = tenantId != null ? String.valueOf(tenantId) : null;
        if (Objects.nonNull(loginUser)) {
            String nick = loginUser.getNickname() != null ? loginUser.getNickname() : "";
            return BpmTaskActor.ofUser(tenantStr, String.valueOf(loginUser.getId()), nick);
        }
        return BpmTaskActor.ofUser(tenantStr, BpmCreator.ADMIN.getCreateId(), BpmCreator.ADMIN.getCreateBy());
    }

    private static final String LAST_APPROVAL_ID_KEY = "BPM_LAST_APPROVAL_ID";

    public static void setProcessApprovalOpinion(ApprovalContent approvalContent) {
        BpmDataTransfer.put(BpmConstants.PROCESS_APPROVAL_OPINION, approvalContent);
    }

    public static ApprovalContent getProcessApprovalOpinion() {
        return BpmDataTransfer.get(BpmConstants.PROCESS_APPROVAL_OPINION);
    }

    public static void removeProcessApprovalOpinion() {
        BpmDataTransfer.removeByKey(BpmConstants.PROCESS_APPROVAL_OPINION);
    }

    public static void setLastApprovalId(Long approvalId) {
        if (approvalId != null) {
            BpmDataTransfer.put(LAST_APPROVAL_ID_KEY, approvalId);
        }
    }

    public static Long getLastApprovalId() {
        return BpmDataTransfer.get(LAST_APPROVAL_ID_KEY);
    }

    public static void removeLastApprovalId() {
        BpmDataTransfer.removeByKey(LAST_APPROVAL_ID_KEY);
    }
}
