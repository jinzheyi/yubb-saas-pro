package com.shengyu.module.platform.dal.redis;

import com.shengyu.module.platform.dal.dataobject.oauth2.PlatformOAuth2AccessTokenDO;

/**
 * platform Redis Key 枚举类
 *
 * @author 圣钰科技
 */
public interface RedisKeyConstants {

    /**
     * 指定部门的所有子部门编号数组的缓存
     * <p>
     * KEY 格式：dept_children_ids:{id}
     * VALUE 数据类型：String 子部门编号集合
     */
    String DEPT_CHILDREN_ID_LIST = "platform_dept_children_ids";

    /**
     * 角色的缓存
     * <p>
     * KEY 格式：role:{id}
     * VALUE 数据类型：String 角色信息
     */
    String ROLE = "platform_role";

    /**
     * 用户拥有的角色编号的缓存
     * <p>
     * KEY 格式：user_role_ids:{userId}
     * VALUE 数据类型：String 角色编号集合
     */
    String USER_ROLE_ID_LIST = "platform_user_role_ids";

    /**
     * 拥有指定菜单的角色编号的缓存
     * <p>
     * KEY 格式：user_role_ids:{menuId}
     * VALUE 数据类型：String 角色编号集合
     */
    String MENU_ROLE_ID_LIST = "platform_menu_role_ids";

    /**
     * 拥有权限对应的菜单编号数组的缓存
     * <p>
     * KEY 格式：permission_menu_ids:{permission}
     * VALUE 数据类型：String 菜单编号数组
     */
    String PLATFORM_PERMISSION_MENU_ID_LIST = "platform_permission_menu_ids";

    /**
     * 拥有权限对应的菜单编号数组的缓存
     * <p>
     * KEY 格式：permission_menu_ids:{permission}
     * VALUE 数据类型：String 菜单编号数组
     */
    String TENANT_PERMISSION_MENU_ID_LIST = "tenant_permission_menu_ids";

    /**
     * 权限对应的插件编码缓存（权限所归属菜单的 plug_app_sn，供插件权益防线使用）
     * <p>
     * KEY 格式：tenant_menu_plug_sns:{permission}
     * VALUE 数据类型：String 插件编码数组
     */
    String TENANT_MENU_PLUG_SN_LIST = "tenant_menu_plug_sns";

    /**
     * OAuth2 客户端的缓存
     * <p>
     * KEY 格式：user:{id}
     * VALUE 数据类型：String 客户端信息
     */
    String OAUTH_CLIENT = "platform_oauth_client";

    /**
     * 租户级 OAuth2 客户端覆盖配置的缓存
     * <p>
     * KEY 格式：tenant_oauth_client:{tenantId}:{clientId}
     * VALUE 数据类型：String 合并后的生效客户端信息 {@link PlatformOAuth2ClientDO}
     * <p>
     * 注意：该缓存已加入 shengyu.tenant.ignore-caches，key 形态与请求租户上下文无关
     */
    String TENANT_OAUTH_CLIENT = "tenant_oauth_client";

    /**
     * 访问令牌的缓存
     * <p>
     * KEY 格式：oauth2_access_token:{token}
     * VALUE 数据类型：String 访问令牌信息 {@link PlatformOAuth2AccessTokenDO}
     * <p>
     * 由于动态过期时间，使用 RedisTemplate 操作
     */
    String OAUTH2_ACCESS_TOKEN = "platform_oauth2_access_token:%s";

    /**
     * 邮件账号的缓存
     * <p>
     * KEY 格式：sms_template:{id}
     * VALUE 数据格式：String 账号信息
     */
    String MAIL_ACCOUNT = "tenant_mail_account";

    /**
     * 邮件模版的缓存
     * <p>
     * KEY 格式：mail_template:{code}
     * VALUE 数据格式：String 模版信息
     */
    String MAIL_TEMPLATE = "tenant_mail_template";

    /**
     * 短信模版的缓存
     * <p>
     * KEY 格式：sms_template:{id}
     * VALUE 数据格式：String 模版信息
     */
    String SMS_TEMPLATE = "tenant_sms_template";

    /**
     * 小程序订阅模版的缓存
     *
     * KEY 格式：wxa_subscribe_template:{userType}
     * VALUE 数据格式 String, 模版信息
     */
    String WXA_SUBSCRIBE_TEMPLATE = "tenant_wxa_subscribe_template";

}
