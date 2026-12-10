package com.shengyu.module.bpm.service.impl;

import cn.hutool.core.collection.CollUtil;
import cn.hutool.core.text.CharSequenceUtil;
import com.baomidou.mybatisplus.extension.plugins.pagination.Page;
import com.shengyu.module.bpm.controller.admin.vo.dto.monitor.BpmProcessInstanceMonitorDTO;
import com.shengyu.module.bpm.controller.admin.vo.vo.BpmInstanceVO;
import com.shengyu.module.bpm.dal.mysql.BpmHisInstanceExtMapper;
import com.shengyu.module.bpm.dal.mysql.BpmQueryMapper;
import com.shengyu.module.bpm.dal.mysql.BpmProcessConfigureExtMapper;
import com.shengyu.module.bpm.dal.mysql.BpmProcessExtMapper;
import com.shengyu.module.bpm.dal.mysql.BpmTaskExtMapper;
import com.shengyu.module.bpm.service.IBpmProcessCategoryService;
import com.shengyu.module.bpm.service.IBpmProcessMonitorService;
import com.shengyu.framework.bpm.core.entity.BpmProcess;
import com.shengyu.framework.bpm.core.entity.BpmProcessConfigure;
import com.shengyu.framework.bpm.core.entity.BpmTask;
import com.shengyu.framework.bpm.core.entity.BpmTaskActor;
import com.shengyu.framework.bpm.core.mapper.BpmTaskActorMapper;
import com.shengyu.module.bpm.dal.dataobject.BpmProcessCategory;
import java.util.ArrayDeque;
import java.util.ArrayList;
import java.util.List;
import java.util.Map;
import java.util.Queue;
import java.util.Objects;
import java.util.stream.Collectors;
import javax.annotation.Resource;
import org.springframework.stereotype.Service;

/**
 * @author 圣钰科技
 * @data: 2026-01-09  11:13
 * @Description:
 * @Version: 圣钰科技
 */
@Service
public class BpmProcessMonitorServiceImpl implements IBpmProcessMonitorService {

  @Resource
  private BpmHisInstanceExtMapper bpmHisInstanceExtMapper;
  @Resource
  private BpmQueryMapper bpmQueryMapper;
  @Resource
  private BpmProcessConfigureExtMapper bpmProcessConfigureExtMapper;
  @Resource
  private BpmProcessExtMapper bpmProcessExtMapper;
  @Resource
  private BpmTaskActorMapper flwTaskActorMapper;
  @Resource
  private BpmTaskExtMapper bpmTaskExtMapper;
  @Resource
  private IBpmProcessCategoryService flwProcessCategoryService;

