package com.shengyu.module.bpm.framework.bpm;

import cn.hutool.core.text.CharSequenceUtil;
import cn.hutool.core.util.BooleanUtil;
import cn.hutool.core.collection.CollUtil;
import com.shengyu.framework.bpm.core.BpmConstants;
import com.shengyu.framework.bpm.core.FlowDataTransfer;
import com.shengyu.framework.bpm.core.TaskActorProvider;
import com.shengyu.framework.bpm.common.util.BpmAssert;
import com.shengyu.framework.bpm.common.util.FlowObjectUtils;
import com.shengyu.framework.bpm.core.core.Execution;
import com.shengyu.framework.bpm.core.core.BpmCreator;
import com.shengyu.framework.bpm.common.enums.ActorType;
import com.shengyu.framework.bpm.common.enums.NodeSetType;
import com.shengyu.framework.bpm.common.enums.PerformType;
import com.shengyu.framework.bpm.common.enums.TaskType;
import com.shengyu.framework.bpm.core.entity.BpmInstance;
import com.shengyu.framework.bpm.core.entity.BpmTask;
import com.shengyu.framework.bpm.core.entity.BpmTaskActor;
import com.shengyu.framework.bpm.common.util.BpmAssert;
import com.shengyu.framework.bpm.core.model.DynamicAssignee;
import com.shengyu.framework.bpm.core.model.NodeAssignee;
import com.shengyu.framework.bpm.core.model.NodeCandidate;
import com.shengyu.framework.bpm.core.model.NodeModel;
import java.util.ArrayList;
import java.util.Collections;
import java.util.List;
import java.util.Collection;
import java.util.Map;
import java.util.Objects;
import java.util.function.Function;
import java.util.function.Supplier;
import java.util.stream.Collectors;
import com.shengyu.module.bpm.service.IBpmMatrixService;
import com.shengyu.module.system.api.user.AdminUserApi;
import com.shengyu.module.system.api.user.dto.AdminUserRespDTO;
import javax.annotation.Resource;
import lombok.extern.slf4j.Slf4j;
import org.springframework.stereotype.Component;

@Slf4j
@Component
public class FlowTaskActorProvider implements TaskActorProvider {

    @Resource
    private BpmSystemUserHelper bpmSystemUserHelper;
    @Resource
    private IBpmMatrixService bpmMatrixService;
    @Resource
    private AdminUserApi adminUserApi;

    @Override
    public boolean isAllowed(NodeModel nodeModel, BpmCreator flowCreator) {
        List<NodeAssignee> nodeAssigneeList = nodeModel.getNodeAssigneeList();
        if (FlowObjectUtils.isNotEmpty(nodeAssigneeList)) {
            if (NodeSetType.specifyMembers.eq(nodeModel.getSetType())) {
                return nodeAssigneeList.stream().anyMatch(t -> Objects.equals(t.getId(), flowCreator.getCreateId()));
            }
            if (NodeSetType.role.eq(nodeModel.getSetType())) {
                List<String> roleIds = nodeModel.getNodeAssigneeList().stream().map(NodeAssignee::getId).collect(Collectors.toList());
                List<String> userIds = bpmSystemUserHelper.getUserIdsByRoleIds(roleIds);
                BpmAssert.isTrue(!userIds.contains(flowCreator.getCreateId()), "当前用户无操作权限");
            }
        }
        return true;
    }

    @Override
    public Integer getActorType(NodeModel nodeModel) {
        // 全部人员参与审批分组策略
        if (nodeModel.allJoinGroupStrategy()) {
            // 0，用
            return 0;
        }

        // 1，角
        if (NodeSetType.role.eq(nodeModel.getSetType())) {
            return 1;
        }

        // 2，部门?
        if (NodeSetType.department.eq(nodeModel.getSetType())) {
            return 2;
        }

        // 发起人自选情
        if (NodeSetType.initiatorSelected.eq(nodeModel.getSetType())) {
            if (Objects.equals(3, nodeModel.getSelectMode())) {
                // 1，自选一个人 2，自选多个人 3，自选角
                return 1;
            } else {
                // 候、情
                NodeCandidate nodeCandidate = nodeModel.getNodeCandidate();
                if (null != nodeCandidate) {
                    // 1，角
                    if (Objects.equals(1, nodeCandidate.getType())) {
                        return 1;
                    }

                    // 2，部门?
                    if (Objects.equals(2, nodeCandidate.getType())) {
                        return 2;
                    }
                }
            }
        }

        // 其它类型自定义映
        return 0;
    }

