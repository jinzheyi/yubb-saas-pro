package com.shengyu.module.bpm.service.impl;

import cn.hutool.core.collection.CollUtil;
import cn.hutool.core.text.CharSequenceUtil;
import cn.hutool.core.util.BooleanUtil;
import cn.hutool.extra.spring.SpringUtil;
import com.baomidou.mybatisplus.core.conditions.query.LambdaQueryWrapper;
import com.baomidou.mybatisplus.core.toolkit.Wrappers;
import com.baomidou.mybatisplus.extension.plugins.pagination.Page;
import com.baomidou.mybatisplus.spring.service.impl.ServiceImpl;
import com.shengyu.framework.common.util.json.JsonUtils;
import com.shengyu.framework.common.pojo.CommonResult;
import com.shengyu.module.bpm.framework.bpm.UserSession;
import com.shengyu.module.bpm.framework.bpm.BpmFormHelper;
import com.shengyu.module.bpm.framework.bpm.BpmHelper;
import com.shengyu.module.bpm.controller.admin.vo.dto.DestroyInstanceDTO;
import com.shengyu.module.bpm.controller.admin.vo.dto.BpmCategorySortDTO;
import com.shengyu.module.bpm.controller.admin.vo.dto.BpmProcessDTO;
import com.shengyu.module.bpm.controller.admin.vo.dto.BpmProcessHistoryDTO;
import com.shengyu.module.bpm.controller.admin.vo.dto.BpmProcessInstanceDTO;
import com.shengyu.module.bpm.controller.admin.vo.dto.BpmProcessPermissionDTO;
import com.shengyu.module.bpm.controller.admin.vo.dto.ListCategoryDTO;
import com.shengyu.module.bpm.controller.admin.vo.dto.ProcessInfoDTO;
import com.shengyu.module.bpm.controller.admin.vo.dto.ProcessListDTO;
import com.shengyu.module.bpm.controller.admin.vo.dto.ProcessStartDTO;
import com.shengyu.module.bpm.controller.admin.vo.dto.monitor.UpdateProcessInfoDTO;
import com.shengyu.module.bpm.controller.admin.vo.dto.monitor.UpdateProcessModelDTO;
import com.shengyu.module.bpm.controller.admin.vo.vo.BpmInstanceVO;
import com.shengyu.module.bpm.controller.admin.vo.vo.BpmProcessCategoryVO;
import com.shengyu.module.bpm.controller.admin.vo.vo.BpmProcessVO;
import com.shengyu.module.bpm.controller.admin.vo.vo.TaskApprovalVO;
import com.shengyu.module.bpm.dal.mysql.BpmHisInstanceExtMapper;
import com.shengyu.module.bpm.dal.mysql.BpmProcessExtMapper;
import com.shengyu.module.bpm.dal.mysql.BpmQueryMapper;
import com.shengyu.module.bpm.dal.mysql.BpmProcessActorMapper;
import com.shengyu.module.bpm.service.IBpmFormTemplateService;
import com.shengyu.module.bpm.service.IBpmInstanceExtInfoService;
import com.shengyu.module.bpm.service.IBpmProcessActorService;
import com.shengyu.module.bpm.service.IBpmProcessApprovalService;
import com.shengyu.module.bpm.service.IBpmProcessCategoryService;
import com.shengyu.module.bpm.service.IBpmProcessConfigureService;
import com.shengyu.module.bpm.service.IBpmProcessFormService;
import com.shengyu.module.bpm.service.IBpmProcessPermissionService;
import com.shengyu.module.bpm.service.IBpmProcessService;
import com.shengyu.module.bpm.service.IBpmProcessTaskService;
import com.shengyu.framework.bpm.core.BpmConstants;
import com.shengyu.framework.bpm.core.BpmDataTransfer;
import com.shengyu.framework.bpm.core.BpmEngine;
import com.shengyu.framework.bpm.core.ProcessService;
import com.shengyu.framework.bpm.core.QueryService;
import com.shengyu.framework.bpm.common.core.BpmApiConstants;
import com.shengyu.framework.bpm.core.core.BpmCreator;
import com.shengyu.framework.bpm.core.core.BpmContext;
import com.shengyu.framework.bpm.common.enums.BpmState;
import com.shengyu.framework.bpm.common.enums.InstanceEventType;
import com.shengyu.framework.bpm.common.enums.NodeSetType;
import com.shengyu.framework.bpm.common.enums.ProcessReplaceCharEnum;
import com.shengyu.framework.bpm.common.enums.ProcessType;
import com.shengyu.framework.bpm.core.entity.BpmExtInstance;
import com.shengyu.framework.bpm.core.entity.BpmHisInstance;
import com.shengyu.framework.bpm.core.entity.BpmInstance;
import com.shengyu.framework.bpm.core.entity.BpmProcess;
import com.shengyu.framework.bpm.core.entity.BpmProcessConfigure;
import com.shengyu.framework.bpm.core.entity.BpmTask;
import com.shengyu.framework.bpm.core.entity.BpmTaskActor;
import com.shengyu.framework.bpm.common.util.BpmAssert;
import com.shengyu.framework.bpm.core.exception.ApiException;
import com.shengyu.framework.bpm.core.mapper.BpmExtInstanceMapper;
import com.shengyu.framework.bpm.core.mapper.BpmInstanceMapper;
import com.shengyu.framework.bpm.core.mapper.BpmProcessMapper;
import com.shengyu.framework.bpm.core.mapper.BpmTaskActorMapper;
import com.shengyu.framework.bpm.core.model.ApprovalContent;
import com.shengyu.framework.bpm.core.model.DynamicAssignee;
import com.shengyu.framework.bpm.core.model.BpmProcessSetting;
import com.shengyu.framework.bpm.core.model.ModelHelper;
import com.shengyu.framework.bpm.core.model.NodeAssignee;
import com.shengyu.framework.bpm.core.model.NodeModel;
import com.shengyu.framework.bpm.core.model.ProcessModel;
import com.shengyu.framework.bpm.core.model.ProcessModelValidator;
import com.shengyu.framework.bpm.core.model.BpmValidationIssue;
import com.shengyu.framework.bpm.core.spring.event.BpmEvent;
import com.shengyu.framework.bpm.core.spring.event.InstanceEvent;
import com.shengyu.framework.bpm.common.event.BpmEventDTO;
import com.shengyu.framework.bpm.core.core.BpmEventConverter;
import com.shengyu.framework.bpm.common.util.BpmJacksonUtils;
import com.shengyu.module.bpm.dal.dataobject.BpmProcessActor;
import com.shengyu.module.bpm.dal.dataobject.BpmProcessApproval;
import com.shengyu.module.bpm.dal.dataobject.BpmProcessCategory;
import com.shengyu.module.bpm.dal.dataobject.BpmProcessPermission;
import com.shengyu.module.bpm.api.model.dto.ApiUpdateAssigneeDTO;
import com.shengyu.module.bpm.api.model.dto.ApiUpdateInstanceDTO;
import java.util.ArrayList;
import java.util.Arrays;
import java.util.Collections;
import java.util.Comparator;
import java.util.HashMap;
import java.util.List;
import java.util.Map;
import java.util.Objects;
import java.util.Optional;
import java.util.stream.Collectors;
import jakarta.annotation.Resource;
import lombok.extern.slf4j.Slf4j;
import cn.hutool.core.collection.CollUtil;
import cn.hutool.core.map.MapUtil;
import com.shengyu.framework.security.core.LoginUser;
import org.apache.commons.lang3.StringUtils;
import com.shengyu.module.bpm.framework.bpm.BpmSystemUserHelper;
import com.shengyu.module.bpm.framework.bpm.BpmLifecycleHookDispatcher;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.context.annotation.Lazy;
import org.springframework.context.ApplicationEventPublisher;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

/**
 * 流程分类 服务实现
 *
 * @author 圣钰科技
 * @since 2023-09-07
 */
@Slf4j
@Service
public class BpmProcessServiceImpl extends ServiceImpl<BpmProcessMapper, BpmProcess> implements IBpmProcessService {

    /** 流程标识格式：字母开头，字母/数字/下划线/中划线，2~50 位 */
    private static final java.util.regex.Pattern PROCESS_KEY_PATTERN =
            java.util.regex.Pattern.compile("^[A-Za-z][A-Za-z0-9_-]{1,49}$");

