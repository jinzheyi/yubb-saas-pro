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
     * 排序流程分类
     * @param processCategorieList 流程分类列表
     * @return 是否成功
     */
    boolean sort(List<BpmProcessCategory> processCategorieList);

}