    @Override
    public List<BpmTaskActor> getTaskActors(NodeModel nodeModel, Execution execution) {
        final Integer nodeType = nodeModel.getType();
        if (TaskType.callProcess.eq(nodeType) || TaskType.trigger.eq(nodeType) || TaskType.timer.eq(nodeType)) {
            // 子流程，触发器情
            return Collections.emptyList();
        }

        final BpmCreator flowCreator = execution.getBpmCreator();
        if (TaskType.major.eq(nodeType)) {
            // 发起人审批，经过 isAllowed 验证合法，直接返回当前执行人
            return Collections.singletonList(BpmTaskActor.ofBpmCreator(flowCreator));
        }

        if (TaskType.approval.eq(nodeType)) {
            /*
             * 审核人类
             * <p>
             * 1，指定成
             * 2，部门负责人
             * 3，角
             * 4，发起人自选
             * 5，发起人自己
             * 6，分管领
             * 7，部门?
             * </p>
             */
            if (NodeSetType.supervisor.eq(nodeModel.getSetType())) {
                // 2，部门负责人是取当时发起流程创建者的部门负责
                BpmInstance fi = execution.getBpmInstance();
                return getDepartmentHeadInfo(BpmCreator.of(fi.getCreateId(), fi.getCreateBy()), nodeModel, () -> "未找到任何发起人的部门负责人信息");
            } else if (NodeSetType.initiatorSelected.eq(nodeModel.getSetType())) {
                // 4，发起人自选
                Map<String, Object> modelData = FlowDataTransfer.get(BpmConstants.processDynamicAssignee);
                if (FlowObjectUtils.isNotEmpty(modelData)) {
                    // 删除动、分配处理人员参
                    FlowDataTransfer.removeByKey(BpmConstants.processDynamicAssignee);
                    DynamicAssignee dynamicAssignee = (DynamicAssignee) modelData.get(nodeModel.getNodeKey());
                    if (null != dynamicAssignee && CollUtil.isNotEmpty(dynamicAssignee.getAssigneeList())) {
                        return dynamicAssignee.getAssigneeList().stream().map(t -> {
                            BpmTaskActor flwTaskActor = BpmTaskActor.ofNodeAssignee(t);
                            // 前端 1 用户 3 角色 转为后台对应0，用1，角
                            Integer type = dynamicAssignee.getType();
                            flwTaskActor.setActorType(Objects.equals(3, type) ? ActorType.role.getValue() : ActorType.user.getValue());
                            return flwTaskActor;
                        }).collect(Collectors.toList());
                    }
                }
            } else if (NodeSetType.initiatorThemselves.eq(nodeModel.getSetType())) {
                // 5，发起人自己
                BpmInstance fi = execution.getBpmInstance();
                return Collections.singletonList(BpmTaskActor.ofUser(String.valueOf(fi.getTenantId()), fi.getCreateId(), fi.getCreateBy()));
            } else if (NodeSetType.multiLevelSupervisors.eq(nodeModel.getSetType())) {
                // 6，分管领导是取当时发起流程创建人的分管领导
                BpmInstance fi = execution.getBpmInstance();
                return getDepartmentHeadInfo(BpmCreator.of(fi.getCreateId(), fi.getCreateBy()), nodeModel, () -> "未找到任何发起人的分管领导信息");
            } else if (NodeSetType.matrix.eq(nodeModel.getSetType())) {
                // 9，多维审批矩阵
                return resolveMatrixTaskActors(execution, nodeModel);
            } else if (NodeSetType.formField.eq(nodeModel.getSetType())) {
                // 10，表单人员字段：审批人来自表单中人员选择控件的值
                return resolveFormFieldTaskActors(execution, nodeModel);
            }
        }
        //审批模型设置了处理人，比如角色设置了对应的角色数
        List<NodeAssignee> nodeAssigneeList = nodeModel.getNodeAssigneeList();
        if (FlowObjectUtils.isNotEmpty(nodeAssigneeList)) {

            if (null == nodeModel.getSetType()

              // 1，指定成
              || NodeSetType.specifyMembers.eq(nodeModel.getSetType())

              // 4，发起人自选
              || NodeSetType.initiatorSelected.eq(nodeModel.getSetType())

              // 8，指定候选人
              || NodeSetType.designatedCandidate.eq(nodeModel.getSetType())) {

                boolean isRole = false;
                boolean isDepartment = false;
                if (Objects.equals(3, nodeModel.getSelectMode())) {
                    // 3，自选角
                    isRole = true;
                } else if (Objects.equals(4, nodeModel.getSelectMode())) {
                    // 4，自选部门?
                    isDepartment = true;
                } else {
                    // 自、、、人判断参与者类
                    NodeCandidate nodeCandidate = nodeModel.getNodeCandidate();
                    if (null != nodeCandidate) {
                        // 1，角
                        if (Objects.equals(1, nodeCandidate.getType())) {
                            isRole = true;
                        } else if (Objects.equals(2, nodeCandidate.getType())) {
                            // 2，部门?
                            isDepartment = true;
                        }
                    }
                }

                if (isRole) {
                    return flwTaskActorRoleUserList(nodeAssigneeList, nodeModel);
                }

                if (isDepartment) {
                    return flwTaskActorDepartmentUserList(nodeAssigneeList, nodeModel);
                }

                // 读取当前节点配置信息（票签保留成员权重）
                boolean saveWeight = nodeModel.saveWeight();
                return nodeAssigneeList.stream().map(t -> {
                    BpmTaskActor actor = BpmTaskActor.ofNodeAssignee(t);
                    if (saveWeight) {
                        actor.setWeight(t.getWeight());
                    }
                    return actor;
                }).collect(Collectors.toList());
            }

            if (NodeSetType.role.eq(nodeModel.getSetType())) {
                // 3，角
                return flwTaskActorRoleUserList(nodeAssigneeList, nodeModel);
            }
            if (NodeSetType.department.eq(nodeModel.getSetType())) {
                // 7，部门?
                return flwTaskActorDepartmentUserList(nodeAssigneeList, nodeModel);
            }
        }
        // 允许当节点实际没有人员时自动通过
        if (BooleanUtil.isFalse(nodeModel.getAllowInitiatorSelectedPass())) {
            BpmAssert.isTrue(true, "请选择设置流程处理人信息");
        }
        return Collections.emptyList();
    }

