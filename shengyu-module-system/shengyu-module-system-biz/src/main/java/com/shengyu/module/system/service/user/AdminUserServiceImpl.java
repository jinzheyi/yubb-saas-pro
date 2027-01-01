package com.shengyu.module.system.service.user;

import cn.hutool.core.collection.CollUtil;
import cn.hutool.core.collection.CollectionUtil;
import cn.hutool.core.date.DateUtil;
import cn.hutool.core.io.IoUtil;
import cn.hutool.core.util.StrUtil;
import cn.hutool.json.JSONUtil;
import org.springframework.beans.factory.annotation.Value;
import com.google.common.annotations.VisibleForTesting;
import com.shengyu.framework.common.enums.CommonStatusEnum;
import com.shengyu.framework.common.enums.UserTypeEnum;
import com.shengyu.framework.common.pojo.PageResult;
import com.shengyu.framework.common.util.collection.CollectionUtils;
import com.shengyu.framework.common.util.object.BeanUtils;
import com.shengyu.framework.common.util.string.StrUtils;
import com.shengyu.framework.datapermission.core.annotation.DataPermission;
import com.shengyu.framework.datapermission.core.aop.DataPermissionContextHolder;
import com.shengyu.framework.datapermission.core.util.DataPermissionUtils;
import com.shengyu.framework.tenant.core.context.TenantContextHolder;
import com.shengyu.framework.tenant.core.datasource.TenantDataSourceRoute;
import com.shengyu.framework.tenant.core.datasource.TenantDataSourceRouter;
import com.shengyu.framework.tenant.core.datasource.TenantIsolationModeEnum;
import com.shengyu.framework.tenant.core.util.TenantUtils;
import com.shengyu.module.platform.api.tenant.TenantApi;
import com.shengyu.module.infra.api.file.FileApi;
import com.shengyu.module.platform.api.mail.MailSendApi;
import com.shengyu.module.platform.api.tenant.dto.tenant.TenantRespDTO;
import com.shengyu.module.system.api.notify.dto.NotifyTemplateSaveReqDTO;
import com.shengyu.module.system.api.user.dto.AdminUserCreateReqDTO;
import com.shengyu.module.system.controller.admin.dept.vo.dept.UserDeptRespVO;
import com.shengyu.module.system.controller.admin.dept.vo.post.UserPostRespVO;
import com.shengyu.module.system.controller.admin.user.vo.profile.UserProfileUpdatePasswordReqVO;
import com.shengyu.module.system.controller.admin.user.vo.profile.UserProfileUpdateReqVO;
import com.shengyu.module.system.controller.admin.user.vo.user.*;
import com.shengyu.module.system.dal.dataobject.dept.DeptDO;
import com.shengyu.module.system.dal.dataobject.dept.UserDeptDO;
import com.shengyu.module.system.dal.dataobject.dept.UserPostDO;
import com.shengyu.module.system.dal.dataobject.user.AdminUserDO;
import com.shengyu.module.system.dal.dataobject.user.SaasUserDO;
import com.shengyu.module.system.dal.mysql.dept.UserDeptMapper;
import com.shengyu.module.system.dal.mysql.dept.UserPostMapper;
import com.shengyu.module.system.dal.mysql.user.AdminUserMapper;
import com.shengyu.module.system.dal.mysql.user.SaasUserMapper;
import com.shengyu.module.system.service.dept.DeptService;
import com.shengyu.module.system.service.dept.PostService;
import com.shengyu.module.system.service.notify.NotifySendService;
import com.shengyu.module.system.service.oauth2.OAuth2TokenService;
import com.shengyu.module.system.service.permission.PermissionService;
import com.shengyu.module.system.service.tenant.TenantService;
import com.shengyu.framework.websocket.core.protocol.MessageType;
import com.shengyu.framework.websocket.core.protocol.TextMessage;
import lombok.extern.slf4j.Slf4j;
import org.springframework.beans.factory.annotation.Value;
import com.google.common.annotations.VisibleForTesting;
import org.springframework.context.annotation.Lazy;
import org.springframework.security.crypto.password.PasswordEncoder;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import jakarta.annotation.Resource;
import com.baomidou.dynamic.datasource.toolkit.DynamicDataSourceContextHolder;
import com.shengyu.framework.datasource.core.enums.DataSourceEnum;
import org.springframework.beans.factory.ObjectProvider;
import org.springframework.transaction.PlatformTransactionManager;
import org.springframework.transaction.TransactionDefinition;
import org.springframework.transaction.support.TransactionSynchronizationManager;
import org.springframework.transaction.support.TransactionTemplate;
import java.io.InputStream;
import java.security.SecureRandom;
import java.time.LocalDateTime;
import java.util.*;
import java.util.concurrent.ConcurrentHashMap;
import java.util.concurrent.atomic.AtomicBoolean;
import java.util.stream.Collectors;

import static com.shengyu.framework.common.exception.util.ServiceExceptionUtil.exception;
import static com.shengyu.framework.common.util.collection.CollectionUtils.convertList;
import static com.shengyu.framework.common.util.collection.CollectionUtils.convertSet;
import static com.shengyu.framework.datapermission.core.util.DataPermissionUtils.getDisableDataPermissionDisable;
import static com.shengyu.framework.security.core.util.SecurityFrameworkUtils.getLoginUserId;
import static com.shengyu.module.system.enums.ErrorCodeConstants.*;

/**
 * 后台用户 Service 实现类
 *
 * @author 圣钰科技
 */
@Service("adminUserService")
@Slf4j
public class AdminUserServiceImpl implements AdminUserService {

    @Value("${sys.user.init-password:shengyukj}")
    private String userInitPassword;

    private static final SecureRandom SECURE_RANDOM = new SecureRandom();
    private static final String PASSWORD_CHARS = "ABCDEFGHJKLMNPQRSTUVWXYZabcdefghjkmnpqrstuvwxyz23456789";
    private static final ConcurrentHashMap<Long, Object> TENANT_CREATE_LOCKS = new ConcurrentHashMap<>();

    private String generateInitPassword() {
        StringBuilder sb = new StringBuilder(12);
        for (int i = 0; i < 12; i++) {
            sb.append(PASSWORD_CHARS.charAt(SECURE_RANDOM.nextInt(PASSWORD_CHARS.length())));
        }
        return sb.toString();
    }

    private String normalizeEmail(String username) {
        return StrUtil.isBlank(username) ? null : username.trim().toLowerCase(Locale.ROOT);
    }

    private String normalizeMobile(String mobile) {
        return StrUtil.isBlank(mobile) ? null : mobile.trim();
    }

    private String normalizeNickname(String nickname) {
        return StrUtil.isBlank(nickname) ? null : nickname.trim();
    }

