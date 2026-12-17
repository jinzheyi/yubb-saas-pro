package com.shengyu.module.bpm.service.impl;

import com.baomidou.mybatisplus.core.conditions.query.LambdaQueryWrapper;
import com.baomidou.mybatisplus.core.toolkit.CollectionUtils;
import com.baomidou.mybatisplus.core.toolkit.Wrappers;
import com.baomidou.mybatisplus.extension.plugins.pagination.Page;
import com.shengyu.framework.bpm.common.base.core.util.FlowBeanUtils;
import com.shengyu.module.bpm.controller.admin.vo.dto.FlwCategoryQueryDTO;
import com.shengyu.module.bpm.controller.admin.vo.vo.formcategory.BpmFormCategoryTreeVO;
import com.shengyu.module.bpm.controller.admin.vo.vo.formcategory.BpmFormCategoryVO;
import com.shengyu.framework.bpm.core.core.BaseServiceImpl;
import com.shengyu.module.bpm.dal.dataobject.BpmFormCategory;
import com.shengyu.framework.bpm.common.util.BpmAssert;
import com.shengyu.module.bpm.dal.mysql.BpmFormCategoryMapper;
import com.shengyu.module.bpm.service.IBpmFormCategoryService;
import com.shengyu.module.bpm.service.IBpmFormTemplateService;
import cn.hutool.core.collection.CollUtil;
import java.util.Collections;
import java.util.List;
import java.util.Objects;
import java.util.stream.Collectors;
import lombok.AllArgsConstructor;
import org.springframework.stereotype.Service;

/**
 * 流程表单分类 服务实现
 *
 * @author 圣钰科技
 * @since 2024-05-19
 */
@Service
@AllArgsConstructor
public class BpmFormCategoryServiceImpl extends BaseServiceImpl<BpmFormCategoryMapper, BpmFormCategory> implements IBpmFormCategoryService {
    private IBpmFormTemplateService formTemplateService;

    @Override
    public Page<BpmFormCategoryVO> page(Page<FlwCategoryQueryDTO> page, FlwCategoryQueryDTO flwFormCategory) {
        LambdaQueryWrapper<BpmFormCategory> lqw = Wrappers.lambdaQuery(
          FlowBeanUtils.toBean(flwFormCategory, BpmFormCategory.class));
        return FlowBeanUtils.copyPage(super.page(FlowBeanUtils.copyPage(page, BpmFormCategory.class), lqw), BpmFormCategoryVO.class);
    }

    @Override
    public List<BpmFormCategoryTreeVO> listTree(FlwCategoryQueryDTO flwFormCategory) {
        List<BpmFormCategory> sysDepartmentList = super.list(Wrappers.lambdaQuery(
          FlowBeanUtils.toBean(flwFormCategory, BpmFormCategory.class)));
        if (CollUtil.isEmpty(sysDepartmentList)) {
            return Collections.emptyList();
        }
        return sysDepartmentList.stream().filter(e -> Objects.equals(0L, e.getPid())).map(e -> {
            BpmFormCategoryTreeVO vo = FlowBeanUtils.toBean(e, BpmFormCategoryTreeVO.class);
            vo.setChildren(this.getChild(vo.getId(), vo.getName(), sysDepartmentList));
            return vo;
        }).collect(Collectors.toList());
    }

    /**
     * 获取子节点?
     */
    private List<BpmFormCategoryTreeVO> getChild(Long id, String parentName, List<BpmFormCategory> flwFormCategoryList) {
        // 遍历所在有节点，将所有表单分类的父id与传过来的根节点的id比较
        List<BpmFormCategory> childList = flwFormCategoryList.stream().filter(e -> Objects.equals(id, e.getPid())).collect(
          Collectors.toList());
        if (childList.isEmpty()) {
            // 没有子节点，返回一个空 List（递归退出）
            return Collections.emptyList();
        }
        // 递归
        return childList.stream().map(e -> {
            BpmFormCategoryTreeVO vo = FlowBeanUtils.toBean(e, BpmFormCategoryTreeVO.class);
            vo.setParentName(parentName);
            vo.setChildren(this.getChild(vo.getId(), vo.getName(), flwFormCategoryList));
            return vo;
        }).collect(Collectors.toList());
    }

    @Override
    public List<BpmFormCategoryVO> listAll() {
        return FlowBeanUtils.toBean(super.list(), BpmFormCategoryVO.class);
    }

    @Override
    public boolean updateById(BpmFormCategory flwFormCategory) {
        BpmAssert.isEmpty(flwFormCategory.getId(), "主键不存在无法更新");
        List<Long> ids = baseMapper.selectIdsRecursive(flwFormCategory.getId());
        BpmAssert.isTrue(CollUtil.isNotEmpty(ids) && ids.contains(flwFormCategory.getPid()),
                "父分类不能为子分类，请重新选择父分类");
        if (null == flwFormCategory.getPid()) {
            // 未设置父ID设置
            flwFormCategory.setPid(0L);
        }
        return super.updateById(flwFormCategory);
    }

    @Override
    public boolean removeByIds(List<Long> ids) {
        BpmAssert.isTrue(ids.stream().anyMatch(Objects::isNull), "不允许删除所选");
        this.checkExists(Wrappers.<BpmFormCategory>lambdaQuery().select(BpmFormCategory::getId)
                .in(BpmFormCategory::getPid, ids), "存在子类不允许删除");
        BpmAssert.isTrue(formTemplateService.existByFormCategoryIds(ids), "存在关联表单模板不允许删除");
        return super.removeByIds(ids);
    }
}