    /**
     * 非正常创建任务处理逻辑，默认抛出异
     *
     * @param flwTask     当前任务
     * @param performType 任务参与类型 {@link PerformType}
     * @param taskActors  任务参与者?
     * @param execution   执行对象 {@link Execution}
     * @param nodeModel   模型节点 {@link NodeModel}
     * @return 返回 true 不再创建任务，返false 解决异常补充回写 taskActors 信息
     */
    @Override
    public boolean abnormal(BpmTask flwTask, PerformType performType, List<BpmTaskActor> taskActors,
      Execution execution, NodeModel nodeModel) {
        // 没有人员时配置了允许自动通过
        if (BooleanUtil.isTrue(nodeModel.getAllowInitiatorSelectedPass())) {
            return true;
        }
        BpmAssert.illegal("taskActors cannot be empty. taskName = " + flwTask.getTaskName() + ", taskKey = " +
          flwTask.getTaskKey() + ", performType = " + performType.getValue());
        return true;
    }

    /**
     * 获取部门用户信息
     * @param nodeAssigneeList 模型部门信息
     * @param nodeModel 节点模型
     * @return 部门用户信息
     */
    private List<BpmTaskActor> flwTaskActorDepartmentUserList(List<NodeAssignee> nodeAssigneeList, NodeModel nodeModel) {
        boolean saveWeight = nodeModel.saveWeight();
        List<BpmTaskActor> flwTaskActorList = nodeAssigneeList.stream()
          .map(t -> {
              BpmTaskActor actor = BpmTaskActor.ofDepartment(t.getTenantId(), t.getId(), t.getName());
              if (saveWeight) {
                  actor.setWeight(t.getWeight());
              }
              return actor;
          }).collect(Collectors.toList());
        if (!nodeModel.allJoinGroupStrategy()) {
            return flwTaskActorList;
        }
        List<BpmTaskActor> flwTaskActorUserList = new ArrayList<>();
        flwTaskActorList.forEach(flwTaskActor -> {
            Long deptId = bpmSystemUserHelper.parseLong(flwTaskActor.getActorId());
            if (deptId != null) {
                List<AdminUserRespDTO> users = adminUserApi.getUserListByDeptIds(Collections.singletonList(deptId));
                if (CollUtil.isNotEmpty(users)) {
                    List<BpmTaskActor> expanded = new ArrayList<>();
                    users.forEach(u -> expanded.add(
                        BpmTaskActor.ofUser(String.valueOf(String.valueOf(flwTaskActor.getTenantId())), String.valueOf(u.getId()),
                            u.getNickname() + "(" + flwTaskActor.getActorName() + ")")));
                    assignSplitWeights(expanded, saveWeight ? flwTaskActor.getWeight() : null);
                    flwTaskActorUserList.addAll(expanded);
                }
            }
        });
        return flwTaskActorUserList;
    }

