package com.shengyu.module.bpm.service.impl;

import com.shengyu.module.bpm.controller.admin.vo.vo.ProcessCategoryVO;
import com.shengyu.framework.bpm.common.base.core.util.FlowBeanUtils;
import com.shengyu.framework.bpm.core.core.BaseServiceImpl;
import com.shengyu.module.bpm.dal.dataobject.BpmProcessCategory;
import com.shengyu.framework.bpm.common.util.BpmAssert;
import com.shengyu.module.bpm.dal.mysql.BpmProcessCategoryMapper;
import com.shengyu.module.bpm.service.IBpmProcessCategoryService;
import com.shengyu.module.bpm.service.IBpmProcessConfigureService;
import java.util.ArrayList;
import java.util.LinkedHashMap;
import java.util.List;
import java.util.Map;
import java.util.stream.Collectors;
import lombok.AllArgsConstructor;
import org.springframework.stereotype.Service;

/**
 * 流程分类 服务实现
 *
 * @author 圣钰科技
 * @since 2023-09-07
 */
@Service
@AllArgsConstructor
public class BpmProcessCategoryServiceImpl extends BaseServiceImpl<BpmProcessCategoryMapper, BpmProcessCategory> implements IBpmProcessCategoryService {
    private IBpmProcessConfigureService flwProcessConfigureService;

    @Override
    public List<ProcessCategoryVO> listAll() {
        List<BpmProcessCategory> categories = lambdaQuery()
          .orderByDesc(BpmProcessCategory::getSort)
          .list();
        return buildCategoryTree(categories);
    }

    @Override
    public boolean save(BpmProcessCategory flwProcessCategory) {
        BpmAssert.isTrue(super.lambdaQuery().eq(BpmProcessCategory::getName,
                flwProcessCategory.getName()).count() > 0, "分类名称已存在，请更换其它名称");
        if (null == flwProcessCategory.getSort()) {
            // 设置默认排序
            flwProcessCategory.setSort(0);
        }
        return super.save(flwProcessCategory);
    }

    @Override
    public boolean updateById(BpmProcessCategory flwProcessCategory) {
    BpmAssert.isTrue(null == flwProcessCategory.getId(), "主键不存在无法更新");
    BpmAssert.isTrue(flwProcessCategory.getId().equals(flwProcessCategory.getParentId()), "上级分类不能是自己");
        return super.updateById(flwProcessCategory);
    }

    @Override
    public boolean removeCategoryByIds(List<Long> ids) {
    BpmAssert.isTrue(super.lambdaQuery().in(BpmProcessCategory::getParentId, ids).count() > 0,
      "存在子分类单元，不允许删除");
    BpmAssert.isTrue(flwProcessConfigureService.existByCategoryIds(ids), "存在流程定义关联不允许删除");
    return super.removeByIds(ids);
}

    @Override
    public boolean sort(List<BpmProcessCategory> processCategorieList) {
        return super.updateBatchById(processCategorieList.stream().map(t -> {
            BpmProcessCategory fpc = new BpmProcessCategory();
            fpc.setId(t.getId());
            fpc.setSort(t.getSort());
            return fpc;
        }).collect(Collectors.toList()));
    }

    private List<ProcessCategoryVO> buildCategoryTree(List<BpmProcessCategory> categories) {
        List<ProcessCategoryVO> voList = FlowBeanUtils.toBean(categories, ProcessCategoryVO.class);
        Map<Long, ProcessCategoryVO> voMap = voList.stream()
          .collect(Collectors.toMap(ProcessCategoryVO::getId, item -> item, (a, b) -> a, LinkedHashMap::new));
        List<ProcessCategoryVO> roots = new ArrayList<>();
        for (BpmProcessCategory category : categories) {
            ProcessCategoryVO vo = voMap.get(category.getId());
            Long parentId = category.getParentId();
            if (parentId != null && voMap.containsKey(parentId)) {
                ProcessCategoryVO parent = voMap.get(parentId);
                if (parent.getChildren() == null) {
                    parent.setChildren(new ArrayList<>());
                }
                parent.getChildren().add(vo);
            } else {
                roots.add(vo);
            }
        }
        return roots;
    }
}