    private Object getTenantLock(Long tenantId) {
        return TENANT_CREATE_LOCKS.computeIfAbsent(tenantId != null ? tenantId : 0L, k -> new Object());
    }

    @Resource
    private AdminUserMapper userMapper;
    @Resource
    private SaasUserMapper saasUserMapper;
    @Resource
    private DeptService deptService;
    @Resource
    private PostService postService;
    @Resource
    private PermissionService permissionService;
    @Resource
    private PasswordEncoder passwordEncoder;
    @Resource
    @Lazy // 延迟，避免循环依赖报错
    private TenantService tenantService;
    @Resource
    @Lazy // 懒加载，避免循环依赖
    private OAuth2TokenService oauth2TokenService;
    @Resource
    private UserPostMapper userPostMapper;
    @Resource
    private FileApi fileApi;
    @Resource
    private MailSendApi mailSendApi;
    @Resource
    private NotifySendService notifySendService;
    @Resource
    private UserDeptMapper userDeptMapper;
    @Resource
    @Lazy // 懒加载，避免循环依赖
    private com.shengyu.framework.websocket.core.sender.NettyMessageSender nettyMessageSender;

    @Resource
    @Lazy // 懒加载，避免循环依赖
    private com.shengyu.module.system.service.im.ImCacheService imCacheService;

    @Resource
    private ObjectProvider<TenantDataSourceRouter> tenantDataSourceRouterProvider;

    @Resource
    private TenantApi tenantApi;

    @Resource
    private ObjectProvider<PlatformTransactionManager> transactionManagerProvider;

    @Override
    public Long createUser(UserSaveReqVO createReqVO) {
        // 标准化输入（消除首尾空格、邮箱大小写差异）
        String normalizedUsername = normalizeEmail(createReqVO.getUsername());
        String normalizedMobile = normalizeMobile(createReqVO.getMobile());
        String normalizedNickname = normalizeNickname(createReqVO.getNickname());
        createReqVO.setUsername(normalizedUsername);
        createReqVO.setMobile(normalizedMobile);
        createReqVO.setNickname(normalizedNickname);

        Long tenantId = TenantContextHolder.getTenantId();
        boolean registerSaasUser = Boolean.FALSE;
        Long createdSaasUserId = null;
        String password = generateInitPassword();
        AdminUserDO user;

        // 按租户串行化配额与唯一性校验，避免并发超配额
        synchronized (getTenantLock(tenantId)) {
            // 校验账户配额
            tenantService.handleTenantInfo(tenant -> {
                long count = userMapper.selectCount();
                if (count >= tenant.getAccountCount()) {
                    throw exception(USER_COUNT_MAX, tenant.getAccountCount());
                }
            });
            // 校验正确性（含邮箱/手机号跨账号冲突校验）
            validateUserForCreate(normalizedUsername, normalizedMobile,
                    createReqVO.getDeptIdList(), createReqVO.getPostIds());

            // 1. 先处理控制面 master 库 SaasUserDO（不与租户独立库绑定同一本地事务）
            user = BeanUtils.toBean(createReqVO, AdminUserDO.class);
            if (StrUtil.isNotBlank(normalizedUsername)) {
                SaasUserDO userNameSaasDO = saasUserMapper.selectByUsername(normalizedUsername);
                if (Objects.nonNull(userNameSaasDO)) {
                    user.setSaasUserId(userNameSaasDO.getId());
                }
            }
            if (Objects.isNull(user.getSaasUserId()) && StrUtil.isNotBlank(normalizedMobile)) {
                SaasUserDO mobileSaasDO = saasUserMapper.selectByMobile(normalizedMobile);
                if (Objects.nonNull(mobileSaasDO)) {
                    user.setSaasUserId(mobileSaasDO.getId());
                }
            }
            if (Objects.isNull(user.getSaasUserId())) {
                SaasUserDO saasUser = new SaasUserDO();
                if (StrUtil.isNotBlank(normalizedUsername)) {
                    saasUser.setUsername(normalizedUsername);
                }
                if (StrUtil.isNotBlank(normalizedMobile)) {
                    saasUser.setMobile(normalizedMobile);
                }
                saasUser.setDefaultTenant(tenantId);
                saasUser.setPassword(encodePassword(password));
                saasUserMapper.insert(saasUser);
                saasUser.setOpenId(StrUtils.uniqueId(saasUser.getId()));
                saasUserMapper.updateById(saasUser);
                user.setSaasUserId(saasUser.getId());
                createdSaasUserId = saasUser.getId();
                registerSaasUser = Boolean.TRUE;
            }

            // 2. 写入租户库成员、部门、岗位；若失败则补偿清理新建的 SaasUserDO
            try {
                if (CollUtil.isNotEmpty(createReqVO.getDeptIdList())) {
                    user.setDeptId(createReqVO.getDeptIdList().iterator().next());
                }
                // 等待SaaS用户确认
                user.setStatus(CommonStatusEnum.AWAIT.getStatus());
                userMapper.insert(user);
                // 更新部门
                updateUserDept(user.getId(), createReqVO.getDeptIdList());
                // 添加时初次设置值
                user.setOpenAccount(StrUtils.uniqueId(user.getId()));
                userMapper.updateById(user);
                // 插入关联岗位
                if (CollectionUtil.isNotEmpty(createReqVO.getPostIds())) {
                    userPostMapper.insertBatch(convertList(createReqVO.getPostIds(),
                            postId -> new UserPostDO().setUserId(user.getId()).setPostId(postId)));
                }
            } catch (RuntimeException ex) {
                if (createdSaasUserId != null) {
                    try {
                        saasUserMapper.deleteById(createdSaasUserId);
                    } catch (Exception cleanupEx) {
                        log.error("[createUser] 租户成员创建失败，补偿清理 SaaS 账号失败: saasUserId={}", createdSaasUserId, cleanupEx);
                    }
                }
                throw ex;
            }
        }

        // 3. 数据库落盘后再异步/容错发送邮件与站内信，不阻塞或回滚主流程
        sendInviteNotifications(user, normalizedUsername, password, registerSaasUser);
        return user.getId();
    }

