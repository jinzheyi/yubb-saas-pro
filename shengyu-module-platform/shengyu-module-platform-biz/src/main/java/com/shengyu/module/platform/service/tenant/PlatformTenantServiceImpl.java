package com.shengyu.module.platform.service.tenant;

import static com.shengyu.framework.common.exception.util.ServiceExceptionUtil.exception;
import static com.shengyu.module.system.enums.ErrorCodeConstants.TENANT_DISABLE;
import static com.shengyu.module.system.enums.ErrorCodeConstants.TENANT_EXPIRE;
import static com.shengyu.module.system.enums.ErrorCodeConstants.TENANT_NAME_DUPLICATE;
import static com.shengyu.module.system.enums.ErrorCodeConstants.TENANT_NOT_EXISTS;
import static com.shengyu.module.system.enums.ErrorCodeConstants.TENANT_WEBSITE_DUPLICATE;

import cn.hutool.core.collection.CollUtil;
import cn.hutool.core.lang.Assert;
import cn.hutool.core.util.ObjectUtil;
import cn.hutool.core.util.StrUtil;
import com.shengyu.framework.common.enums.CommonConstants;
import com.shengyu.framework.common.enums.CommonStatusEnum;
import com.shengyu.framework.common.enums.UserTypeEnum;
import com.shengyu.framework.common.pojo.PageResult;
import com.shengyu.framework.common.util.collection.CollectionUtils;
import com.shengyu.framework.common.util.date.DateUtils;
import com.shengyu.framework.common.util.object.BeanUtils;
import com.shengyu.framework.web.core.util.WebFrameworkUtils;
import com.shengyu.framework.tenant.core.util.TenantUtils;
import com.shengyu.module.platform.api.tenant.dto.tenant.TenantTrialCreateReqDTO;
import com.shengyu.module.platform.api.mail.MailSendApi;
import com.shengyu.module.platform.service.oauth2.PlatformOAuth2ClientService;
import com.shengyu.module.platform.controller.platform.tenant.vo.tenant.TenantCreateReqVO;
import com.shengyu.module.platform.controller.platform.tenant.vo.tenant.TenantExportReqVO;
import com.shengyu.module.platform.controller.platform.tenant.vo.tenant.TenantPageReqVO;
import com.shengyu.module.platform.controller.platform.tenant.vo.tenant.TenantUpdateReqVO;
import com.shengyu.module.platform.convert.tenant.TenantConvert;
import com.shengyu.module.platform.dal.dataobject.tenant.TenantDO;
import com.shengyu.module.platform.dal.dataobject.tenant.TenantPackageDO;
import com.shengyu.module.platform.dal.mysql.tenant.TenantMapper;
import com.shengyu.module.system.api.notify.NotifyTemplateApi;
import com.shengyu.module.system.api.notify.dto.NotifyTemplateSaveReqDTO;
import com.shengyu.module.system.api.permission.PermissionApi;
import com.shengyu.module.system.api.permission.RoleApi;
import com.shengyu.module.system.api.permission.dto.RoleSimpleRespDTO;
import com.shengyu.module.system.api.user.AdminUserApi;
import com.shengyu.module.system.api.user.dto.AdminUserRespDTO;

import java.util.Collection;
import java.util.HashMap;
import java.util.List;
import java.util.Map;
import java.util.Set;
import jakarta.annotation.Resource;
import lombok.extern.slf4j.Slf4j;
import com.shengyu.framework.tenant.core.datasource.TenantDataSourceRouter;
import com.shengyu.module.platform.dal.dataobject.datasource.TenantDataSourceBindingDO;
import com.shengyu.module.platform.dal.mysql.datasource.TenantDataSourceBindingMapper;
import org.springframework.beans.factory.ObjectProvider;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;
import org.springframework.validation.annotation.Validated;

/**
 * 租户 Service 实现类
 *
 * @author 圣钰科技
 */
@Service
@Validated
@Slf4j
public class PlatformTenantServiceImpl implements PlatformTenantService {

    @Resource
    private TenantMapper tenantMapper;

    @Resource
    private TenantPackageService tenantPackageService;

    @Resource
    private AdminUserApi adminUserApi;

    @Resource
    private MailSendApi mailSendApi;

    @Resource
    private RoleApi roleApi;

    @Resource
    private PermissionApi permissionApi;
    @Resource
    private NotifyTemplateApi notifyTemplateApi;

