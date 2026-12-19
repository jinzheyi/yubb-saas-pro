package com.shengyu.module.bpm.service;

import com.baomidou.mybatisplus.extension.plugins.pagination.Page;
import com.shengyu.module.bpm.controller.admin.vo.dto.BpmPrintTemplateSaveDTO;
import com.shengyu.module.bpm.dal.dataobject.BpmPrintTemplate;

/**
 * 流程套打模板 Service
 */
public interface IBpmPrintTemplateService {

    Page<BpmPrintTemplate> page(Long formTemplateId, String name, Integer pageNo, Integer pageSize);

    BpmPrintTemplate getById(Long id);

    /** 按表单模板获取可用套打模板（含通用模板） */
    java.util.List<BpmPrintTemplate> listByFormTemplate(Long formTemplateId);

    Long save(BpmPrintTemplateSaveDTO dto);

    void delete(Long id);
}
