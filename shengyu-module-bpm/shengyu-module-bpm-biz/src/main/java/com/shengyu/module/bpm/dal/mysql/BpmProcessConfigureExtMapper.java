package com.shengyu.module.bpm.dal.mysql;

import com.baomidou.mybatisplus.core.conditions.query.LambdaQueryWrapper;
import com.shengyu.framework.bpm.core.entity.BpmProcessConfigure;
import com.shengyu.framework.bpm.core.mapper.BpmProcessConfigureMapper;
import java.util.List;
import org.apache.ibatis.annotations.Mapper;
import org.springframework.context.annotation.Primary;

/**
 * <p>
 * 流程定义配置 Mapper 接口
 * </p>
 *
 * @author 圣钰科技
 * @since 2023-09-07
 */
@Primary
@Mapper
public interface BpmProcessConfigureExtMapper extends BpmProcessConfigureMapper {

  default List<BpmProcessConfigure> listByCategoryId(Long categoryId) {
    return selectList(new LambdaQueryWrapper<BpmProcessConfigure>()
      .eq(BpmProcessConfigure::getCategoryId, categoryId));
  }

  default List<BpmProcessConfigure> listByCategoryIds(List<Long> categoryIds) {
    return selectList(new LambdaQueryWrapper<BpmProcessConfigure>()
      .in(BpmProcessConfigure::getCategoryId, categoryIds));
  }

}