    private void sendInviteNotifications(AdminUserDO user, String email, String initPassword, boolean isNewSaasUser) {
        if (user == null) {
            return;
        }
        TenantRespDTO tenantRespDTO = tenantService.getTenantById(user.getTenantId());
        String tenantName = tenantRespDTO != null ? tenantRespDTO.getName() : "";
        Map<String, Object> mailParam = new HashMap<>();
        mailParam.put("mail", email != null ? email : "");
        mailParam.put("password", isNewSaasUser ? (initPassword != null ? initPassword : "") : "（请使用您已有的平台账号密码登录）");
        mailParam.put("registerTime", DateUtil.formatDateTime(new Date()));
        mailParam.put("tenantName", tenantName);

        if (isNewSaasUser) {
            try {
                notifySendService.sendSingleNotifyToAdmin(user.getId(),
                        NotifyTemplateSaveReqDTO.tenant_new_admin_user, mailParam);
            } catch (Exception e) {
                log.error("[sendInviteNotifications] 发送新用户站内信失败: userId={}", user.getId(), e);
            }
            if (StrUtil.isNotBlank(email)) {
                try {
                    mailSendApi.sendSingleMail(email, null, UserTypeEnum.ADMIN.getValue(),
                            "tenant-add-user", mailParam);
                } catch (Exception e) {
                    log.error("[sendInviteNotifications] 发送新用户邀请邮件失败: userId={}, email={}", user.getId(), email, e);
                }
            }
        } else {
            // 老账号邀请：发送邮件提醒，避免对方未登录本租户看不到站内信
            if (StrUtil.isNotBlank(email)) {
                try {
                    mailSendApi.sendSingleMail(email, null, UserTypeEnum.ADMIN.getValue(),
                            "tenant-add-user", mailParam);
                } catch (Exception e) {
                    log.error("[sendInviteNotifications] 发送已有账号邀请邮件失败: userId={}, email={}", user.getId(), email, e);
                }
            }
        }
        // 发送待确认站内信
        try {
            Map<String, Object> templateParams = new HashMap<>();
            templateParams.put("tenantName", tenantName);
            notifySendService.sendSingleNotifyToAdmin(user.getId(),
                    NotifyTemplateSaveReqDTO.tenant_admin_user, templateParams);
        } catch (Exception e) {
            log.error("[sendInviteNotifications] 邀请用户消息发送站内信失败: userId={}", user.getId(), e);
        }
    }

    @Override
    public void resendInvite(Long id) {
        AdminUserDO user = validateAdminUserExists(id);
        if (!CommonStatusEnum.isAwait(user.getStatus())) {
            throw exception(USER_RESEND_INVITE_ONLY_AWAIT);
        }
        SaasUserDO saasUser = user.getSaasUserId() != null ? saasUserMapper.selectById(user.getSaasUserId()) : null;
        String email = saasUser != null ? saasUser.getUsername() : null;
        // 重发邀请不重置既有密码，仅发送加入确认提醒
        sendInviteNotifications(user, email, "", false);
    }

    @Override
    public Long createTenantUser(UserSaveReqVO createReqVO, AdminUserCreateReqDTO reqDTO) {
        String normalizedUsername = normalizeEmail(createReqVO.getUsername());
        String normalizedMobile = normalizeMobile(createReqVO.getMobile());
        String normalizedNickname = normalizeNickname(createReqVO.getNickname());
        createReqVO.setUsername(normalizedUsername);
        createReqVO.setMobile(normalizedMobile);
        createReqVO.setNickname(normalizedNickname);

        // 校验账户配额
        tenantService.handleTenantInfo(tenant -> {
            long count = userMapper.selectCount();
            if (count >= tenant.getAccountCount()) {
                throw exception(USER_COUNT_MAX, tenant.getAccountCount());
            }
        });
        // 校验正确性
        validateUserForCreate(normalizedUsername,
            normalizedMobile, createReqVO.getDeptIdList(), createReqVO.getPostIds());
        // 插入用户
        AdminUserDO user = BeanUtils.toBean(createReqVO, AdminUserDO.class);
        if (reqDTO.getSaasUserId() != null) {
            user.setSaasUserId(reqDTO.getSaasUserId());
        }
        // 优先取邮箱账号的SaaS用户
        if (Objects.isNull(user.getSaasUserId()) && StrUtil.isNotBlank(normalizedUsername)) {
            SaasUserDO userNameSaasDO = saasUserMapper.selectByUsername(normalizedUsername);
            if (Objects.nonNull(userNameSaasDO)) {
                user.setSaasUserId(userNameSaasDO.getId());
            }
        } else if (Objects.isNull(user.getSaasUserId()) && StrUtil.isNotBlank(normalizedMobile)) {
            SaasUserDO mobileSaasDO = saasUserMapper.selectByMobile(normalizedMobile);
            if (Objects.nonNull(mobileSaasDO)) {
                user.setSaasUserId(mobileSaasDO.getId());
            }
        }
        boolean registerSaasUser = Boolean.FALSE;
        Long createdSaasUserId = null;
        String password = generateInitPassword();
        // 如果还是空的话，就创建SaaS用户
        if (Objects.isNull(user.getSaasUserId())) {
            SaasUserDO saasUser = new SaasUserDO();
            if (StrUtil.isNotBlank(normalizedUsername)) {
                saasUser.setUsername(normalizedUsername);
            }
            if (StrUtil.isNotBlank(normalizedMobile)) {
                saasUser.setMobile(normalizedMobile);
            }
            saasUser.setDefaultTenant(TenantContextHolder.getTenantId());
            saasUser.setPassword(encodePassword(password));
            saasUserMapper.insert(saasUser);
            saasUser.setOpenId(StrUtils.uniqueId(saasUser.getId()));
            saasUserMapper.updateById(saasUser);
            user.setSaasUserId(saasUser.getId());
            createdSaasUserId = saasUser.getId();
            registerSaasUser = Boolean.TRUE;
        }
        try {
            if (CollUtil.isNotEmpty(createReqVO.getDeptIdList())) {
                user.setDeptId(createReqVO.getDeptIdList().iterator().next());
            }
            user.setStatus(CommonStatusEnum.ENABLE.getStatus());
            userMapper.insert(user);
            // 更新部门
            updateUserDept(user.getId(), createReqVO.getDeptIdList());
            // 添加时初次设置值
            user.setOpenAccount(StrUtils.uniqueId(user.getId()));
            userMapper.updateById(user);
            // 插入关联岗位
            if (CollectionUtil.isNotEmpty(createReqVO.getPostIds())) {
                userPostMapper.insertBatch(convertList(createReqVO.getPostIds(),
                    postId -> new UserPostDO().setUserId(user.getId()).setPostId(postId)));
            }
        } catch (RuntimeException ex) {
            if (createdSaasUserId != null) {
                try {
                    saasUserMapper.deleteById(createdSaasUserId);
                } catch (Exception cleanupEx) {
                    log.error("[createTenantUser] 租户超管创建失败，补偿清理 SaaS 账号失败: saasUserId={}", createdSaasUserId, cleanupEx);
                }
            }
            throw ex;
        }
        TenantRespDTO tenantRespDTO = tenantService.getTenantById(user.getTenantId());
        String tenantName = tenantRespDTO != null ? tenantRespDTO.getName() : "";
        Map<String, Object> mailParam = new HashMap<>();
        mailParam.put("mail", normalizedUsername != null ? normalizedUsername : "");
        mailParam.put("password", password);
        mailParam.put("registerTime", DateUtil.formatDateTime(new Date()));
        mailParam.put("tenantName", tenantName);
        if (registerSaasUser) {
            try {
                notifySendService.sendSingleNotifyToAdmin(user.getId(),
                        NotifyTemplateSaveReqDTO.tenant_new_admin_user, mailParam);
            } catch (Exception e) {
                log.error("[createTenantUser] 发送新超管站内信失败: userId={}", user.getId(), e);
            }
            if (StrUtil.isNotBlank(normalizedUsername)) {
                try {
                    mailSendApi.sendSingleMail(normalizedUsername, null, UserTypeEnum.ADMIN.getValue(),
                            "tenant-add-user", mailParam);
                } catch (Exception e) {
                    log.error("[createTenantUser] 发送新超管邮件失败: userId={}, email={}", user.getId(), normalizedUsername, e);
                }
            }
        }
        // 发送站内信，异常吃掉的原因是不希望影响主流程
        try {
            notifySendService.sendSingleNotifyToAdmin(user.getId(),
                    NotifyTemplateSaveReqDTO.tenant_super_admin_user, mailParam);
        } catch (Exception e) {
            log.error("邀请用户消息发送站内信失败", e);
        }
        return user.getId();
    }

