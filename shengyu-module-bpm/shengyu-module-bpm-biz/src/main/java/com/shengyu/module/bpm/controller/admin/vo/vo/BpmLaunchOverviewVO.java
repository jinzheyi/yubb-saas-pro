package com.shengyu.module.bpm.controller.admin.vo.vo;

import io.swagger.v3.oas.annotations.media.Schema;
import lombok.Data;

import java.util.List;

/**
 * 发起快捷入口概览 VO（收藏 + 最近发起）
 *
 * @author 圣钰科技
 */
@Data
public class BpmLaunchOverviewVO {

    @Schema(description = "收藏的流程模型编号列表（按收藏时间倒序）")
    private List<Long> favoriteProcessIds;

    @Schema(description = "最近发起的流程模型编号列表（按最近发起时间倒序）")
    private List<Long> recentProcessIds;
}
