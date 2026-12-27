package com.shengyu.module.system.service.workbench.spi;

import cn.hutool.core.collection.CollUtil;
import cn.hutool.core.text.CharSequenceUtil;
import com.shengyu.framework.common.enums.CommonStatusEnum;
import com.shengyu.framework.mybatis.core.query.LambdaQueryWrapperX;
import com.shengyu.module.platform.api.plug.PlugAppApi;
import com.shengyu.module.platform.api.plug.dto.PlugAppSimpleRespDTO;
import com.shengyu.module.system.dal.dataobject.plug.PlugTenantDO;
import com.shengyu.module.system.dal.mysql.plug.PlugTenantMapper;
import com.shengyu.module.system.enums.plug.PlugSubscribeStatusEnum;
import jakarta.annotation.Resource;
import lombok.extern.slf4j.Slf4j;
import org.springframework.stereotype.Component;

import java.time.LocalDateTime;
import java.util.ArrayList;
import java.util.Collections;
import java.util.List;
import java.util.Map;
import java.util.Objects;
import java.util.function.Function;
import java.util.stream.Collectors;

/**
 * 插件市场零运维自动联动提供者：
 * 自动读取当前租户 plug_tenant 授权与 platform_plug_app 元数据，
 * 租户开通插件自动出现在工作台，到期/停用自动收口（管理员可见即将到期/已到期轻量提示）。
 *
 * @author 圣钰科技
 */
@Slf4j
@Component
public class PluginWorkbenchAppProvider implements WorkbenchAppProvider {

    public static final String GROUP_PLUGINS = "tenant_plugins";

    /**
     * 移动端已注册原生入口的插件路由映射（纯 Web 后台插件未注册时不出现在移动端工作台，避免无效图标）
     * BPM 已在 BuiltinWorkbenchAppProvider 中作为核心入口承载，此处避免重复挂载
     */
    private static final Map<String, String> MOBILE_NATIVE_ROUTE_REGISTRY = Collections.emptyMap();

    @Resource
    private PlugTenantMapper plugTenantMapper;

    @Resource
    private PlugAppApi plugAppApi;

    @Override
    public int getOrder() {
        return 20;
    }

    @Override
    public List<WorkbenchAppItem> loadVisibleApps(WorkbenchContext ctx) {
        List<PlugTenantDO> tenantPlugs;
        try {
            tenantPlugs = plugTenantMapper.selectList(new LambdaQueryWrapperX<PlugTenantDO>()
                    .eq(PlugTenantDO::getStatus, CommonStatusEnum.ENABLE.getStatus())
                    .eq(PlugTenantDO::getEnable, CommonStatusEnum.ENABLE.getStatus()));
        } catch (Exception e) {
            log.warn("[PluginWorkbenchAppProvider] query plug_tenant failed, tenantId={}", ctx.getTenantId(), e);
            return Collections.emptyList();
        }
        if (CollUtil.isEmpty(tenantPlugs)) {
            return Collections.emptyList();
        }

        List<Long> appIds = tenantPlugs.stream()
                .map(PlugTenantDO::getPlugAppId)
                .filter(Objects::nonNull)
                .distinct()
                .collect(Collectors.toList());
        if (appIds.isEmpty()) {
            return Collections.emptyList();
        }

        List<PlugAppSimpleRespDTO> plugApps;
        try {
            plugApps = plugAppApi.getPlugAppList(appIds, null);
        } catch (Exception e) {
            log.warn("[PluginWorkbenchAppProvider] query PlugAppApi failed, appIds={}", appIds, e);
            return Collections.emptyList();
        }
        if (CollUtil.isEmpty(plugApps)) {
            return Collections.emptyList();
        }
        Map<Long, PlugAppSimpleRespDTO> appMap = plugApps.stream()
                .filter(Objects::nonNull)
                .collect(Collectors.toMap(PlugAppSimpleRespDTO::getId, Function.identity(), (a, b) -> a));

        LocalDateTime now = LocalDateTime.now();
        List<WorkbenchAppItem> result = new ArrayList<>();
        int sort = 10;
        for (PlugTenantDO pt : tenantPlugs) {
            PlugAppSimpleRespDTO app = appMap.get(pt.getPlugAppId());
            if (app == null || !Objects.equals(app.getEnable(), CommonStatusEnum.ENABLE.getStatus())) {
                continue;
            }
            String appSn = CharSequenceUtil.blankToDefault(app.getAppSn(), "").toUpperCase();
            // 仅挂载在移动端已注册入口的扩展插件（BPM 作为核心入口已在内置区承载）
            String targetUri = MOBILE_NATIVE_ROUTE_REGISTRY.get(appSn);
            if (CharSequenceUtil.isBlank(targetUri)) {
                continue;
            }
            boolean expired = (pt.getExpireTime() != null && !pt.getExpireTime().isAfter(now))
                    || Objects.equals(pt.getSubStatus(), PlugSubscribeStatusEnum.EXPIRED.getStatus())
                    || Objects.equals(pt.getSubStatus(), PlugSubscribeStatusEnum.SUSPENDED.getStatus());
            boolean expiring = !expired && Objects.equals(pt.getSubStatus(), PlugSubscribeStatusEnum.EXPIRING.getStatus());

            if (expired && !ctx.isTenantAdmin()) {
                // 普通员工直接隐藏已到期插件
                continue;
            }
            String statusTag = null;
            if (ctx.isTenantAdmin()) {
                if (expired) {
                    statusTag = "EXPIRED";
                } else if (expiring) {
                    statusTag = "EXPIRING";
                }
            }
            result.add(WorkbenchAppItem.builder()
                    .appCode("plug_" + appSn.toLowerCase())
                    .groupCode(GROUP_PLUGINS)
                    .groupName("已购插件")
                    .groupNameEn("Subscribed Plugins")
                    .name(app.getName())
                    .nameEn(app.getName())
                    .description(app.getOutline())
                    .iconKey("plugin")
                    .iconUrl(app.getMainPic())
                    .iconColor("#4F46E5")
                    .appType("NATIVE")
                    .sourceType("PLUGIN")
                    .targetUri(targetUri)
                    .plugAppSn(appSn)
                    .plugStatusTag(statusTag)
                    .sort(sort)
                    .build());
            sort += 10;
        }
        return result;
    }

}
