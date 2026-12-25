package com.shengyu.module.bpm.service.impl;

import cn.hutool.core.collection.CollUtil;
import cn.hutool.core.text.CharSequenceUtil;
import com.baomidou.mybatisplus.core.toolkit.Wrappers;
import com.baomidou.mybatisplus.extension.plugins.pagination.Page;
import com.shengyu.framework.common.util.json.JsonUtils;
import com.shengyu.framework.security.core.LoginUser;
import com.shengyu.framework.bpm.common.enums.TaskState;
import com.shengyu.framework.bpm.common.enums.TaskType;
import com.shengyu.module.bpm.controller.admin.vo.dto.monitor.BpmProcessInstanceMonitorDTO;
import com.shengyu.module.bpm.controller.admin.vo.vo.BpmInstanceVO;
import com.shengyu.module.bpm.controller.admin.vo.vo.MonitorMetricsVO;
import com.shengyu.module.bpm.controller.admin.vo.vo.MonitorTrendVO;
import com.shengyu.module.bpm.controller.admin.vo.vo.NodeDurationVO;
import com.shengyu.module.bpm.controller.admin.vo.vo.TraceChainVO;
import com.shengyu.module.bpm.dal.dataobject.BpmAuditLog;
import com.shengyu.module.bpm.dal.dataobject.BpmTriggerLog;
import com.shengyu.module.bpm.dal.mysql.BpmAuditLogMapper;
import com.shengyu.module.bpm.dal.mysql.BpmHisInstanceExtMapper;
import com.shengyu.module.bpm.dal.mysql.BpmHisTaskExtMapper;
import com.shengyu.module.bpm.dal.mysql.BpmQueryMapper;
import com.shengyu.module.bpm.dal.mysql.BpmProcessConfigureExtMapper;
import com.shengyu.module.bpm.dal.mysql.BpmProcessExtMapper;
import com.shengyu.module.bpm.dal.mysql.BpmTaskExtMapper;
import com.shengyu.module.bpm.dal.mysql.BpmTriggerLogMapper;
import com.shengyu.module.bpm.framework.bpm.BpmTraceUtils;
import com.shengyu.module.bpm.framework.bpm.UserSession;
import com.shengyu.module.bpm.service.IBpmProcessCategoryService;
import com.shengyu.module.bpm.service.IBpmProcessMonitorService;
import com.shengyu.framework.bpm.core.entity.BpmHisInstance;
import com.shengyu.framework.bpm.core.entity.BpmHisTask;
import com.shengyu.framework.bpm.core.entity.BpmProcess;
import com.shengyu.framework.bpm.core.entity.BpmProcessConfigure;
import com.shengyu.framework.bpm.core.entity.BpmTask;
import com.shengyu.framework.bpm.core.entity.BpmTaskActor;
import com.shengyu.framework.bpm.core.mapper.BpmTaskActorMapper;
import com.shengyu.module.bpm.dal.dataobject.BpmProcessCategory;
import com.baomidou.mybatisplus.core.conditions.query.LambdaQueryWrapper;
import java.math.BigDecimal;
import java.math.RoundingMode;
import java.time.LocalDate;
import java.time.ZoneId;
import java.time.format.DateTimeFormatter;
import java.util.ArrayDeque;
import java.util.ArrayList;
import java.util.Date;
import java.util.HashMap;
import java.util.LinkedHashMap;
import java.util.List;
import java.util.Map;
import java.util.Queue;
import java.util.Objects;
import java.util.stream.Collectors;
import jakarta.annotation.Resource;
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
  @Resource
  private BpmAuditLogMapper bpmAuditLogMapper;
  @Resource
  private BpmTriggerLogMapper bpmTriggerLogMapper;
  @Resource
  private BpmHisTaskExtMapper bpmHisTaskExtMapper;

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
      if (CollUtil.isEmpty(processIdList)) {
        page.setRecords(new ArrayList<>());
        page.setTotal(0L);
        return page;
      }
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

  @Override
  public MonitorMetricsVO getMonitorMetrics() {
    MonitorMetricsVO vo = new MonitorMetricsVO();
    Date now = new Date();
    Long runningCount = bpmHisInstanceExtMapper.selectCount(
        Wrappers.<BpmHisInstance>lambdaQuery().eq(BpmHisInstance::getInstanceState, 0));
    Long timeoutClosedCount = bpmHisInstanceExtMapper.selectCount(
        Wrappers.<BpmHisInstance>lambdaQuery().eq(BpmHisInstance::getInstanceState, 4));
    Long runningOverdueCount = bpmHisInstanceExtMapper.selectCount(
        Wrappers.<BpmHisInstance>lambdaQuery()
            .eq(BpmHisInstance::getInstanceState, 0)
            .isNotNull(BpmHisInstance::getExpireTime)
            .lt(BpmHisInstance::getExpireTime, now));
    Long completedCount = bpmHisInstanceExtMapper.selectCount(
        Wrappers.<BpmHisInstance>lambdaQuery().eq(BpmHisInstance::getInstanceState, 1));
    // 口径与列表“触发器异常”筛选一致：存在失败待重试/彻底失败日志的“流程实例数”（按 instance_id 去重）
    List<Object> triggerErrorInstanceIds = bpmTriggerLogMapper.selectObjs(
        Wrappers.<BpmTriggerLog>query()
            .select("DISTINCT instance_id")
            .in("exec_status", 2, 3)
            .isNotNull("instance_id"));
    long triggerErrorCount = triggerErrorInstanceIds == null ? 0L : triggerErrorInstanceIds.size();
    // 触发器成功率 = 成功 / (成功 + 失败待重试 + 彻底失败)，不含仍在执行中（exec_status=0）
    Long triggerSuccessCount = bpmTriggerLogMapper.selectCount(
        Wrappers.<BpmTriggerLog>lambdaQuery().eq(BpmTriggerLog::getExecStatus, 1));
    Long triggerRetryCount = bpmTriggerLogMapper.selectCount(
        Wrappers.<BpmTriggerLog>lambdaQuery().eq(BpmTriggerLog::getExecStatus, 2));
    Long triggerDeadLetterCount = bpmTriggerLogMapper.selectCount(
        Wrappers.<BpmTriggerLog>lambdaQuery().eq(BpmTriggerLog::getExecStatus, 3));
    long triggerSuccess = triggerSuccessCount == null ? 0L : triggerSuccessCount;
    long triggerTotal = triggerSuccess
        + (triggerRetryCount == null ? 0L : triggerRetryCount)
        + (triggerDeadLetterCount == null ? 0L : triggerDeadLetterCount);

    // 自动通过：自动通过任务（task_type=30）或自动完成任务（task_state=8）
    Long autoPassCount = bpmHisTaskExtMapper.selectCount(
        Wrappers.<BpmHisTask>lambdaQuery()
            .and(w -> w.eq(BpmHisTask::getTaskType, TaskType.autoPass.getValue())
                .or().eq(BpmHisTask::getTaskState, TaskState.autoComplete.getValue())));
    // 已办结审批任务：审批/主办/自动通过任务，且状态为完成、拒绝、超时、终止、驳回终止、自动完成、自动拒绝
    Long handledTaskCount = bpmHisTaskExtMapper.selectCount(
        Wrappers.<BpmHisTask>lambdaQuery()
            .in(BpmHisTask::getTaskType, TaskType.major.getValue(), TaskType.approval.getValue(), TaskType.autoPass.getValue())
            .in(BpmHisTask::getTaskState, TaskState.complete.getValue(), TaskState.reject.getValue(),
                TaskState.timeout.getValue(), TaskState.terminate.getValue(), TaskState.rejectEnd.getValue(),
                TaskState.autoComplete.getValue(), TaskState.autoReject.getValue()));
    long autoPass = autoPassCount == null ? 0L : autoPassCount;
    long handled = handledTaskCount == null ? 0L : handledTaskCount;
    double autoPassRate = handled > 0 ? Math.min(100.0, round1(autoPass * 100.0 / handled)) : 0.0;

    vo.setRunningCount(runningCount == null ? 0L : runningCount);
    vo.setRunningOverdueCount(runningOverdueCount == null ? 0L : runningOverdueCount);
    vo.setTimeoutClosedCount(timeoutClosedCount == null ? 0L : timeoutClosedCount);
    vo.setTimeoutCount((timeoutClosedCount == null ? 0L : timeoutClosedCount)
        + (runningOverdueCount == null ? 0L : runningOverdueCount));
    vo.setCompletedCount(completedCount == null ? 0L : completedCount);
    vo.setTriggerErrorCount(triggerErrorCount);
    vo.setTriggerSuccessCount(triggerSuccess);
    vo.setTriggerTotalCount(triggerTotal);
    vo.setTriggerSuccessRate(triggerTotal > 0 ? round1(triggerSuccess * 100.0 / triggerTotal) : 100.0);
    vo.setTriggerDeadLetterCount(triggerDeadLetterCount == null ? 0L : triggerDeadLetterCount);
    vo.setAutoPassCount(autoPass);
    vo.setHandledTaskCount(handled);
    vo.setAutoPassRate(autoPassRate);
    vo.setGeneratedAt(now);

    List<BpmHisInstance> completedList = bpmHisInstanceExtMapper.selectList(
        Wrappers.<BpmHisInstance>lambdaQuery()
            .select(BpmHisInstance::getDuration)
            .eq(BpmHisInstance::getInstanceState, 1)
            .isNotNull(BpmHisInstance::getDuration)
            .orderByDesc(BpmHisInstance::getEndTime)
            .last("LIMIT 200"));
    if (CollUtil.isNotEmpty(completedList)) {
      long totalMillis = 0L;
      int valid = 0;
      for (BpmHisInstance inst : completedList) {
        if (inst.getDuration() != null && inst.getDuration() > 0) {
          totalMillis += inst.getDuration();
          valid++;
        }
      }
      if (valid > 0) {
        // BpmHisInstance.duration 由 DateUtils.calculateDateDifference 生成，单位为毫秒
        long avgMillis = totalMillis / valid;
        vo.setAvgDurationMinutes(round1(avgMillis / 60000.0));
      }
    }
    return vo;
  }

  private static double round1(double value) {
    return BigDecimal.valueOf(value).setScale(1, RoundingMode.HALF_UP).doubleValue();
  }

  @Override
  public List<MonitorTrendVO> listTrend(int days) {
    int safeDays = Math.max(1, Math.min(days, 31));
    LocalDate today = LocalDate.now();
    LocalDate startDay = today.minusDays(safeDays - 1L);
    Date start = Date.from(startDay.atStartOfDay(ZoneId.systemDefault()).toInstant());
    DateTimeFormatter formatter = DateTimeFormatter.ofPattern("yyyy-MM-dd");
    Map<String, MonitorTrendVO> result = new LinkedHashMap<>();
    for (int i = 0; i < safeDays; i++) {
      String date = startDay.plusDays(i).format(formatter);
      MonitorTrendVO item = new MonitorTrendVO();
      item.setDate(date);
      result.put(date, item);
    }
    List<BpmHisInstance> instances = bpmHisInstanceExtMapper.selectList(
        Wrappers.<BpmHisInstance>lambdaQuery()
            .select(BpmHisInstance::getInstanceState, BpmHisInstance::getCreateTime, BpmHisInstance::getEndTime)
            .ge(BpmHisInstance::getCreateTime, start)
            .last("LIMIT 20000"));
    if (CollUtil.isNotEmpty(instances)) {
      for (BpmHisInstance inst : instances) {
        if (inst.getCreateTime() != null) {
          MonitorTrendVO started = result.get(inst.getCreateTime().format(formatter));
          if (started != null) {
            started.setStartedCount(started.getStartedCount() + 1);
          }
        }
        if (inst.getEndTime() != null && inst.getInstanceState() != null) {
          MonitorTrendVO ended = result.get(formatDate(inst.getEndTime(), formatter));
          if (ended == null) {
            continue;
          }
          if (Objects.equals(1, inst.getInstanceState())) {
            ended.setCompletedCount(ended.getCompletedCount() + 1);
          } else if (Objects.equals(2, inst.getInstanceState())) {
            ended.setRejectedCount(ended.getRejectedCount() + 1);
          } else if (Objects.equals(4, inst.getInstanceState())) {
            ended.setTimeoutCount(ended.getTimeoutCount() + 1);
          }
        }
      }
    }
    return new ArrayList<>(result.values());
  }

  private String formatDate(Date date, DateTimeFormatter formatter) {
    return date.toInstant().atZone(ZoneId.systemDefault()).toLocalDate().format(formatter);
  }


  @Override
  public List<NodeDurationVO> listNodeDuration(int days) {
    int safeDays = Math.max(1, Math.min(days, 365));
    Date start = Date.from(LocalDate.now().minusDays(safeDays - 1L)
        .atStartOfDay(ZoneId.systemDefault()).toInstant());
    List<BpmHisTask> tasks = bpmHisTaskExtMapper.selectList(
        new LambdaQueryWrapper<BpmHisTask>()
            .select(BpmHisTask::getTaskKey, BpmHisTask::getTaskName, BpmHisTask::getDuration)
            .in(BpmHisTask::getTaskType, TaskType.major.getValue(), TaskType.approval.getValue())
            .isNotNull(BpmHisTask::getDuration)
            .gt(BpmHisTask::getDuration, 0L)
            .ge(BpmHisTask::getCreateTime, start)
            .orderByDesc(BpmHisTask::getCreateTime)
            .last("LIMIT 5000"));
    if (CollUtil.isEmpty(tasks)) {
      return new ArrayList<>();
    }
    Map<String, NodeDurationAgg> aggMap = new LinkedHashMap<>();
    for (BpmHisTask task : tasks) {
      String key = CharSequenceUtil.blankToDefault(task.getTaskKey(),
          CharSequenceUtil.blankToDefault(task.getTaskName(), "unknown"));
      NodeDurationAgg agg = aggMap.computeIfAbsent(key, k -> new NodeDurationAgg());
      if (agg.nodeKey == null) {
        agg.nodeKey = task.getTaskKey();
      }
      if (CharSequenceUtil.isNotBlank(task.getTaskName())) {
        agg.nodeName = task.getTaskName();
      }
      agg.count++;
      agg.totalMillis += task.getDuration();
      agg.maxMillis = Math.max(agg.maxMillis, task.getDuration());
      agg.minMillis = agg.minMillis == null ? task.getDuration() : Math.min(agg.minMillis, task.getDuration());
    }
    List<NodeDurationVO> list = new ArrayList<>();
    for (NodeDurationAgg agg : aggMap.values()) {
      NodeDurationVO vo = new NodeDurationVO();
      vo.setNodeKey(agg.nodeKey);
      vo.setNodeName(CharSequenceUtil.blankToDefault(agg.nodeName, agg.nodeKey));
      vo.setTaskCount(agg.count);
      vo.setAvgDurationMinutes(round1(agg.totalMillis / (double) agg.count / 60000.0));
      vo.setMaxDurationMinutes(round1(agg.maxMillis / 60000.0));
      vo.setMinDurationMinutes(round1(agg.minMillis / 60000.0));
      list.add(vo);
    }
    list.sort((a, b) -> Double.compare(
        b.getAvgDurationMinutes() == null ? 0.0 : b.getAvgDurationMinutes(),
        a.getAvgDurationMinutes() == null ? 0.0 : a.getAvgDurationMinutes()));
    return list;
  }

  private static class NodeDurationAgg {
    private String nodeKey;
    private String nodeName;
    private long count;
    private long totalMillis;
    private long maxMillis;
    private Long minMillis;
  }

  @Override
  public TraceChainVO getTraceChain(String traceId) {
    TraceChainVO vo = new TraceChainVO();
    vo.setTraceId(traceId);
    if (CharSequenceUtil.isBlank(traceId)) {
      return vo;
    }
    List<BpmAuditLog> auditLogs = bpmAuditLogMapper.selectList(
        Wrappers.<BpmAuditLog>lambdaQuery()
            .eq(BpmAuditLog::getTraceId, traceId)
            .orderByDesc(BpmAuditLog::getCreateTime));
    List<BpmTriggerLog> triggerLogs = bpmTriggerLogMapper.selectList(
        Wrappers.<BpmTriggerLog>lambdaQuery()
            .eq(BpmTriggerLog::getTraceId, traceId)
            .orderByDesc(BpmTriggerLog::getCreateTime));
    vo.setAuditLogs(auditLogs == null ? new ArrayList<>() : auditLogs);
    vo.setTriggerLogs(triggerLogs == null ? new ArrayList<>() : triggerLogs);
    java.util.Set<Long> instanceIds = new java.util.LinkedHashSet<>();
    java.util.Set<Long> taskIds = new java.util.LinkedHashSet<>();
    for (BpmAuditLog log : vo.getAuditLogs()) {
      if (log.getInstanceId() != null) {
        instanceIds.add(log.getInstanceId());
      }
      if (log.getTaskId() != null) {
        taskIds.add(log.getTaskId());
      }
    }
    for (BpmTriggerLog log : vo.getTriggerLogs()) {
      if (log.getInstanceId() != null) {
        instanceIds.add(log.getInstanceId());
      }
      if (log.getTaskId() != null) {
        taskIds.add(log.getTaskId());
      }
    }
    vo.setInstanceIds(new ArrayList<>(instanceIds));
    vo.setTaskIds(new ArrayList<>(taskIds));
    return vo;
  }

  /**
   * 根据动作类型推断审计来源类型，便于按 hookType 聚合筛选
   */
  public static String resolveHookType(String actionType) {
    if (actionType == null) {
      return "OPERATION";
    }
    if (actionType.startsWith("TIMEOUT")) {
      return "TIMEOUT_AUTO";
    }
    if (actionType.startsWith("HOOK")) {
      return "HOOK";
    }
    if (actionType.startsWith("ALERT") || actionType.startsWith("MONITOR_ALERT")) {
      return "ALERT";
    }
    return "OPERATION";
  }

  @Override
  public void recordAuditLog(Long instanceId, Long taskId, String actionType, String reason,
      Object beforeObj, Object afterObj) {
    BpmAuditLog log = new BpmAuditLog();
    log.setInstanceId(instanceId);
    log.setTaskId(taskId);
    log.setActionType(actionType);
    log.setHookType(resolveHookType(actionType));
    log.setTraceId(BpmTraceUtils.currentTraceId());
    log.setReason(CharSequenceUtil.maxLength(reason, 480));
    LoginUser loginUser = UserSession.getLoginUser();
    if (loginUser != null) {
      log.setOperatorId(String.valueOf(loginUser.getId()));
      log.setOperatorName(loginUser.getNickname());
    }
    if (beforeObj != null) {
      log.setBeforeJson(beforeObj instanceof String ? (String) beforeObj : JsonUtils.toJsonString(beforeObj));
    }
    if (afterObj != null) {
      log.setAfterJson(afterObj instanceof String ? (String) afterObj : JsonUtils.toJsonString(afterObj));
    }
    bpmAuditLogMapper.insert(log);
  }

  @Override
  public List<BpmAuditLog> listAuditLogs(Long instanceId) {
    return bpmAuditLogMapper.selectList(
        Wrappers.<BpmAuditLog>lambdaQuery()
            .eq(BpmAuditLog::getInstanceId, instanceId)
            .orderByDesc(BpmAuditLog::getCreateTime));
  }

}