    @Resource
    private ProcessService processService;
    @Lazy
    @Autowired(required = false)
    private BpmLifecycleHookDispatcher bpmLifecycleHookDispatcher;
    @Resource
    private IBpmProcessCategoryService bpmProcessCategoryService;
    @Resource
    private IBpmProcessPermissionService flwProcessPermissionService;
    @Resource
    private IBpmProcessConfigureService bpmProcessConfigureService;
    @Resource
    private IBpmProcessApprovalService bpmProcessApprovalService;
    @Resource
    private IBpmProcessActorService flwProcessActorService;
    @Resource
    private IBpmProcessFormService bpmProcessFormService;
    @Resource
    private IBpmFormTemplateService bpmFormTemplateService;
    @Resource
    private BpmEngine bpmEngine;
    @Resource
    private BpmProcessExtMapper bpmProcessExtMapper;
    @Resource
    private BpmHisInstanceExtMapper bpmHisInstanceExtMapper;
    @Resource
    private BpmExtInstanceMapper flwExtInstanceMapper;
    @Resource
    private BpmProcessActorMapper flwProcessActorMapper;
    @Resource
    private BpmInstanceMapper flwInstanceMapper;
    @Resource
    private BpmQueryMapper bpmQueryMapper;
    @Resource
    private BpmTaskActorMapper bpmTaskActorMapper;
    @Resource
    private com.shengyu.module.bpm.dal.mysql.BpmTaskExtMapper bpmTaskExtMapper;
    @Resource
    private ApplicationEventPublisher eventPublisher;
    @Resource
    private BpmSystemUserHelper bpmSystemUserHelper;
    @Resource
    private IBpmProcessTaskService flwProcessTaskService;
    @Resource
    private IBpmInstanceExtInfoService bpmInstanceExtInfoService;

    @Override
    public Page<BpmProcess> pageHistory(Page<BpmProcess> page, BpmProcessHistoryDTO dto) {
        BpmProcess bpmProcess = this.checkById(dto.getProcessId());
        LambdaQueryWrapper<BpmProcess> lqw = Wrappers.lambdaQuery();
        lqw.select(BpmProcess::getId, BpmProcess::getProcessName, BpmProcess::getProcessIcon,
          BpmProcess::getProcessVersion, BpmProcess::getRemark, BpmProcess::getCreateTime);
        lqw.eq(BpmProcess::getProcessState, BpmState.history.getValue());
        lqw.eq(BpmProcess::getProcessKey, bpmProcess.getProcessKey());
        lqw.orderByDesc(BpmProcess::getProcessVersion);
        return super.page(page, lqw);
    }

    /**
     * 属于我得全部流程
     * @param page
     * @param dto
     * @return
     */
    @Override
    public Page<BpmInstanceVO> pageMyInstance(Page<BpmInstanceVO> page, BpmProcessInstanceDTO dto) {
//        if (null != dto && null == dto.getCompleted()) {
//            dto.setCompleted(false);
//        }
//        List<Long> processIdList = null;
//        if (dto != null && Objects.nonNull(dto.getProcessCategoryId())) {
//          processIdList = bpmProcessConfigureService.list(
//              new LambdaQueryWrapper<BpmProcessConfigure>()
//                .eq(BpmProcessConfigure::getCategoryId, dto.getProcessCategoryId())).stream()
//            .map(BpmProcessConfigure::getProcessId).collect(Collectors.toList());
//        }
        LoginUser userSession = UserSession.getLoginUser();
        dto.setCreateId(String.valueOf(userSession.getId()));
        dto.setBpmTaskActorIdList(bpmSystemUserHelper.getUserActorIds(dto.getCreateId()));
        dto.setUserRoleIdList(bpmSystemUserHelper.getUserRoleIdStrs(dto.getCreateId()));
        dto.setUserDeptId(bpmSystemUserHelper.getUserDeptIdStr(dto.getCreateId()));
        Page<BpmInstanceVO> bpmInstanceVOPage = bpmQueryMapper.selectMyInstancePage(page, dto);
        
        // 填充processModeName
        fillProcessModeName(bpmInstanceVOPage.getRecords(), 
            BpmInstanceVO::getBusinessKey, 
            BpmInstanceVO::setProcessModeName);
        
        // 填充任务ID与处理者信息（使用 MyBatis-Plus 一次批量查询替代 MySQL GROUP_CONCAT 相关子查询）
        if (CollUtil.isNotEmpty(bpmInstanceVOPage.getRecords())) {
            List<Long> instanceIds = bpmInstanceVOPage.getRecords().stream()
                .map(BpmInstanceVO::getInstanceId).filter(Objects::nonNull).distinct().collect(Collectors.toList());
            if (CollUtil.isNotEmpty(instanceIds)) {
                List<com.shengyu.framework.bpm.core.entity.BpmTask> activeTasks = bpmTaskExtMapper.selectList(
                    new LambdaQueryWrapper<com.shengyu.framework.bpm.core.entity.BpmTask>()
                        .select(com.shengyu.framework.bpm.core.entity.BpmTask::getId,
                                com.shengyu.framework.bpm.core.entity.BpmTask::getInstanceId)
                        .in(com.shengyu.framework.bpm.core.entity.BpmTask::getInstanceId, instanceIds)
                        .orderByDesc(com.shengyu.framework.bpm.core.entity.BpmTask::getCreateTime));
                Map<Long, List<Long>> instanceTaskIdMap = activeTasks.stream()
                    .collect(Collectors.groupingBy(
                        com.shengyu.framework.bpm.core.entity.BpmTask::getInstanceId,
                        Collectors.mapping(com.shengyu.framework.bpm.core.entity.BpmTask::getId, Collectors.toList())));
                bpmInstanceVOPage.getRecords().forEach(item ->
                    item.setTaskId(instanceTaskIdMap.getOrDefault(item.getInstanceId(), Collections.emptyList())));
            }
            List<Long> taskIdList = bpmInstanceVOPage.getRecords().stream()
                .map(BpmInstanceVO::getTaskId)
                .filter(CollUtil::isNotEmpty)
                .flatMap(java.util.Collection::stream)
                .distinct()
                .collect(Collectors.toList());
            if (CollUtil.isNotEmpty(taskIdList)) {
                List<BpmTaskActor> flwTaskActorList = bpmTaskActorMapper.selectListByTaskIds(taskIdList);
                if (CollUtil.isNotEmpty(flwTaskActorList)) {
                    bpmInstanceVOPage.getRecords().forEach(item -> {
                        if (CollUtil.isNotEmpty(item.getTaskId())) {
                            item.setTaskActorList(flwTaskActorList.stream()
                                .filter(bpmTaskActor -> item.getTaskId().contains(bpmTaskActor.getTaskId()))
                                .collect(Collectors.toList()));
                        }
                    });
                }
            }
            // 填充流程标题 / 紧急程度
            Map<Long, com.shengyu.module.bpm.dal.dataobject.BpmInstanceExtInfo> extInfoMap =
                bpmInstanceExtInfoService.getMapByInstanceIds(bpmInstanceVOPage.getRecords().stream()
                    .map(BpmInstanceVO::getInstanceId).filter(Objects::nonNull).distinct().collect(Collectors.toList()));
            if (CollUtil.isNotEmpty(extInfoMap)) {
                bpmInstanceVOPage.getRecords().forEach(item -> {
                    com.shengyu.module.bpm.dal.dataobject.BpmInstanceExtInfo info = extInfoMap.get(item.getInstanceId());
                    if (info != null) {
                        item.setTitle(info.getTitle());
                        item.setUrgent(info.getUrgent());
                    }
                });
            }
        }
        return bpmInstanceVOPage;
//      return bpmHisInstanceExtMapper.selectPageInstance(page, dto, processIdList);
    }

    @Override
    public List<BpmInstanceVO> selectListInstance(ProcessListDTO dto) {
        return bpmHisInstanceExtMapper.selectListInstance(dto);
    }

    @Override
    public List<BpmProcessCategoryVO> listCategoryAll(ListCategoryDTO dto) {
        return this.listCategoryVO(dto, false);
    }

