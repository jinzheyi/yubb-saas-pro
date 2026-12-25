package com.shengyu.module.platform.service.tenant;

import com.shengyu.framework.common.pojo.PageResult;
import com.shengyu.module.platform.api.tenant.dto.tenant.TenantTrialCreateReqDTO;
import com.shengyu.module.platform.controller.platform.tenant.vo.tenant.TenantCreateReqVO;
import com.shengyu.module.platform.controller.platform.tenant.vo.tenant.TenantExportReqVO;
import com.shengyu.module.platform.controller.platform.tenant.vo.tenant.TenantPageReqVO;
import com.shengyu.module.platform.controller.platform.tenant.vo.tenant.TenantUpdateReqVO;
import com.shengyu.module.platform.dal.dataobject.tenant.TenantDO;

import jakarta.validation.Valid;
import java.util.Collection;
import java.util.List;
import java.util.Set;

/**
 * 租户 Service 接口
 *
 * @author 圣钰科技
 */
public interface PlatformTenantService {

    /**
     * 创建租户
     *
     * @param createReqVO 创建信息
     * @return 编号
     */
    Long createTenant(@Valid TenantCreateReqVO createReqVO);

    /**
     * App 自助创建试用租户
     *
     * @param reqDTO 创建信息
     * @return 编号
     */
    Long createTrialTenant(@Valid TenantTrialCreateReqDTO reqDTO);

    /**
     * 更新租户
     *
     * @param updateReqVO 更新信息
     */
    void updateTenant(@Valid TenantUpdateReqVO updateReqVO);

    /**
     * 重置租户超管密码。
     *
     * @param id 租户编号
     * @param password 新密码
     */
    void resetTenantAdminPassword(Long id, String password);

    /**
     * 更新租户的角色菜单
     *
     * @param tenantId 租户编号
     * @param menuIds 菜单编号数组
     */
    void updateTenantRoleMenu(Long tenantId, Set<Long> menuIds);

    /**
     * 删除租户
     *
     * @param id 编号
     */
    void deleteTenant(Long id);

    /**
     * 获得租户
     *
     * @param id 编号
     * @return 租户
     */
    TenantDO getTenant(Long id);

    /**
     * 获得租户列表
     *
     * @param ids 编号
     * @return 租户列表
     */
    List<TenantDO> getTenantList(Collection<Long> ids);

    /**
     * 获得租户分页
     *
     * @param pageReqVO 分页查询
     * @return 租户分页
     */
    PageResult<TenantDO> getTenantPage(TenantPageReqVO pageReqVO);

    /**
     * 获得租户列表, 用于 Excel 导出
     *
     * @param exportReqVO 查询条件
     * @return 租户列表
     */
    List<TenantDO> getTenantList(TenantExportReqVO exportReqVO);

    /**
     * 获得名字对应的租户
     *
     * @param name 组户名
     * @return 租户
     */
    TenantDO getTenantByName(String name);

    /**
     * 获得域名对应的租户
     *
     * @param website 域名
     * @return 租户
     */
    TenantDO getTenantByWebsite(String website);

    /**
     * 更新租户自定义登录页与安全配置
     *
     * @param id          租户编号
     * @param loginConfig 登录配置 JSON
     */
    void updateTenantLoginConfig(Long id, String loginConfig);

    /**
     * 更新指定租户的自定义登录配置（并可选同步更新绑定域名）
     *
     * @param id            租户编号
     * @param loginConfig   登录配置 JSON
     * @param website       绑定域名
     * @param updateWebsite 是否同步更新绑定域名
     */
    void updateTenantLoginConfig(Long id, String loginConfig, String website, Boolean updateWebsite);

    /**
     * 获得指定 SaaS 用户拥有的自有租户
     *
     * @param ownerSaasUserId 企业所有者 SaaS 用户编号
     * @return 租户
     */
    TenantDO getTenantByOwnerSaasUserId(Long ownerSaasUserId);

    /**
     * 获得使用指定套餐的租户数量
     *
     * @param packageId 租户套餐编号
     * @return 租户数量
     */
    Long getTenantCountByPackageId(Long packageId);

    /**
     * 获得使用指定套餐的租户数组
     *
     * @param packageId 租户套餐编号
     * @return 租户数组
     */
    List<TenantDO> getTenantListByPackageId(Long packageId);

    /**
     * 获得所有租户
     *
     * @return 租户编号数组
     */
    List<Long> getTenantIdList();

    /**
     * 获得全部租户精简列表（用于下拉筛选）
     *
     * @return 租户列表
     */
    List<TenantDO> getTenantSimpleList();

    /**
     * 校验租户是否合法
     *
     * @param id 租户编号
     */
    void validTenant(Long id);
}
