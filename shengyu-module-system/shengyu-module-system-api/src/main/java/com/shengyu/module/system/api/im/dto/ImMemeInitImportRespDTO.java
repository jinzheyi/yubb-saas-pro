package com.shengyu.module.system.api.im.dto;

import lombok.AllArgsConstructor;
import lombok.Builder;
import lombok.Data;
import lombok.NoArgsConstructor;

/**
 * 初始化导入斗图表情包结果 Response DTO
 */
@Data
@Builder
@NoArgsConstructor
@AllArgsConstructor
public class ImMemeInitImportRespDTO {

    /**
     * 计划导入总数
     */
    private Integer totalCount;

    /**
     * 成功导入（含迁移外链）数量
     */
    private Integer importedCount;

    /**
     * 已存在且已闭环跳过数量
     */
    private Integer skippedCount;

    /**
     * 失败数量
     */
    private Integer failedCount;
}
