package com.shengyu.module.system.service.workbench.spi;

import com.shengyu.module.system.api.plug.PlugTenantApi;
import jakarta.annotation.Resource;
import org.springframework.stereotype.Component;

import java.util.ArrayList;
import java.util.List;
import java.util.Map;

/**
 * 首期内置真实协同套件提供者（零假占位，全部绑定真实业务模块）
 *
 * @author 圣钰科技
 */
@Component
public class BuiltinWorkbenchAppProvider implements WorkbenchAppProvider {

    public static final String GROUP_OFFICE = "office_collab";

    @Resource
    private PlugTenantApi plugTenantApi;

    @Override
    public int getOrder() {
        return 10;
    }

    @Override
    public List<WorkbenchAppItem> loadVisibleApps(WorkbenchContext ctx) {
        List<WorkbenchAppItem> items = new ArrayList<>();
        Map<String, Long> badges = ctx.getBadgeCounts();

        // 若平台注册了 BPM 插件且租户未授权/已过期，则自动隐藏 BPM 入口；未注册插件编码时 default allow
        boolean bpmAllowed = isPlugAllowed(ctx.getUserId(), "BPM");
        if (bpmAllowed) {
            items.add(WorkbenchAppItem.builder()
                    .appCode("bpm_center")
                    .groupCode(GROUP_OFFICE)
                    .groupName("办公协同")
                    .groupNameEn("Office & Collaboration")
                    .name("审批中心")
                    .nameEn("Approvals")
                    .description("待我审批、我发起的、抄送与草稿")
                    .iconKey("approval")
                    .iconColor("#FF8F2C")
                    .appType("NATIVE")
                    .sourceType("BUILTIN")
                    .targetUri("shengyu://bpm/center")
                    .badgeKey("workbenchBpmPending")
                    .badgeCount(badges.getOrDefault("workbenchBpmPending", 0L))
                    .sort(10)
                    .build());

            items.add(WorkbenchAppItem.builder()
                    .appCode("bpm_launch")
                    .groupCode(GROUP_OFFICE)
                    .groupName("办公协同")
                    .groupNameEn("Office & Collaboration")
                    .name("发起审批")
                    .nameEn("Start Approval")
                    .description("快速发起请假、报销等企业流程")
                    .iconKey("launch")
                    .iconColor("#246BFD")
                    .appType("NATIVE")
                    .sourceType("BUILTIN")
                    .targetUri("shengyu://bpm/start")
                    .sort(20)
                    .build());

            items.add(WorkbenchAppItem.builder()
                    .appCode("bpm_delegation")
                    .groupCode(GROUP_OFFICE)
                    .groupName("办公协同")
                    .groupNameEn("Office & Collaboration")
                    .name("工作委托")
                    .nameEn("Delegation")
                    .description("出差或休假期间自动转交审批任务")
                    .iconKey("delegation")
                    .iconColor("#5A93F8")
                    .appType("NATIVE")
                    .sourceType("BUILTIN")
                    .targetUri("shengyu://bpm/delegation")
                    .sort(30)
                    .build());
        }

        items.add(WorkbenchAppItem.builder()
                .appCode("enterprise_notice")
                .groupCode(GROUP_OFFICE)
                .groupName("办公协同")
                .groupNameEn("Office & Collaboration")
                .name("企业公告")
                .nameEn("Notices")
                .description("公司通知与制度公告")
                .iconKey("notice")
                .iconColor("#F59E0B")
                .appType("NATIVE")
                .sourceType("BUILTIN")
                .targetUri("shengyu://notice/list")
                .badgeKey("workbenchNoticeUnread")
                .badgeCount(badges.getOrDefault("workbenchNoticeUnread", 0L))
                .sort(40)
                .build());

        items.add(WorkbenchAppItem.builder()
                .appCode("notify_center")
                .groupCode(GROUP_OFFICE)
                .groupName("办公协同")
                .groupNameEn("Office & Collaboration")
                .name("站内通知")
                .nameEn("Notifications")
                .description("审批动态与系统站内消息")
                .iconKey("notify")
                .iconColor("#6366F1")
                .appType("NATIVE")
                .sourceType("BUILTIN")
                .targetUri("shengyu://notify/list")
                .badgeKey("workbenchNotifyUnread")
                .badgeCount(badges.getOrDefault("workbenchNotifyUnread", 0L))
                .sort(50)
                .build());

        items.add(WorkbenchAppItem.builder()
                .appCode("enterprise_files")
                .groupCode(GROUP_OFFICE)
                .groupName("办公协同")
                .groupNameEn("Office & Collaboration")
                .name("企业文件")
                .nameEn("Files")
                .description("团队群共享文件聚合与在线预览")
                .iconKey("files")
                .iconColor("#10B981")
                .appType("NATIVE")
                .sourceType("BUILTIN")
                .targetUri("shengyu://files/center")
                .sort(60)
                .build());

        items.add(WorkbenchAppItem.builder()
                .appCode("instant_meeting")
                .groupCode(GROUP_OFFICE)
                .groupName("办公协同")
                .groupNameEn("Office & Collaboration")
                .name("即时会议")
                .nameEn("Meeting")
                .description("发起音视频群会议与查看通话记录")
                .iconKey("meeting")
                .iconColor("#06B6D4")
                .appType("NATIVE")
                .sourceType("BUILTIN")
                .targetUri("shengyu://meeting/home")
                .sort(70)
                .build());

        items.add(WorkbenchAppItem.builder()
                .appCode("unified_scanner")
                .groupCode(GROUP_OFFICE)
                .groupName("办公协同")
                .groupNameEn("Office & Collaboration")
                .name("扫一扫")
                .nameEn("Scan")
                .description("扫码登录、扫码加群与单据核验")
                .iconKey("scan")
                .iconColor("#8B5CF6")
                .appType("NATIVE")
                .sourceType("BUILTIN")
                .targetUri("shengyu://scanner")
                .sort(80)
                .build());

        return items;
    }

    private boolean isPlugAllowed(Long userId, String plugSn) {
        try {
            return plugTenantApi == null || plugTenantApi.hasAllPlugApp(userId, plugSn);
        } catch (Exception e) {
            return true;
        }
    }

}