    @Override
    @Transactional(rollbackFor = Exception.class)
    public void updateUser(UserUpdateReqVO updateReqVO) {
        // 校验正确性
        validateNotPresetUser(updateReqVO.getId());
        validateUserForUpdate(updateReqVO.getId(), updateReqVO.getDeptIdList(), updateReqVO.getPostIds());
        // 更新用户
        AdminUserDO updateObj = BeanUtils.toBean(updateReqVO, AdminUserDO.class);
        userMapper.updateById(updateObj);
        // 更新部门
        updateUserDept(updateReqVO.getId(), updateReqVO.getDeptIdList());
        // 更新岗位
        updateUserPost(updateReqVO.getId(), updateObj, updateReqVO);

        // 清除 IM 用户缓存（昵称/头像可能变更）
        imCacheService.evictUserCache(updateReqVO.getId());
    }

    private void updateUserDept(Long userId, Set<Long> deptIds) {
        // 获得用户拥有部门编号
        Set<Long> dbDeptIds = convertSet(userDeptMapper.selectListByUserId(userId),
                UserDeptDO::getDeptId);
        // 计算新增和删除的部门编号
        Set<Long> deptIdList = CollUtil.emptyIfNull(deptIds);
        Collection<Long> createDeptIds = CollUtil.subtract(deptIdList, dbDeptIds);
        Collection<Long> deleteDeptIds = CollUtil.subtract(dbDeptIds, deptIdList);
        // 执行新增和删除。对于已经授权的部门，不用做任何处理
        if (!CollectionUtil.isEmpty(createDeptIds)) {
            userDeptMapper.insertBatch(CollectionUtils.convertList(createDeptIds, deptId -> {
                UserDeptDO entity = new UserDeptDO();
                entity.setUserId(userId);
                entity.setDeptId(deptId);
                return entity;
            }));
        }
        if (!CollectionUtil.isEmpty(deleteDeptIds)) {
            userDeptMapper.deleteListByUserIdAndDeptIdIds(userId, deleteDeptIds);
        }
    }

    private void updateUserPost(Long userId, AdminUserDO updateObj, UserUpdateReqVO updateReqVO) {
        Set<Long> dbPostIds = convertSet(userPostMapper.selectListByUserId(userId), UserPostDO::getPostId);
        // 计算新增和删除的岗位编号
        Set<Long> postIds = CollUtil.emptyIfNull(updateReqVO.getPostIds());
        Collection<Long> createPostIds = CollUtil.subtract(postIds, dbPostIds);
        Collection<Long> deletePostIds = CollUtil.subtract(dbPostIds, postIds);
        // 执行新增和删除。对于已经授权的菜单，不用做任何处理
        if (!CollectionUtil.isEmpty(createPostIds)) {
            userPostMapper.insertBatch(convertList(createPostIds,
                postId -> new UserPostDO().setUserId(userId).setPostId(postId)));
        }
        if (!CollectionUtil.isEmpty(deletePostIds)) {
            userPostMapper.deleteByUserIdAndPostId(userId, deletePostIds);
        }
    }

    @Override
    public void updateUserLogin(Long id, String loginIp) {
        userMapper.updateById(new AdminUserDO().setId(id).setLoginIp(loginIp).setLoginDate(LocalDateTime.now()));
    }

    @Override
    public void updateUserProfile(Long id, UserProfileUpdateReqVO reqVO) {
        // 校验正确性
        AdminUserDO adminUserDO = validateAdminUserExists(id);
        validateNotPresetUser(adminUserDO);
        // 执行更新
        userMapper.updateById(BeanUtils.toBean(reqVO, AdminUserDO.class).setId(id));
        // 执行更新
        SaasUserDO updateObj = new SaasUserDO().setId(adminUserDO.getSaasUserId());
        updateObj.setSex(reqVO.getSex());
        saasUserMapper.updateById(updateObj);

        // 清除 IM 用户缓存（昵称/头像可能变更）
        imCacheService.evictUserCache(id);
    }

    @Override
    public void updateUserPassword(Long id, UserProfileUpdatePasswordReqVO reqVO) {
        AdminUserDO adminUserDO = validateAdminUserExists(id);
        validateNotPresetUser(adminUserDO);
        // 校验旧密码密码
        validateOldPassword(adminUserDO.getSaasUserId(), reqVO.getOldPassword());
        // 执行更新
        SaasUserDO updateObj = new SaasUserDO().setId(adminUserDO.getSaasUserId());
        // 加密密码
        updateObj.setPassword(encodePassword(reqVO.getNewPassword()));
        saasUserMapper.updateById(updateObj);
    }

    @Override
    public String updateUserAvatar(Long id, InputStream avatarFile) {
        validateAdminUserExists(id);
        // 存储文件
        String avatar = fileApi.createFile(IoUtil.readBytes(avatarFile));
        // 更新路径
        AdminUserDO sysUserDO = new AdminUserDO();
        sysUserDO.setId(id);
        sysUserDO.setAvatar(avatar);
        userMapper.updateById(sysUserDO);

        // 清除 IM 用户缓存
        imCacheService.evictUserCache(id);

        // 广播头像变更事件到该用户的所有在线端（多端同步）
        broadcastAvatarChanged(id, avatar);

        return avatar;
    }

