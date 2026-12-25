package com.shengyu.module.system.service.plug;

import static com.shengyu.framework.common.exception.util.ServiceExceptionUtil.exception;
import static com.shengyu.module.system.enums.ErrorCodeConstants.PLUG_APP_DISABLE;
import static com.shengyu.module.system.enums.ErrorCodeConstants.PLUG_ORDER_NOT_EXISTS;
import static com.shengyu.module.system.enums.ErrorCodeConstants.PLUG_ORDER_ORDER_NO_PASS_STATUS;
import static com.shengyu.module.system.enums.ErrorCodeConstants.PLUG_ORDER_ORDER_STATUS;

import com.shengyu.framework.common.enums.CommonConstants;
import com.shengyu.framework.common.enums.CommonStatusEnum;
import com.shengyu.framework.common.pojo.PageResult;
import com.shengyu.framework.common.util.object.BeanUtils;
import cn.hutool.core.collection.CollUtil;
import com.baomidou.mybatisplus.core.conditions.update.LambdaUpdateWrapper;
import com.shengyu.framework.mybatis.core.query.LambdaQueryWrapperX;
import com.shengyu.framework.tenant.core.util.TenantUtils;
import com.shengyu.module.platform.api.plug.PlugAppApi;
import com.shengyu.module.platform.api.plug.dto.PlugAppSimpleRespDTO;
import com.shengyu.module.system.api.plug.dto.order.AuditPlugOrderReqDTO;
import com.shengyu.module.system.api.plug.dto.order.PlugOrderPageReqDTO;
import com.shengyu.module.system.enums.plug.PlugSubscribeDurationEnum;
import com.shengyu.module.system.enums.plug.PlugSubscribeStatusEnum;
import com.shengyu.module.system.framework.plug.PlugAuthorizationLocalCache;
import com.shengyu.module.system.controller.admin.plug.vo.order.PlugOrderCommitReqVO;
import com.shengyu.module.system.controller.admin.plug.vo.order.PlugOrderDetailRespVO;
import com.shengyu.module.system.controller.admin.plug.vo.order.PlugOrderPageReqVO;
import com.shengyu.module.system.controller.admin.plug.vo.orderitem.PlugOrderItemRespVO;
import com.shengyu.module.system.convert.plug.PlugOrderConvert;
import com.shengyu.module.system.dal.dataobject.plug.PlugOrderDO;
import com.shengyu.module.system.dal.dataobject.plug.PlugOrderItemDO;
import com.shengyu.module.system.dal.dataobject.plug.PlugTenantDO;
import com.shengyu.module.system.dal.mysql.plug.PlugOrderMapper;
import com.baomidou.mybatisplus.spring.service.impl.ServiceImpl;
import java.time.LocalDateTime;
import java.util.ArrayList;
import java.util.List;
import java.util.Objects;
import java.util.Optional;
import java.util.stream.Collectors;
import jakarta.annotation.Resource;
import lombok.extern.slf4j.Slf4j;
import com.shengyu.framework.tenant.core.datasource.MasterDS;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;
import org.springframework.validation.annotation.Validated;

/**
 * 插件订单 Service 实现类
 *
 * @author 圣钰科技
 */
@Service
@MasterDS
@Validated
@Slf4j
public class PlugOrderServiceImpl extends ServiceImpl<PlugOrderMapper, PlugOrderDO> implements PlugOrderService {

    @Resource
    private PlugOrderMapper orderMapper;

    @Resource
    private PlugOrderItemService orderItemService;

    @Resource
    private PlugTenantService plugTenantService;

    @Resource
    private PlugAppApi plugAppApi;

    @Resource
    private PlugAuthorizationLocalCache plugAuthorizationLocalCache;

    @Override
    public PlugOrderDetailRespVO getOrder(Long id) {
        PlugOrderDO orderDO = Optional.ofNullable(orderMapper.selectById(id)).orElseThrow(() -> exception(PLUG_ORDER_NOT_EXISTS));
        PlugOrderDetailRespVO respVO = PlugOrderConvert.INSTANCE.convert1(orderDO);
        //获取订单项
        List<PlugOrderItemDO> itemDOS = orderItemService
                .list(new LambdaQueryWrapperX<PlugOrderItemDO>().eq(PlugOrderItemDO::getOrderNo, respVO.getOrderNo()));
        List<PlugOrderItemRespVO> plugOrderItemRespVOS = BeanUtils.toBean(itemDOS, PlugOrderItemRespVO.class);
        List<Long> appIds = plugOrderItemRespVOS.stream().map(PlugOrderItemRespVO::getPlugAppId).collect(Collectors.toList());
        List<PlugAppSimpleRespDTO> plugAppList = plugAppApi.getPlugAppList(appIds, null);
        plugOrderItemRespVOS.forEach(itemResp -> {
            PlugAppSimpleRespDTO plugAppSimpleRespDTO = plugAppList.stream().filter(app -> app.getId().equals(itemResp.getPlugAppId())).findFirst().orElse(null);
            if (Objects.nonNull(plugAppSimpleRespDTO)) {
                itemResp.setAppSn(plugAppSimpleRespDTO.getAppSn())
                        .setAppName(plugAppSimpleRespDTO.getName())
                        .setAppPic(plugAppSimpleRespDTO.getMainPic());
            }
        });
        respVO.setItemRespVOS(plugOrderItemRespVOS);
        return respVO;
    }

    @Override
    public PageResult<PlugOrderDO> getOrderPage(PlugOrderPageReqVO pageReqVO) {
        return orderMapper.selectPage(pageReqVO);
    }