    /**
     * 抄送节点：支持按角色/部门配置抄送人，创建抄送任务前展开为具体人员（业务侧抄送查询按 actor_id=用户 匹配）。
     */
    @Override
    public List<NodeAssignee> getNodeAssigneeList(NodeModel nodeModel, Execution execution) {
        List<NodeAssignee> nodeAssigneeList = nodeModel == null ? null : nodeModel.getNodeAssigneeList();
        if (nodeModel == null || FlowObjectUtils.isEmpty(nodeAssigneeList) || !TaskType.cc.eq(nodeModel.getType())) {
            return nodeAssigneeList;
        }
        if (NodeSetType.role.eq(nodeModel.getSetType())) {
            List<NodeAssignee> userList = new ArrayList<>();
            for (NodeAssignee role : nodeAssigneeList) {
                List<String> userIds = bpmSystemUserHelper.getUserIdsByRoleIds(Collections.singletonList(role.getId()));
                if (CollUtil.isEmpty(userIds)) {
                    continue;
                }
                List<AdminUserRespDTO> users = bpmSystemUserHelper.getUserList(userIds);
                if (CollUtil.isEmpty(users)) {
                    continue;
                }
                users.forEach(u -> userList.add(copyCcAssignee(role, String.valueOf(u.getId()), u.getNickname())));
            }
            return userList;
        }
        if (NodeSetType.department.eq(nodeModel.getSetType())) {
            List<NodeAssignee> userList = new ArrayList<>();
            for (NodeAssignee dept : nodeAssigneeList) {
                Long deptId = bpmSystemUserHelper.parseLong(dept.getId());
                if (deptId == null) {
                    continue;
                }
                List<AdminUserRespDTO> users = adminUserApi.getUserListByDeptIds(Collections.singletonList(deptId));
                if (CollUtil.isEmpty(users)) {
                    continue;
                }
                users.forEach(u -> userList.add(copyCcAssignee(dept, String.valueOf(u.getId()), u.getNickname())));
            }
            return userList;
        }
        return nodeAssigneeList;
    }

    private NodeAssignee copyCcAssignee(NodeAssignee source, String userId, String userName) {
        NodeAssignee assignee = new NodeAssignee();
        assignee.setTenantId(source.getTenantId());
        assignee.setId(userId);
        assignee.setName(userName);
        assignee.setWeight(source.getWeight());
        assignee.setViewed(source.getViewed());
        assignee.setExtendConfig(source.getExtendConfig());
        return assignee;
    }

    /**
     * 票签权重拆分：角色/部门按全部人员展开时，把原权重均分给展开后的每个用户。
     */
    private void assignSplitWeights(List<BpmTaskActor> actors, Integer totalWeight) {
        if (totalWeight == null || CollUtil.isEmpty(actors)) {
            return;
        }
        int n = actors.size();
        int base = totalWeight / n;
        int remain = totalWeight - base * n;
        if (base < 1) {
            base = 1;
            remain = 0;
        }
        for (int i = 0; i < n; i++) {
            actors.get(i).setWeight(base + (i < remain ? 1 : 0));
        }
    }