    public List<BpmProcessCategoryVO> listCategoryVO(ListCategoryDTO dto, boolean launch) {
        List<BpmProcessCategory> categoryList = bpmProcessCategoryService
          .list(new LambdaQueryWrapper<BpmProcessCategory>()
            .orderByAsc(BpmProcessCategory::getSort)
          );
        if (CollUtil.isEmpty(categoryList)) {
            return Collections.emptyList();
        }
        String keyword = dto.getKeyword();
        List<BpmProcessVO> flwProcessVOList;
        if (launch) {
            //查询已启用的主流程?
            flwProcessVOList = bpmProcessExtMapper.selectLaunchProcessList();
        } else {
            //查询所在有流程（包括未启用的，不包含历史版本的）
            flwProcessVOList = bpmProcessExtMapper.selectBpmProcessList();
        }
        if (Boolean.TRUE.equals(dto.getProcessFromSearch())) {
            for (BpmProcessVO processVO : flwProcessVOList) {
                // 流程配置
                BpmProcessConfigure configure = bpmProcessConfigureService.getByProcessId(processVO.getProcessId());
                if (null != configure) {
                    if (ProcessType.business.eq(processVO.getProcessType())) {
                        processVO.setBusinessForm(configure.getProcessForm());
                        // 加载表单模板内容
                        processVO.setFormTemplate(bpmFormTemplateService.getByConfigure(configure.getProcessForm()));
                    } else {
                        processVO.setProcessForm(configure.getProcessForm());
                    }
                }
            }
        }
        boolean voIsNotEmpty = CollUtil.isNotEmpty(flwProcessVOList);
        if (voIsNotEmpty && !demoProtectionEnabled) {
            flwProcessVOList.forEach(vo -> vo.setIsPreset(false));
        }
        if (voIsNotEmpty) {
            boolean needSort = true;
            if (launch) {
                // 发起流程，按权限过滤
                LoginUser loginUser = UserSession.getLoginUser();
                boolean isAdmin = loginUser != null && UserSession.isAdmin(String.valueOf(loginUser.getId()));
                if (!isAdmin) {
                    List<Long> roleIdList = loginUser != null
                            ? bpmSystemUserHelper.getUserRoleIds(loginUser.getId())
                            : Collections.emptyList();
                    List<Long> processIdList = flwProcessActorMapper.selectListByActorIdList(roleIdList, 0)
                      .stream().map(BpmProcessActor::getProcessId).collect(Collectors.toList());
                    List<Long> notExistProcessIds = flwProcessActorMapper.selectNotExistProcessIds(processIdList);
                    if (CollUtil.isNotEmpty(notExistProcessIds)) {
                        needSort = false;
                        flwProcessVOList = flwProcessVOList.stream().sorted(Comparator.comparing(BpmProcessVO::getProcessSort))
                                .filter(t -> !notExistProcessIds.contains(t.getProcessId())).collect(Collectors.toList());
                    }
                }
            }
            // 排序
            if (needSort) {
                flwProcessVOList.sort(Comparator.comparing(BpmProcessVO::getProcessSort));
            }
        }

        Map<Long, List<BpmProcessVO>> processMap = flwProcessVOList.stream()
          .collect(Collectors.groupingBy(BpmProcessVO::getCategoryId));
        Map<Long, Boolean> categoryNameMatchMap = new HashMap<>();
        Map<Long, BpmProcessCategoryVO> voMap = new HashMap<>();
        boolean hasKeyword = keyword != null;
        for (BpmProcessCategory fpc : categoryList) {
            boolean nameMatch = hasKeyword && fpc.getName() != null && fpc.getName().contains(keyword);
            categoryNameMatchMap.put(fpc.getId(), nameMatch);
            BpmProcessCategoryVO vo = BpmProcessCategoryVO.of(fpc);
            List<BpmProcessVO> categoryProcesses = processMap.getOrDefault(fpc.getId(), Collections.emptyList());
            List<BpmProcessVO> processList;
            if (!hasKeyword || nameMatch) {
                processList = categoryProcesses;
            } else {
                processList = categoryProcesses.stream()
                  .filter(p -> p.getProcessName() != null && p.getProcessName().contains(keyword))
                  .collect(Collectors.toList());
            }
            vo.setProcessList(processList);
            voMap.put(fpc.getId(), vo);
        }

        List<BpmProcessCategoryVO> roots = buildCategoryTree(categoryList, voMap);
        List<BpmProcessCategoryVO> filtered = filterCategories(roots, launch, hasKeyword, categoryNameMatchMap);
        Long processCategoryId = dto.getProcessCategoryId();
        if (processCategoryId != null) {
            BpmProcessCategoryVO node = findCategoryNode(filtered, processCategoryId);
            return node == null ? Collections.emptyList() : Collections.singletonList(node);
        }
        return filtered;
    }

    private List<BpmProcessCategoryVO> buildCategoryTree(List<BpmProcessCategory> categoryList,
      Map<Long, BpmProcessCategoryVO> voMap) {
        List<BpmProcessCategoryVO> roots = new ArrayList<>();
        for (BpmProcessCategory category : categoryList) {
            BpmProcessCategoryVO vo = voMap.get(category.getId());
            Long parentId = category.getParentId();
            if (parentId != null && voMap.containsKey(parentId)) {
                BpmProcessCategoryVO parent = voMap.get(parentId);
                if (parent.getChildren() == null) {
                    parent.setChildren(new ArrayList<>());
                }
                parent.getChildren().add(vo);
            } else {
                roots.add(vo);
            }
        }
        return roots;
    }

    private List<BpmProcessCategoryVO> filterCategories(List<BpmProcessCategoryVO> roots,
      boolean launch, boolean hasKeyword, Map<Long, Boolean> nameMatchMap) {
        List<BpmProcessCategoryVO> filtered = new ArrayList<>();
        for (BpmProcessCategoryVO node : roots) {
            if (filterCategoryNode(node, launch, hasKeyword, nameMatchMap)) {
                filtered.add(node);
            }
        }
        return filtered;
    }

    private boolean filterCategoryNode(BpmProcessCategoryVO node, boolean launch, boolean hasKeyword,
      Map<Long, Boolean> nameMatchMap) {
        List<BpmProcessCategoryVO> children = node.getChildren();
        if (children != null) {
            List<BpmProcessCategoryVO> kept = new ArrayList<>();
            for (BpmProcessCategoryVO child : children) {
                if (filterCategoryNode(child, launch, hasKeyword, nameMatchMap)) {
                    kept.add(child);
                }
            }
            node.setChildren(kept);
        }
        boolean hasChild = node.getChildren() != null && !node.getChildren().isEmpty();
        boolean hasProcess = CollUtil.isNotEmpty(node.getProcessList());
        boolean nameMatch = Boolean.TRUE.equals(nameMatchMap.get(node.getCategoryId()));
        if (!hasKeyword) {
            return !launch || hasProcess || hasChild;
        }
        if (launch) {
            return hasProcess || hasChild;
        }
        return hasProcess || nameMatch || hasChild;
    }

    private BpmProcessCategoryVO findCategoryNode(List<BpmProcessCategoryVO> nodes, Long categoryId) {
        for (BpmProcessCategoryVO node : nodes) {
            if (Objects.equals(node.getCategoryId(), categoryId)) {
                return node;
            }
            if (node.getChildren() != null) {
                BpmProcessCategoryVO child = findCategoryNode(node.getChildren(), categoryId);
                if (child != null) {
                    return child;
                }
            }
        }
        return null;
    }

    @Override
    public List<BpmProcessCategoryVO> listLaunch(ListCategoryDTO dto) {
        return this.listCategoryVO(dto, true);
    }

    @Override
    public List<BpmProcess> listChildTop10(String keyword) {
        // 查询正常状态的子流程?
        return lambdaQuery().select(BpmProcess::getId, BpmProcess::getProcessName)
                .like(StringUtils.isNotEmpty(keyword), BpmProcess::getProcessName, keyword)
                .eq(BpmProcess::getProcessType, ProcessType.child.name())
                .eq(BpmProcess::getProcessState, BpmState.active.getValue())
                .orderByDesc(BpmProcess::getCreateTime).last("LIMIT 10").list();
    }

