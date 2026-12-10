package com.shengyu.module.bpm.controller.admin.vo.vo;

import io.swagger.v3.oas.annotations.media.Schema;
import com.shengyu.framework.bpm.core.entity.BpmHisTask;

import java.util.List;
import lombok.Getter;
import lombok.Setter;

@Getter
@Setter
public class BpmHisTaskVO extends BpmHisTask {

    @Schema(description = "参与者列表")
    private List<BpmHisTaskActorVO> actorList;

}

