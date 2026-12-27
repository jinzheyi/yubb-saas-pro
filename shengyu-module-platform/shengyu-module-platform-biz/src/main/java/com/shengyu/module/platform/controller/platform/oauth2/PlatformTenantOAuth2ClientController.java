package com.shengyu.module.platform.controller.platform.oauth2;

import static com.shengyu.framework.common.pojo.CommonResult.success;

import com.shengyu.framework.common.pojo.CommonResult;
import com.shengyu.framework.common.util.object.BeanUtils;
import com.shengyu.module.platform.controller.platform.oauth2.vo.client.TenantOAuth2ClientRespVO;
import com.shengyu.module.platform.controller.platform.oauth2.vo.client.TenantOAuth2ClientSaveReqVO;
import com.shengyu.module.platform.dal.dataobject.oauth2.PlatformTenantOAuth2ClientDO;
import com.shengyu.module.platform.service.oauth2.PlatformOAuth2ClientService;
import io.swagger.v3.oas.annotations.Operation;
import io.swagger.v3.oas.annotations.Parameter;
import io.swagger.v3.oas.annotations.tags.Tag;
import java.util.List;
import jakarta.annotation.Resource;
import jakarta.validation.Valid;
import org.springframework.security.access.prepost.PreAuthorize;
import org.springframework.validation.annotation.Validated;
import org.springframework.web.bind.annotation.DeleteMapping;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.RequestBody;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RequestParam;
import org.springframework.web.bind.annotation.RestController;

/**
 * 租户 OAuth2 客户端覆盖配置（平台端维护）
 *
 * 语义：租户未配置时回退全局默认（platform_oauth2_client），配置后按租户生效。
 * clientId 由服务端按终端推断（tenant / tenant_im_uniappx），当前仅允许覆盖这两类。
 */
@Tag(name = "管理后台 - 租户 OAuth2 客户端覆盖配置")
@RestController
@RequestMapping("/system/tenant-oauth2-client")
@Validated
public class PlatformTenantOAuth2ClientController {

    @Resource
    private PlatformOAuth2ClientService platformOAuth2ClientService;
    @Resource
    private com.shengyu.framework.web.core.demo.DemoSecretMasker demoSecretMasker;

    @PostMapping("/save")
    @Operation(summary = "保存租户客户端覆盖配置（存在则更新）")
    @PreAuthorize("@ps.hasPermission('system:oauth2-client:update')")
    public CommonResult<Long> saveTenantOAuth2Client(@Valid @RequestBody TenantOAuth2ClientSaveReqVO saveReqVO) {
        return success(platformOAuth2ClientService.saveTenantOAuth2Client(saveReqVO));
    }

    @DeleteMapping("/delete")
    @Operation(summary = "删除租户客户端覆盖配置（删除后回退全局默认）")
    @Parameter(name = "id", description = "编号", required = true)
    @PreAuthorize("@ps.hasPermission('system:oauth2-client:delete')")
    public CommonResult<Boolean> deleteTenantOAuth2Client(@RequestParam("id") Long id) {
        platformOAuth2ClientService.deleteTenantOAuth2Client(id);
        return success(true);
    }

    @GetMapping("/list-by-tenant")
    @Operation(summary = "获得租户的客户端覆盖配置列表")
    @Parameter(name = "tenantId", description = "租户编号", required = true, example = "1")
    @PreAuthorize("@ps.hasPermission('system:oauth2-client:query')")
    public CommonResult<List<TenantOAuth2ClientRespVO>> getTenantOAuth2ClientListByTenantId(
        @RequestParam("tenantId") Long tenantId) {
        List<PlatformTenantOAuth2ClientDO> list = platformOAuth2ClientService.getTenantOAuth2ClientListByTenantId(tenantId);
        List<TenantOAuth2ClientRespVO> resp = BeanUtils.toBean(list, TenantOAuth2ClientRespVO.class);
        demoSecretMasker.maskFields(resp, TenantOAuth2ClientRespVO::getSecret, TenantOAuth2ClientRespVO::setSecret);
        return success(resp);
    }

}
