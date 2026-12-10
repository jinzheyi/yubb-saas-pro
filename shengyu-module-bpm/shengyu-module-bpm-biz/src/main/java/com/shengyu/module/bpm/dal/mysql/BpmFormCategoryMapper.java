package com.shengyu.module.bpm.dal.mysql;

import com.github.yulichang.base.MPJBaseMapper;
import com.shengyu.module.bpm.dal.dataobject.BpmFormCategory;
import java.util.List;
import org.apache.ibatis.annotations.Mapper;

/**
 * <p>
 * 流程表单分类 Mapper 接口
 * </p>
 *
 * @author 圣钰科技
 * @since 2024-05-19
 */
@Mapper
public interface BpmFormCategoryMapper extends MPJBaseMapper<BpmFormCategory> {

    /**
     * 递归找出某个节点及其所有子节点（包括子孙后代）的 id
     * @param id 节点 id
     * @return 节点及其所有子节点（包括子孙后代）的 id
     */
    List<Long> selectIdsRecursive(Long id);

}
