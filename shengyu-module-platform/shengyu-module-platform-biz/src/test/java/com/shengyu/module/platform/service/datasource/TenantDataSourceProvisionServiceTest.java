package com.shengyu.module.platform.service.datasource;

import org.junit.jupiter.api.Test;

import static org.junit.jupiter.api.Assertions.assertFalse;
import static org.junit.jupiter.api.Assertions.assertTrue;

/**
 * 租户独立库纯净表过滤规则单元测试：确保控制面表绝不泄露到租户独立库
 */
class TenantDataSourceProvisionServiceTest {

    @Test
    void testPureTenantBusinessTableFilter() {
        // 平台控制面与全局基础设施表必须全部排除
        assertFalse(TenantDataSourceProvisionService.isPureTenantBusinessTable("platform_users"));
        assertFalse(TenantDataSourceProvisionService.isPureTenantBusinessTable("platform_tenant_datasource"));
        assertFalse(TenantDataSourceProvisionService.isPureTenantBusinessTable("platform_tenant_ds_binding"));
        assertFalse(TenantDataSourceProvisionService.isPureTenantBusinessTable("platform_dict_data"));
        assertFalse(TenantDataSourceProvisionService.isPureTenantBusinessTable("tenant"));
        assertFalse(TenantDataSourceProvisionService.isPureTenantBusinessTable("tenant_menu"));
        assertFalse(TenantDataSourceProvisionService.isPureTenantBusinessTable("tenant_package"));
        assertFalse(TenantDataSourceProvisionService.isPureTenantBusinessTable("infra_file_config"));
        assertFalse(TenantDataSourceProvisionService.isPureTenantBusinessTable("QRTZ_TRIGGERS"));
        assertFalse(TenantDataSourceProvisionService.isPureTenantBusinessTable("system_saas_user"));
        assertFalse(TenantDataSourceProvisionService.isPureTenantBusinessTable("system_oauth2_access_token"));
        assertFalse(TenantDataSourceProvisionService.isPureTenantBusinessTable("system_tenant_invite"));
        assertFalse(TenantDataSourceProvisionService.isPureTenantBusinessTable("plug_tenant"));
        assertFalse(TenantDataSourceProvisionService.isPureTenantBusinessTable("plug_order"));
        assertFalse(TenantDataSourceProvisionService.isPureTenantBusinessTable("im_meme"));

        // 纯租户业务数据面表必须全部保留
        assertTrue(TenantDataSourceProvisionService.isPureTenantBusinessTable("system_users"));
        assertTrue(TenantDataSourceProvisionService.isPureTenantBusinessTable("system_dept"));
        assertTrue(TenantDataSourceProvisionService.isPureTenantBusinessTable("system_role"));
        assertTrue(TenantDataSourceProvisionService.isPureTenantBusinessTable("system_post"));
        assertTrue(TenantDataSourceProvisionService.isPureTenantBusinessTable("im_chat_message"));
        assertTrue(TenantDataSourceProvisionService.isPureTenantBusinessTable("sy_bpm_instance"));
        assertTrue(TenantDataSourceProvisionService.isPureTenantBusinessTable("sy_ai_model_config"));
    }

}
