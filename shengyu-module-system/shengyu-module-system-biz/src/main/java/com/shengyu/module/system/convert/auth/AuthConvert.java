package com.shengyu.module.system.convert.auth;

import cn.hutool.core.collection.CollUtil;
import cn.hutool.core.util.ObjUtil;
import com.shengyu.framework.common.enums.permission.MenuIdEnum;
import com.shengyu.framework.common.enums.permission.MenuTypeEnum;
import com.shengyu.framework.common.util.i18n.I18nFieldResolver;
import com.shengyu.framework.common.util.object.BeanUtils;
import com.shengyu.module.platform.api.tenant.dto.menu.TenantMenuRespDTO;
import com.shengyu.module.platform.api.sms.dto.code.SmsCodeSendReqDTO;
import com.shengyu.module.platform.api.sms.dto.code.SmsCodeUseReqDTO;
import com.shengyu.module.platform.api.social.dto.SocialUserBindReqDTO;
import com.shengyu.module.system.controller.admin.auth.vo.*;
import com.shengyu.module.system.controller.app.auth.vo.AppAuthLoginReqVO;
import com.shengyu.module.system.controller.app.auth.vo.AppAuthSmsLoginReqVO;
import com.shengyu.module.system.controller.app.auth.vo.AppAuthSmsSendReqVO;
import com.shengyu.module.system.controller.admin.user.vo.user.UserRespVO;
import com.shengyu.module.system.dal.dataobject.oauth2.OAuth2AccessTokenDO;
import com.shengyu.module.system.dal.dataobject.permission.RoleDO;
import com.shengyu.module.system.dal.dataobject.user.AdminUserDO;
import org.mapstruct.Mapper;
import org.mapstruct.factory.Mappers;
import org.slf4j.LoggerFactory;

import java.util.*;

import static com.shengyu.framework.common.util.collection.CollectionUtils.convertSet;
import static com.shengyu.framework.common.util.collection.CollectionUtils.filterList;

@Mapper
public interface AuthConvert {

    AuthConvert INSTANCE = Mappers.getMapper(AuthConvert.class);

    AuthLoginRespVO convert(OAuth2AccessTokenDO bean);

    default AuthPermissionInfoRespVO convert(UserRespVO user, List<RoleDO> roleList, List<TenantMenuRespDTO> menuList) {
        return AuthPermissionInfoRespVO.builder()
            .user(AuthPermissionInfoRespVO.UserVO.builder().id(user.getId()).nickname(user.getNickname()).avatar(user.getAvatar()).build())
            .roles(convertSet(roleList, RoleDO::getCode))
            // 权限标识信息
            .permissions(convertSet(menuList, TenantMenuRespDTO::getPermission))
            // 菜单树
            .menus(buildMenuTree(menuList))
            .build();
    }

    AuthPermissionInfoRespVO.MenuVO convertTreeNode(TenantMenuRespDTO menu);

    /**
     * 将菜单列表，构建成菜单树
     *
     * @param menuList 菜单列表
     * @return 菜单树
     */
    default List<AuthPermissionInfoRespVO.MenuVO> buildMenuTree(List<TenantMenuRespDTO> menuList) {
        if (CollUtil.isEmpty(menuList)) {
            return Collections.emptyList();
        }
        // 移除按钮
        menuList.removeIf(menu -> menu.getType().equals(MenuTypeEnum.BUTTON.getType()));
        // 排序，保证菜单的有序性
        menuList.sort(Comparator.comparing(TenantMenuRespDTO::getSort));

        // 构建菜单树
        // 使用 LinkedHashMap 的原因，是为了排序 。实际也可以用 Stream API ，就是太丑了。
        Map<Long, AuthPermissionInfoRespVO.MenuVO> treeNodeMap = new LinkedHashMap<>();
        menuList.forEach(menu -> {
            AuthPermissionInfoRespVO.MenuVO node = BeanUtils.toBean(menu, AuthPermissionInfoRespVO.MenuVO.class);
            node.setName(I18nFieldResolver.resolve(menu.getName(), menu.getNameI18n()));
            treeNodeMap.put(menu.getId(), node);
        });
        // 处理父子关系
        treeNodeMap.values().stream().filter(node -> ObjUtil.notEqual(node.getParentId(), MenuIdEnum.ROOT.getId())).forEach(childNode -> {
            // 获得父节点
            AuthPermissionInfoRespVO.MenuVO parentNode = treeNodeMap.get(childNode.getParentId());
            if (parentNode == null) {
                LoggerFactory.getLogger(getClass()).error("[buildRouterTree][resource({}) 找不到父资源({})]",
                        childNode.getId(), childNode.getParentId());
                return;
            }
            // 将自己添加到父节点中
            if (parentNode.getChildren() == null) {
                parentNode.setChildren(new ArrayList<>());
            }
            parentNode.getChildren().add(childNode);
        });
        // 获得到所有的根节点
        return filterList(treeNodeMap.values(), node -> MenuIdEnum.ROOT.getId().equals(node.getParentId()));
    }

    SocialUserBindReqDTO convert(Long userId, Integer userType, AuthSocialLoginReqVO reqVO);

    SmsCodeSendReqDTO convert(AuthSmsSendReqVO reqVO);

    SmsCodeUseReqDTO convert(AuthSmsLoginReqVO reqVO, Integer scene, String usedIp);

    // ========== 移动端转换方法 ==========

    /**
     * 移动端登录请求转换为 Web 端登录请求
     * 注意：设备信息（deviceType、deviceId、clientVersion）会在 WebSocket 认证时使用
     */
    AuthLoginReqVO convert(AppAuthLoginReqVO reqVO);

    /**
     * 移动端短信登录请求转换为 Web 端短信登录请求
     */
    AuthSmsLoginReqVO convert(AppAuthSmsLoginReqVO reqVO);

    /**
     * 移动端发送短信请求转换为 Web 端发送短信请求
     */
    AuthSmsSendReqVO convert(AppAuthSmsSendReqVO reqVO);

}