    @Transactional(rollbackFor = Exception.class)
    @Override
    public Long launchProcess(ProcessStartDTO dto, BpmCreator bpmCreator, boolean isMonitor) {
        log.info("[launchProcess] 入参: {}", BpmJacksonUtils.toJSONString(dto));
        BpmProcess bpmProcess = bpmEngine.processService().getProcessById(dto.getProcessId());
        BpmAssert.isTrue(null == bpmProcess, "指定流程模型不存在");
        // 状态、使用范围与发起权限校验（非监控模式）
        if (!isMonitor) {
            BpmAssert.isTrue(!BpmState.active.eq(bpmProcess.getProcessState()), "该流程已停用或为历史版本，不可发起");
            BpmAssert.isTrue(Objects.equals(2, bpmProcess.getUseScope()), "该流程已设置为禁止发起");
        }
        if (!isMonitor && bpmCreator != null && !UserSession.isAdmin(bpmCreator.getCreateId())) {
            List<BpmProcessActor> processActors = flwProcessActorMapper.selectList(
                    Wrappers.<BpmProcessActor>lambdaQuery()
                            .eq(BpmProcessActor::getProcessId, dto.getProcessId())
                            .eq(BpmProcessActor::getActorType, 0));
            if (CollUtil.isNotEmpty(processActors)) {
                Long creatorUid = bpmSystemUserHelper.parseLong(bpmCreator.getCreateId());
                List<Long> userRoleIds = bpmSystemUserHelper.getUserRoleIds(creatorUid);
                boolean allowed = processActors.stream()
                        .map(BpmProcessActor::getActorId)
                        .anyMatch(userRoleIds::contains);
                BpmAssert.isTrue(!allowed, "当前用户无权发起该流程");
            }
        }
        ProcessModel processModel = bpmProcess.model(true);
        // 获取未设置处理人员节点?
        final Map<String, DynamicAssignee> assigneeMap = dto.getAssigneeMap();
        if (MapUtil.isNotEmpty(assigneeMap)) {
            assigneeMap.forEach((k, v) -> {
                NodeModel nodeModel = processModel.getNode(k);
                if (nodeModel != null) {
                    BpmAssert.isTrue(CollUtil.isEmpty(v.getAssigneeList()) && BooleanUtil.isFalse(nodeModel.getAllowInitiatorSelectedPass()),
                      "节点【" + nodeModel.getNodeName() + "】未设置处理人员");
                }
            });
        }
        // 检查有所在未设置处理人节点
        List<NodeModel> unsetAssigneeNodes = ModelHelper.getUnsetAssigneeNodes(processModel.getNodeConfig());
        if (CollUtil.isNotEmpty(unsetAssigneeNodes)) {
            unsetAssigneeNodes.forEach(t -> {
                if (NodeSetType.supervisor.eq(t.getSetType())
                        || NodeSetType.multiLevelSupervisors.eq(t.getSetType())
                        || NodeSetType.matrix.eq(t.getSetType())) {
                    // 领导、矩阵等信息由 BpmTaskActorProvider 类提供，不认为非法逻辑
                    return;
                }

                final DynamicAssignee dynamicAssignee = assigneeMap != null ? assigneeMap.get(t.getNodeKey()) : null;
                //没有配置允许当节点实际没有人员时自动通过的判
                if (BooleanUtil.isFalse(t.getAllowInitiatorSelectedPass())) {
                    if (NodeSetType.specifyMembers.eq(t.getSetType())) {
                        BpmAssert.isTrue(null == dynamicAssignee || CollUtil.isEmpty(dynamicAssignee.getAssigneeList()),
                          "节点" + t.getNodeName() + " 】未设置处理人员");
                    } else if (NodeSetType.initiatorSelected.eq(t.getSetType())) {
                        BpmAssert.isTrue(null == dynamicAssignee || CollUtil.isEmpty(dynamicAssignee.getAssigneeList()),
                          "节点" + t.getNodeName() + " 】发起人自、未设置处理人员");
                    } else {
                        BpmAssert.isTrue(null == dynamicAssignee || CollUtil.isEmpty(dynamicAssignee.getAssigneeList()),
                          "节点" + t.getNodeName() + " 】未设置处理人员");
                    }
                }
            });
        }
        BpmDataTransfer.enter();
        try {
            // 传阅动态分配处理人
            if (null != assigneeMap) {
                BpmDataTransfer.dynamicAssignee(Collections.unmodifiableMap(assigneeMap));
            }

            // 传阅表单参
            BpmFormHelper.argsTransfer(dto.getProcessForm());

            // 发起前同步校验全局生命周期钩子（beforeSubmit），并合并提交前赋值的变量
            if (!dto.isSaveAsDraft() && bpmLifecycleHookDispatcher != null) {
                Map<String, Object> preSubmitUpdates = new HashMap<>();
                bpmLifecycleHookDispatcher.executeBeforeSubmit(dto.getProcessId(), dto.getProcessForm(), preSubmitUpdates);
                if (!preSubmitUpdates.isEmpty()) {
                    Map<String, Object> existingArgs = com.shengyu.framework.bpm.core.BpmDataTransfer.get("bpmFormArgs");
                    Map<String, Object> merged = existingArgs != null ? new HashMap<>(existingArgs) : new HashMap<>();
                    merged.putAll(preSubmitUpdates);
                    com.shengyu.framework.bpm.core.BpmDataTransfer.put("bpmFormArgs", merged);
                }
            }

            // 启动流程（提前将 title / urgent 写入启动变量，确保首节点 IM 审批卡片能立即读取自定义标题与加急标记）
            String resolvedTitle = CharSequenceUtil.isNotBlank(dto.getTitle())
                    ? dto.getTitle().trim()
                    : buildDefaultProcessTitle(dto.getProcessId(), dto.getProcessName(), bpmCreator);
            Map<String, Object> launchArgs = new HashMap<>();
            if (CharSequenceUtil.isNotBlank(resolvedTitle)) {
                launchArgs.put("title", resolvedTitle);
            }
            if (Boolean.TRUE.equals(dto.getUrgent())) {
                launchArgs.put("urgent", true);
            }
            Optional<BpmInstance> opt = bpmEngine.startInstanceById(dto.getProcessId(), bpmCreator,
                    launchArgs.isEmpty() ? null : launchArgs, dto.isSaveAsDraft(), () -> {
                BpmInstance bpmInstance = new BpmInstance();
                bpmInstance.setBusinessKey(dto.getBusinessKey());
                return bpmInstance;
            }, dto.getProcessName(), dto.getBusinessId(), dto.getBusinessAppId(), isMonitor);
            // 保存表单
            BpmInstance bpmInstance = opt.orElseThrow(() -> new ApiException("流程启动失败"));
            BpmAssert.isTrue(!bpmProcessFormService.saveForm(bpmInstance.getId(), dto.getProcessForm()), "保存保单失败");
            // 保存流程标题 / 紧急程度（未指定自定义业务名称时，默认按「流程模型名称-发起者-发起时间」生成）
            bpmInstanceExtInfoService.saveInfo(bpmInstance.getId(), resolvedTitle, dto.getUrgent());
            // 表单落库后再同步执行 onStart 生命周期钩子：保证钩子能读到表单字段，block 模式失败可回滚发起
            if (!dto.isSaveAsDraft() && bpmLifecycleHookDispatcher != null) {
                bpmLifecycleHookDispatcher.executeOnStart(bpmInstance.getId());
            }
            // 若从草稿箱恢复编辑/重新发起，清理旧草稿实例，防止草稿箱残留重复记录
            if (dto.getInstanceId() != null && !Objects.equals(dto.getInstanceId(), bpmInstance.getId())) {
                BpmHisInstance oldDraft = bpmEngine.queryService().getHistInstance(dto.getInstanceId());
                if (oldDraft != null
                        && com.shengyu.framework.bpm.common.enums.InstanceState.saveAsDraft.eq(oldDraft.getInstanceState())
                        && (bpmCreator == null || Objects.equals(oldDraft.getCreateId(), bpmCreator.getCreateId()))) {
                    Map<String, Object> destroyArgs = new HashMap<>(4);
                    if (bpmCreator != null) {
                        destroyArgs.put("operatorId", bpmCreator.getCreateId());
                        destroyArgs.put("operatorName", bpmCreator.getCreateBy());
                    }
                    bpmEngine.runtimeService().destroyByInstanceId(oldDraft.getId(), destroyArgs);
                    bpmHisInstanceExtMapper.deleteById(oldDraft.getId());
                }
            }
            return bpmInstance.getId();
        } finally {
            BpmDataTransfer.exit();
        }
    }

    /**
     * 默认流程业务名称格式：[流程模型名称]-发起者-发起时间
     */
    private String buildDefaultProcessTitle(Long processId, String dtoProcessName, BpmCreator bpmCreator) {
        String modelName = CharSequenceUtil.isNotBlank(dtoProcessName) ? dtoProcessName.trim() : null;
        if (modelName == null && processId != null) {
            BpmProcess proc = this.getById(processId);
            if (proc != null && CharSequenceUtil.isNotBlank(proc.getProcessName())) {
                modelName = proc.getProcessName().trim();
            }
        }
        if (CharSequenceUtil.isBlank(modelName)) {
            modelName = "审批流程";
        }
        String starter = (bpmCreator != null && CharSequenceUtil.isNotBlank(bpmCreator.getCreateBy()))
                ? bpmCreator.getCreateBy().trim()
                : "发起人";
        String timeStr = java.time.LocalDateTime.now()
                .format(java.time.format.DateTimeFormatter.ofPattern("yyyy-MM-dd HH:mm:ss"));
        return modelName + "-" + starter + "-" + timeStr;
    }

