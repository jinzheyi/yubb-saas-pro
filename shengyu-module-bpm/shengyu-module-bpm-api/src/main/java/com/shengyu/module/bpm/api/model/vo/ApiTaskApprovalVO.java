package com.shengyu.module.bpm.api.model.vo;

import io.swagger.v3.oas.annotations.media.Schema;
import com.shengyu.framework.bpm.common.dto.FlowSettingDTO;

import java.util.Date;
import java.util.List;
import java.util.Map;
import lombok.Data;

/**
 * @description: 流程详情vo
 * @author 圣钰科技
 * @date: 2025/6/18 14:35
 **/
@Data
public class ApiTaskApprovalVO {

    @Schema(description = "流程实例ID")
    private Long instanceId;

    @Schema(description = "流程实例状态 0:审批中 1:审批通过 2:审批拒绝 3:撤销审批 4:超时结束 5:强制终止")
    private Integer instanceState;

    @Schema(description = "任务ID")
    private Long taskId;

    @Schema(description = "任务类型")
    private Integer taskType;

    @Schema(description = "任务处理的url")
    private String actionUrl;

    @Schema(description = "创建ID")
    private String createId;

    @Schema(description = "创建人名称")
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

    @Schema(description = "允许回退")
    private Boolean allowRollback;

    @Schema(description = "允许审批节点手动创建抄送任务")
    private Boolean allowCc;

    @Schema(description = "驳回策略")
    private Integer rejectStrategy;

    @Schema(description = "流程设置")
    private FlowSettingDTO processSetting;

    @Schema(description = "流程表单模板")
    private ApiFormTemplateVO formTemplate;

    @Schema(description = "流程审批记录列表")
    private List<ApiProcessApprovalVO> processApprovals;

    @Schema(description = "流程名称")
    private String processName;

    @Schema(description = "业务主键ID")
    private String businessId;

    @Schema(description = "业务系统appId")
    private String businessAppId;

    @Schema(description = "流程业务模型KEY")
    private String businessKey;

    @Schema(description = "当前是否是发起人节点 true:是 false:否")
    private Boolean sponsor = false;

}
