package com.shengyu.module.bpm.service.impl;

import cn.hutool.core.collection.CollUtil;
import cn.hutool.core.util.StrUtil;
import com.baomidou.mybatisplus.core.conditions.query.LambdaQueryWrapper;
import com.baomidou.mybatisplus.core.metadata.IPage;
import com.baomidou.mybatisplus.core.toolkit.Wrappers;
import com.baomidou.mybatisplus.extension.plugins.pagination.Page;
import com.shengyu.framework.common.pojo.CommonResult;
import com.shengyu.module.bpm.framework.bpm.BpmSystemUserHelper;
import com.shengyu.module.bpm.framework.bpm.UserSession;
import com.shengyu.module.system.api.user.dto.AdminUserRespDTO;
import com.shengyu.framework.bpm.common.enums.ActorType;
import com.shengyu.framework.bpm.core.entity.BpmExtInstance;
import com.shengyu.framework.bpm.core.entity.BpmTaskActor;
import com.shengyu.framework.bpm.core.mapper.BpmExtInstanceMapper;
import com.shengyu.framework.bpm.core.mapper.BpmTaskActorMapper;
import com.shengyu.module.bpm.controller.admin.vo.dto.TaskAssigneeDTO;
import com.shengyu.module.bpm.controller.admin.vo.dto.TaskTransferConfigureDTO;
import com.shengyu.module.bpm.controller.admin.vo.dto.TaskTransferConfigureQueryDTO;
import com.shengyu.module.bpm.controller.admin.vo.dto.TaskTransferDTO;
import com.shengyu.module.bpm.controller.admin.vo.vo.TaskTransferConfigureVO;
import com.shengyu.module.bpm.controller.admin.vo.vo.TaskTransferVO;
import com.shengyu.module.bpm.dal.mysql.BpmTransferConfigureMapper;
import com.shengyu.module.bpm.service.IBpmProcessTaskService;
import com.shengyu.module.bpm.service.IBpmTransferConfigureService;
import com.shengyu.framework.bpm.core.assist.DateUtils;
import com.shengyu.framework.bpm.core.core.BaseServiceImpl;
import com.shengyu.framework.bpm.common.util.BpmAssert;
import com.shengyu.framework.bpm.common.base.core.util.BpmBeanUtils;
import com.shengyu.module.bpm.dal.dataobject.BpmTransferConfigure;
import java.time.LocalDateTime;
import java.util.Collections;
import java.util.HashSet;
import java.util.List;
import java.util.Map;
import java.util.Objects;
import java.util.Set;
import java.util.stream.Collectors;
import jakarta.annotation.Resource;
import com.shengyu.framework.security.core.LoginUser;
import org.springframework.context.annotation.Lazy;
import org.springframework.stereotype.Service;

/**
 * 流程转办配置 服务实现
 *
 * @author 圣钰科技
 * @since 2025-08-17
 */