    @Override
    public Map<String, Object> getVariableByInstanceId(Long instanceId) {
        QueryService queryService = bpmEngine.queryService();
        BpmInstance fi = queryService.getInstance(instanceId);
        if (null != fi) {
            return fi.variableToMap();
        }

        // 已完成流程?
        BpmHisInstance fhi = queryService.getHistInstance(instanceId);
        if (null != fhi) {
            return fhi.variableToMap();
        }

        // 不存在情
        return new HashMap<>();
    }

    @Transactional(rollbackFor = Exception.class)
    @Override
    public boolean removeProcessByInstanceIds(List<Long> instanceIds, String operator, boolean monitor) {
        List<BpmHisInstance> flwHisInstanceList = bpmEngine.queryService()
          .selectListByinstanceIdList(instanceIds);
        if (CollUtil.isEmpty(flwHisInstanceList)) {
            BpmAssert.isTrue(CollUtil.isEmpty(flwHisInstanceList), "指定流程实例不存在");
        }
        // 非监控模
        if (!monitor) {
            List<BpmHisInstance> hisInstanceList = flwHisInstanceList.stream()
              .filter(t -> !t.getCreateId().equals(operator)).collect(Collectors.toList());
            if (CollUtil.isNotEmpty(hisInstanceList)) {
                BpmAssert.isTrue(true, "您没有权限删除流程实例id" + hisInstanceList.get(0).getId() + "的流程");
            }
        }
        for (Long instanceId : instanceIds) {
            BpmHisInstance fhi = flwHisInstanceList.stream().filter(t -> t.getId().equals(instanceId)).findFirst().orElse(null);
            BpmExtInstance extInstance = bpmEngine.queryService().getExtInstance(instanceId);
            if (null != fhi) {
                BpmAssert.isTrue(fhi.getInstanceState() > 0, "流程已执行结束不允许删除");
                ProcessInfoDTO processInfoDTO = new ProcessInfoDTO();
                processInfoDTO.setInstanceId(instanceId);
                final TaskApprovalVO taskApprovalVO = flwProcessTaskService.approvalInfo(processInfoDTO);
                if (!monitor && Integer.valueOf(0).equals(fhi.getInstanceState())) {
                    BpmAssert.isTrue(
                            !Boolean.TRUE.equals(taskApprovalVO.getSponsor()) && !Boolean.TRUE.equals(taskApprovalVO.getAllowDelete()),
                            "流程正在审批中，请先撤回至发起人节点后再删除");
                }
                //获取流程模型对应定义的配
                BpmProcessSetting processSetting = CharSequenceUtil.isNotBlank(extInstance.getProcessSetting())?
                  BpmContext.fromJson(extInstance.getProcessSetting(), BpmProcessSetting.class) : null;
                //查询所在有的待办任务
                bpmEngine.runtimeService().cascadeRemoveByInstanceId(instanceId);
                // 发布删除流程实例事件
                BpmEvent flowEvent = new BpmEvent();
                flowEvent.setInstanceId(fhi.getId());
                flowEvent.setBusinessId(extInstance.getBusinessId());
                flowEvent.setBusinessAppId(extInstance.getBusinessAppId());
                flowEvent.setBusinessKey(fhi.getBusinessKey());
                flowEvent.setType(BpmApiConstants.FLOW_INSTANCE_LISTENER_QUEUE);
                InstanceEvent instanceEvent = new InstanceEvent();
                instanceEvent.setEventType(InstanceEventType.remove);
                instanceEvent.setBpmInstance(fhi);
                LoginUser loginUser = UserSession.getLoginUser();
                instanceEvent.setBpmCreator(Objects.nonNull(loginUser) ? BpmCreator.of(String.valueOf(loginUser.getId()), loginUser.getNickname()) : BpmCreator.ADMIN);
                flowEvent.setInstanceEvent(instanceEvent);
                flowEvent.setTaskApprovalVO(JsonUtils.toJsonString(taskApprovalVO));
                eventPublisher.publishEvent(flowEvent);
            }
        }
        return true;
    }

    @Override
    public boolean resumeProcessByInstanceId(Long instanceId, boolean isMonitor) {
        return bpmEngine.executeResumeTask(instanceId, BpmHelper.getBpmCreator(), isMonitor);
    }

    @Override
    public boolean terminateProcessByInstanceId(Long instanceId, boolean isMonitor) {
        return bpmEngine.runtimeService().terminate(instanceId, BpmHelper.getBpmCreator(), isMonitor);
    }

    @Override
    public boolean forceArchiveProcessByInstanceId(Long instanceId, boolean isMonitor) {
        return bpmEngine.runtimeService().forceArchive(instanceId, BpmHelper.getBpmCreator(), isMonitor);
    }

    @Transactional(rollbackFor = Exception.class)
    @Override
    public boolean destroyProcessByInstanceId(DestroyInstanceDTO dto) {
        BpmCreator creator = BpmHelper.getBpmCreator();
        if (StringUtils.isNoneBlank(dto.getOpinion())) {
            BpmProcessApproval fpa = new BpmProcessApproval();
            fpa.setInstanceId(dto.getInstanceId());
            fpa.setType(com.shengyu.framework.bpm.common.enums.ApprovalActionType.TERMINATE.getCode());
            if (creator != null) {
                fpa.setCreateId(creator.getCreateId());
                fpa.setCreateBy(creator.getCreateBy());
            }
            ApprovalContent content = new ApprovalContent();
            content.setOpinion(dto.getOpinion());
            fpa.setContent(com.shengyu.framework.bpm.core.core.BpmTypeConverter.toFlowApprovalContent(content));
            bpmProcessApprovalService.save(fpa);
        }
        Map<String, Object> destroyArgs = new HashMap<>(4);
        if (creator != null) {
            destroyArgs.put("operatorId", creator.getCreateId());
            destroyArgs.put("operatorName", creator.getCreateBy());
        }
        return bpmEngine.runtimeService().destroyByInstanceId(dto.getInstanceId(), destroyArgs);
    }

    @Override
    public String getNodeModelById(Long id) {
        BpmProcess bpmProcess = this.checkById(id);
        return bpmProcess.getModelContent();
    }

    @Override
    public BpmProcessDTO getDtoById(Long id) {
        return getBpmProcessDTO(this.checkById(id));
    }

    @Override
    public BpmProcessDTO getLaunchDtoById(Long id) {
        return validateLaunchAccess(this.checkById(id));
    }

    @Override
    public BpmProcessDTO getLaunchDtoByKey(String key) {
        BpmProcess bpmProcess = baseMapper.selectOne(Wrappers.<BpmProcess>lambdaQuery()
                .eq(BpmProcess::getProcessKey, key)
                .eq(BpmProcess::getProcessState, BpmState.active.getValue()));
        BpmAssert.isEmpty(bpmProcess, "未发现指定流程模");
        return validateLaunchAccess(bpmProcess);
    }

    private BpmProcessDTO validateLaunchAccess(BpmProcess bpmProcess) {
        LoginUser loginUser = UserSession.getLoginUser();
        boolean isAdmin = loginUser != null && UserSession.isAdmin(String.valueOf(loginUser.getId()));
        if (!isAdmin) {
            BpmAssert.isTrue(!BpmState.active.eq(bpmProcess.getProcessState()), "该流程已停用或为历史版本，不可发起");
            BpmAssert.isTrue(Objects.equals(2, bpmProcess.getUseScope()), "该流程已设置为禁止发起");
            List<BpmProcessActor> processActors = flwProcessActorMapper.selectList(
                    Wrappers.<BpmProcessActor>lambdaQuery()
                            .eq(BpmProcessActor::getProcessId, bpmProcess.getId())
                            .eq(BpmProcessActor::getActorType, 0));
            if (CollUtil.isNotEmpty(processActors) && loginUser != null && loginUser.getId() != null) {
                List<Long> userRoleIds = bpmSystemUserHelper.getUserRoleIds(loginUser.getId());
                boolean allowed = processActors.stream()
                        .map(BpmProcessActor::getActorId)
                        .anyMatch(userRoleIds::contains);
                BpmAssert.isTrue(!allowed, "当前用户无权查看或发起该流程");
            }
        }
        return getBpmProcessDTO(bpmProcess);
    }

