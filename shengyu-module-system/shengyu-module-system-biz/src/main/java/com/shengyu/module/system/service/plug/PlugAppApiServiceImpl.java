package com.shengyu.module.system.service.plug;

import static com.shengyu.framework.common.exception.util.ServiceExceptionUtil.exception;
import static com.shengyu.module.system.enums.ErrorCodeConstants.PLUG_APP_DISABLE;
import static com.shengyu.module.system.enums.ErrorCodeConstants.PLUG_APP_NOT_EXISTS;
import static com.shengyu.module.system.enums.ErrorCodeConstants.PLUG_ORDER_DURATION_INVALID;
import static com.shengyu.module.system.enums.ErrorCodeConstants.PLUG_ORDER_DURATION_NOT_SUPPORT;
import static com.shengyu.module.system.enums.ErrorCodeConstants.PLUG_ORDER_ORDER_STATUS_EXISTS;

import cn.hutool.core.collection.CollUtil;
import cn.hutool.core.util.IdUtil;
import cn.hutool.extra.servlet.JakartaServletUtil;
import com.shengyu.framework.common.enums.CommonConstants;
import com.shengyu.framework.common.enums.CommonStatusEnum;
import com.shengyu.framework.common.pojo.PageResult;
import com.shengyu.framework.common.util.object.BeanUtils;
import com.shengyu.framework.common.util.servlet.ServletUtils;
import com.shengyu.framework.security.core.util.SecurityFrameworkUtils;
import com.shengyu.module.platform.api.plug.PlugAppApi;
import com.shengyu.module.platform.api.plug.dto.PlugAppPageReqDTO;
import com.shengyu.module.platform.api.plug.dto.PlugAppRespDTO;
import com.shengyu.module.system.controller.admin.plug.vo.app.PlugAppBuyReqVO;
import com.shengyu.module.system.controller.admin.plug.vo.app.PlugAppPageReqVO;
import com.shengyu.module.system.controller.admin.plug.vo.app.PlugAppRespVO;
import com.shengyu.module.system.controller.admin.plug.vo.app.PlugAppSimpleRespVO;
import com.shengyu.module.system.dal.dataobject.plug.PlugOrderDO;
import com.shengyu.module.system.dal.dataobject.plug.PlugOrderItemDO;
import com.shengyu.module.system.dal.dataobject.plug.PlugTenantDO;
import com.shengyu.module.system.enums.plug.PlugSubscribeDurationEnum;
import com.baomidou.mybatisplus.core.conditions.query.LambdaQueryWrapper;
import java.util.Arrays;
import java.util.Collections;
import java.util.List;
import java.util.Objects;
import java.util.Optional;
import java.util.Set;
import java.util.stream.Collectors;
import jakarta.annotation.Resource;
import jakarta.servlet.http.HttpServletRequest;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;
import org.springframework.validation.annotation.Validated;

/**
 * @Description 插件市场服务接口实现
 * @Author zhusy
 * @Date 2023/4/13 15:26
 * @Version 1.0
 **/
@Service
@Validated
public class PlugAppApiServiceImpl implements PlugAppApiService {

    @Resource
    private PlugAppApi plugAppApi;

    @Resource
    private PlugOrderService orderService;

    @Resource
    private PlugOrderItemService orderItemService;

    @Resource
    private PlugTenantService plugTenantService;

    @Override
    public PlugAppRespVO getPlugApp(Long id) {
        PlugAppRespVO respVO = BeanUtils.toBean(plugAppApi.getPlugApp(id), PlugAppRespVO.class);
        // 标注当前租户是否已拥有（前端据此展示「续订」文案，后端下单本身兼容新购/续订）
        if (Objects.nonNull(respVO)) {
            respVO.setPurchased(Objects.nonNull(plugTenantService.getPlugTenant(id)));
        }
        return respVO;
    }