    @Override
    public void clearUserAvatar(Long id) {
        validateAdminUserExists(id);
        AdminUserDO sysUserDO = new AdminUserDO();
        sysUserDO.setId(id);
        sysUserDO.setAvatar("");
        userMapper.updateById(sysUserDO);

        // 清除 IM 用户缓存
        imCacheService.evictUserCache(id);

        // 广播头像变更事件到该用户的所有在线端
        broadcastAvatarChanged(id, "");
    }

    /**
     * 广播用户头像变更事件到该用户的所有在线 WebSocket 连接
     * 用于多端同步、会话列表刷新、聊天页头像刷新等场景
     */
    private void broadcastAvatarChanged(Long userId, String avatarUrl) {
        try {
            Long tenantId = TenantContextHolder.getTenantId();
            String extra = JSONUtil.createObj()
                    .set("action", "user_avatar_changed")
                    .set("userId", String.valueOf(userId))
                    .set("avatarUrl", avatarUrl != null ? avatarUrl : "")
                    .toString();
            TextMessage body = TextMessage.newBuilder().setContent("USER_AVATAR_CHANGED").build();
            nettyMessageSender.sendToUserWithExtra(userId, MessageType.SYSTEM_NOTIFY, body,
                    0L, userId, 0L, tenantId,
                    null, null, null,
                    null, null, extra);
            log.info("[AdminUserService] 广播头像变更事件, userId={}, avatarUrl={}", userId, avatarUrl);
        } catch (Exception e) {
            log.warn("[AdminUserService] 广播头像变更事件失败, userId={}, error={}", userId, e.getMessage(), e);
        }
    }

    @Override
    public void updateUserPassword(Long id, String password) {
        // 校验用户存在
        validateUserExists(id);
        AdminUserDO user = userMapper.selectById(id);
        validateNotPresetUser(user);
        // 更新密码
        SaasUserDO updateObj = new SaasUserDO();
        updateObj.setId(user.getSaasUserId());
        updateObj.setPassword(encodePassword(password)); // 加密密码
        saasUserMapper.updateById(updateObj);
    }

    @Override
    public void updateUserStatus(Long id, Integer status) {
        validateNotPresetUser(id);
        // 校验用户存在
        if (CommonStatusEnum.DISABLE.getStatus().equals(status)) {
            updateUserValidateTenantAdmin(id);
        } else {
            validateUserExists(id);
        }
        // 更新状态
        AdminUserDO updateObj = new AdminUserDO();
        updateObj.setId(id);
        updateObj.setStatus(status);
        userMapper.updateById(updateObj);

        // 如果是禁用用户，则删除其 Token 信息
        if (CommonStatusEnum.isDisable(status)) {
            oauth2TokenService.removeAccessToken(id, UserTypeEnum.ADMIN.getValue());
        }
        imCacheService.evictUserCache(id);
    }

    @Override
    public void updateUserDeptId(Long id, Long deptId) {
        AdminUserDO user = userMapper.selectById(id);
        if (user == null) {
            throw exception(USER_NOT_EXISTS);
        }
        validateNotPresetUser(user);
        // 更新当前定位部门（使用 LambdaUpdateWrapper 以支持置空 dept_id）
        userMapper.update(null, com.baomidou.mybatisplus.core.toolkit.Wrappers.<AdminUserDO>lambdaUpdate()
                .eq(AdminUserDO::getId, id)
                .set(AdminUserDO::getDeptId, deptId));
        imCacheService.evictUserCache(id);
    }

    @Override
    @Transactional(rollbackFor = Exception.class)
    public void deleteUser(Long id) {
        validateNotPresetUser(id);
        // 校验用户存在
        updateUserValidateTenantAdmin(id);
        // 删除用户
        userMapper.deleteById(id);
        // 删除用户关联数据
        permissionService.processUserDeleted(id);
        // 删除用户岗位
        userPostMapper.deleteByUserId(id);
        // 删除用户部门关联
        userDeptMapper.deleteListByUserId(id);
        imCacheService.evictUserCache(id);
    }

    @Value("${shengyu.demo.protection-enabled:false}")
    private boolean demoProtectionEnabled;

    private void validateNotPresetUser(Long id) {
        if (!demoProtectionEnabled || id == null) {
            return;
        }
        validateNotPresetUser(userMapper.selectById(id));
    }

    private void validateNotPresetUser(AdminUserDO user) {
        if (demoProtectionEnabled && user != null && Boolean.TRUE.equals(user.getIsPreset())) {
            throw exception(PRESET_DATA_PROTECTED);
        }
    }

    @Override
    public AdminUserDO getUserBySaasUserId(Long saasUserId) {
        return userMapper.selectBySaasUserId(saasUserId);
    }

    @Override
    public PageResult<UserRespVO> getUserPage(UserPageReqVO reqVO) {
        Set<Long> deptUserIds = null;
        if (reqVO.getDeptId() != null) {
            deptUserIds = getDeptConditionUserIds(reqVO.getDeptId());
            if (CollUtil.isEmpty(deptUserIds)) {
                return PageResult.empty();
            }
        }
        // 跨数据源两段式查询：先查 master 控制面 system_saas_user，再查租户独立库 system_users，杜绝跨物理库 SQL JOIN
        Set<Long> matchedSaasIdsByMobile = null;
        if (StrUtil.isNotBlank(reqVO.getMobile())) {
            matchedSaasIdsByMobile = convertSet(saasUserMapper.selectListByMobileLike(reqVO.getMobile()), SaasUserDO::getId);
            if (CollUtil.isEmpty(matchedSaasIdsByMobile)) {
                return PageResult.empty();
            }
        }
        Set<Long> matchedSaasIdsByUsername = null;
        if (StrUtil.isNotBlank(reqVO.getUsername())) {
            matchedSaasIdsByUsername = convertSet(saasUserMapper.selectListByUsernameLike(reqVO.getUsername()), SaasUserDO::getId);
        }
        PageResult<AdminUserDO> pageResult = userMapper.selectPageForTenant(
                reqVO, deptUserIds, matchedSaasIdsByUsername, matchedSaasIdsByMobile);
        if (CollUtil.isEmpty(pageResult.getList())) {
            return PageResult.empty(pageResult.getTotal());
        }
        List<UserRespVO> respList = assembleUserRespVOList(pageResult.getList());
        Map<Long, List<UserPostRespVO>> userPostMap = postService.getUserPostMap(
                respList.stream().map(UserRespVO::getId).collect(Collectors.toSet()));
        respList.forEach(userRespVO -> {
            if (!demoProtectionEnabled) {
                userRespVO.setIsPreset(false);
            }
            List<UserPostRespVO> userPostRespVOList = userPostMap.get(userRespVO.getId());
            if (CollUtil.isNotEmpty(userPostRespVOList)) {
                userRespVO.setPostIds(userPostRespVOList.stream().map(UserPostRespVO::getPostId).collect(Collectors.toSet()));
            }
        });
        return new PageResult<>(respList, pageResult.getTotal());
    }

