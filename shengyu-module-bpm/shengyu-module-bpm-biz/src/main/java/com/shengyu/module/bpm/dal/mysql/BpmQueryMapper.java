package com.shengyu.module.bpm.dal.mysql;

import com.baomidou.mybatisplus.extension.plugins.pagination.Page;
import com.shengyu.module.bpm.controller.admin.vo.dto.BpmProcessInstanceDTO;
import com.shengyu.module.bpm.controller.admin.vo.dto.ProcessTaskDTO;
import com.shengyu.module.bpm.controller.admin.vo.dto.monitor.BpmProcessInstanceMonitorDTO;
import com.shengyu.module.bpm.controller.admin.vo.vo.BpmHisTaskActorVO;
import com.shengyu.module.bpm.controller.admin.vo.vo.BpmInstanceVO;
import com.shengyu.module.bpm.controller.admin.vo.vo.PendingApprovalTaskVO;
import com.shengyu.module.bpm.controller.admin.vo.vo.ProcessTaskVO;
import java.util.List;
import org.apache.ibatis.annotations.Mapper;
import org.apache.ibatis.annotations.Param;

@Mapper
public interface BpmQueryMapper {

    /**
     * 已审批任务分页列表
     */
    Page<ProcessTaskVO> selectPageApproved(Page<ProcessTaskVO> page, @Param("dto") ProcessTaskDTO dto);

    /**
     * 属于我得全部流程
     */
    Page<BpmInstanceVO> selectMyInstancePage(Page<BpmInstanceVO> page, @Param("dto") BpmProcessInstanceDTO dto);

    /**
     * 查询流程实例ID的审批处理人
     */
    List<BpmHisTaskActorVO> selectListHisTaskActorVOByInstanceId(@Param("instanceId") Long instanceId);

    /**
     * 查询父节点参与者是否存在
     */
    Integer selectCountByParentTaskIdAndActorId(@Param("parentTaskId") Long parentTaskId, @Param("actorId") String actorId);

    /**
     * 待审批任务分页列表
     */
    Page<PendingApprovalTaskVO> selectPagePendingApproval(Page<PendingApprovalTaskVO> page, @Param("dto") ProcessTaskDTO dto, @Param("actorIds") List<String> actorIds);

    /**
     * 待审批任务数量（按 actor_type 精确匹配且去重，排除发起人首节点）
     */
    Long selectCountPendingApprovalTyped(@Param("userId") String userId, @Param("roleIds") List<String> roleIds, @Param("deptId") String deptId);

    /**
     * 我的申请任务分页列表
     */
    Page<ProcessTaskVO> selectPageMyApplication(Page<ProcessTaskVO> page, @Param("dto") ProcessTaskDTO dto);

    /**
     * 我收到的任务分页列表
     */
    Page<ProcessTaskVO> selectPageMyReceived(Page<ProcessTaskVO> page, @Param("dto") ProcessTaskDTO dto, @Param("taskType") Integer taskType);

    /**
     * 流程实例监控分页列表
     */
    Page<BpmInstanceVO> selectPageInstance(Page<BpmInstanceVO> page, @Param("dto") BpmProcessInstanceMonitorDTO dto, @Param("processIdList") List<Long> processIdList);

    /**
     * 查询用户拥有的角色ID列表
     */
    List<Long> selectRoleIdsByUserId(@Param("userId") Long userId);

}
