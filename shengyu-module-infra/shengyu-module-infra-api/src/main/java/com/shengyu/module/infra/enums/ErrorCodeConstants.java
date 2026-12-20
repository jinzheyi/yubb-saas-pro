package com.shengyu.module.infra.enums;

import com.shengyu.framework.common.exception.ErrorCode;

/**
 * Infra 错误码枚举类
 *
 * infra 系统，使用 1-001-000-000 段
 */
public interface ErrorCodeConstants {

    // ========== 参数配置 1-001-000-000 ==========
    ErrorCode CONFIG_NOT_EXISTS = new ErrorCode(1_001_000_001, "参数配置不存在");
    ErrorCode CONFIG_KEY_DUPLICATE = new ErrorCode(1_001_000_002, "参数配置 key 重复");
    ErrorCode CONFIG_CAN_NOT_DELETE_SYSTEM_TYPE = new ErrorCode(1_001_000_003, "不能删除类型为系统内置的参数配置");
    ErrorCode CONFIG_GET_VALUE_ERROR_IF_VISIBLE = new ErrorCode(1_001_000_004, "获取参数配置失败，原因：不允许获取不可见配置");

    // ========== 定时任务 1-001-001-000 ==========
    ErrorCode JOB_NOT_EXISTS = new ErrorCode(1_001_001_000, "定时任务不存在");
    ErrorCode JOB_HANDLER_EXISTS = new ErrorCode(1_001_001_001, "定时任务的处理器已经存在");
    ErrorCode JOB_CHANGE_STATUS_INVALID = new ErrorCode(1_001_001_002, "只允许修改为开启或者关闭状态");
    ErrorCode JOB_CHANGE_STATUS_EQUALS = new ErrorCode(1_001_001_003, "定时任务已经处于该状态，无需修改");
    ErrorCode JOB_UPDATE_ONLY_NORMAL_STATUS = new ErrorCode(1_001_001_004, "只有开启状态的任务，才可以修改");
    ErrorCode JOB_CRON_EXPRESSION_VALID = new ErrorCode(1_001_001_005, "CRON 表达式不正确");

    // ========== API 错误日志 1-001-002-000 ==========
    ErrorCode API_ERROR_LOG_NOT_FOUND = new ErrorCode(1_001_002_000, "API 错误日志不存在");
    ErrorCode API_ERROR_LOG_PROCESSED = new ErrorCode(1_001_002_001, "API 错误日志已处理");

    // ========= 文件相关 1-001-003-000 =================
    ErrorCode FILE_PATH_EXISTS = new ErrorCode(1_001_003_000, "文件路径已存在");
    ErrorCode FILE_NOT_EXISTS = new ErrorCode(1_001_003_001, "文件不存在");
    ErrorCode FILE_IS_EMPTY = new ErrorCode(1_001_003_002, "文件为空");

    ErrorCode FILE_UPLOAD_FAIL = new ErrorCode(1_001_003_003, "文件上传失败");
    ErrorCode FILE_UPLOAD_RECORD_NOT_FOUND = new ErrorCode(1_001_003_004, "文件上传记录不存在");
    ErrorCode FILE_UPLOAD_TASK_NOT_EXISTS = new ErrorCode(1_001_003_005, "分片上传任务不存在");
    ErrorCode FILE_UPLOAD_TASK_EXPIRED = new ErrorCode(1_001_003_006, "分片上传任务已过期");
    ErrorCode FILE_UPLOAD_TASK_CANCELLED = new ErrorCode(1_001_003_007, "分片上传任务已取消");
    ErrorCode FILE_UPLOAD_TASK_COMPLETED = new ErrorCode(1_001_003_008, "分片上传任务已完成");
    ErrorCode FILE_CHUNK_NUMBER_INVALID = new ErrorCode(1_001_003_009, "分片序号超出范围");
    ErrorCode FILE_CHUNK_UPLOAD_FAIL = new ErrorCode(1_001_003_010, "分片上传失败");
    ErrorCode FILE_CHUNK_NOT_ALL_UPLOADED = new ErrorCode(1_001_003_011, "并非所有分片都已上传，无法合并");
    ErrorCode FILE_MERGE_FAIL = new ErrorCode(1_001_003_012, "分片合并失败");
    ErrorCode FILE_CHUNK_SIZE_EXCEED = new ErrorCode(1_001_003_013, "分片大小超出限制");
    ErrorCode FILE_UPLOAD_TASK_NOT_OWNER = new ErrorCode(1_001_003_014, "无权操作该上传任务");

    // ========== 文件配置 1-001-006-000 ==========
    ErrorCode FILE_CONFIG_NOT_EXISTS = new ErrorCode(1_001_006_000, "文件配置不存在");
    ErrorCode FILE_CONFIG_DELETE_FAIL_MASTER = new ErrorCode(1_001_006_001, "该文件配置不允许删除，原因：它是主配置，删除会导致无法上传文件");

}
