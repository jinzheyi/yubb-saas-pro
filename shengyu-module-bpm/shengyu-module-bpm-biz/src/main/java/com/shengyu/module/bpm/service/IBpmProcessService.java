package com.shengyu.module.bpm.service;

import com.baomidou.mybatisplus.extension.plugins.pagination.Page;
import com.shengyu.module.bpm.controller.admin.vo.dto.DestroyInstanceDTO;
import com.shengyu.module.bpm.controller.admin.vo.dto.BpmCategorySortDTO;
import com.shengyu.module.bpm.controller.admin.vo.dto.BpmProcessDTO;
import com.shengyu.module.bpm.controller.admin.vo.dto.BpmProcessHistoryDTO;
import com.shengyu.module.bpm.controller.admin.vo.dto.BpmProcessInstanceDTO;
import com.shengyu.module.bpm.controller.admin.vo.dto.ListCategoryDTO;
import com.shengyu.module.bpm.controller.admin.vo.dto.ProcessListDTO;
import com.shengyu.module.bpm.controller.admin.vo.dto.ProcessStartDTO;
import com.shengyu.module.bpm.controller.admin.vo.dto.monitor.UpdateProcessInfoDTO;
import com.shengyu.module.bpm.controller.admin.vo.dto.monitor.UpdateProcessModelDTO;
import com.shengyu.module.bpm.controller.admin.vo.vo.BpmInstanceSimpleVO;
import com.shengyu.module.bpm.controller.admin.vo.vo.BpmInstanceVO;
import com.shengyu.module.bpm.controller.admin.vo.vo.BpmProcessCategoryVO;
import com.shengyu.framework.bpm.core.core.BpmCreator;
import com.shengyu.framework.bpm.core.core.IBaseService;
import com.shengyu.framework.bpm.core.entity.BpmProcess;
import com.shengyu.module.bpm.api.model.dto.ApiUpdateAssigneeDTO;
import com.shengyu.module.bpm.api.model.dto.ApiUpdateInstanceDTO;
import java.util.List;
import java.util.Map;
import jakarta.validation.constraints.NotNull;

/**
 * 流程分类 服务
 *
 * @author 圣钰科技
 * @since 2023-09-07
 */
public interface IBpmProcessService extends IBaseService<BpmProcess> {

    /**
     * 流程定义历史分页列表
     */
    Page<BpmProcess> pageHistory(Page<BpmProcess> page, BpmProcessHistoryDTO dto);

    /**
     * 属于我得流程实例分页列表
     */
    Page<BpmInstanceVO> pageMyInstance(Page<BpmInstanceVO> page, BpmProcessInstanceDTO dto);

    /**
     * 流程实例列表
     * @param dto 入参
     * @return 流程实例列表
     */
    List<BpmInstanceVO> selectListInstance(@NotNull ProcessListDTO dto);

    /**
     * 流程定义分类查询所在有流程定义列
     *
     * @param dto 入参
     */
    List<BpmProcessCategoryVO> listCategoryAll(ListCategoryDTO dto);

    /**
     * 获取发起分类流程定义列表
     *
     * @param dto 入参
     */
    List<BpmProcessCategoryVO> listLaunch(ListCategoryDTO dto);

    /**
     * 查询满足条件0条子流程列表
     *
     * @param keyword 搜索关键
     */
    List<BpmProcess> listChildTop10(String keyword);

    /**
     * 发起流程
     *
     * @param dto         流程发起 DTO
     * @param bpmCreator 流程创建人?
     * @return 流程实例ID
     */
    Long launchProcess(ProcessStartDTO dto, BpmCreator bpmCreator, boolean isMonitor);

    /**
     * 根据实例ID获取流程变量
     *
     * @param instanceId 流程实例ID
     * @return 流程变量 MAP
     */
    Map<String, Object> getVariableByInstanceId(Long instanceId);

