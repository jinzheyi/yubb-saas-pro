package com.shengyu.module.bpm.dal.dataobject;

import com.baomidou.mybatisplus.annotation.TableName;
import com.shengyu.framework.bpm.core.entity.BpmBaseDO;
import lombok.Data;
import lombok.EqualsAndHashCode;

/**
 * 流程套打模板（表单数据套打到固定版式，浏览器打印/另存 PDF）
 *
 * <p>content 为 HTML 模板，支持 ${fieldKey} 字段占位符与
 * ${processName}/${createBy}/${createTime}/${processNo} 系统变量。</p>
 */
@Data
@EqualsAndHashCode(callSuper = true)
@TableName("sy_bpm_print_template")
public class BpmPrintTemplate extends BpmBaseDO {

    /** 关联表单模板ID，NULL 表示通用模板 */
    private Long formTemplateId;

    /** 模板名称 */
    private String name;

    /** 套打 HTML 模板 */
    private String content;

    /** 纸张：A4 / A5 / letter */
    private String paper;

    /** 是否该表单默认套打模板 */
    private Boolean isDefault;

    /** 状态：0 开启 1 禁用 */
    private Integer status;

    /** 备注 */
    private String remark;
}
