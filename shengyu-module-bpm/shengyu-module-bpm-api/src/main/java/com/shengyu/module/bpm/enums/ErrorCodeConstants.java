package com.shengyu.module.bpm.enums;

import com.shengyu.framework.common.exception.ErrorCode;

/**
 * BPM 错误码枚举类
 *
 * bpm 系统，使用 1-009-000-000 段
 */
public interface ErrorCodeConstants {

    ErrorCode PROCESS_NOT_EXISTS = new ErrorCode(1_009_000_001, "流程定义不存在");
    ErrorCode PROCESS_INSTANCE_NOT_EXISTS = new ErrorCode(1_009_000_002, "流程实例不存在");
    ErrorCode TASK_NOT_EXISTS = new ErrorCode(1_009_000_003, "流程任务不存在");
    ErrorCode TASK_NO_PERMISSION = new ErrorCode(1_009_000_004, "当前用户无该任务操作权限");
    ErrorCode FORM_CATEGORY_NOT_EXISTS = new ErrorCode(1_009_000_005, "表单分类不存在");
    ErrorCode FORM_TEMPLATE_NOT_EXISTS = new ErrorCode(1_009_000_006, "表单模板不存在");
    ErrorCode PROCESS_CATEGORY_NOT_EXISTS = new ErrorCode(1_009_000_007, "流程分类不存在");
    ErrorCode TRANSFER_CONFIGURE_NOT_EXISTS = new ErrorCode(1_009_000_008, "流程转办配置不存在");
}