    @Override
    public PageResult<PlugOrderDO> getOrderPage(PlugOrderPageReqDTO reqDTO) {
        return orderMapper.selectPage(reqDTO);
    }

    @Override
    @Transactional(rollbackFor = Exception.class)
    public boolean auditOrder(AuditPlugOrderReqDTO reqDTO) {
        PlugOrderDO orderDO = Optional.ofNullable(orderMapper.selectById(reqDTO.getId())).orElseThrow(() -> exception(PLUG_ORDER_NOT_EXISTS));
        if (!CommonConstants.PlugOrderStatusEnum.ZERO.getCode().equals(orderDO.getOrderStatus())) {
            throw exception(PLUG_ORDER_ORDER_STATUS);
        }
        TenantUtils.execute(orderDO.getTenantId(), () -> {
            orderDO.setOrderStatus(reqDTO.getOrderStatus());
            orderDO.setAuditNote(reqDTO.getAuditNote());
            //审批通过
            if (CommonConstants.PlugOrderStatusEnum.ONE.getCode().equals(reqDTO.getOrderStatus())) {
                List<PlugOrderItemDO> itemDOS = orderItemService.list(new LambdaQueryWrapperX<PlugOrderItemDO>().eq(PlugOrderItemDO::getOrderNo, orderDO.getOrderNo()));
                // 1. 校验订单内插件均为「上架且平台启用」状态，避免开通已下架/停用插件
                List<Long> plugAppIds = itemDOS.stream().map(PlugOrderItemDO::getPlugAppId).collect(Collectors.toList());
                List<PlugAppSimpleRespDTO> plugApps = plugAppApi.getPlugAppList(plugAppIds, null);
                itemDOS.forEach(item -> {
                    PlugAppSimpleRespDTO app = plugApps.stream()
                            .filter(a -> a.getId().equals(item.getPlugAppId())).findFirst().orElse(null);
                    if (Objects.isNull(app)
                            || !CommonStatusEnum.ENABLE.getStatus().equals(app.getStatus())
                            || !CommonStatusEnum.ENABLE.getStatus().equals(app.getEnable())) {
                        throw exception(PLUG_APP_DISABLE);
                    }
                });
                // 2. 逐项开通/续订（订阅生命周期落库）：
                //    租户未拥有 → 新建授权；已拥有 → 续订（从 max(当前时间, 原到期时间) 顺延，替代旧的重复授权报错）
                orderDO.setSuccessTime(LocalDateTime.now());
                LocalDateTime now = LocalDateTime.now();
                List<PlugTenantDO> plugTenantDOS = new ArrayList<>();
                itemDOS.forEach(item -> {
                    // 兼容历史无时长订单：durationType 为空视为长期（永久有效），与旧行为一致
                    PlugSubscribeDurationEnum duration = PlugSubscribeDurationEnum.of(item.getDurationType());
                    Integer durationDays = Objects.nonNull(duration) ? duration.getDays() : null;
                    PlugTenantDO existing = plugTenantService.getPlugTenant(item.getPlugAppId());
                    if (Objects.nonNull(existing)) {
                        // 续订：长期 → 置回永久；有期限 → 从 max(now, 原到期时间) 顺延
                        LocalDateTime newExpire = Objects.isNull(durationDays) ? null
                                : (Objects.nonNull(existing.getExpireTime()) && existing.getExpireTime().isAfter(now)
                                    ? existing.getExpireTime() : now).plusDays(durationDays);
                        plugTenantService.update(new LambdaUpdateWrapper<PlugTenantDO>()
                                .eq(PlugTenantDO::getId, existing.getId())
                                .set(PlugTenantDO::getOrderNo, orderDO.getOrderNo())
                                .set(PlugTenantDO::getSubStatus, PlugSubscribeStatusEnum.ACTIVE.getStatus())
                                .set(PlugTenantDO::getExpireTime, newExpire));
                        log.info("[auditOrder][租户({}) 续订插件({})，订单({})，新到期时间：{}]",
                                orderDO.getTenantId(), item.getPlugAppId(), orderDO.getOrderNo(), newExpire);
                    } else {
                        PlugTenantDO plugTenantDO = new PlugTenantDO();
                        plugTenantDO.setPlugAppId(item.getPlugAppId());
                        plugTenantDO.setOrderNo(orderDO.getOrderNo());
                        plugTenantDO.setSource(0); // 授权来源：订购
                        plugTenantDO.setExpireTime(Objects.isNull(durationDays) ? null : now.plusDays(durationDays));
                        plugTenantDO.setSubStatus(PlugSubscribeStatusEnum.ACTIVE.getStatus());
                        plugTenantDOS.add(plugTenantDO);
                    }
                });
                if (CollUtil.isNotEmpty(plugTenantDOS)) {
                    plugTenantService.saveBatch(plugTenantDOS);
                }
                // 授权快照失效（新授权/续期立即生效）
                plugAuthorizationLocalCache.invalidateAll();
            }
            orderMapper.updateById(orderDO);
        });
        return true;
    }

    @Override
    public boolean commitOrder(PlugOrderCommitReqVO reqVO) {
        PlugOrderDO orderDO = Optional.ofNullable(orderMapper.selectById(reqVO.getId())).orElseThrow(() -> exception(PLUG_ORDER_NOT_EXISTS));
        if (!CommonConstants.PlugOrderStatusEnum.TWO.getCode().equals(orderDO.getOrderStatus())) {
            throw exception(PLUG_ORDER_ORDER_NO_PASS_STATUS);
        }
        orderDO.setOrderStatus(CommonConstants.PlugOrderStatusEnum.ZERO.getCode());
        orderDO.setNote(reqVO.getNote());
        orderMapper.updateById(orderDO);
        return true;
    }

}
