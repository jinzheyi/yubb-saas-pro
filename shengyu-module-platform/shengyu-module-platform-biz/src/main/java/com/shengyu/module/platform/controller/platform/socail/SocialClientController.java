package com.shengyu.module.platform.controller.platform.socail;

import com.shengyu.framework.common.pojo.CommonResult;
import com.shengyu.framework.common.pojo.PageResult;
import com.shengyu.framework.common.util.object.BeanUtils;
import com.shengyu.module.platform.controller.platform.socail.vo.client.SocialClientPageReqVO;
import com.shengyu.module.platform.controller.platform.socail.vo.client.SocialClientRespVO;
import com.shengyu.module.platform.controller.platform.socail.vo.client.SocialClientSaveReqVO;
import com.shengyu.module.platform.dal.dataobject.social.SocialClientDO;
import com.shengyu.module.platform.service.social.SocialClientService;
import io.swagger.v3.oas.annotations.Operation;
import io.swagger.v3.oas.annotations.Parameter;
import io.swagger.v3.oas.annotations.tags.Tag;
import org.springframework.security.access.prepost.PreAuthorize;
import org.springframework.validation.annotation.Validated;
import org.springframework.web.bind.annotation.*;

import jakarta.annotation.Resource;
import jakarta.validation.Valid;

import static com.shengyu.framework.common.pojo.CommonResult.success;

@Tag(name = "管理后台 - 社交客户端")
@RestController
@RequestMapping("/system/social-client")
@Validated
public class SocialClientController {

    @Resource
    private SocialClientService socialClientService;
    @Resource
    private com.shengyu.module.platform.framework.demo.DemoSecretMasker demoSecretMasker;

    @PostMapping("/create")
    @Operation(summary = "创建社交客户端")
    @PreAuthorize("@ps.hasPermission('system:social-client:create')")
    public CommonResult<Long> createSocialClient(@Valid @RequestBody SocialClientSaveReqVO createReqVO) {
        return success(socialClientService.createSocialClient(createReqVO));
    }

    @PutMapping("/update")
    @Operation(summary = "更新社交客户端")
    @PreAuthorize("@ps.hasPermission('system:social-client:update')")
    public CommonResult<Boolean> updateSocialClient(@Valid @RequestBody SocialClientSaveReqVO updateReqVO) {
        socialClientService.updateSocialClient(updateReqVO);
        return success(true);
    }

    @DeleteMapping("/delete")
    @Operation(summary = "删除社交客户端")
    @Parameter(name = "id", description = "编号", required = true)
    @PreAuthorize("@ps.hasPermission('system:social-client:delete')")
    public CommonResult<Boolean> deleteSocialClient(@RequestParam("id") Long id) {
        socialClientService.deleteSocialClient(id);
        return success(true);
    }

    @GetMapping("/get")
    @Operation(summary = "获得社交客户端")
    @Parameter(name = "id", description = "编号", required = true, example = "1024")
    @PreAuthorize("@ps.hasPermission('system:social-client:query')")
    public CommonResult<SocialClientRespVO> getSocialClient(@RequestParam("id") Long id) {
        SocialClientDO client = socialClientService.getSocialClient(id);
        return success(demoSecretMasker.maskField(
                BeanUtils.toBean(client, SocialClientRespVO.class),
                SocialClientRespVO::getClientSecret, SocialClientRespVO::setClientSecret));
    }

    @GetMapping("/page")
    @Operation(summary = "获得社交客户端分页")
    @PreAuthorize("@ps.hasPermission('system:social-client:query')")
    public CommonResult<PageResult<SocialClientRespVO>> getSocialClientPage(@Valid SocialClientPageReqVO pageVO) {
        PageResult<SocialClientDO> pageResult = socialClientService.getSocialClientPage(pageVO);
        PageResult<SocialClientRespVO> resp = BeanUtils.toBean(pageResult, SocialClientRespVO.class);
        demoSecretMasker.maskFields(resp.getList(), SocialClientRespVO::getClientSecret, SocialClientRespVO::setClientSecret);
        return success(resp);
    }

    @GetMapping("/list-by-tenant")
    @Operation(summary = "获得指定租户的独立社交客户端覆盖配置列表")
    @Parameter(name = "tenantId", description = "租户编号", required = true)
    @PreAuthorize("@ps.hasPermission('system:tenant:update')")
    public CommonResult<java.util.List<SocialClientRespVO>> getTenantSocialClientList(@RequestParam("tenantId") Long tenantId) {
        java.util.List<SocialClientRespVO> list = BeanUtils.toBean(
                socialClientService.getTenantSocialClientList(tenantId), SocialClientRespVO.class);
        demoSecretMasker.maskFields(list, SocialClientRespVO::getClientSecret, SocialClientRespVO::setClientSecret);
        return success(list);
    }

    @PostMapping("/save-tenant-client")
    @Operation(summary = "保存租户独立社交客户端覆盖配置（存在则更新）")
    @PreAuthorize("@ps.hasPermission('system:tenant:update')")
    public CommonResult<Long> saveTenantSocialClient(@Valid @RequestBody SocialClientSaveReqVO saveReqVO) {
        return success(socialClientService.saveTenantSocialClient(saveReqVO));
    }

    @DeleteMapping("/delete-tenant-client")
    @Operation(summary = "删除租户独立社交客户端覆盖配置（删除后回退平台全局默认）")
    @Parameter(name = "id", description = "编号", required = true)
    @PreAuthorize("@ps.hasPermission('system:tenant:update')")
    public CommonResult<Boolean> deleteTenantSocialClient(@RequestParam("id") Long id) {
        socialClientService.deleteSocialClient(id);
        return success(true);
    }

}
