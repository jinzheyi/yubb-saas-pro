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
import com.shengyu.module.bpm.controller.admin.vo.dto.TaskTransferConfigureDTO;
import com.shengyu.module.bpm.controller.admin.vo.dto.TaskTransferConfigureQueryDTO;
import com.shengyu.module.bpm.controller.admin.vo.vo.TaskTransferConfigureVO;
import com.shengyu.module.bpm.controller.admin.vo.vo.TaskTransferVO;
import com.shengyu.module.bpm.dal.mysql.BpmTransferConfigureMapper;
import com.shengyu.module.bpm.service.IBpmTransferConfigureService;
import com.shengyu.framework.bpm.core.assist.DateUtils;
import com.shengyu.framework.bpm.core.core.BaseServiceImpl;
import com.shengyu.framework.bpm.common.util.BpmAssert;
import com.shengyu.framework.bpm.common.base.core.util.FlowBeanUtils;
import com.shengyu.module.bpm.dal.dataobject.BpmTransferConfigure;
import java.time.LocalDateTime;
import java.util.Collection;
import java.util.Collections;
import java.util.List;
import java.util.Map;
import java.util.Objects;
import java.util.Set;
import java.util.stream.Collectors;
import javax.annotation.Resource;
import com.shengyu.framework.security.core.LoginUser;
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

    @Override
    public TaskTransferConfigureVO getInfoByUserId(String userId) {
        BpmTransferConfigure ftc = this.getByUserId(userId);
        if (null != ftc) {
            TaskTransferConfigureVO vo = ftc.convert(TaskTransferConfigureVO.class);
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
        BpmAssert.isTrue(Objects.equals(userId, dto.getTransferId()), "转办人员不能设置为自己");
        boolean paramsIsNull = null == dto.getBeginTime() || null == dto.getEndTime()
                || null == dto.getTransferId();
        BpmTransferConfigure ftc = dto.convert(BpmTransferConfigure.class);
        BpmTransferConfigure dbFtc = this.getByUserId(userId);
        if (null != dbFtc) {
            if (paramsIsNull) {
                // 删除
                return super.removeById(dbFtc.getId());
            }

            // 更新
            ftc.setId(dbFtc.getId());
            ftc.setUserId(userId);
            return super.updateById(ftc);
        }

        // 保存
        BpmAssert.isTrue(paramsIsNull, "转办时间或待办人不能为空");
        ftc.setUserId(userId);
        return super.save(ftc);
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
        BpmTransferConfigure flwTransferConfigure = baseMapper.selectBpmTransferConfigureByUserId(
          userId, DateUtils.toDate(LocalDateTime.now()), 1);
        // 如果没有找到有效配置，返回null
        if (flwTransferConfigure == null) {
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

    @Override
    public Page<TaskTransferConfigureVO> page(Page<TaskTransferConfigureQueryDTO> page, TaskTransferConfigureQueryDTO queryDTO) {
        // 构建查询条件
        LambdaQueryWrapper<BpmTransferConfigure> queryWrapper = Wrappers.<BpmTransferConfigure>lambdaQuery()
                .eq(StrUtil.isNotBlank(queryDTO.getUserId()), BpmTransferConfigure::getUserId, queryDTO.getUserId())
                .eq(StrUtil.isNotBlank(queryDTO.getTransferId()), BpmTransferConfigure::getTransferId, queryDTO.getTransferId())
                .eq(queryDTO.getEnable() != null, BpmTransferConfigure::getEnable, queryDTO.getEnable())
                .orderByDesc(BpmTransferConfigure::getCreateTime);

        // 执行分页查询
        Page<BpmTransferConfigure> entityPage = new Page<>(page.getCurrent(), page.getSize());
        IPage<BpmTransferConfigure> resultPage = super.page(entityPage, queryWrapper);
        entityPage = (Page<BpmTransferConfigure>) resultPage;

        // 转换为VO并填充用户名称
        Page<TaskTransferConfigureVO> voPage = FlowBeanUtils.copyPage(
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
        TaskTransferConfigureVO vo = FlowBeanUtils.toBean(entity, TaskTransferConfigureVO.class);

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

        // 校验转办人不能是自己
        BpmAssert.isTrue(Objects.equals(dto.getUserId(), dto.getTransferId()), "转办人员不能设置为自己");

        BpmTransferConfigure entity = FlowBeanUtils.toBean(dto, BpmTransferConfigure.class);
        // 默认启用
        if (entity.getEnable() == null) {
            entity.setEnable(1);
        }
        return super.save(entity);
    }

    @Override
    public boolean update(TaskTransferConfigureDTO dto) {
        // 校验ID存在性
        BpmTransferConfigure existing = super.checkById(dto.getId());

        // 校验userId唯一性（排除自己）
        this.checkUserIdUnique(dto.getUserId(), dto.getId());

        // 校验转办人不能是自己
        BpmAssert.isTrue(Objects.equals(dto.getUserId(), dto.getTransferId()), "转办人员不能设置为自己");

        BpmTransferConfigure entity = FlowBeanUtils.toBean(dto, BpmTransferConfigure.class);
        entity.setId(existing.getId());
        // 默认启用
        if (entity.getEnable() == null) {
            entity.setEnable(1);
        }
        return super.updateById(entity);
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
        entity.setEnable(enable);
        return super.updateById(entity);
    }
}