    private List<BpmTaskActor> flwTaskActorRoleUserList(List<NodeAssignee> nodeAssigneeList, NodeModel nodeModel) {
        boolean saveWeight = nodeModel.saveWeight();
        List<BpmTaskActor> flwTaskActorList = nodeAssigneeList.stream()
          .map(t -> {
              BpmTaskActor actor = BpmTaskActor.ofRole(t.getTenantId(), t.getId(), t.getName());
              if (saveWeight) {
                  actor.setWeight(t.getWeight());
              }
              return actor;
          }).collect(Collectors.toList());
        if (!nodeModel.allJoinGroupStrategy()) {
            return flwTaskActorList;
        }
        List<BpmTaskActor> flwTaskActorUserList = new ArrayList<>();
        flwTaskActorList.forEach(flwTaskActor -> {
            List<String> userIds = bpmSystemUserHelper.getUserIdsByRoleIds(Collections.singletonList(flwTaskActor.getActorId()));
            List<AdminUserRespDTO> users = bpmSystemUserHelper.getUserList(userIds);
            List<BpmTaskActor> expanded = new ArrayList<>();
            users.forEach(u -> expanded.add(
                BpmTaskActor.ofUser(String.valueOf(String.valueOf(flwTaskActor.getTenantId())), String.valueOf(u.getId()),
                    u.getNickname() + "(" + flwTaskActor.getActorName() + ")")));
            assignSplitWeights(expanded, saveWeight ? flwTaskActor.getWeight() : null);
            flwTaskActorUserList.addAll(expanded);
        });
        return flwTaskActorUserList;
    }

    private List<BpmTaskActor> getDepartmentHeadInfo(BpmCreator flowCreator, NodeModel nodeModel, Supplier<String> supplier) {
        AdminUserRespDTO user = bpmSystemUserHelper.getUser(flowCreator.getCreateId());
        if (user == null || user.getDeptId() == null) {
            BpmAssert.isTrue(true, "流程创建者没有部门信息，无法找到部门负责人或分管领导");
        }
        int maxLevel = (nodeModel.getDirectorMode() != null && nodeModel.getDirectorMode() == 1 && nodeModel.getDirectorLevel() != null)
            ? nodeModel.getDirectorLevel() : 0;
        List<AdminUserRespDTO> leaders = bpmSystemUserHelper.getAncestorDeptLeaders(user.getDeptId(), maxLevel);
        if (CollUtil.isEmpty(leaders)) {
            BpmAssert.isTrue(true, supplier.get());
        }
        return leaders.stream().map(u -> {
            BpmTaskActor actor = new BpmTaskActor();
            actor.setActorId(String.valueOf(u.getId()));
            actor.setActorName(u.getNickname());
            actor.setActorType(ActorType.user.getValue());
            return actor;
        }).collect(Collectors.toList());
    }

    @SuppressWarnings("unchecked")
    /**
     * 表单人员字段审批人：节点参与人列表存放的是表单字段 Key，
     * 运行时从流程参数中取人员选择控件的值（单个ID或ID列表），解析为待办人
     */
    private List<BpmTaskActor> resolveFormFieldTaskActors(Execution execution, NodeModel nodeModel) {
        Map<String, Object> args = execution.getArgs() != null ? execution.getArgs() : Collections.emptyMap();
        List<Long> userIds = new ArrayList<>();
        List<NodeAssignee> nodeAssigneeList = nodeModel.getNodeAssigneeList();
        if (FlowObjectUtils.isEmpty(nodeAssigneeList)) {
            return Collections.emptyList();
        }
        for (NodeAssignee assignee : nodeAssigneeList) {
            Object value = args.get(assignee.getId());
            if (value == null) {
                continue;
            }
            if (value instanceof Collection) {
                for (Object item : (Collection<?>) value) {
                    Long id = parseUserId(item);
                    if (id != null) {
                        userIds.add(id);
                    }
                }
            } else {
                Long id = parseUserId(value);
                if (id != null) {
                    userIds.add(id);
                }
            }
        }
        if (CollUtil.isEmpty(userIds)) {
            return Collections.emptyList();
        }
        BpmInstance instance = execution.getBpmInstance();
        String tenantId = String.valueOf(instance != null && instance.getTenantId() != null ? instance.getTenantId() : "");
        List<AdminUserRespDTO> users = adminUserApi.getUserList(new ArrayList<>(new java.util.LinkedHashSet<>(userIds)));
        Map<Long, String> nameMap = CollUtil.isEmpty(users) ? Collections.emptyMap()
          : users.stream().collect(Collectors.toMap(AdminUserRespDTO::getId, AdminUserRespDTO::getNickname, (a, b) -> a));
        return userIds.stream().distinct().map(id ->
          BpmTaskActor.ofUser(tenantId, String.valueOf(id), nameMap.getOrDefault(id, String.valueOf(id)))
        ).collect(Collectors.toList());
    }