    public BpmProcessDTO getBpmProcessDTO(BpmProcess bpmProcess) {
        BpmAssert.isEmpty(bpmProcess, "未发现指定流程模");
        BpmProcessDTO dto = BpmProcessDTO.of(bpmProcess);
        // 流程权限
        List<BpmProcessPermission> permissionList = flwProcessPermissionService.getByProcessId(bpmProcess.getId());
        if (CollUtil.isNotEmpty(permissionList)) {
            dto.setProcessPermissionList(permissionList.stream().map(BpmProcessPermissionDTO::of).collect(
              Collectors.toList()));
        }
        // 流程配置
        BpmProcessConfigure configure = bpmProcessConfigureService.getByProcessId(bpmProcess.getId());
        if (null != configure) {
            dto.setCategoryId(configure.getCategoryId());
            dto.setProcessSetting(configure.getProcessSetting());
            if (ProcessType.business.eq(bpmProcess.getProcessType())) {
                dto.setBusinessForm(configure.getProcessForm());
                // 加载表单模板内容
                dto.setFormTemplate(bpmFormTemplateService.getByConfigure(configure.getProcessForm()));
            } else {
                dto.setProcessForm(configure.getProcessForm());
            }
        }
        return dto;
    }

    @Override
    public BpmProcessDTO getDtoByKey(String key) {
        return getBpmProcessDTO(baseMapper.selectOne(Wrappers.<BpmProcess>lambdaQuery()
          .eq(BpmProcess::getProcessKey, key).eq(BpmProcess::getProcessState, BpmState.active.getValue())));
    }

    @Transactional(rollbackFor = Exception.class)
    @Override
    public Long saveDto(BpmProcessDTO dto) {
        BpmAssert.isTrue(null == dto.getCategoryId(), "流程定义分类ID不存");
        // 流程类型归一化：仅允许 main/business/child，非法或为空一律归为主流程，避免脏数据导致发起列表查询不到
        if (!ProcessType.main.eq(dto.getProcessType())
                && !ProcessType.business.eq(dto.getProcessType())
                && !ProcessType.child.eq(dto.getProcessType())) {
            dto.setProcessType(ProcessType.main.name());
        }
        // 检查分组维护权限（按分组授权流程管理员）
        LoginUser sessionUser = UserSession.getLoginUser();
        bpmProcessCategoryService.checkCategoryAdminAccess(dto.getCategoryId(),
          sessionUser == null ? null : sessionUser.getId());
        ProcessModel processModel = ModelHelper.buildProcessModel(dto.getModelContent());
        NodeModel rootNode = processModel.getNodeConfig();
        // 检查流程模型是否符合规
        checkProcessModel(rootNode);
        // 检查流程定义操作权
        if (null != dto.getProcessId()) {
            this.checkOperateApproval(dto.getProcessId());
            this.checkNotPreset(dto.getProcessId());
        }

        // 检查流程定义KEY唯一
        this.checkProcessKey(dto.getProcessId(), dto.getProcessKey());

        // 部署流程定义，修改会产生历史流程
        final Long processId = processService.deploy(dto.getProcessId(), dto.getModelContent(),
          BpmHelper.getBpmCreator(), true, bpmProcess -> {
              // 流程图标
              bpmProcess.setProcessIcon(dto.getProcessIcon());

              // 流程类型
              bpmProcess.setProcessType(dto.getProcessType());

              // 创建 0 不可用状态，需要发布后才可以使
              bpmProcess.setFlowState(BpmState.inactive);

              // 备注说明
              bpmProcess.setRemark(dto.getRemark());
          });

        // 流程定义权限
        List<BpmProcessPermissionDTO> processPermissionList = dto.getProcessPermissionList();
        if (CollUtil.isNotEmpty(processPermissionList)) {
            BpmAssert.isTrue(!flwProcessPermissionService.saveProcessPermissions(processId, processPermissionList),
              "流程定义管理权限保存失败");
        }

        // 设置流程定义参与者，限制发起人角
        List<NodeAssignee> nodeAssigneeList = rootNode.getNodeAssigneeList();
        if (CollUtil.isNotEmpty(nodeAssigneeList)) {
            BpmAssert.isTrue(!flwProcessActorService.saveProcessActors(processId, nodeAssigneeList.stream().map(t -> {
                BpmProcessActor fpa = new BpmProcessActor();
                fpa.setProcessId(processId);
                // 暂时支持角色限制
                fpa.setActorType(0);
                fpa.setActorId(Long.valueOf(t.getId()));
                fpa.setActorName(t.getName());
                return fpa;
            }).collect(Collectors.toList())), "流程发起人参与者信息保存失败");
        }

        // 保存流程定义配置
        if (null != dto.getCategoryId()) {
            BpmAssert.isTrue(!bpmProcessConfigureService.saveByDto(processId, dto), "流程定义配置保存失败");
        }
        return processId;
    }

    /**
     * 验证判断非历史版本流程流程唯一标识key
     */
    private void checkProcessKey(Long processId, String processKey) {
        BpmAssert.isTrue(processKey != null && !PROCESS_KEY_PATTERN.matcher(processKey).matches(),
                "流程标识需以字母开头，仅包含字母、数字、下划线、中划线，长度 2~50");
        BpmAssert.isTrue(existsProcessKey(processKey, processId), "流程唯一标识key不允许重复");
    }

    @Override
    public boolean existsProcessKey(String processKey, Long excludeId) {
        if (processKey == null || processKey.trim().isEmpty()) {
            return false;
        }
        Long count = lambdaQuery().ne(null != excludeId, BpmProcess::getId, excludeId)
          .ne(BpmProcess::getProcessState, BpmState.history.getValue())
          .eq(BpmProcess::getProcessKey, processKey.trim()).count();
        return null != count && count > 0;
    }

    @Transactional(rollbackFor = Exception.class)
    @Override
    public boolean removeProcessInfo(Long id) {
        // 检查流程定义操作权
        this.checkOperateApproval(id);
        this.checkNotPreset(id);

        // 删除流程前校验所有版本是否存在在途或历史实例，禁止级联销毁生产单据
        BpmProcess bpmProcess = this.checkById(id);
        List<BpmProcess> targetProcesses = baseMapper.selectListByProcessKey(null, bpmProcess.getProcessKey());
        if (CollUtil.isEmpty(targetProcesses)) {
            targetProcesses = Collections.singletonList(bpmProcess);
        }
        List<Long> targetProcessIds = targetProcesses.stream()
                .map(BpmProcess::getId)
                .filter(Objects::nonNull)
                .collect(Collectors.toList());
        if (CollUtil.isNotEmpty(targetProcessIds)) {
            Long activeCount = flwInstanceMapper.selectCount(
                    com.baomidou.mybatisplus.core.toolkit.Wrappers.<BpmInstance>lambdaQuery()
                            .in(BpmInstance::getProcessId, targetProcessIds));
            BpmAssert.isTrue(activeCount != null && activeCount > 0,
                    "该流程存在 " + activeCount + " 条审批中的在途实例，禁止删除流程定义（请先停用或等待审批结束）");
            Long hisCount = bpmHisInstanceExtMapper.selectCount(
                    com.baomidou.mybatisplus.core.toolkit.Wrappers.<BpmHisInstance>lambdaQuery()
                            .in(BpmHisInstance::getProcessId, targetProcessIds));
            BpmAssert.isTrue(hisCount != null && hisCount > 0,
                    "该流程存在 " + hisCount + " 条历史审批记录，禁止物理删除（请通过停用保留审计数据）");
        }
        targetProcesses.forEach(t -> this.cascadeRemoveById(t.getId()));
        return true;
    }

    private void cascadeRemoveById(Long id) {
        // 删除相关流程定义信息
        flwProcessActorService.removeByProcessId(id);
        flwProcessPermissionService.removeByProcessId(id);
        bpmProcessConfigureService.removeByProcessId(id);
        // 级联删除相关信息
        bpmEngine.processService().cascadeRemove(id);
    }

    @org.springframework.beans.factory.annotation.Value("${shengyu.demo.protection-enabled:false}")
    private boolean demoProtectionEnabled;

    private void checkNotPreset(Long processId) {
        if (!demoProtectionEnabled || processId == null) {
            return;
        }
        BpmProcess process = super.getById(processId);
        BpmAssert.isTrue(process != null && Boolean.TRUE.equals(process.getIsPreset()),
                "演示基线数据受保护，请复制或新建自己的数据进行测试");
    }

    private void checkOperateApproval(Long processId) {
        LoginUser userSession = UserSession.getLoginUser();
        if (userSession == null || userSession.getId() == null) {
            BpmAssert.isTrue(true, "请登录后再操作审批流程");
            return;
        }
        if (!UserSession.isAdmin(String.valueOf(userSession.getId()))) {
            List<BpmProcessPermission> fppList = flwProcessPermissionService.getByProcessId(processId);
            //流程本身没有设置管理员，则无需判断
            if (CollUtil.isEmpty(fppList)) {
                return;
            }
            BpmProcessPermission fpp = fppList.stream()
              .filter(t -> Objects.equals(t.getUserId(), String.valueOf(userSession.getId()))).findFirst()
              .orElse(null);
            if (Objects.isNull(fpp)) {
                BpmAssert.isTrue(true, "无权限编辑操作审批流程");
            }
            if (null != fpp) {
                BpmAssert.isTrue(!fpp.allowOperateApproval(), "无权限编辑操作审批流程");
            }
        }
    }

