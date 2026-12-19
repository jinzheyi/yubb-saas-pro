package com.shengyu.module.bpm.service;

import com.baomidou.mybatisplus.extension.plugins.pagination.Page;
import com.shengyu.module.bpm.controller.admin.vo.dto.TaskTransferConfigureDTO;
import com.shengyu.module.bpm.controller.admin.vo.dto.TaskTransferConfigureQueryDTO;
import com.shengyu.module.bpm.controller.admin.vo.vo.TaskTransferConfigureVO;
import com.shengyu.module.bpm.controller.admin.vo.vo.TaskTransferVO;
import com.shengyu.framework.bpm.core.core.IBaseService;
import com.shengyu.module.bpm.dal.dataobject.BpmTransferConfigure;
import java.util.List;

/**
 * 流程转办配置 服务
 *
 * @author 圣钰科技
 * @since 2025-08-17
 */
public interface IBpmTransferConfigureService extends IBaseService<BpmTransferConfigure> {

    /**
     * 获取指定用户ID流程转办配置
     */
    TaskTransferConfigureVO getInfoByUserId(String userId);

    /**
     * 保存指定用户ID流程转办配置
     */
    boolean saveInfo(TaskTransferConfigureDTO dto);

    /**
     * 我的流程转办配置
     */
    TaskTransferConfigureVO getMyConfigure();

    /**
     * 保存我的流程转办配置
     */
    boolean saveMyConfigure(TaskTransferConfigureDTO dto);

    /**
     * 获取用户指定转办处理（不限定流程）
     */
    TaskTransferVO getTaskTransfer(String userId);

    /**
     * 获取用户指定转办处理，并按代理配置的“生效流程范围”过滤。
     *
     * @param userId    被代理用户 ID
     * @param processId 当前流程实例对应的流程定义 ID（BpmProcess.id），为空时不匹配任何设置了流程范围的配置
     */
    TaskTransferVO getTaskTransfer(String userId, Long processId);

    /**
     * 分页查询流程转办配置
     *
     * @param page 分页参数
     * @param queryDTO 查询条件
     * @return 分页结果
     */
    Page<TaskTransferConfigureVO> page(Page<TaskTransferConfigureQueryDTO> page, TaskTransferConfigureQueryDTO queryDTO);

    /**
     * 根据ID获取流程转办配置
     *
     * @param id 配置ID
     * @return 配置信息
     */
    TaskTransferConfigureVO getVOById(Long id);

    /**
     * 新增流程转办配置
     *
     * @param dto 配置信息
     * @return 是否成功
     */
    boolean create(TaskTransferConfigureDTO dto);

    /**
     * 更新流程转办配置
     *
     * @param dto 配置信息
     * @return 是否成功
     */
    boolean update(TaskTransferConfigureDTO dto);

    /**
     * 批量删除流程转办配置
     *
     * @param ids 配置 ID 列表
     * @return 是否成功
     */
    boolean deleteByIds(List<Long> ids);

    /**
     * 切换启用/禁用状态
     *
     * @param id 配置 ID
     * @param enable 启用状态（1=启用 0=禁用）
     * @return 是否成功
     */
    boolean toggleEnable(Long id, Integer enable);
}