  @Override
  public Page<BpmInstanceVO> pageInstance(Page<BpmInstanceVO> page,
    BpmProcessInstanceMonitorDTO dto) {
    List<Long> processIdList = null;
    if (dto != null && Objects.nonNull(dto.getProcessCategoryId())) {
      List<Long> categoryIdList = listCategoryAndChildren(dto.getProcessCategoryId());
      processIdList = bpmProcessConfigureExtMapper.listByCategoryIds(categoryIdList)
        .stream()
        .map(BpmProcessConfigure::getProcessId)
        .filter(Objects::nonNull)
        .collect(Collectors.toList());
    }
    Page<BpmInstanceVO> flwInstanceVOPage = bpmQueryMapper.selectPageInstance(page, dto,
      processIdList);
    //当分页有数据的时候根据任务id获取处理者是哪个用户
    if (CollUtil.isEmpty(flwInstanceVOPage.getRecords())) {
      return flwInstanceVOPage;
    }
    
    // 填充processModeName
    fillProcessModeName(flwInstanceVOPage.getRecords(),
        BpmInstanceVO::getBusinessKey,
        BpmInstanceVO::setProcessModeName);

    // 两阶段查询：根据instanceId批量查询BpmTask，回填taskId列表和taskKey
    List<Long> instanceIdList = flwInstanceVOPage.getRecords().stream()
      .map(BpmInstanceVO::getInstanceId)
      .filter(Objects::nonNull)
      .collect(Collectors.toList());
    List<BpmTask> flwTaskList = bpmTaskExtMapper.selectByInstanceIds(instanceIdList);
    if (CollUtil.isNotEmpty(flwTaskList)) {
      Map<Long, List<BpmTask>> tasksByInstanceId = flwTaskList.stream()
        .collect(Collectors.groupingBy(BpmTask::getInstanceId));
      flwInstanceVOPage.getRecords().forEach(item -> {
        List<BpmTask> tasks = tasksByInstanceId.get(item.getInstanceId());
        if (CollUtil.isNotEmpty(tasks)) {
          item.setTaskId(tasks.stream().map(BpmTask::getId).collect(Collectors.toList()));
          // 会签同节点taskKey相同，取第一个即可
          item.setTaskKey(tasks.get(0).getTaskKey());
        }
      });
    }

    List<Long> taskIdList = flwInstanceVOPage.getRecords().stream()
      .map(BpmInstanceVO::getTaskId)
      .filter(CollUtil::isNotEmpty)
      .flatMap(java.util.Collection::stream)
      .distinct()
      .collect(Collectors.toList());
    if (CollUtil.isEmpty(taskIdList)) {
      return flwInstanceVOPage;
    }
    //根据任务id获取处理者是哪个用户
    List<BpmTaskActor> flwTaskActorList = flwTaskActorMapper.selectListByTaskIds(taskIdList);
    if (CollUtil.isEmpty(flwTaskActorList)) {
      return flwInstanceVOPage;
    }
    //根据任务id设置处理者名
    flwInstanceVOPage.getRecords().forEach(item -> {
      //如果任务信息不存在的话，跳过本次循环继续下一次循
      if (CollUtil.isEmpty(item.getTaskId())) {
        return;
      }
      //设置处理者名
      item.setTaskActorList(flwTaskActorList.stream()
        .filter(flwTaskActor -> item.getTaskId().contains(flwTaskActor.getTaskId()))
        .collect(Collectors.toList()));
    });
    return flwInstanceVOPage;
  }

  private List<Long> listCategoryAndChildren(Long categoryId) {
    List<BpmProcessCategory> categories = flwProcessCategoryService.list();
    Map<Long, List<BpmProcessCategory>> childrenMap = categories.stream()
      .filter(item -> Objects.nonNull(item.getParentId()))
      .collect(Collectors.groupingBy(BpmProcessCategory::getParentId));
    Queue<Long> queue = new ArrayDeque<>();
    queue.add(categoryId);
    List<Long> ids = new ArrayList<>();
    while (!queue.isEmpty()) {
      Long currentId = queue.poll();
      if (currentId == null || ids.contains(currentId)) {
        continue;
      }
      ids.add(currentId);
      List<BpmProcessCategory> children = childrenMap.get(currentId);
      if (children != null) {
        for (BpmProcessCategory child : children) {
          queue.add(child.getId());
        }
      }
    }
    return ids;
  }

  /**
   * 填充processModeName字段
   * 根据businessKey匹配流程模型的processKey，设置processModeName
   */
  private <T> void fillProcessModeName(List<T> records, java.util.function.Function<T, String> businessKeyGetter, 
                                       java.util.function.BiConsumer<T, String> processModeNameSetter) {
    if (CollUtil.isEmpty(records)) {
      return;
    }
    
    // 查询所有流程模型
    List<BpmProcess> processList = bpmProcessExtMapper.selectBpmProcessListByActive();
    if (CollUtil.isEmpty(processList)) {
      return;
    }
    
    // 构建processKey -> processName的映射
    Map<String, String> processKeyNameMap = processList.stream()
        .collect(Collectors.toMap(BpmProcess::getProcessKey, BpmProcess::getProcessName, (v1, v2) -> v1));
    
    // 为每条记录设置processModeName
    records.forEach(record -> {
      String businessKey = businessKeyGetter.apply(record);
      if (CharSequenceUtil.isNotBlank(businessKey)) {
        String processModeName = processKeyNameMap.get(businessKey);
        if (CharSequenceUtil.isNotBlank(processModeName)) {
          processModeNameSetter.accept(record, processModeName);
        }
      }
    });
  }

}