    @Override
    public PageResult<PlugAppSimpleRespVO> getPlugAppList(PlugAppPageReqVO reqVO) {
        PageResult<PlugAppSimpleRespVO> pageResult = BeanUtils.toBean(
                plugAppApi.getPlugAppPage(BeanUtils.toBean(reqVO, PlugAppPageReqDTO.class)), PlugAppSimpleRespVO.class);
        // 市场状态标注：已购（租户授权记录，含已到期）/ 审核中（存在待审核订单），供前端展示已购/可购/续订
        if (CollUtil.isNotEmpty(pageResult.getList())) {
            Set<Long> purchasedAppIds = plugTenantService.list().stream()
                    .map(PlugTenantDO::getPlugAppId).collect(Collectors.toSet());
            List<PlugOrderDO> pendingOrders = orderService.list(new LambdaQueryWrapper<PlugOrderDO>()
                    .eq(PlugOrderDO::getOrderStatus, CommonConstants.PlugOrderStatusEnum.ZERO.getCode()));
            Set<Long> orderingAppIds = pendingOrders.isEmpty() ? Collections.emptySet()
                    : orderItemService.list(new LambdaQueryWrapper<PlugOrderItemDO>()
                            .in(PlugOrderItemDO::getOrderNo, pendingOrders.stream()
                                    .map(PlugOrderDO::getOrderNo).collect(Collectors.toList())))
                            .stream().map(PlugOrderItemDO::getPlugAppId).collect(Collectors.toSet());
            pageResult.getList().forEach(vo -> {
                vo.setPurchased(purchasedAppIds.contains(vo.getId()));
                vo.setOrdering(orderingAppIds.contains(vo.getId()));
            });
        }
        return pageResult;
    }

    @Override
    @Transactional(rollbackFor = Exception.class)
    public Long buyPlugApp(PlugAppBuyReqVO reqVO) {
        List<PlugOrderDO> orderDOList = orderService.list(new LambdaQueryWrapper<PlugOrderDO>()
                .in(PlugOrderDO::getOrderStatus, Arrays.asList(CommonConstants.PlugOrderStatusEnum.ZERO.getCode(), CommonConstants.PlugOrderStatusEnum.TWO.getCode())));
        if (!orderDOList.isEmpty()) {
            throw exception(PLUG_ORDER_ORDER_STATUS_EXISTS);
        }
        String orderNo = IdUtil.getSnowflakeNextIdStr();
        PlugAppRespDTO plugApp = Optional.ofNullable(plugAppApi.getPlugApp(reqVO.getId()))
                .orElseThrow(() -> exception(PLUG_APP_NOT_EXISTS));
        if (CommonStatusEnum.DISABLE.getStatus().equals(plugApp.getStatus())
                || CommonStatusEnum.DISABLE.getStatus().equals(plugApp.getEnable())) {
            throw exception(PLUG_APP_DISABLE);
        }
        // 订阅时长校验 + 价格快照（价格以下单时刻平台定价为准，避免审批期间调价导致口径混乱）
        PlugSubscribeDurationEnum duration = PlugSubscribeDurationEnum.of(reqVO.getDurationType());
        if (Objects.isNull(duration)) {
            throw exception(PLUG_ORDER_DURATION_INVALID);
        }
        Long price = resolvePrice(plugApp, duration);
        if (Objects.isNull(price)) {
            throw exception(PLUG_ORDER_DURATION_NOT_SUPPORT);
        }
        // 说明：已拥有该插件时允许下单（续订语义），审批通过后延长有效期；未拥有则为新购授权
        PlugOrderItemDO itemDO = new PlugOrderItemDO();
        itemDO.setOrderNo(orderNo);
        itemDO.setPlugAppId(plugApp.getId());
        itemDO.setDurationType(duration.getType());
        itemDO.setDurationDays(duration.getDays());
        itemDO.setPrice(price);
        orderItemService.save(itemDO);
        PlugOrderDO orderDO = new PlugOrderDO();
        orderDO.setOrderNo(orderNo);
        orderDO.setOrderStatus(CommonConstants.PlugOrderStatusEnum.ZERO.getCode());
        orderDO.setTotalPrice(price);
        // 获得 Request 对象
        HttpServletRequest request = ServletUtils.getRequest();
        orderDO.setUserIp(Objects.isNull(request)? null:JakartaServletUtil.getClientIP(request));
        orderDO.setUserId(SecurityFrameworkUtils.getLoginUserId());
        orderDO.setNote(reqVO.getNote());
        orderService.save(orderDO);
        return orderDO.getId();
    }

    /**
     * 解析插件对应订阅时长的价格（单位：分），插件未配置该时长定价时返回 null
     */
    private Long resolvePrice(PlugAppRespDTO plugApp, PlugSubscribeDurationEnum duration) {
        switch (duration) {
            case HALF_YEAR:
                return plugApp.getPriceHalfYear();
            case YEAR:
                return plugApp.getPriceYear();
            case PERMANENT:
                return plugApp.getPricePermanent();
            default:
                return null;
        }
    }

}
