package com.shengyu.module.bpm.controller.admin.vo.vo;

import com.shengyu.module.bpm.dal.dataobject.BpmFormTemplate;
import com.shengyu.module.bpm.dal.dataobject.BpmProcessApproval;
import com.shengyu.framework.bpm.core.model.BpmProcessSetting;
import io.swagger.v3.oas.annotations.media.Schema;
import java.util.Date;
import java.util.List;
import java.util.Map;
import lombok.Getter;
import lombok.Setter;

/**
 * 任务审批 VO
 *
 * @author 圣钰科技
 * @since 2024-03-03
 */
@Getter
@Setter
public class TaskApprovalVO {

    @Schema(description = "流程实例ID")
    private Long instanceId;

    @Schema(description = "流程定义ID")
    private Long processId;

    @Schema(description = "流程实例状态-1，暂存待0，审批中 1，审批通过 2，审批拒绝 3，撤销审批 4，超时结束 5，强制终止")
    private Integer instanceState;

    @Schema(description = "任务ID")
    private Long taskId;

    @Schema(description = "任务类型")
    private Integer taskType;

    @Schema(description = "任务处理的url")
    private String actionUrl;

    @Schema(description = "节点挂载子表单配置列表 JSON（多挂载，含 fieldPermissions 字段级权限；兼容旧 subFormConfig 单挂载）")
    private String subFormConfigs;

    @Schema(description = "创建ID")
    private String createId;

    @Schema(description = "创建人?")
    private String createBy;

    @Schema(description = "创建时间")
    private Date createTime;

    @Schema(description = "流程模型JSON")
    private String modelContent;

    @Schema(description = "渲染节点列表 map 对象 value 0 已执1 正在执行")
    private Map<String, Integer> renderNodes;

    @Schema(description = "表单内容")
    private String formContent;

    @Schema(description = "表单权限配置")
    private Object formConfig;

    @Schema(description = "允许转交")
    private Boolean allowTransfer;

    @Schema(description = "允许加签/减签")
    private Boolean allowAppendNode;

    @Schema(description = "允许回收")
    private Boolean allowRollback;

    @Schema(description = "允许审批节点手动创建抄送任务")
    private Boolean allowCc;

    @Schema(description = "允许审批节点手动创建传阅任务")
    private Boolean allowCirculate;

    @Schema(description = "允许驳回")
    private Boolean allowRejection;

    @Schema(description = "允许拒绝")
    private Boolean allowRefuse;

    /**
     * 当前登录用户是否为该任务的有效处理人（用于控制节点附加子表单等办理态区域展示）
     */
    private Boolean currentHandler;

    @Schema(description = "允许发起人撤回操")
    private Boolean allowReclaim;

    @Schema(description = "允许发起人重新提")
    private Boolean allowReSubmit;

    @Schema(description = "允许发起人删除流程?")
    private Boolean allowDelete;

    @Schema(description = "驳回策略")
    private Integer rejectStrategy;

    @Schema(description = "驳回重新审批策略 1-继续往下执行 2-回到上一节点 3-用户自定义")
    private Integer rejectStart;

    @Schema(description = "允许收回任务ID")
    private Long reclaimTaskId;

    @Schema(description = "流程设置")
    private BpmProcessSetting processSetting;

    @Schema(description = "流程表单模板")
    private BpmFormTemplate formTemplate;

    @Schema(description = "流程审批记录列表")
    private List<BpmProcessApproval> processApprovals;

    @Schema(description = "流程名称")
    private String processName;

    @Schema(description = "业务主键ID")
    private String businessId;

    @Schema(description = "业务系统appId")
    private String businessAppId;

    @Schema(description = "流程业务模型KEY")
    private String businessKey;

    //扩展字段
    @Schema(description = "当前是否是发起人节点 true:false:")
    private Boolean sponsor = false;

    @Schema(description = "流程类型")
    private String processType;

    @Schema(description = "父流程实例ID（当前为子流程时有值）")
    private Long parentInstanceId;

    @Schema(description = "父流程名称")
    private String parentProcessName;

    @Schema(description = "关联子流程实例列表（当前为主流程时有值）")
    private List<BpmInstanceSimpleVO> subInstances;

    @Schema(description = "待执行的定时/延迟节点任务列表（用于详情页倒计时提示）")
    private List<BpmPendingTimerTaskVO> pendingTimerTasks;

    @Schema(description = "流程标题（为空时展示流程名称）")
    private String title;

    @Schema(description = "是否加急")
    private Boolean urgent;

    @Schema(description = "当前节点电子签章策略：none / optional / required")
    private String signatureMode;

    @Schema(description = "是否自动带出用户默认电子签章")
    private Boolean autoUseDefaultSignature;
}