@Service
public class BpmTransferConfigureServiceImpl extends
  BaseServiceImpl<BpmTransferConfigureMapper, BpmTransferConfigure> implements
  IBpmTransferConfigureService {

    @Resource
    private BpmSystemUserHelper bpmSystemUserHelper;
    @Resource
    private BpmTaskActorMapper bpmTaskActorMapper;
    @Lazy
    @Resource
    private IBpmProcessTaskService processTaskService;
    @Resource
    private com.shengyu.module.bpm.dal.mysql.BpmProcessExtMapper bpmProcessExtMapper;
    @org.springframework.beans.factory.annotation.Autowired(required = false)
    private BpmExtInstanceMapper bpmExtInstanceMapper;

    @Override
    public TaskTransferConfigureVO getInfoByUserId(String userId) {
        BpmTransferConfigure ftc = this.getByUserId(userId);
        if (null != ftc) {
            TaskTransferConfigureVO vo = com.shengyu.framework.bpm.common.base.core.util.BpmBeanUtils.toBean(ftc, TaskTransferConfigureVO.class);
            AdminUserRespDTO user = bpmSystemUserHelper.getUser(vo.getTransferId());
            if (user != null) {
                vo.setTransferName(user.getNickname());
            }
            return vo;
        }
        return null;
    }

    @Override
    public boolean saveInfo(TaskTransferConfigureDTO dto) {
        String userId = dto.getUserId();
        BpmAssert.isEmpty(userId, "指定用户ID不能为空");
        boolean transferIdEmpty = cn.hutool.core.text.CharSequenceUtil.isBlank(dto.getTransferId());
        BpmTransferConfigure dbFtc = this.getByUserId(userId);
        // 仅当明确清空代理人（transferId 为空）时视为删除已有委托配置；
        // 起止时间为空分别代表“立即生效”和“长期有效”，绝不静默删库。
        if (transferIdEmpty) {
            if (null != dbFtc) {
                return super.removeById(dbFtc.getId());
            }
            BpmAssert.isTrue(true, "代理人不能为空");
        }
        if (dto.getBeginTime() == null) {
            dto.setBeginTime(DateUtils.toDate(LocalDateTime.now()));
        }
        if (dto.getEndTime() == null) {
            dto.setEndTime(DateUtils.toDate(LocalDateTime.of(2099, 12, 31, 23, 59, 59)));
        }
        BpmTransferConfigure ftc = com.shengyu.framework.bpm.common.base.core.util.BpmBeanUtils.toBean(dto, BpmTransferConfigure.class);
        if (ftc.getEnable() == null) {
            ftc.setEnable(1);
        }
        if (null != dbFtc) {
            validateTransferRule(userId, dto.getTransferId(), dto.getBeginTime(), dto.getEndTime());

            // 更新
            ftc.setId(dbFtc.getId());
            ftc.setUserId(userId);
            boolean updated = super.updateById(ftc);
            if (updated) {
                transferExistingTasksIfNeeded(ftc);
            }
            return updated;
        }

        // 保存
        validateTransferRule(userId, dto.getTransferId(), dto.getBeginTime(), dto.getEndTime());
        ftc.setUserId(userId);
        boolean saved = super.save(ftc);
        if (saved) {
            transferExistingTasksIfNeeded(ftc);
        }
        return saved;
    }

    @Override
    public TaskTransferConfigureVO getMyConfigure() {
        LoginUser userSession = UserSession.getLoginUser();
        return this.getInfoByUserId(String.valueOf(userSession.getId()));
    }

    @Override
    public boolean saveMyConfigure(TaskTransferConfigureDTO dto) {
        LoginUser userSession = UserSession.getLoginUser();
        // 默认设置当前用户
        dto.setUserId(String.valueOf(userSession.getId()));
        return this.saveInfo(dto);
    }

    private BpmTransferConfigure getByUserId(String userId) {
        List<BpmTransferConfigure> ftcList = super.list(Wrappers.<BpmTransferConfigure>lambdaQuery()
                .eq(BpmTransferConfigure::getUserId, userId));
        return CollUtil.isEmpty(ftcList) ? null : ftcList.get(0);
    }

    @Override
    public TaskTransferVO getTaskTransfer(String userId) {
        return getTaskTransfer(userId, null);
    }

    @Override
    public TaskTransferVO getTaskTransfer(String userId, Long processId) {
        BpmTransferConfigure flwTransferConfigure = baseMapper.selectBpmTransferConfigureByUserId(
          userId, DateUtils.toDate(LocalDateTime.now()), 1);
        // 如果没有找到有效配置，返回null
        if (flwTransferConfigure == null) {
            return null;
        }
        // 生效流程范围过滤：为空/null 表示全部流程；配置了范围则必须命中当前流程
        if (!matchesProcessScope(flwTransferConfigure.getProcessScope(), processId)) {
            return null;
        }
        AdminUserRespDTO user = bpmSystemUserHelper.getUser(flwTransferConfigure.getTransferId());
        if (user == null) {
            return null;
        }
        TaskTransferVO vo = new TaskTransferVO();
        vo.setId(String.valueOf(user.getId()));
        vo.setUsername(user.getNickname());
        return vo;
    }

    /**
     * 判断代理配置的生效流程范围（逗号分隔的 processKey，兼容 JSON 数组格式）是否包含当前流程。
     */
    private boolean matchesProcessScope(String processScope, Long processId) {
        if (StrUtil.isBlank(processScope)) {
            return true;
        }
        if (processId == null) {
            // 配置了范围但无法确定当前流程，按不匹配处理，避免越权代理
            return false;
        }
        com.shengyu.framework.bpm.core.entity.BpmProcess process = bpmProcessExtMapper.selectById(processId);
        if (process == null || StrUtil.isBlank(process.getProcessKey())) {
            return false;
        }
        String normalized = processScope.trim();
        if (normalized.startsWith("[")) {
            normalized = normalized.replaceAll("[\\[\\]\"]", "");
        }
        String currentKey = process.getProcessKey().trim();
        for (String key : normalized.split(",")) {
            if (StrUtil.isNotBlank(key) && key.trim().equalsIgnoreCase(currentKey)) {
                return true;
            }
        }
        return false;
    }

    @Override
    public Page<TaskTransferConfigureVO> page(Page<TaskTransferConfigureQueryDTO> page, TaskTransferConfigureQueryDTO queryDTO) {
        // 构建查询条件
        LambdaQueryWrapper<BpmTransferConfigure> queryWrapper = Wrappers.<BpmTransferConfigure>lambdaQuery()
                .eq(queryDTO != null && StrUtil.isNotBlank(queryDTO.getUserId()), BpmTransferConfigure::getUserId, queryDTO != null ? queryDTO.getUserId() : null)
                .eq(queryDTO != null && StrUtil.isNotBlank(queryDTO.getTransferId()), BpmTransferConfigure::getTransferId, queryDTO != null ? queryDTO.getTransferId() : null)
                .eq(queryDTO != null && queryDTO.getEnable() != null, BpmTransferConfigure::getEnable, queryDTO != null ? queryDTO.getEnable() : null)
                .orderByDesc(BpmTransferConfigure::getCreateTime);

        // 执行分页查询
        Page<BpmTransferConfigure> entityPage = new Page<>(page.getCurrent(), page.getSize());
        IPage<BpmTransferConfigure> resultPage = super.page(entityPage, queryWrapper);
        entityPage = (Page<BpmTransferConfigure>) resultPage;

        // 转换为VO并填充用户名称
        Page<TaskTransferConfigureVO> voPage = BpmBeanUtils.copyPage(
            entityPage, 
            TaskTransferConfigureVO.class
        );

        if (CollUtil.isNotEmpty(voPage.getRecords())) {
            // 收集所有需要查询的用户ID（userId和transferId）
            Set<String> allUserIds = voPage.getRecords().stream()
                .flatMap(vo -> {
                    Set<String> ids = new java.util.HashSet<>();
                    if (StrUtil.isNotBlank(vo.getUserId())) {
                        ids.add(vo.getUserId());
                    }
                    if (StrUtil.isNotBlank(vo.getTransferId())) {
                        ids.add(vo.getTransferId());
                    }
                    return ids.stream();
                })
                .collect(Collectors.toSet());

            // 批量查询用户信息
            if (CollUtil.isNotEmpty(allUserIds)) {
                Map<String, AdminUserRespDTO> userMap = bpmSystemUserHelper.getUserMap(allUserIds);
                voPage.getRecords().forEach(vo -> {
                    if (StrUtil.isNotBlank(vo.getUserId()) && userMap.containsKey(vo.getUserId())) {
                        vo.setUserName(userMap.get(vo.getUserId()).getNickname());
                    }
                    if (StrUtil.isNotBlank(vo.getTransferId()) && userMap.containsKey(vo.getTransferId())) {
                        vo.setTransferName(userMap.get(vo.getTransferId()).getNickname());
                    }
                });
            }
        }

        return voPage;
    }

    @Override
    public TaskTransferConfigureVO getVOById(Long id) {
        BpmTransferConfigure entity = super.checkById(id);
        TaskTransferConfigureVO vo = BpmBeanUtils.toBean(entity, TaskTransferConfigureVO.class);

        // 填充用户名称
        if (StrUtil.isNotBlank(vo.getUserId())) {
            AdminUserRespDTO user = bpmSystemUserHelper.getUser(vo.getUserId());
            if (user != null) {
                vo.setUserName(user.getNickname());
            }
        }

        // 填充转办人名称
        if (StrUtil.isNotBlank(vo.getTransferId())) {
            AdminUserRespDTO transfer = bpmSystemUserHelper.getUser(vo.getTransferId());
            if (transfer != null) {
                vo.setTransferName(transfer.getNickname());
            }
        }

        return vo;
    }

    @Override
    public boolean create(TaskTransferConfigureDTO dto) {
        // 校验userId唯一性
        this.checkUserIdUnique(dto.getUserId(), null);

        validateTransferRule(dto.getUserId(), dto.getTransferId(), dto.getBeginTime(), dto.getEndTime());

        BpmTransferConfigure entity = BpmBeanUtils.toBean(dto, BpmTransferConfigure.class);
        // 默认启用
        if (entity.getEnable() == null) {
            entity.setEnable(1);
        }
        boolean saved = super.save(entity);
        if (saved) {
            transferExistingTasksIfNeeded(entity);
        }
        return saved;
    }

    @Override
    public boolean update(TaskTransferConfigureDTO dto) {
        // 校验ID存在性
        BpmTransferConfigure existing = super.checkById(dto.getId());

        // 校验userId唯一性（排除自己）
        this.checkUserIdUnique(dto.getUserId(), dto.getId());

        validateTransferRule(dto.getUserId(), dto.getTransferId(), dto.getBeginTime(), dto.getEndTime());

        BpmTransferConfigure entity = BpmBeanUtils.toBean(dto, BpmTransferConfigure.class);
        entity.setId(existing.getId());
        // 默认启用
        if (entity.getEnable() == null) {
            entity.setEnable(1);
        }
        boolean updated = super.updateById(entity);
        if (updated) {
            transferExistingTasksIfNeeded(entity);
        }
        return updated;
    }

    /**
     * 校验代理规则合法性：禁止自代理、时间倒挂以及循环代理链（A -> B -> A）
     */
    private void validateTransferRule(String userId, String transferId, java.util.Date beginTime, java.util.Date endTime) {
        BpmAssert.isTrue(Objects.equals(userId, transferId), "转办人员不能设置为自己");
        if (beginTime != null && endTime != null) {
            BpmAssert.isTrue(beginTime.after(endTime), "代理开始时间不能晚于结束时间");
        }
        Set<String> visited = new HashSet<>();
        visited.add(userId);
        String cursor = transferId;
        for (int hop = 0; hop < 10 && StrUtil.isNotBlank(cursor); hop++) {
            BpmAssert.isTrue(visited.contains(cursor), "检测到循环代理链路（如 A→B→A），请重新选择代理人");
            visited.add(cursor);
            BpmTransferConfigure next = this.getByUserId(cursor);
            if (next == null || (next.getEnable() != null && next.getEnable() == 0)) {
                break;
            }
            cursor = next.getTransferId();
        }
    }

    /**
     * 若开启「同步转交在途待办」且当前配置启用，将委托人名下当前活动任务转交至代理人
     */
    private void transferExistingTasksIfNeeded(BpmTransferConfigure entity) {
        if (entity == null || !Objects.equals(entity.getEnable(), 1)
                || !Objects.equals(entity.getTransferExisting(), 1)
                || StrUtil.isBlank(entity.getUserId())
                || StrUtil.isBlank(entity.getTransferId())) {
            return;
        }
        java.util.Date now = new java.util.Date();
        if (entity.getBeginTime() != null && now.before(entity.getBeginTime())) {
            return;
        }
        if (entity.getEndTime() != null && now.after(entity.getEndTime())) {
            return;
        }
        List<BpmTaskActor> actors = bpmTaskActorMapper.selectList(
            Wrappers.<BpmTaskActor>lambdaQuery()
                .eq(BpmTaskActor::getActorId, entity.getUserId())
                .eq(BpmTaskActor::getActorType, ActorType.user.getValue()));
        if (CollUtil.isEmpty(actors)) {
            return;
        }
        AdminUserRespDTO targetUser = bpmSystemUserHelper.getUser(entity.getTransferId());
        String targetName = targetUser != null ? targetUser.getNickname() : entity.getTransferId();
        boolean hasScope = StrUtil.isNotBlank(entity.getProcessScope());
        Set<Long> handledTaskIds = new HashSet<>();
        for (BpmTaskActor actor : actors) {
            if (actor.getTaskId() == null || !handledTaskIds.add(actor.getTaskId())) {
                continue;
            }
            if (hasScope) {
                Long processId = null;
                if (bpmExtInstanceMapper != null && actor.getInstanceId() != null) {
                    BpmExtInstance extInst = bpmExtInstanceMapper.selectById(actor.getInstanceId());
                    if (extInst != null) {
                        processId = extInst.getProcessId();
                    }
                }
                if (!matchesProcessScope(entity.getProcessScope(), processId)) {
                    continue;
                }
            }
            try {
                TaskTransferDTO transferDTO = new TaskTransferDTO();
                transferDTO.setTaskId(actor.getTaskId());
                transferDTO.setType(0);
                transferDTO.setContent("代理配置生效自动转交");
                TaskAssigneeDTO assignee = new TaskAssigneeDTO();
                assignee.setUserId(entity.getTransferId());
                assignee.setUsername(targetName);
                transferDTO.setAssigneeList(Collections.singletonList(assignee));
                // 已在上层校验当前用户本人或 bpm:transfer:config 管理权限，此处系统级代转传入 isMonitor=true，
                // 避免管理员代配他人委托时被 assertTaskAssignee 静默拦截。
                processTaskService.transfer(transferDTO, true);
            } catch (Exception ignored) {
                // 个别已办结或无权限任务忽略，避免阻断规则保存
            }
        }
    }

    @Override
    public boolean deleteByIds(List<Long> ids) {
        if (CollUtil.isEmpty(ids)) {
            return false;
        }
        return super.removeByIds(ids);
    }

    /**
     * 校验userId唯一性
     * @param userId 用户ID
     * @param excludeId 排除的ID（用于更新时排除自己）
     */
    private void checkUserIdUnique(String userId, Long excludeId) {
        if (StrUtil.isBlank(userId)) {
            return;
        }

        LambdaQueryWrapper<BpmTransferConfigure> queryWrapper = Wrappers.<BpmTransferConfigure>lambdaQuery()
                .eq(BpmTransferConfigure::getUserId, userId)
                .ne(excludeId != null, BpmTransferConfigure::getId, excludeId);

        long count = super.count(queryWrapper);
        BpmAssert.isTrue(count > 0, "该用户已存在转办配置，不能重复添加");
    }

    @Override
    public boolean toggleEnable(Long id, Integer enable) {
        BpmAssert.isEmpty(id, "配置ID不能为空");
        BpmAssert.isEmpty(enable, "启用状态不能为空");
        BpmAssert.isTrue(enable != 0 && enable != 1, "启用状态只能是0或1");

        BpmTransferConfigure entity = super.checkById(id);
        if (Objects.equals(enable, 1)) {
            validateTransferRule(entity.getUserId(), entity.getTransferId(), entity.getBeginTime(), entity.getEndTime());
        }
        entity.setEnable(enable);
        return super.updateById(entity);
    }
}

