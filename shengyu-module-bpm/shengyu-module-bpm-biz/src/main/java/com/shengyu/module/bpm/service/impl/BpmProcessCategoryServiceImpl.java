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
import com.shengyu.module.bpm.framework.bpm.UserSession;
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
    private com.shengyu.module.system.api.user.AdminUserApi adminUserApi;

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
    public void checkCategoryAdminAccess(Long categoryId, Long userId) {
        BpmAssert.isTrue(userId == null, "请登录后再操作流程定义");
        if (UserSession.isAdmin(String.valueOf(userId))) {
            return;
        }
        BpmProcessCategory category = getById(categoryId);
        BpmAssert.isTrue(category == null, "流程分组不存在");
        String adminIds = category.getAdminIds();
        if (adminIds == null || adminIds.trim().isEmpty()) {
            // 未设置分组管理员时不限制，保持原有使用方式
            return;
        }
        boolean allowed = java.util.Arrays.stream(adminIds.split(","))
          .map(String::trim).anyMatch(id -> id.equals(String.valueOf(userId)));
        BpmAssert.isTrue(!allowed, "您不是该流程分组的管理员，无法维护此分组下的流程，请联系分组管理员");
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
        if (processCategorieList == null || processCategorieList.isEmpty()) {
            return true;
        }
        List<BpmProcessCategory> updates = processCategorieList.stream()
                .filter(t -> t != null && t.getId() != null)
                .map(t -> {
                    BpmProcessCategory fpc = new BpmProcessCategory();
                    fpc.setId(t.getId());
                    fpc.setSort(t.getSort());
                    return fpc;
                }).collect(Collectors.toList());
        return updates.isEmpty() || super.updateBatchById(updates);
    }

    private List<ProcessCategoryVO> buildCategoryTree(List<BpmProcessCategory> categories) {
        List<ProcessCategoryVO> voList = FlowBeanUtils.toBean(categories, ProcessCategoryVO.class);
        fillAdminNames(voList);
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

    /**
     * 回填分组管理员姓名，便于前端回显（voList 为扁平列表，建树前后均可安全调用）
     */
    private void fillAdminNames(List<ProcessCategoryVO> voList) {
        if (voList == null || voList.isEmpty()) {
            return;
        }
        for (ProcessCategoryVO vo : voList) {
            String adminIds = vo.getAdminIds();
            if (adminIds == null || adminIds.trim().isEmpty()) {
                continue;
            }
            try {
                List<Long> ids = java.util.Arrays.stream(adminIds.split(","))
                  .map(String::trim).filter(id -> !id.isEmpty())
                  .map(Long::valueOf).distinct().collect(Collectors.toList());
                if (ids.isEmpty()) {
                    continue;
                }
                List<com.shengyu.module.system.api.user.dto.AdminUserRespDTO> users = adminUserApi.getUserList(ids);
                vo.setAdminNames(users.stream()
                  .map(com.shengyu.module.system.api.user.dto.AdminUserRespDTO::getNickname)
                  .collect(Collectors.joining("、")));
            } catch (Exception ignored) {
                // 姓名回显失败不影响列表
            }
        }
    }
}

