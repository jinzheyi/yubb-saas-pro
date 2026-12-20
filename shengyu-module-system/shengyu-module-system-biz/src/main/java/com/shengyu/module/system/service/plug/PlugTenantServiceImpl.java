package com.shengyu.module.system.service.plug;

import static com.shengyu.framework.common.exception.util.ServiceExceptionUtil.exception;
import static com.shengyu.module.system.enums.ErrorCodeConstants.PLUG_TENANT_APP_DISABLE;
import static com.shengyu.module.system.enums.ErrorCodeConstants.PLUG_TENANT_APP_ENABLE;
import static com.shengyu.module.system.enums.ErrorCodeConstants.PLUG_TENANT_APP_NOT_AUTHORIZE;
import static com.shengyu.module.system.enums.ErrorCodeConstants.PLUG_TENANT_NOT_EXISTS;

import cn.hutool.core.collection.CollUtil;
import cn.hutool.core.util.ArrayUtil;
import com.shengyu.framework.common.enums.CommonStatusEnum;
import com.shengyu.framework.common.pojo.PageResult;
import com.shengyu.framework.common.util.object.BeanUtils;
import com.shengyu.framework.tenant.core.aop.TenantIgnore;
import com.shengyu.module.platform.api.plug.PlugAppApi;
import com.shengyu.module.platform.api.plug.dto.PlugAppRespDTO;
import com.shengyu.module.platform.api.plug.dto.PlugAppSimpleRespDTO;
import com.shengyu.module.system.api.plug.dto.tenant.PlugAppEnableReqDTO;
import com.shengyu.module.system.controller.admin.plug.vo.tenant.PlugTenantPageReqVO;
import com.shengyu.module.system.controller.admin.plug.vo.tenant.PlugTenantRespVO;
import com.shengyu.module.system.controller.admin.plug.vo.tenant.PlugTenantUpdateReqVO;
import com.shengyu.module.system.controller.admin.user.vo.user.UserRespVO;
import com.shengyu.module.system.dal.dataobject.plug.PlugTenantDO;
import com.shengyu.module.system.dal.mysql.plug.PlugTenantMapper;
import com.shengyu.module.system.enums.plug.PlugSubscribeStatusEnum;
import com.shengyu.module.system.framework.plug.PlugAuthorizationLocalCache;
import com.shengyu.module.system.service.user.AdminUserService;
import com.baomidou.mybatisplus.core.conditions.update.LambdaUpdateWrapper;
import com.baomidou.mybatisplus.extension.service.impl.ServiceImpl;
import java.time.LocalDateTime;
import java.util.Arrays;
import java.util.List;
import java.util.Objects;
import java.util.Optional;
import java.util.Set;
import java.util.stream.Collectors;
import javax.annotation.Resource;
import lombok.extern.slf4j.Slf4j;
import org.apache.commons.lang3.StringUtils;
import org.springframework.stereotype.Service;
import org.springframework.validation.annotation.Validated;

/**
 * 租户应用 Service 实现类
 *
 * @author 圣钰科技
 */