    @Override
    public UserRespVO getUser(Long id) {
        if (id == null) {
            return null;
        }
        AdminUserDO user = userMapper.selectById(id);
        if (user == null) {
            return null;
        }
        return assembleUserRespVO(user);
    }

    private SaasUserDO selectSaasUserOnMaster(Long saasUserId) {
        if (saasUserId == null) {
            return null;
        }
        return executeOnMasterOutsideTx(() -> saasUserMapper.selectById(saasUserId));
    }

    private List<SaasUserDO> selectSaasUsersOnMaster(Collection<Long> saasUserIds) {
        if (CollUtil.isEmpty(saasUserIds)) {
            return Collections.emptyList();
        }
        return executeOnMasterOutsideTx(() -> saasUserMapper.selectBatchIds(saasUserIds));
    }

    /**
     * 在当前线程存在活跃租户事务时，挂起该事务并显式切换至 master 数据源再查询
     * 控制面全局表 system_saas_user，避免 dynamic-datasource 仍路由到租户库。
     */
    private <T> T executeOnMasterOutsideTx(java.util.function.Supplier<T> action) {
        java.util.function.Supplier<T> withMasterDs = () -> {
            DynamicDataSourceContextHolder.push(DataSourceEnum.MASTER);
            try {
                return action.get();
            } finally {
                DynamicDataSourceContextHolder.poll();
            }
        };
        if (!TransactionSynchronizationManager.isActualTransactionActive()) {
            return withMasterDs.get();
        }
        PlatformTransactionManager txManager = transactionManagerProvider != null
                ? transactionManagerProvider.getIfAvailable()
                : null;
        if (txManager == null) {
            return withMasterDs.get();
        }
        TransactionTemplate tpl = new TransactionTemplate(txManager);
        tpl.setPropagationBehavior(TransactionDefinition.PROPAGATION_NOT_SUPPORTED);
        tpl.setReadOnly(true);
        return tpl.execute(status -> withMasterDs.get());
    }

    private UserRespVO assembleUserRespVO(AdminUserDO user) {
        UserRespVO vo = BeanUtils.toBean(user, UserRespVO.class);
        if (user.getSaasUserId() != null) {
            SaasUserDO saasUser = selectSaasUserOnMaster(user.getSaasUserId());
            if (saasUser != null) {
                vo.setUsername(saasUser.getUsername());
                vo.setMobile(saasUser.getMobile());
                vo.setSex(saasUser.getSex());
                vo.setEmail(saasUser.getUsername());
            }
        }
        return vo;
    }

    private List<UserRespVO> assembleUserRespVOList(List<AdminUserDO> users) {
        Set<Long> saasUserIds = users.stream()
                .map(AdminUserDO::getSaasUserId)
                .filter(Objects::nonNull)
                .collect(Collectors.toSet());
        Map<Long, SaasUserDO> saasUserMap = CollUtil.isEmpty(saasUserIds)
                ? Collections.emptyMap()
                : selectSaasUsersOnMaster(saasUserIds).stream()
                        .collect(Collectors.toMap(SaasUserDO::getId, item -> item, (a, b) -> a));
        return users.stream().map(user -> {
            UserRespVO vo = BeanUtils.toBean(user, UserRespVO.class);
            SaasUserDO saasUser = user.getSaasUserId() != null ? saasUserMap.get(user.getSaasUserId()) : null;
            if (saasUser != null) {
                vo.setUsername(saasUser.getUsername());
                vo.setMobile(saasUser.getMobile());
                vo.setSex(saasUser.getSex());
                vo.setEmail(saasUser.getUsername());
            }
            return vo;
        }).collect(Collectors.toList());
    }

    @Override
    public List<AdminUserDO> getUserListByDeptIds(Collection<Long> deptIds) {
        if (CollUtil.isEmpty(deptIds)) {
            return Collections.emptyList();
        }
        return userMapper.selectListByDeptIds(deptIds);
    }

    @Override
    public List<AdminUserDO> getUserListByPostIds(Collection<Long> postIds) {
        if (CollUtil.isEmpty(postIds)) {
            return Collections.emptyList();
        }
        Set<Long> userIds = convertSet(userPostMapper.selectListByPostIds(postIds), UserPostDO::getUserId);
        if (CollUtil.isEmpty(userIds)) {
            return Collections.emptyList();
        }
        return userMapper.selectBatchIds(userIds);
    }

    @Override
    public List<AdminUserDO> getUserList(Collection<Long> ids) {
        if (CollUtil.isEmpty(ids)) {
            return Collections.emptyList();
        }
        return userMapper.selectBatchIds(ids);
    }

    @Override
    public void validateUserList(Collection<Long> ids) {
        if (CollUtil.isEmpty(ids)) {
            return;
        }
        // 获得岗位信息
        List<AdminUserDO> users = userMapper.selectBatchIds(ids);
        Map<Long, AdminUserDO> userMap = CollectionUtils.convertMap(users, AdminUserDO::getId);
        // 校验
        ids.forEach(id -> {
            AdminUserDO user = userMap.get(id);
            if (user == null) {
                throw exception(USER_NOT_EXISTS);
            }
            if (!CommonStatusEnum.ENABLE.getStatus().equals(user.getStatus())) {
                throw exception(USER_IS_DISABLE, user.getNickname());
            }
        });
    }

    @Override
    public List<AdminUserDO> getUserListByNickname(String nickname) {
        return userMapper.selectListByNickname(nickname);
    }

    /**
     * 获得部门条件：查询指定部门的子部门编号们，包括自身，对应部门所有用户编号集合
     * @param deptId 部门编号
     * @return 对应部门所有用户编号集合
     */
    private Set<Long> getDeptConditionUserIds(Long deptId) {
        if (deptId == null) {
            return Collections.emptySet();
        }
        Set<Long> deptIds = convertSet(deptService.getChildDeptList(deptId), DeptDO::getId);
        // 包括自身
        deptIds.add(deptId);
        return userDeptMapper.selectListByDeptIds(deptIds).stream().map(UserDeptDO::getUserId).collect(Collectors.toSet());
    }

