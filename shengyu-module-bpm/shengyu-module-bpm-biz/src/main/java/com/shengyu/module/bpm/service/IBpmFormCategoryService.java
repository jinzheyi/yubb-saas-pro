package com.shengyu.module.bpm.service;

import com.baomidou.mybatisplus.extension.plugins.pagination.Page;
import com.shengyu.module.bpm.controller.admin.vo.dto.FlwCategoryQueryDTO;
import com.shengyu.module.bpm.controller.admin.vo.vo.formcategory.BpmFormCategoryTreeVO;
import com.shengyu.module.bpm.controller.admin.vo.vo.formcategory.BpmFormCategoryVO;
import com.shengyu.framework.bpm.core.core.IBaseService;
import com.shengyu.module.bpm.dal.dataobject.BpmFormCategory;
import java.util.List;

/**
 * 流程表单分类 服务
 *
 * @author 圣钰科技
 * @since 2024-05-19
 */
public interface IBpmFormCategoryService extends IBaseService<BpmFormCategory> {

    /**
     * 分页查询
     * @param page 分页对象
     * @param flwFormCategory 查询条件
     * @return 分页结果
     */
    Page<BpmFormCategoryVO> page(Page<FlwCategoryQueryDTO> page, FlwCategoryQueryDTO flwFormCategory);

    /**
     * 查询树结
     * @param flwFormCategory 查询条件
     * @return 树结构数
     */
    List<BpmFormCategoryTreeVO> listTree(FlwCategoryQueryDTO flwFormCategory);

    /**
     * 查询所在有分
     * @return 分类列表
     */
    List<BpmFormCategoryVO> listAll();

    /**
     * 删除分类
     * @param ids 分类ID列表
     * @return 是否删除成功
     */
    boolean removeByIds(List<Long> ids);
}

