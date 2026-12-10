package com.shengyu.module.bpm.service.impl;

import com.shengyu.framework.bpm.core.entity.BpmProcessConfigure;
import com.shengyu.module.bpm.controller.admin.vo.dto.FlwCategorySortDTO;
import com.shengyu.module.bpm.controller.admin.vo.dto.BpmProcessDTO;
import com.shengyu.module.bpm.dal.mysql.BpmProcessConfigureExtMapper;
import com.shengyu.module.bpm.service.IBpmProcessConfigureService;
import com.shengyu.framework.bpm.core.core.BaseServiceImpl;
import com.baomidou.mybatisplus.core.conditions.query.LambdaQueryWrapper;
import com.baomidou.mybatisplus.core.toolkit.Wrappers;
import java.util.List;
import java.util.Objects;
import cn.hutool.core.collection.CollUtil;
import org.springframework.stereotype.Service;

/**
 * 流程定义配置 服务实现
 *
 * @author 圣钰科技
 * @since 2023-09-07
 */
@Service
public class BpmProcessConfigureServiceImpl extends BaseServiceImpl<BpmProcessConfigureExtMapper, BpmProcessConfigure> implements IBpmProcessConfigureService {

    @Override
    public boolean saveByDto(Long processId, BpmProcessDTO dto) {
        // 保存最新配
        BpmProcessConfigure fpc = new BpmProcessConfigure();
        fpc.setProcessId(processId);
        fpc.setCategoryId(dto.getCategoryId());
        fpc.setProcessSetting(dto.getProcessSetting());
        if (Objects.equals(dto.getProcessType(), "business")) {
            fpc.setProcessForm(dto.getBusinessForm());
        } else {
            fpc.setProcessForm(dto.getProcessForm());
        }
        return super.save(fpc);
    }

    @Override
    public boolean removeByProcessId(Long processId) {
        return super.remove(this.getWrappers(processId));
    }

    private LambdaQueryWrapper<BpmProcessConfigure> getWrappers(Long processId) {
        return Wrappers.<BpmProcessConfigure>lambdaQuery().eq(BpmProcessConfigure::getProcessId, processId);
    }

    @Override
    public BpmProcessConfigure getByProcessId(Long processId) {
        return super.getOne(this.getWrappers(processId));
    }

    @Override
    public boolean existByCategoryIds(List<Long> categoryIdList) {
        return super.count(Wrappers.<BpmProcessConfigure>lambdaQuery()
                .in(BpmProcessConfigure::getCategoryId, categoryIdList)) > 0;
    }

    @Override
    public void updateRelation(List<FlwCategorySortDTO> dtoList) {
        dtoList.forEach(t -> {
            if (CollUtil.isNotEmpty(t.getProcessIds())) {
                lambdaUpdate().set(BpmProcessConfigure::getCategoryId, t.getCategoryId())
                        .in(BpmProcessConfigure::getProcessId, t.getProcessIds()).update();
            }
        });
    }
}

