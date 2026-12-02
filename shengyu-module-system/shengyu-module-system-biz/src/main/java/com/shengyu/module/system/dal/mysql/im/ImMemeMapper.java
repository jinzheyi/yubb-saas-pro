package com.shengyu.module.system.dal.mysql.im;

import cn.hutool.core.util.StrUtil;
import com.baomidou.mybatisplus.core.metadata.IPage;
import com.baomidou.mybatisplus.extension.plugins.pagination.Page;
import com.shengyu.framework.common.pojo.PageResult;
import com.shengyu.framework.mybatis.core.mapper.BaseMapperX;
import com.shengyu.framework.mybatis.core.query.LambdaQueryWrapperX;
import com.shengyu.module.system.api.im.dto.ImMemePageReqDTO;
import com.shengyu.module.system.dal.dataobject.im.ImMemeDO;
import org.apache.ibatis.annotations.Mapper;
import org.apache.ibatis.annotations.Param;
import org.apache.ibatis.annotations.Update;

import java.util.List;

/**
 * 斗图表情素材 Mapper
 *
 * @author 圣钰科技
 */
@Mapper
public interface ImMemeMapper extends BaseMapperX<ImMemeDO> {

    /**
     * 搜索或列出表情素材
     *
     * @param keyword 关键词（模糊匹配 title 或 tags）
     * @param pageNo  页码（从 1 开始）
     * @param pageSize 每页条数
     * @return 分页列表
     */
    default List<ImMemeDO> selectMemes(String keyword, int pageNo, int pageSize) {
        Page<ImMemeDO> page = new Page<>(pageNo, pageSize);
        LambdaQueryWrapperX<ImMemeDO> query = new LambdaQueryWrapperX<ImMemeDO>()
                .eq(ImMemeDO::getStatus, 0); // 仅启用状态

        if (StrUtil.isNotBlank(keyword)) {
            String trimmed = keyword.trim();
            query.and(w -> w.like(ImMemeDO::getTitle, trimmed)
                    .or()
                    .like(ImMemeDO::getTags, trimmed));
        }

        query.orderByDesc(ImMemeDO::getSortNo)
                .orderByDesc(ImMemeDO::getUsageCount)
                .orderByDesc(ImMemeDO::getId);

        IPage<ImMemeDO> result = selectPage(page, query);
        return result.getRecords();
    }

    /**
     * 递增使用次数
     *
     * @param id 表情ID
     */
    @Update("UPDATE im_meme SET usage_count = usage_count + 1 WHERE id = #{id}")
    void incrUsageCount(@Param("id") Long id);

    /**
     * 平台管理后台分页查询斗图表情素材
     */
    default PageResult<ImMemeDO> selectPage(ImMemePageReqDTO reqDTO) {
        LambdaQueryWrapperX<ImMemeDO> query = new LambdaQueryWrapperX<ImMemeDO>()
                .eqIfPresent(ImMemeDO::getStatus, reqDTO.getStatus());
        if (StrUtil.isNotBlank(reqDTO.getKeyword())) {
            String trimmed = reqDTO.getKeyword().trim();
            query.and(w -> w.like(ImMemeDO::getTitle, trimmed)
                    .or()
                    .like(ImMemeDO::getTags, trimmed));
        }
        query.orderByDesc(ImMemeDO::getSortNo)
                .orderByDesc(ImMemeDO::getId);
        return selectPage(reqDTO, query);
    }

    /**
     * 按标题查询单条记录（用于导入去重）
     */
    default ImMemeDO selectByTitle(String title) {
        return selectOne(new LambdaQueryWrapperX<ImMemeDO>()
                .eq(ImMemeDO::getTitle, title)
                .last("LIMIT 1"));
    }
}
