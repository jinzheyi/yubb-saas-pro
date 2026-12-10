package com.shengyu.module.bpm.service.impl;

import com.baomidou.mybatisplus.core.conditions.query.LambdaQueryWrapper;
import com.baomidou.mybatisplus.core.toolkit.Wrappers;
import com.baomidou.mybatisplus.extension.plugins.pagination.Page;
import com.shengyu.framework.bpm.common.base.core.util.FlowBeanUtils;
import com.shengyu.module.bpm.controller.admin.vo.dto.BpmFormTemplateQueryDTO;
import com.shengyu.module.bpm.controller.admin.vo.vo.formtemplate.BpmFormTemplateVO;
import com.shengyu.framework.bpm.core.core.BaseServiceImpl;
import com.shengyu.module.bpm.dal.dataobject.BpmFormTemplate;
import com.shengyu.framework.bpm.common.util.BpmAssert;
import com.shengyu.module.bpm.dal.mysql.BpmFormTemplateMapper;
import com.shengyu.module.bpm.service.IBpmFormTemplateService;
import com.shengyu.framework.bpm.common.util.FlowJacksonUtils;
import java.util.List;
import java.util.Map;
import java.util.Objects;
import org.springframework.stereotype.Service;

/**
 * 流程表单模板 服务实现
 *
 * @author 圣钰科技
 * @since 2024-05-19
 */
@Service
public class BpmFormTemplateServiceImpl extends BaseServiceImpl<BpmFormTemplateMapper, BpmFormTemplate> implements IBpmFormTemplateService {

    @Override
    public Page<BpmFormTemplateVO> page(Page<BpmFormTemplateQueryDTO> page, BpmFormTemplateQueryDTO flwFormTemplate) {
        LambdaQueryWrapper<BpmFormTemplate> lqw = Wrappers.lambdaQuery(
          FlowBeanUtils.toBean(flwFormTemplate, BpmFormTemplate.class));
        lqw.orderByDesc(BpmFormTemplate::getCreateTime);
        return FlowBeanUtils.copyPage(super.page(FlowBeanUtils.copyPage(page, BpmFormTemplate.class), lqw), BpmFormTemplateVO.class);
    }

    @Override
    public Page<BpmFormTemplateVO> pageSimple(Page<BpmFormTemplateQueryDTO> page, BpmFormTemplateQueryDTO flwFormTemplate) {
        flwFormTemplate.setStatus(1);
        LambdaQueryWrapper<BpmFormTemplate> lqw = Wrappers.lambdaQuery(
          FlowBeanUtils.toBean(flwFormTemplate, BpmFormTemplate.class));
        lqw.select(BpmFormTemplate::getId, BpmFormTemplate::getName, BpmFormTemplate::getCode);
        lqw.orderByDesc(BpmFormTemplate::getCreateTime);
        return FlowBeanUtils.copyPage(super.page(FlowBeanUtils.copyPage(page, BpmFormTemplate.class), lqw), BpmFormTemplateVO.class);
    }

    @Override
    public boolean updateById(BpmFormTemplate flwFormTemplate) {
        BpmAssert.isTrue(null == flwFormTemplate.getId(), "主键不存在无法更新");
        return super.updateById(flwFormTemplate);
    }

    @Override
    public boolean removeNotBindByIds(List<Long> ids) {
        return super.remove(Wrappers.<BpmFormTemplate>lambdaQuery().in(BpmFormTemplate::getId, ids)
                .ne(BpmFormTemplate::getStatus, 3));
    }

    @Override
    public boolean existByFormCategoryIds(List<Long> formCategoryIds) {
        return lambdaQuery().in(BpmFormTemplate::getFormCategoryId, formCategoryIds).count() > 0;
    }

    @Override
    public BpmFormTemplate getByConfigure(String configureProcessForm) {
        Long id = null;
        if (null != configureProcessForm) {
            // 加载表单模板内容
            Map<String, Object> formMap = FlowJacksonUtils.readMap(configureProcessForm);
            if (null != formMap) {
                Object formIdObj = formMap.get("formId");
                if (null != formIdObj) {
                    id = Long.valueOf(String.valueOf(formIdObj));
                }
            }
        }
        BpmAssert.isTrue(null == id, "业务表单配置内容有误");
        BpmFormTemplate flwFormTemplate = this.checkById(id);
        if (null != flwFormTemplate && !Objects.equals(3, flwFormTemplate.getStatus())) {
            // 加载设置为绑定状态，该状态不允许删除，只能修改编
            BpmFormTemplate temp = new BpmFormTemplate();
            temp.setStatus(3);
            temp.setId(flwFormTemplate.getId());
            super.updateById(temp);
        }
        return flwFormTemplate;
    }

    @Override
    public boolean updateStatusById(Long id, Integer status) {
        BpmFormTemplate flwFormTemplate = new BpmFormTemplate();
        flwFormTemplate.setId(id);
        flwFormTemplate.setStatus(Objects.equals(status, 1) ? 1 : 0);
        return super.updateById(flwFormTemplate);
    }
}

