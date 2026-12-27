package com.shengyu.module.system.service.workbench.spi;

import lombok.AllArgsConstructor;
import lombok.Builder;
import lombok.Data;
import lombok.NoArgsConstructor;

import java.util.Map;

/**
 * 工作台统一多态应用元数据模型（同时承接内置套件、插件市场联动、BPM直达与预留 H5/第三方微应用）
 *
 * @author 圣钰科技
 */
@Data
@Builder
@NoArgsConstructor
@AllArgsConstructor
public class WorkbenchAppItem {

    /** 应用唯一编码 */
    private String appCode;

    /** 所属分组编码 (office_collab / plugins / custom) */
    private String groupCode;

    /** 所属分组中文名 */
    private String groupName;

    /** 所属分组英文名 */
    private String groupNameEn;

    /** 应用中文名称 */
    private String name;

    /** 应用英文名称 */
    private String nameEn;

    /** 一句话简介 */
    private String description;

    /** 内置图标标识 Key（当 iconUrl 为空时使用） */
    private String iconKey;

    /** 自定义图标 URL（插件/外部应用使用） */
    private String iconUrl;

    /** 图标主题色 Hex（如 #246BFD） */
    private String iconColor;

    /**
     * 应用类型：
     * - NATIVE：内置原生模块（shengyu://...）
     * - BPM_PROCESS：BPM 快捷流程直达
     * - H5_INTERNAL：[预留] 租户自建 H5
     * - H5_THIRD_PARTY：[预留] 第三方 ISV 微应用
     * - EXTERNAL_LINK：外部链接跳转
     */
    private String appType;

    /**
     * 来源类型：BUILTIN / PLUGIN / TENANT_CUSTOM / ISV_MARKET
     */
    private String sourceType;

    /** 跳转目标（原生协议 URI / 流程 ID / URL） */
    private String targetUri;

    /** 绑定角标 Key（如 workbenchBpmPending / workbenchNoticeUnread / workbenchNotifyUnread） */
    private String badgeKey;

    /** 当前角标数量 */
    private long badgeCount;

    /** 关联插件编码（插件来源时非空） */
    private String plugAppSn;

    /** 插件订阅状态标签（仅管理员可见：EXPIRING / EXPIRED，正常为 null） */
    private String plugStatusTag;

    /** 组内排序 */
    private int sort;

    /**
     * [H5/第三方微应用扩展预留] 扩展配置（authMode / oauthClientId / domainWhitelist / jsApiList / immersiveNav）
     */
    private Map<String, Object> extConfig;

}