    protected BpmProcessPermission getBpmProcessPermissionByProcessId(LoginUser userSession, Long processId) {
        String userId = null == userSession ? null : String.valueOf(userSession.getId());
        return flwProcessPermissionService.getByUserIdAndProcessId(userId, processId);
    }

    @Transactional(rollbackFor = Exception.class)
    @Override
    public boolean sort(List<BpmCategorySortDTO> dtoList) {
        if (CollUtil.isNotEmpty(dtoList)) {
            int i = 0;
            List<BpmProcessCategory> fpcList = new ArrayList<>();
            List<BpmProcess> fpList = new ArrayList<>();
            for (BpmCategorySortDTO dto : dtoList) {
                List<Long> processIds = dto.getProcessIds();
                if (CollUtil.isNotEmpty(processIds)) {
                    int j = 0;
                    fpcList.add(dto.toBpmProcessCategory(++i));
                    for (Long processId : processIds) {
                        BpmProcess fp = new BpmProcess();
                        fp.setId(processId);
                        fp.setSort(++j);
                        fpList.add(fp);
                    }
                }
            }
            // 更新流程排序
            if (CollUtil.isNotEmpty(fpList)) {
                bpmProcessConfigureService.updateRelation(dtoList);
                BpmAssert.isTrue(!super.updateBatchById(fpList), "流程顺序保存失败");
            }
            // 更新流程分类顺序
            if (CollUtil.isNotEmpty(fpcList)) {
                BpmAssert.isTrue(!bpmProcessCategoryService.sort(fpcList), "流程分类顺序保存失败");
            }
        }
        return true;
    }

    @Override
    public boolean updateSateById(Long id, Integer state) {
        // 检查流程定义操作权
        this.checkOperateApproval(id);
        this.checkNotPreset(id);

        BpmProcess existing = this.checkById(id);
        // 启用或停用均需失效流程模型缓存（必须使用包含 processKey 与 tenantId 的完整实体）
        BpmContext.invalidateProcessModel(existing.modelCacheKey());

        BpmProcess bpmProcess = new BpmProcess();
        bpmProcess.setId(id);
        int dbState = Objects.equals(1, state) ? 1 : 0;
        bpmProcess.setProcessState(dbState);
        return super.updateById(bpmProcess);
    }

    @Transactional(rollbackFor = Exception.class)
    @Override
    public boolean cloneById(Long id) {
        // 检查流程定义操作权
        this.checkOperateApproval(id);

        // 克隆流程
        String suffix = "Copy" + System.currentTimeMillis();
        BpmProcessDTO dto = this.getDtoById(id);
        dto.setProcessId(null);
        dto.setProcessName(dto.getProcessName() + suffix);
        String baseKey = dto.getProcessKey() != null ? dto.getProcessKey() : "proc";
        int maxBaseLen = Math.max(1, 50 - suffix.length());
        dto.setProcessKey((baseKey.length() > maxBaseLen ? baseKey.substring(0, maxBaseLen) : baseKey) + suffix);
        dto.setProcessType(dto.getProcessType());
        String modelContent = dto.getModelContent();
        Map<String, Object> modelContentMap = BpmJacksonUtils.readMap(modelContent);
        modelContentMap.put("name", dto.getProcessName());
        modelContentMap.put("key", dto.getProcessKey());
        dto.setModelContent(BpmJacksonUtils.toJson(modelContentMap));
        return null != getSelf().saveDto(dto);
    }

    @Transactional(rollbackFor = Exception.class)
    @Override
    public boolean checkoutById(Long id) {
        // 检查流程定义操作权
        this.checkOperateApproval(id);
        this.checkNotPreset(id);

        // 检出历史流程
        BpmProcess bpmProcess = this.checkById(id);
        BpmAssert.isTrue(!BpmState.history.eq(bpmProcess.getProcessState()), "仅历史版本允许检出");
        final int hisVersion = bpmProcess.getProcessVersion();
        BpmProcess currentProcess = lambdaQuery().eq(BpmProcess::getProcessKey, bpmProcess.getProcessKey())
          .ne(BpmProcess::getProcessState, BpmState.history.getValue()).one();
        if (null != currentProcess) {
            this.checkNotPreset(currentProcess.getId());
            // 启用历史流程，设置为当前版本
            BpmProcess temp = new BpmProcess();
            temp.setId(bpmProcess.getId());
            temp.setProcessVersion(currentProcess.getProcessVersion());
            temp.setProcessState(currentProcess.getProcessState());
            if (super.updateById(temp)) {
                // 当前流程归档为历史状态，并失效流程模型缓存防止签出后命中旧版本
                BpmProcess his = new BpmProcess();
                his.setId(currentProcess.getId());
                his.setProcessVersion(hisVersion);
                his.setFlowState(BpmState.history);
                boolean ok = super.updateById(his);
                if (ok) {
                    BpmContext.invalidateProcessModel(bpmProcess.modelCacheKey());
                    BpmContext.invalidateProcessModel(currentProcess.modelCacheKey());
                }
                return ok;
            }
        }
        return false;
    }

    @Override
    @Transactional(rollbackFor = Exception.class)
    public boolean updateInstance(ApiUpdateInstanceDTO instanceDTO) {
        BpmInstance bpmInstance = new BpmInstance();
        bpmInstance.setId(instanceDTO.getInstanceId());
        flwInstanceMapper.updateById(bpmInstance);
        BpmHisInstance bpmHisInstance = new BpmHisInstance();
        bpmHisInstance.setId(instanceDTO.getInstanceId());
        bpmHisInstanceExtMapper.updateById(bpmHisInstance);
        return true;
    }

    @Override
    public boolean updateAssigneeMap(ApiUpdateAssigneeDTO dto) {
        BpmInstance bpmInstance = flwInstanceMapper.selectById(dto.getInstanceId());
        BpmAssert.isTrue(null == bpmInstance, "流程实例未找到或已结束");
        // 传阅动态分配处理人
        if (null != dto.getAssigneeMap()) {
            BpmDataTransfer.enter();
            try {
                BpmDataTransfer.dynamicAssignee(Collections.unmodifiableMap(dto.getAssigneeMap()));
                ProcessModel processModel = bpmEngine.runtimeService().getProcessModelByInstanceId(bpmInstance.getId());

                // 重新加载流程模型内容
                ModelHelper.reloadProcessModel(bpmEngine.getContext(), bpmInstance.getId(), processModel);
            } finally {
                BpmDataTransfer.exit();
            }
        }
        return true;
    }

    @Override
    @Transactional(rollbackFor = Exception.class)
    public boolean updateProcessModel(UpdateProcessModelDTO dto) {
        com.shengyu.framework.bpm.core.license.BpmLicenseGuard.assertFeature(
                com.shengyu.framework.bpm.core.license.BpmLicenseFeature.BPM_LIVE_EDIT, "流程监控热修改");
        BpmInstance bpmInstance = flwInstanceMapper.selectById(dto.getInstanceId());
        BpmAssert.isTrue(null == bpmInstance, "流程实例未找到或已结束");
        ProcessModel processModel = BpmContext.fromJson(dto.getModelContent(), ProcessModel.class);
        BpmAssert.isTrue(processModel == null || processModel.getNodeConfig() == null, "流程模型 JSON 无效");
        NodeModel rootNode = processModel.getNodeConfig();
        // 检查流程模型是否符合规范
        checkProcessModel(rootNode);
        // 校验当前所有在途活跃任务的节点在新模型中依然存在，防止误删当前节点导致实例瘫痪
        List<BpmTask> activeTasks = bpmEngine.queryService().getTasksByInstanceId(bpmInstance.getId());
        if (CollUtil.isNotEmpty(activeTasks)) {
            for (BpmTask activeTask : activeTasks) {
                BpmAssert.isTrue(processModel.getNode(activeTask.getTaskKey()) == null,
                        "禁止删除或修改正在审批中的节点：" + activeTask.getTaskKey());
            }
        }
        // 更新流程实例模型
        BpmExtInstance extInstance = new BpmExtInstance();
        extInstance.setId(bpmInstance.getId());
        if (dto.getProcessSetting() != null) {
            extInstance.setProcessSetting(BpmJacksonUtils.toJson(dto.getProcessSetting()));
        }
        extInstance.setModelContent(BpmContext.toJson(processModel.cleanParentNode()));
        extInstance.setTaskKey(processModel.getNodeConfig().getNodeKey());
        flwExtInstanceMapper.updateById(extInstance);
        // 事务提交后再失效缓存，避免回滚污染缓存
        String cacheKey = BpmConstants.processInstanceCacheKey + bpmInstance.getId();
        if (org.springframework.transaction.support.TransactionSynchronizationManager.isSynchronizationActive()) {
            org.springframework.transaction.support.TransactionSynchronizationManager.registerSynchronization(
                    new org.springframework.transaction.support.TransactionSynchronization() {
                        @Override
                        public void afterCommit() {
                            BpmContext.invalidateProcessModel(cacheKey);
                        }
                    });
        } else {
            BpmContext.invalidateProcessModel(cacheKey);
        }
        return true;
    }