    @Resource
    private PlatformOAuth2ClientService platformOAuth2ClientService;
    @Resource
    private ObjectProvider<TenantDataSourceBindingMapper> bindingMapperProvider;
    @Resource
    private ObjectProvider<TenantDataSourceRouter> tenantDataSourceRouterProvider;

    @Override
    public List<Long> getTenantIdList() {
        List<TenantDO> tenants = tenantMapper.selectList();
        return CollectionUtils.convertList(tenants, TenantDO::getId);
    }

    @Override
    public List<TenantDO> getTenantSimpleList() {
        return tenantMapper.selectList();
    }

    @Override
    public void validTenant(Long id) {
        TenantDO tenant = getTenant(id);
        if (tenant == null) {
            throw exception(TENANT_NOT_EXISTS);
        }
        if (tenant.getStatus().equals(CommonStatusEnum.DISABLE.getStatus())) {
            throw exception(TENANT_DISABLE, tenant.getName());
        }
        if (DateUtils.isExpired(tenant.getExpireTime())) {
            throw exception(TENANT_EXPIRE, tenant.getName());
        }
    }

    @Override
    @Transactional(rollbackFor = Exception.class)
    public Long createTenant(TenantCreateReqVO createReqVO) {
        // 校验租户名称是否重复
        validTenantNameDuplicate(createReqVO.getName(), null);
        // 规范化并校验租户域名是否重复
        String normalizedWebsite = normalizeWebsiteHost(createReqVO.getWebsite());
        validTenantWebsiteDuplicate(normalizedWebsite, null);
        // 校验套餐被禁用
        TenantPackageDO tenantPackage = tenantPackageService.validTenantPackage(createReqVO.getPackageId());
        // 创建租户
        TenantDO tenant = BeanUtils.toBean(createReqVO, TenantDO.class);
        tenant.setWebsite(normalizedWebsite != null ? normalizedWebsite : "");
        tenant.setContactUserName(createReqVO.getUsername());
        tenant.setOwnerSaasUserId(createReqVO.getOwnerSaasUserId());
        if (createReqVO.getOwnerSaasUserId() != null
                && createReqVO.getOwnerSaasUserId().equals(WebFrameworkUtils.getLoginUserId())) {
            String ownerSaasUserId = String.valueOf(createReqVO.getOwnerSaasUserId());
            // App 匿名创建入口没有后台登录态，不能依赖 MyBatis 自动填充审计字段。
            tenant.setCreator(ownerSaasUserId);
            tenant.setUpdater(ownerSaasUserId);
        }
        tenantMapper.insert(tenant);

        TenantUtils.execute(tenant.getId(), () -> {
            //创建租户系统通知模版
            notifyTemplateApi.createNotifyTemplate(NotifyTemplateSaveReqDTO.getTenantNewAdminUser());
            notifyTemplateApi.createNotifyTemplate(NotifyTemplateSaveReqDTO.getTenantAdminUser());
            notifyTemplateApi.createNotifyTemplate(NotifyTemplateSaveReqDTO.getTenantSuperAdminUser());
            // 创建用户
            Long userId = createUser(createReqVO);
            // 修改租户的管理员
            tenantMapper.updateById(new TenantDO().setId(tenant.getId()).setContactUserId(userId));
        });
        return tenant.getId();
    }

    @Override
    public Long createTrialTenant(TenantTrialCreateReqDTO reqDTO) {
        TenantCreateReqVO createReqVO = BeanUtils.toBean(reqDTO, TenantCreateReqVO.class);
        createReqVO.setStatus(CommonStatusEnum.ENABLE.getStatus());
        // website 用于根据域名唯一识别租户。App 企业共享官网入口，不能写入公共主域名。
        createReqVO.setWebsite("");
        return createTenant(createReqVO);
    }

    private Long createUser(TenantCreateReqVO createReqVO) {
        // 创建用户
        return adminUserApi.createUser(TenantConvert.INSTANCE.convert02(createReqVO), CommonConstants.TENANT_ADMIN);
    }

