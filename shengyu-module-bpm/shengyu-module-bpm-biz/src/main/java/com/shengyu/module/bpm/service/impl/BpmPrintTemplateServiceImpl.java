package com.shengyu.module.bpm.service.impl;

import com.baomidou.mybatisplus.core.toolkit.Wrappers;
import com.baomidou.mybatisplus.extension.plugins.pagination.Page;
import com.shengyu.framework.common.util.json.JsonUtils;
import com.shengyu.framework.bpm.common.util.BpmAssert;
import com.shengyu.module.bpm.controller.admin.vo.dto.BpmPrintTemplateSaveDTO;
import com.shengyu.module.bpm.dal.dataobject.BpmPrintTemplate;
import com.shengyu.module.bpm.dal.mysql.BpmPrintTemplateMapper;
import com.shengyu.module.bpm.service.IBpmPrintTemplateService;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import jakarta.annotation.Resource;
import java.util.List;

/**
 * 流程套打模板 Service 实现
 */
@Service
public class BpmPrintTemplateServiceImpl implements IBpmPrintTemplateService {

    @Resource
    private BpmPrintTemplateMapper printTemplateMapper;

    @Override
    public Page<BpmPrintTemplate> page(Long formTemplateId, String name, Integer pageNo, Integer pageSize) {
        return printTemplateMapper.selectPage(new Page<>(pageNo, pageSize),
                Wrappers.<BpmPrintTemplate>lambdaQuery()
                        .eq(formTemplateId != null, BpmPrintTemplate::getFormTemplateId, formTemplateId)
                        .like(name != null && !name.isEmpty(), BpmPrintTemplate::getName, name)
                        .orderByDesc(BpmPrintTemplate::getUpdateTime));
    }

    @Override
    public BpmPrintTemplate getById(Long id) {
        return printTemplateMapper.selectById(id);
    }

    @Override
    public List<BpmPrintTemplate> listByFormTemplate(Long formTemplateId) {
        return printTemplateMapper.selectList(Wrappers.<BpmPrintTemplate>lambdaQuery()
                .eq(BpmPrintTemplate::getStatus, 0)
                .and(formTemplateId != null, w -> w.eq(BpmPrintTemplate::getFormTemplateId, formTemplateId)
                        .or().isNull(BpmPrintTemplate::getFormTemplateId))
                .orderByDesc(BpmPrintTemplate::getIsDefault));
    }

    @Transactional(rollbackFor = Exception.class)
    @Override
    public Long save(BpmPrintTemplateSaveDTO dto) {
        BpmPrintTemplate entity = JsonUtils.parseObject(JsonUtils.toJsonString(dto), BpmPrintTemplate.class);
        if (Boolean.TRUE.equals(dto.getIsDefault()) && dto.getFormTemplateId() != null) {
            // 同一表单模板只保留一个默认
            BpmPrintTemplate reset = new BpmPrintTemplate();
            reset.setIsDefault(false);
            printTemplateMapper.update(reset, Wrappers.<BpmPrintTemplate>lambdaQuery()
                    .eq(BpmPrintTemplate::getFormTemplateId, dto.getFormTemplateId())
                    .eq(BpmPrintTemplate::getIsDefault, true));
        }
        if (dto.getId() == null) {
            printTemplateMapper.insert(entity);
        } else {
            printTemplateMapper.updateById(entity);
        }
        return entity.getId();
    }

    @Transactional(rollbackFor = Exception.class)
    @Override
    public void delete(Long id) {
        BpmAssert.isNull(id, "模板ID不能为空");
        printTemplateMapper.deleteById(id);
    }
}
