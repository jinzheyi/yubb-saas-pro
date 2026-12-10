package com.shengyu.module.bpm.dal.mysql;

import com.shengyu.framework.bpm.core.mapper.BpmProcessFormMapper;
import org.apache.ibatis.annotations.Mapper;
import org.springframework.context.annotation.Primary;

/**
 * <p>
 * 流程定义表单 Mapper 接口
 * </p>
 *
 * @author 圣钰科技
 * @since 2024-02-29
 */
@Primary
@Mapper
public interface BpmProcessFormExtMapper extends BpmProcessFormMapper {

}