    private Long parseUserId(Object value) {
        if (value == null) {
            return null;
        }
        if (value instanceof Number) {
            return ((Number) value).longValue();
        }
        String str = String.valueOf(value).trim();
        if (str.isEmpty()) {
            return null;
        }
        try {
            return Long.parseLong(str);
        } catch (NumberFormatException e) {
            return null;
        }
    }

    private List<BpmTaskActor> resolveMatrixTaskActors(Execution execution, NodeModel nodeModel) {
        Map<String, Object> extendConfig = nodeModel.getExtendConfig();
        Object matrixObj = extendConfig != null ? extendConfig.get("matrixConfig") : null;
        if (!(matrixObj instanceof Map)) {
            return Collections.emptyList();
        }
        Map<String, Object> matrixCfg = (Map<String, Object>) matrixObj;
        String matrixCode = matrixCfg.get("matrixCode") != null ? String.valueOf(matrixCfg.get("matrixCode")) : null;
        String targetOutputKey = matrixCfg.get("targetOutputKey") != null ? String.valueOf(matrixCfg.get("targetOutputKey")) : null;
        List<String> fallbackUserIds = matrixCfg.get("fallbackUserIds") instanceof List
                ? ((List<?>) matrixCfg.get("fallbackUserIds")).stream().map(String::valueOf).collect(Collectors.toList())
                : Collections.emptyList();
        Map<String, Object> args = execution.getArgs() != null ? new java.util.HashMap<>(execution.getArgs()) : new java.util.HashMap<>();
        BpmInstance fi = execution.getBpmInstance();
        if (fi != null && CharSequenceUtil.isNotBlank(fi.getCreateId())) {
            args.putIfAbsent("startUserId", fi.getCreateId());
            // 双命名兼容：startUserName 历史裸变量，startUserNickname 与 ${sys.startUserNickname} 统一
            args.putIfAbsent("startUserName", fi.getCreateBy());
            args.putIfAbsent("startUserNickname", fi.getCreateBy());
            AdminUserRespDTO startUser = bpmSystemUserHelper.getUser(fi.getCreateId());
            if (startUser != null && startUser.getDeptId() != null) {
                args.putIfAbsent("startDeptId", String.valueOf(startUser.getDeptId()));
                args.putIfAbsent("deptId", String.valueOf(startUser.getDeptId()));
            }
        }
        if (matrixCfg.get("inputMapping") instanceof Map) {
            Map<String, Object> mapping = (Map<String, Object>) matrixCfg.get("inputMapping");
            for (Map.Entry<String, Object> entry : mapping.entrySet()) {
                String dimKey = entry.getKey();
                String formKey = entry.getValue() != null ? String.valueOf(entry.getValue()) : null;
                if (CharSequenceUtil.isNotBlank(formKey) && args.containsKey(formKey)) {
                    args.put(dimKey, args.get(formKey));
                }
            }
        }
        List<NodeAssignee> assignees = bpmMatrixService.resolveMatrixActors(matrixCode, targetOutputKey, args, fallbackUserIds);
        if (CollUtil.isEmpty(assignees)) {
            return Collections.emptyList();
        }
        return assignees.stream().map(a -> {
            BpmTaskActor actor = new BpmTaskActor();
            actor.setActorId(a.getId());
            actor.setActorName(a.getName());
            actor.setActorType(ActorType.user.getValue());
            return actor;
        }).collect(Collectors.toList());
    }

}