    @Override
    @Transactional(rollbackFor = Exception.class)
    public void updateTenant(TenantUpdateReqVO updateReqVO) {
        // 校验存在
        TenantDO tenant = validateUpdateTenant(updateReqVO.getId());
        // 校验租户名称是否重复
        validTenantNameDuplicate(updateReqVO.getName(), updateReqVO.getId());
        // 规范化并校验租户域名是否重复
        String normalizedWebsite = normalizeWebsiteHost(updateReqVO.getWebsite());
        validTenantWebsiteDuplicate(normalizedWebsite, updateReqVO.getId());
        // 校验套餐被禁用
        TenantPackageDO tenantPackage = tenantPackageService.validTenantPackage(updateReqVO.getPackageId());

        // 更新租户
        TenantDO updateObj = BeanUtils.toBean(updateReqVO, TenantDO.class);
        updateObj.setWebsite(normalizedWebsite != null ? normalizedWebsite : "");
        tenantMapper.updateById(updateObj);
        // 如果套餐发生变化，则修改其角色的权限
        if (ObjectUtil.notEqual(tenant.getPackageId(), updateReqVO.getPackageId())) {
            updateTenantRoleMenu(tenant.getId(), tenantPackage.getMenuIds());
        }
    }

    @Override
    @Transactional(rollbackFor = Exception.class)
    public void resetTenantAdminPassword(Long id, String password) {
        TenantDO tenant = validateUpdateTenant(id);
        Assert.notNull(tenant.getContactUserId(), "租户未配置超管账号，无法重置密码");
        AdminUserRespDTO adminUser = TenantUtils.execute(id, () -> {
            adminUserApi.resetUserPassword(tenant.getContactUserId(), password);
            return adminUserApi.getUser(tenant.getContactUserId());
        });
        Assert.notNull(adminUser, "租户超管账号不存在，无法重置密码");
        String mail = StrUtil.blankToDefault(adminUser.getEmail(), adminUser.getUsername());
        Assert.isTrue(StrUtil.isNotBlank(mail), "租户超管未配置邮箱，无法发送新密码");

        Map<String, Object> templateParams = new HashMap<>();
        templateParams.put("tenantName", tenant.getName());
        templateParams.put("username", adminUser.getUsername());
        templateParams.put("password", password);
        mailSendApi.sendSingleMail(mail, adminUser.getId(), UserTypeEnum.ADMIN.getValue(),
                "tenant-reset-admin-password", templateParams);
    }

    private void validTenantNameDuplicate(String name, Long id) {
        TenantDO tenant = tenantMapper.selectByName(name);
        if (tenant == null) {
            return;
        }
        // 如果 id 为空，说明不用比较是否为相同名字的租户
        if (id == null) {
            throw exception(TENANT_NAME_DUPLICATE, name);
        }
        if (!tenant.getId().equals(id)) {
            throw exception(TENANT_NAME_DUPLICATE, name);
        }
    }

    private void validTenantWebsiteDuplicate(String website, Long id) {
        if (StrUtil.isEmpty(website)) {
            return;
        }
        TenantDO tenant = tenantMapper.selectByWebsite(website);
        if (tenant == null) {
            return;
        }
        // 如果 id 为空，说明不用比较是否为相同名字的租户
        if (id == null) {
            throw exception(TENANT_WEBSITE_DUPLICATE, website);
        }
        if (!tenant.getId().equals(id)) {
            throw exception(TENANT_WEBSITE_DUPLICATE, website);
        }
    }

    @Override
    @Transactional(rollbackFor = Exception.class)
    public void updateTenantRoleMenu(Long tenantId, Set<Long> menuIds) {
        TenantUtils.execute(tenantId, () -> {
            // 获得所有角色
            List<RoleSimpleRespDTO> roles = roleApi.getRoleListByStatus(null);
            roles.forEach(role -> Assert.isTrue(tenantId.equals(role.getTenantId()), "角色({}/{}) 租户不匹配",
                    role.getId(), role.getTenantId(), tenantId)); // 兜底校验
            // 重新分配每个角色的权限
            roles.forEach(role -> {
                // 去掉超过套餐的权限
                Set<Long> roleMenuIds = permissionApi.getRoleMenuListByRoleId(role.getId());
                roleMenuIds = CollUtil.intersectionDistinct(roleMenuIds, menuIds);
                permissionApi.assignRoleMenu(role.getId(), roleMenuIds);
                log.info("[updateTenantRoleMenu][角色({}/{}) 的权限修改为({})]", role.getId(), role.getTenantId(), roleMenuIds);
            });
        });
    }