    @Transactional(rollbackFor = Exception.class)
    @Override
    public boolean updateProcessInfo(UpdateProcessInfoDTO dto) {
        BpmExtInstance extInstance = flwExtInstanceMapper.selectById(dto.getInstanceId());
        BpmAssert.isTrue(extInstance == null || extInstance.getProcessId() == null,
            "流程实例未找到或未关联流程模型");
        BpmProcess process = this.checkById(extInstance.getProcessId());
        this.checkNotPreset(process.getId());
        BpmProcess update = new BpmProcess();
        update.setId(process.getId());
        boolean changed = false;
        if (StringUtils.isNotBlank(dto.getProcessName())) {
            update.setProcessName(dto.getProcessName().trim());
            changed = true;
        }
        if (dto.getCategoryId() != null) {
            // 分组维护权限（按分组授权流程管理员）
            LoginUser infoUser = UserSession.getLoginUser();
            bpmProcessCategoryService.checkCategoryAdminAccess(dto.getCategoryId(),
              infoUser == null ? null : infoUser.getId());
            BpmProcessCategory category = bpmProcessCategoryService.getById(dto.getCategoryId());
            BpmAssert.isTrue(category == null, "流程分类不存在");
            BpmProcessConfigure configure = bpmProcessConfigureService.getByProcessId(process.getId());
            BpmAssert.isTrue(configure == null, "流程分类配置不存在");
            BpmProcessConfigure updateConfigure = new BpmProcessConfigure();
            updateConfigure.setId(configure.getId());
            updateConfigure.setCategoryId(dto.getCategoryId());
            BpmAssert.isTrue(!bpmProcessConfigureService.updateById(updateConfigure), "流程分类保存失败");
            changed = true;
        }
        BpmAssert.isTrue(!changed, "未提供需要修改的流程基础信息");
        if (StringUtils.isBlank(dto.getProcessName())) {
            return true;
        }
        return super.updateById(update);
    }

    /**
     * 检查流程模型是否符合规
     * @param rootNode 流程模型根节点?
     */
    private void checkProcessModel(NodeModel rootNode) {
        int checkNodeModel = ModelHelper.checkNodeModel(rootNode);
        if (checkNodeModel > 0) {
            BpmAssert.isTrue(Objects.equals(1, checkNodeModel), "模型节点名称不允许重复");
            BpmAssert.isTrue(Objects.equals(2, checkNodeModel), "自动通过节点配置错误，请确保包含在条件分支节点中");
            BpmAssert.isTrue(Objects.equals(3, checkNodeModel), "自动拒绝节点配置错误，请确保包含在条件分支节点中");
            BpmAssert.isTrue(Objects.equals(4, checkNodeModel), "路由节点必须配置错误，请确保配置路由分支");
            BpmAssert.isTrue(Objects.equals(5, checkNodeModel), "子流程节点配置错误，请确保已选择子流程");
            BpmAssert.isTrue(Objects.equals(6, checkNodeModel), "抄送节点配置错误，请配置处理人或允许抄送自选");
            BpmAssert.isTrue(Objects.equals(7, checkNodeModel), "指定成员审批配置错误，请确保配置处理人员");
        }
        BpmAssert.isTrue(null == rootNode.getChildNode(), "必须存在两个以上节点");
        int checkConditionNode = ModelHelper.checkConditionNode(rootNode);
        if (checkConditionNode > 0) {
            BpmAssert.isTrue(Objects.equals(1, checkConditionNode), "存在多个条件表达式为空");
            BpmAssert.isTrue(Objects.equals(2, checkConditionNode), "存在多个条件子节点为空");
            BpmAssert.isTrue(Objects.equals(3, checkConditionNode), "存在条件节点KEY重复");
        }
        BpmAssert.isTrue(!ModelHelper.checkExistApprovalNode(rootNode), "必须存在审批节点");
        // 子表单多挂载：回写目标变量不允许冲突（防止多个子表单写同一变量导致数据错乱）
        checkSubFormWriteBackConflicts(rootNode);
        // 内核模型校验器补充校验：可达性、条件分支完整性、审批节点人员（与设计器校验同源）
        ProcessModelValidator validator = SpringUtil.getBean(ProcessModelValidator.class);
        if (validator != null) {
            ProcessModel validationModel = new ProcessModel();
            validationModel.setNodeConfig(rootNode);
            java.util.List<BpmValidationIssue> errors = validator.validateErrors(validationModel);
            if (!errors.isEmpty()) {
                BpmAssert.isTrue(true, errors.get(0).getMessage());
            }
        }
    }

    /**
     * 校验各节点子表单回写映射的目标变量唯一：
     * 同一节点内多个子表单（或单表单多条映射）不得指向同一 targetVarKey，
     * 从配置期阻断"多表单回写互相覆盖"导致的分支判断错乱。
     */
    @SuppressWarnings("unchecked")
    private void checkSubFormWriteBackConflicts(NodeModel node) {
        if (node == null) {
            return;
        }
        java.util.Set<String> seen = new java.util.HashSet<>();
        java.util.List<java.util.Map<String, Object>> configs = new java.util.ArrayList<>();
        if (node.getExtendConfig() != null) {
            Object multi = node.getExtendConfig().get("subFormConfigs");
            if (multi instanceof java.util.List) {
                for (Object o : (java.util.List<?>) multi) {
                    if (o instanceof java.util.Map) {
                        configs.add((java.util.Map<String, Object>) o);
                    }
                }
            }
            Object single = node.getExtendConfig().get("subFormConfig");
            if (single instanceof java.util.Map && configs.isEmpty()) {
                configs.add((java.util.Map<String, Object>) single);
            }
        }
        for (java.util.Map<String, Object> cfg : configs) {
            Object mappingsObj = cfg.get("writeBackMappings");
            if (!(mappingsObj instanceof java.util.List)) {
                continue;
            }
            String tplName = cfg.get("templateName") != null ? String.valueOf(cfg.get("templateName")) : String.valueOf(cfg.get("templateId"));
            for (Object rowObj : (java.util.List<?>) mappingsObj) {
                if (!(rowObj instanceof java.util.Map)) {
                    continue;
                }
                Object targetKey = ((java.util.Map<?, ?>) rowObj).get("targetVarKey");
                if (targetKey == null || String.valueOf(targetKey).trim().isEmpty()) {
                    continue;
                }
                String key = String.valueOf(targetKey).trim();
                if (!seen.add(key)) {
                    BpmAssert.isTrue(true, "子表单「" + tplName + "」回写目标变量「" + key + "」与其他子表单回写冲突，请修改映射后保存");
                }
            }
        }
        if (node.getChildNode() != null) {
            checkSubFormWriteBackConflicts(node.getChildNode());
        }
        java.util.List<com.shengyu.framework.bpm.core.model.ConditionNode> branches = new java.util.ArrayList<>();
        if (node.getConditionNodes() != null) {
            branches.addAll(node.getConditionNodes());
        }
        if (node.getParallelNodes() != null) {
            branches.addAll(node.getParallelNodes());
        }
        if (node.getInclusiveNodes() != null) {
            branches.addAll(node.getInclusiveNodes());
        }
        if (node.getRouteNodes() != null) {
            branches.addAll(node.getRouteNodes());
        }
        for (com.shengyu.framework.bpm.core.model.ConditionNode cn : branches) {
            if (cn != null && cn.getChildNode() != null) {
                checkSubFormWriteBackConflicts(cn.getChildNode());
            }
        }
    }

    /**
     * 获得自身的代理对象，解决 AOP 生效问题
     * @return 自己
     */
    private BpmProcessServiceImpl getSelf() {
        return SpringUtil.getBean(getClass());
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

