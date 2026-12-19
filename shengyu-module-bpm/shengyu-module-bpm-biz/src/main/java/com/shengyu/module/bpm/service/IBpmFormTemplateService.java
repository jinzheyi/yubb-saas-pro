package com.shengyu.module.bpm.service;

import com.baomidou.mybatisplus.extension.plugins.pagination.Page;
import com.shengyu.module.bpm.controller.admin.vo.dto.BpmFormTemplateQueryDTO;
import com.shengyu.module.bpm.controller.admin.vo.vo.formtemplate.BpmFormTemplateVO;
import com.shengyu.module.bpm.controller.admin.vo.vo.formtemplate.FormTemplateUsageVO;
import com.shengyu.framework.bpm.core.core.IBaseService;
import com.shengyu.module.bpm.dal.dataobject.BpmFormTemplate;
import java.util.List;

/**
 * 流程表单模板 服务
 *
 * @author 圣钰科技
 * @since 2024-05-19
 */
public interface IBpmFormTemplateService extends IBaseService<BpmFormTemplate> {

    /**
     * 分页查询流程表单模板
     * @param page 分页参数
     * @param flwFormTemplate 流程表单模板
     * @return 流程表单模板分页信息
     */
    Page<BpmFormTemplateVO> page(Page<BpmFormTemplateQueryDTO> page, BpmFormTemplateQueryDTO flwFormTemplate);

    /**
     * 分页查询流程表单模板（简单模式）
     * @param page 分页参数
     * @param flwFormTemplate 流程表单模板
     * @return 流程表单模板分页信息（简单模式）
     */
    Page<BpmFormTemplateVO> pageSimple(Page<BpmFormTemplateQueryDTO> page, BpmFormTemplateQueryDTO flwFormTemplate);

    /**
     * 根据表单分类ID集合判断是否存在流程表单模板
     *
     * @param formCategoryIds
     * @return
     */
    boolean existByFormCategoryIds(List<Long> formCategoryIds);

    /**
     * 删除非绑定表单模
     */
    boolean removeNotBindByIds(List<Long> ids);

    /**
     * 根据流程表单配置查询
     *
     * @param configureProcessForm 流程表单配置
     */
    BpmFormTemplate getByConfigure(String configureProcessForm);

    /**
     * 修改流程表单状态
     */
    boolean updateStatusById(Long id, Integer status);

    /**
     * 查询表单模板被流程引用的情况（主表单 + 节点附加子表单）
     *
     * @param templateId 表单模板ID
     * @return 引用明细
     */
    FormTemplateUsageVO getUsage(Long templateId);

    /**
     * 批量统计表单模板被引用次数
     *
     * @param templateIds 表单模板ID集合
     * @return templateId -> 引用次数
     */
    java.util.Map<Long, Integer> countReferences(List<Long> templateIds);
}