@Service
@Validated
@Slf4j
public class PlugTenantServiceImpl extends ServiceImpl<PlugTenantMapper, PlugTenantDO> implements
    PlugTenantService {

    @Resource
    private PlugTenantMapper plugTenantMapper;

    @Resource
    private AdminUserService adminUserService;

    @Resource
    private PlugAppApi plugAppApi;

    @Resource
    private PlugAuthorizationLocalCache authorizationLocalCache;

    @Override
    public void updateTenant(PlugTenantUpdateReqVO updateReqVO) {
        // 校验存在
        validateTenantExists(updateReqVO.getId());
        // 更新
        PlugTenantDO updateObj = BeanUtils.toBean(updateReqVO, PlugTenantDO.class);
        plugTenantMapper.updateById(updateObj);
        // 授权快照失效
        authorizationLocalCache.invalidateAll();
    }

    @Override
    @TenantIgnore
    public boolean enableTenantApp(PlugAppEnableReqDTO reqDTO) {
        // 单条 UPDATE 全量广播（替代逐条 load-改-存），并记录审计日志
        int updated = plugTenantMapper.update(null, new LambdaUpdateWrapper<PlugTenantDO>()
                .eq(PlugTenantDO::getPlugAppId, reqDTO.getPlugAppId())
                .set(PlugTenantDO::getEnable, reqDTO.getEnable()));
        log.info("[enableTenantApp][平台广播插件({}) 启用状态({})，影响授权记录数：{}]",
                reqDTO.getPlugAppId(), reqDTO.getEnable(), updated);
        // 授权快照全量失效
        authorizationLocalCache.invalidateAll();
        return updated > 0;
    }

    private void validateTenantExists(Long id) {
        if (plugTenantMapper.selectById(id) == null) {
            throw exception(PLUG_TENANT_NOT_EXISTS);
        }
    }

    @Override
    public PlugTenantRespVO getTenant(Long id) {
        PlugTenantDO plugTenantDO = Optional.ofNullable(plugTenantMapper.selectById(id))
            .orElseThrow(() -> exception(PLUG_TENANT_NOT_EXISTS));
        PlugTenantRespVO tenantRespVO = BeanUtils.toBean(plugTenantDO, PlugTenantRespVO.class);
        PlugAppRespDTO appRespDTO = plugAppApi.getPlugApp(plugTenantDO.getPlugAppId());
        tenantRespVO.setAppSn(appRespDTO.getAppSn())
            .setMainPic(appRespDTO.getMainPic())
            .setName(appRespDTO.getName())
            .setOutline(appRespDTO.getOutline())
            .setDescription(appRespDTO.getDescription());
        return tenantRespVO;
    }

    @Override
    public PlugTenantDO getPlugTenant(Long plugAppId) {
        return plugTenantMapper.selectOne(PlugTenantDO::getPlugAppId, plugAppId);
    }

    @Override
    public java.util.List<PlugTenantDO> getPlugTenantListByPlugAppId(Long plugAppId) {
        return plugTenantMapper.selectList(PlugTenantDO::getPlugAppId, plugAppId);
    }

    @Override
    public PageResult<PlugTenantRespVO> getTenantPage(PlugTenantPageReqVO pageReqVO) {
        PageResult<PlugTenantDO> plugTenantDoPageResult = plugTenantMapper.selectPage(pageReqVO);
        PageResult<PlugTenantRespVO> plugTenantRespVoPageResult = BeanUtils.toBean(plugTenantDoPageResult, PlugTenantRespVO.class);
        List<PlugTenantRespVO> pageResultList = plugTenantRespVoPageResult.getList();
        if (!pageResultList.isEmpty()) {
            List<PlugAppSimpleRespDTO> plugAppList = plugAppApi.getPlugAppList(
                pageResultList.stream().map(PlugTenantRespVO::getPlugAppId)
                    .collect(Collectors.toList()), null);
            pageResultList.forEach(pt -> {
                plugAppList.stream()
                    .filter(p -> p.getId().equals(pt.getPlugAppId())).findFirst()
                    .ifPresent(plugAppSimpleRespDTO -> pt.setAppSn(plugAppSimpleRespDTO.getAppSn())
                        .setMainPic(plugAppSimpleRespDTO.getMainPic())
                        .setName(plugAppSimpleRespDTO.getName())
                        .setOutline(plugAppSimpleRespDTO.getOutline()));
            });
        }
        return plugTenantRespVoPageResult;
    }

    @Override
    public boolean hasAllPlugApp(Long userId, String... plugAppSn) {
        // 如果为空，说明已经有插件权限
        if (ArrayUtil.isEmpty(plugAppSn)) {
            return true;
        }
        // 租户超管直通（与 @ss.hasPermission 的超管语义保持一致）
        if (adminUserService.hasTenantAdmin(userId)) {
            return true;
        }
        //根据租户用户编号查询所属用户信息，会一并查询出对应SaaS体系用户信息
        UserRespVO user = adminUserService.getUser(userId);
        if (Objects.isNull(user)) {
            return false;
        }
        // 查询已注册的插件信息；未注册的编码视为内置功能，直接放行
        //（插件平台尚未启用时业务零影响；平台将功能注册为插件后，防线自动生效）
        List<PlugAppSimpleRespDTO> appSimpleRespDtoS = plugAppApi.getPlugAppList(null, Arrays.asList(plugAppSn));
        if (CollUtil.isEmpty(appSimpleRespDtoS)) {
            return true;
        }
        // 1. 平台状态兜底校验：插件已下架或平台已停用时直接拒绝
        //（update-enable 广播漏网时仍能拦截，不依赖广播链路的最终一致性）
        List<String> disabledApps = appSimpleRespDtoS.stream()
            .filter(appDTO -> !CommonStatusEnum.ENABLE.getStatus().equals(appDTO.getStatus())
                || !CommonStatusEnum.ENABLE.getStatus().equals(appDTO.getEnable()))
            .map(PlugAppSimpleRespDTO::getName)
            .collect(Collectors.toList());
        if (CollUtil.isNotEmpty(disabledApps)) {
            throw exception(PLUG_TENANT_APP_ENABLE, StringUtils.join(disabledApps, ","));
        }
        // 2. 查询租户的授权快照（本地缓存 30 秒，变更点主动失效）
        //    过滤条件：订阅状态可用（有效/即将到期）且未过 expire_time —— EXPIRED/SUSPENDED 一律拦截
        LocalDateTime now = LocalDateTime.now();
        List<PlugTenantDO> plugTenantDoS = authorizationLocalCache.get(user.getTenantId(),
                () -> plugTenantMapper.selectList(PlugTenantDO::getTenantId, user.getTenantId())).stream()
            .filter(pt -> PlugSubscribeStatusEnum.isUsable(pt.getSubStatus()))
            .filter(pt -> pt.getExpireTime() == null || pt.getExpireTime().isAfter(now))
            .collect(Collectors.toList());
        // 3. 租户必须拥有全部所需插件的有效授权
        Set<Long> authorizedAppIds = plugTenantDoS.stream().map(PlugTenantDO::getPlugAppId)
            .collect(Collectors.toSet());
        List<String> unauthorizedApps = appSimpleRespDtoS.stream()
            .filter(appDTO -> !authorizedAppIds.contains(appDTO.getId()))
            .map(PlugAppSimpleRespDTO::getName)
            .collect(Collectors.toList());
        if (CollUtil.isNotEmpty(unauthorizedApps)) {
            throw exception(PLUG_TENANT_APP_NOT_AUTHORIZE, StringUtils.join(unauthorizedApps, ","));
        }
        // 4. 租户侧授权状态校验：租户自停（status）与平台广播停用（enable）
        appSimpleRespDtoS.forEach(appDTO -> {
            PlugTenantDO plugTenantDO = plugTenantDoS.stream()
                .filter(plugTenan -> plugTenan.getPlugAppId().equals(appDTO.getId())).findFirst()
                .orElse(null);
            if (Objects.nonNull(plugTenantDO)) {
                if (!CommonStatusEnum.ENABLE.getStatus().equals(plugTenantDO.getStatus())) {
                    throw exception(PLUG_TENANT_APP_DISABLE, appDTO.getName());
                }
                if (!CommonStatusEnum.ENABLE.getStatus().equals(plugTenantDO.getEnable())) {
                    throw exception(PLUG_TENANT_APP_ENABLE, appDTO.getName());
                }
            }
        });
        return true;
    }

}