    /**
     * 新增时的校验
     * @param username SaaS用户表的邮箱账号
     * @param mobile SaaS表的手机号
     * @param deptIdList 部门编号数组
     * @param postIds 多个岗位编号
     */
    private void validateUserForCreate(String username, String mobile,
                                       Set<Long> deptIdList, Set<Long> postIds) {
        // 关闭数据权限，避免因为没有数据权限，查询不到数据，进而导致唯一校验不正确
        DataPermissionUtils.executeIgnore(() -> {
            // 校验邮箱账号在SaaS用户表中是否存在,以及是否被其它账号绑定了
            validateUsernameExists(username, mobile);
            // 校验部门处于开启状态
            deptService.validateDeptList(deptIdList);
            // 校验岗位处于开启状态
            postService.validatePostList(postIds);
        });
    }

    private void validateUserForUpdate(Long id, Set<Long> deptIdList, Set<Long> postIds) {
        // 关闭数据权限，避免因为没有数据权限，查询不到数据，进而导致唯一校验不正确
        DataPermissionUtils.executeIgnore(() -> {
            // 校验用户存在
            validateUserExists(id);
            // 校验部门处于开启状态
            deptService.validateDeptList(deptIdList);
            // 校验岗位处于开启状态
            postService.validatePostList(postIds);
        });
    }

    /**
     * 判断用户是否存在以及否是租户管理员
     */
    @VisibleForTesting
    void validateUserExists(Long id) {
        if (id == null) {
            return;
        }
        AdminUserDO user = userMapper.selectById(id);
        if (user == null) {
            throw exception(USER_NOT_EXISTS);
        }
    }

    /**
     * 一般用于自己操作自己
     * @param id 用户id
     */
    @VisibleForTesting
    AdminUserDO validateAdminUserExists(Long id) {
        if (id == null) {
            return null;
        }
        AdminUserDO user = userMapper.selectById(id);
        if (user == null) {
            throw exception(USER_NOT_EXISTS);
        }
        return user;
    }

    /**
     * 校验邮箱账号在SaaS用户表中是否存在,以及是否被其它账号绑定了
     * @param username saas用户表中的邮箱账号
     * @param mobile saas用户表中的手机号
     */
    @VisibleForTesting
    void validateUsernameExists(String username, String mobile) {
        // 校验是否存在
        if (StrUtil.isAllBlank(username, mobile)) {
            throw exception(USER_CREATE_SAAS_EXISTS);
        }
        SaasUserDO userNameSaasDO = StrUtil.isNotBlank(username) ? saasUserMapper.selectByUsername(username) : null;
        SaasUserDO mobileSaasDO = StrUtil.isNotBlank(mobile) ? saasUserMapper.selectByMobile(mobile) : null;
        // 邮箱与手机号分别命中不同平台账号时直接阻断，防止串号与手机号静默丢失
        if (userNameSaasDO != null && mobileSaasDO != null
                && !Objects.equals(userNameSaasDO.getId(), mobileSaasDO.getId())) {
            throw exception(USER_EMAIL_MOBILE_MISMATCH);
        }
        if (Objects.nonNull(userNameSaasDO)) {
            // 校验是否被其它账号已绑定
            validateSaasUserIdUnique(userNameSaasDO.getId());
        }
        if (Objects.nonNull(mobileSaasDO)) {
            // 校验是否被其它账号已绑定
            validateSaasUserIdUnique(mobileSaasDO.getId());
        }
    }

    /**
     * 校验当前SaaS体系用户是否被其它用户绑定
     * @param saasUserId SaaS体系用户id
     */
    @VisibleForTesting
    void validateSaasUserIdUnique(Long saasUserId) {
        if (saasUserId == null) {
            return;
        }
        AdminUserDO user = userMapper.selectByTenantIdAndSaasUserId(TenantContextHolder.getTenantId(), saasUserId);
        if (user == null) {
            return;
        }
        throw exception(USER_SAAS_ID_UNIQUE, user.getNickname());
    }

    /**
     * 校验旧密码
     * @param id          用户 id
     * @param oldPassword 旧密码
     */
    @VisibleForTesting
    void validateOldPassword(Long id, String oldPassword) {
        SaasUserDO user = saasUserMapper.selectById(id);
        if (user == null) {
            throw exception(USER_NOT_EXISTS);
        }
        if (!isPasswordMatch(oldPassword, user.getPassword())) {
            throw exception(USER_PASSWORD_FAILED);
        }
    }

//    @Override
//    @Transactional(rollbackFor = Exception.class) // 添加事务，异常则回滚所有导入
//    public UserImportRespVO importUserList(List<UserImportExcelVO> importUsers, boolean isUpdateSupport) {
//        if (CollUtil.isEmpty(importUsers)) {
//            throw exception(USER_IMPORT_LIST_IS_EMPTY);
//        }
//        UserImportRespVO respVO = UserImportRespVO.builder().createUsernames(new ArrayList<>())
//                .updateUsernames(new ArrayList<>()).failureUsernames(new LinkedHashMap<>()).build();
//        importUsers.forEach(importUser -> {
//            // 校验，判断是否有不符合的原因
//            try {
//                validateUserForCreateOrUpdate(null, null, importUser.getMobile(), importUser.getEmail(),
//                        importUser.getDeptId(), null);
//            } catch (ServiceException ex) {
//                respVO.getFailureUsernames().put(importUser.getUsername(), ex.getMessage());
//                return;
//            }
//            // 判断如果不存在，在进行插入
//            AdminUserDO existUser = userMapper.selectByUsername(importUser.getUsername());
//            if (existUser == null) {
//                userMapper.insert(BeanUtils.toBean(importUser, AdminUserDO.class)
//                        .setPassword(encodePassword(userInitPassword)).setPostIds(new HashSet<>())); // 设置默认密码及空岗位编号数组
//                respVO.getCreateUsernames().add(importUser.getUsername());
//                return;
//            }
//            // 如果存在，判断是否允许更新
//            if (!isUpdateSupport) {
//                respVO.getFailureUsernames().put(importUser.getUsername(), USER_USERNAME_EXISTS.getMsg());
//                return;
//            }
//            AdminUserDO updateUser = BeanUtils.toBean(importUser, AdminUserDO.class);
//            updateUser.setId(existUser.getId());
//            userMapper.updateById(updateUser);
//            respVO.getUpdateUsernames().add(importUser.getUsername());
//        });
//        return respVO;
//    }

    @Override
    public List<AdminUserDO> getUserListByStatus(Integer status) {
        return userMapper.selectListByStatus(status);
    }

    @Override
    public boolean isPasswordMatch(String rawPassword, String encodedPassword) {
        return passwordEncoder.matches(rawPassword, encodedPassword);
    }

