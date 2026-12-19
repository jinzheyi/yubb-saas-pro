package com.shengyu.module.bpm.service;

import com.shengyu.module.bpm.controller.admin.vo.vo.ProcessCategoryVO;
import com.shengyu.module.bpm.dal.dataobject.BpmProcessCategory;
import com.shengyu.framework.bpm.core.core.IBaseService;
import java.util.List;

/**
 * 流程分类 服务
 *
 * @author 圣钰科技
 * @since 2023-09-07
 */
public interface IBpmProcessCategoryService extends IBaseService<BpmProcessCategory> {

    /**
     * 查询所在有流程分
     * @return 流程分类列表
     */
    List<ProcessCategoryVO> listAll();

    /**
     * 删除流程分类
     * @param ids 流程分类ID列表
     * @return
     */
    boolean removeCategoryByIds(List<Long> ids);

    /**
     * 校验用户是否有权维护指定分组下的流程：
     * 超级管理员直接放行；分组未设置管理员时放行（保持原行为）；
     * 设置了管理员则要求当前用户在管理员列表中
     *
     * @param categoryId 分组ID
     * @param userId     当前用户ID
     */
    void checkCategoryAdminAccess(Long categoryId, Long userId);

    /**
     * 排序流程分类
     * @param processCategorieList 流程分类列表
     * @return 是否成功
     */
    boolean sort(List<BpmProcessCategory> processCategorieList);

}