    @Override
    public void deleteTenant(Long id) {
        // 校验存在
        validateUpdateTenant(id);
        // 删除
        tenantMapper.deleteById(id);
        // 联动清理租户级 OAuth2 客户端覆盖配置（删除后自然回退全局默认，保留会造成脏数据）
        platformOAuth2ClientService.deleteTenantOAuth2ClientsByTenantId(id);
        // 联动清理租户数据源路由绑定并失效 L1 路由缓存
        TenantDataSourceBindingMapper bindingMapper = bindingMapperProvider.getIfAvailable();
        if (bindingMapper != null) {
            TenantDataSourceBindingDO binding = bindingMapper.selectByTenantId(id);
            if (binding != null) {
                bindingMapper.deleteById(binding.getId());
            }
        }
        TenantDataSourceRouter router = tenantDataSourceRouterProvider.getIfAvailable();
        if (router != null) {
            router.evictRoute(id);
        }
    }

    private TenantDO validateUpdateTenant(Long id) {
        TenantDO tenant = tenantMapper.selectById(id);
        if (tenant == null) {
            throw exception(TENANT_NOT_EXISTS);
        }
        return tenant;
    }

    @Override
    public TenantDO getTenant(Long id) {
        return tenantMapper.selectById(id);
    }

    @Override
    public List<TenantDO> getTenantList(Collection<Long> ids) {
        return tenantMapper.selectBatchIds(ids);
    }

    @Override
    public PageResult<TenantDO> getTenantPage(TenantPageReqVO pageReqVO) {
        return tenantMapper.selectPage(pageReqVO);
    }

    @Override
    public List<TenantDO> getTenantList(TenantExportReqVO exportReqVO) {
        return tenantMapper.selectList(exportReqVO);
    }

    @Override
    public TenantDO getTenantByName(String name) {
        return tenantMapper.selectByName(name);
    }

    @Override
    public TenantDO getTenantByWebsite(String website) {
        String normalized = normalizeWebsiteHost(website);
        if (cn.hutool.core.util.StrUtil.isBlank(normalized)) {
            return null;
        }
        TenantDO matched = tenantMapper.selectByWebsite(normalized);
        if (matched != null) {
            return matched;
        }
        matched = tenantMapper.selectByWebsite("https://" + normalized);
        if (matched != null) {
            return matched;
        }
        return tenantMapper.selectByWebsite("http://" + normalized);
    }

    @Override
    @Transactional(rollbackFor = Exception.class)
    public void updateTenantLoginConfig(Long id, String loginConfig) {
        updateTenantLoginConfig(id, loginConfig, null, Boolean.FALSE);
    }

    @Override
    @Transactional(rollbackFor = Exception.class)
    public void updateTenantLoginConfig(Long id, String loginConfig, String website, Boolean updateWebsite) {
        validateUpdateTenant(id);
        TenantDO updateObj = new TenantDO();
        updateObj.setId(id);
        updateObj.setLoginConfig(loginConfig);
        if (Boolean.TRUE.equals(updateWebsite)) {
            String normalizedWebsite = normalizeWebsiteHost(website);
            validTenantWebsiteDuplicate(normalizedWebsite, id);
            updateObj.setWebsite(normalizedWebsite != null ? normalizedWebsite : "");
        }
        tenantMapper.updateById(updateObj);
    }

    /**
     * 规范化域名：去除协议头、路径与端口号并转小写，确保自定义域名匹配稳定。
     */
    private static String normalizeWebsiteHost(String website) {
        if (cn.hutool.core.util.StrUtil.isBlank(website)) {
            return null;
        }
        String host = website.trim().toLowerCase();
        if (host.startsWith("https://")) {
            host = host.substring(8);
        } else if (host.startsWith("http://")) {
            host = host.substring(7);
        }
        int slashIdx = host.indexOf('/');
        if (slashIdx >= 0) {
            host = host.substring(0, slashIdx);
        }
        int colonIdx = host.indexOf(':');
        if (colonIdx >= 0) {
            host = host.substring(0, colonIdx);
        }
        return host.trim();
    }

    @Override
    public TenantDO getTenantByOwnerSaasUserId(Long ownerSaasUserId) {
        return tenantMapper.selectByOwnerSaasUserId(ownerSaasUserId);
    }

    @Override
    public Long getTenantCountByPackageId(Long packageId) {
        return tenantMapper.selectCountByPackageId(packageId);
    }

    @Override
    public List<TenantDO> getTenantListByPackageId(Long packageId) {
        return tenantMapper.selectListByPackageId(packageId);
    }

}