    @Override
    public List<MyTenantRespVO> getMyTenantList() {
        AdminUserDO user = userMapper.selectById(getLoginUserId());
        if (user == null) {
            return Collections.emptyList();
        }
        Long saasUserId = user.getSaasUserId();
        Map<Long, AdminUserDO> userByTenantId = new LinkedHashMap<>();
        if (user.getTenantId() != null) {
            userByTenantId.put(user.getTenantId(), user);
        }

        // 1. 扫描平台共享池（master）中归属该 SaaS 用户的全部租户成员
        TenantUtils.executeIgnore(() -> DataPermissionUtils.executeIgnore(() -> {
            List<AdminUserDO> sharedUsers = userMapper.selectList(AdminUserDO::getSaasUserId, saasUserId);
            if (CollUtil.isNotEmpty(sharedUsers)) {
                for (AdminUserDO u : sharedUsers) {
                    if (u != null && u.getTenantId() != null) {
                        userByTenantId.putIfAbsent(u.getTenantId(), u);
                    }
                }
            }
        }));

        // 2. 扫描独立库 / 分组库 / 远端专有库租户，避免清完共享库残留数据后遗漏独立库企业
        TenantDataSourceRouter router = tenantDataSourceRouterProvider.getIfAvailable();
        if (router != null) {
            List<Long> allTenantIds = tenantApi.getTenantIdList();
            if (CollUtil.isNotEmpty(allTenantIds)) {
                for (Long tid : allTenantIds) {
                    if (tid == null || userByTenantId.containsKey(tid)) {
                        continue;
                    }
                    try {
                        TenantDataSourceRoute route = router.resolveRoute(tid);
                        if (route == null || route.getIsolationMode() == TenantIsolationModeEnum.SHARED_POOL) {
                            continue;
                        }
                        TenantUtils.execute(tid, () -> DataPermissionUtils.executeIgnore(() -> {
                            AdminUserDO dedicatedUser = userMapper.selectByTenantIdAndSaasUserId(tid, saasUserId);
                            if (dedicatedUser != null) {
                                userByTenantId.put(tid, dedicatedUser);
                            }
                        }));
                    } catch (Exception e) {
                        log.warn("[getMyTenantList] 查询独立库租户成员失败，已跳过以防影响主列表: tenantId={}, error={}",
                                tid, e.getMessage());
                    }
                }
            }
        }

        // 3. 统一在控制面组装租户元信息
        List<MyTenantRespVO> tenantList = new ArrayList<>();
        for (AdminUserDO userDO : userByTenantId.values()) {
            TenantRespDTO tenantRespDTO = tenantService.getTenantById(userDO.getTenantId());
            if (Objects.isNull(tenantRespDTO)) {
                continue;
            }
            MyTenantRespVO tenant = new MyTenantRespVO();
            tenant.setId(tenantRespDTO.getId());
            tenant.setTenantName(tenantRespDTO.getName());
            tenant.setStatus(CommonStatusEnum.isEnable(tenantRespDTO.getStatus()) ? "正常" : "禁用");
            tenant.setUserStatus(userDO.getStatus());
            tenant.setWaitingConfirm(CommonStatusEnum.isAwait(userDO.getStatus()));
            tenant.setLoginDate(userDO.getLoginDate());
            tenantList.add(tenant);
        }
        return tenantList;
    }

    @Override
    public List<UserDeptRespVO> getMyEnableDeptList() {
        // 关闭数据权限，避免因为没有数据权限，查询不到数据
        DataPermission dataPermission = getDisableDataPermissionDisable();
        DataPermissionContextHolder.add(dataPermission);
        try {
            AdminUserDO user = userMapper.selectById(getLoginUserId());
            if (user == null) {
                return Collections.emptyList();
            }
            List<UserDeptRespVO> list = userDeptMapper.selectListByUserIds(Collections.singleton(user.getId()));
            if (CollUtil.isEmpty(list)) {
                return Collections.emptyList();
            }
            Map<Long, DeptDO> deptMap = deptService.getDeptMap(convertSet(list, UserDeptRespVO::getDeptId));
            return list.stream()
                    .filter(item -> {
                        DeptDO dept = deptMap.get(item.getDeptId());
                        return dept != null && CommonStatusEnum.ENABLE.getStatus().equals(dept.getStatus());
                    })
                    .collect(Collectors.toList());
        } finally {
            DataPermissionContextHolder.remove();
        }
    }

    @Override
    public Set<Long> getUserDeptIds(Long userId) {
        if (userId == null) {
            return Collections.emptySet();
        }
        DataPermission dataPermission = getDisableDataPermissionDisable();
        DataPermissionContextHolder.add(dataPermission);
        try {
            List<UserDeptRespVO> list = userDeptMapper.selectListByUserIds(Collections.singleton(userId));
            if (CollUtil.isEmpty(list)) {
                return Collections.emptySet();
            }
            return convertSet(list, UserDeptRespVO::getDeptId);
        } finally {
            DataPermissionContextHolder.remove();
        }
    }

    @Override
    public void updateUserValidate(Long id) {
        // 关闭数据权限，避免因为没有数据权限，查询不到数据，进而导致唯一校验不正确
        DataPermissionUtils.executeIgnore(() -> {
            // 校验用户存在
            validateUserExists(id);
        });
    }

    @Override
    public void updateUserValidateTenantAdmin(Long id) {
        // 关闭数据权限，避免因为没有数据权限，查询不到数据，进而导致唯一校验不正确
        DataPermissionUtils.executeIgnore(() -> {
            if (id == null) {
                return;
            }
            AdminUserDO user = userMapper.selectById(id);
            if (user == null) {
                throw exception(USER_NOT_EXISTS);
            }
            // 校验账户配合
            tenantService.handleTenantInfo(tenant -> {
                if (id.equals(tenant.getContactUserId())) {
                    throw exception(USER_ADMIN);
                }
            });
        });
    }

    @Override
    public boolean hasTenantAdmin(Long id) {
        AtomicBoolean hasTenantAdmin = new AtomicBoolean(false);
        // 关闭数据权限，避免因为没有数据权限，查询不到数据，进而导致唯一校验不正确
        DataPermissionUtils.executeIgnore(() -> {
            if (id == null) {
                return;
            }
            AdminUserDO user = userMapper.selectById(id);
            if (user == null) {
                return;
            }
            // 校验账户配合
            tenantService.handleTenantInfo(tenant -> {
                if (id.equals(tenant.getContactUserId())) {
                    hasTenantAdmin.set(true);
                }
            });
        });
        return hasTenantAdmin.get();
    }

    /**
     * 对密码进行加密
     *
     * @param password 密码
     * @return 加密后的密码
     */
    private String encodePassword(String password) {
        return passwordEncoder.encode(password);
    }

}