    /**
     * 根据实例ID删除流程实例
     *
     * @param instanceIds 流程实例ID列表
     * @param operator    操作
     * @param monitor    是否流程监控业务
     * @return true 成功 false 失败
     */
    boolean removeProcessByInstanceIds(List<Long> instanceIds, String operator, boolean monitor);

    /**
     * 根据流程实例ID唤醒撤销拒审终止流程实例
     *
     * @param instanceId 流程实例ID
     * @return true 成功 false 失败
     */
    boolean resumeProcessByInstanceId(Long instanceId, boolean isMonitor);

    /**
     * 根据流程实例ID终止流程实例
     *
     * @param instanceId 流程实例ID
     * @return true 成功 false 失败
     */
    boolean terminateProcessByInstanceId(Long instanceId, boolean isMonitor);

    /**
     * 作废流程实例
     */
    boolean destroyProcessByInstanceId(DestroyInstanceDTO dto);

    /**
     * 根据 id 获取模型
     *
     * @param id 流程定义ID
     */
    String getNodeModelById(Long id);

    /**
     * 根据 id 查询流程定义相关信息
     *
     * @param id 流程定义ID
     */
    BpmProcessDTO getDtoById(Long id);

    /**
     * 普通员工发起流程时获取流程详情（校验启用状态、可用范围与发起权限）
     */
    BpmProcessDTO getLaunchDtoById(Long id);

    /**
     * 根据 key 查询流程定义相关信息
     *
     * @param key 流程定义KEY
     */
    BpmProcessDTO getDtoByKey(String key);

    BpmProcessDTO getLaunchDtoByKey(String key);

    /**
     * 创建添加流程定义配置
     *
     * @param dto 流程定义配置 DTO
     * @return 流程定义ID
     */
    Long saveDto(BpmProcessDTO dto);

    /**
     * 根据ID删除流程定义相关信息
     *
     * @param id 流程定义ID
     */
    boolean removeProcessInfo(Long id);

    /**
     * 根据ID更新流程定义排序
     *
     * @param dtoList 流程分类排序DTO列表
     */
    boolean sort(List<BpmCategorySortDTO> dtoList);

    /**
     * 根据ID更新流程定义流程状态
     *
     * @param id    流程定义ID
     * @param state 流程状态0，不可用 1，可
     */
    boolean updateSateById(Long id, Integer state);

    /**
     * 根据ID克隆流程定义信息
     *
     * @param id 流程定义ID
     */
    boolean cloneById(Long id);

    /**
     * 根据指定ID签出历史流程
     * <p>
     * 当前版本和历史版本交
     * </p>
     *
     * @param id 流程定义ID
     */
    boolean checkoutById(Long id);

    /**
     * 流程标识是否已被其它（非历史版本）流程占用
     *
     * @param processKey 流程标识
     * @param excludeId  排除的流程 ID（编辑自身时传入）
     * @return true 表示已占用
     */
    boolean existsProcessKey(String processKey, Long excludeId);

    /**
     * 强制归档：自动完成全部在途任务并正常归档流程实例（运维兜底）
     *
     * @param instanceId 流程实例ID
     * @param isMonitor  是否监控操作
     * @return true 成功
     */
    boolean forceArchiveProcessByInstanceId(Long instanceId, boolean isMonitor);

    /**
     * 修改流程实例信息
     * @param instanceDTO 入参
     * @return 结果
     */
    boolean updateInstance(ApiUpdateInstanceDTO instanceDTO);

    /**
     * 动、修改流程分配处理人
     * @param dto 入参
     * @return 结果
     */
    boolean updateAssigneeMap(ApiUpdateAssigneeDTO dto);

     /**
     * 修改流程模型配置
     * @param dto 入参
     * @return 结果
     */
    boolean updateProcessModel(UpdateProcessModelDTO dto);

    /**
     * 运维修改流程基础信息（名称/分类），仅影响后续新发起实例
     *
     * @param dto 修改参数
     * @return true 成功 false 失败
     */
    boolean updateProcessInfo(UpdateProcessInfoDTO dto);

}

