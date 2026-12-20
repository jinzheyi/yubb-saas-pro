package com.shengyu.module.infra.dal.mysql.file;

import com.baomidou.mybatisplus.core.conditions.query.LambdaQueryWrapper;
import com.shengyu.framework.common.pojo.PageResult;
import com.shengyu.framework.mybatis.core.mapper.BaseMapperX;
import com.shengyu.framework.mybatis.core.query.LambdaQueryWrapperX;
import com.shengyu.module.infra.controller.platform.file.vo.file.FilePageReqVO;
import com.shengyu.module.infra.dal.dataobject.file.FileDO;
import org.apache.ibatis.annotations.Mapper;

/**
 * 文件操作 Mapper
 *
 * @author 圣钰科技
 */
@Mapper
public interface FileMapper extends BaseMapperX<FileDO> {

    default PageResult<FileDO> selectPage(FilePageReqVO reqVO) {
        return selectPage(reqVO, new LambdaQueryWrapperX<FileDO>()
                .likeIfPresent(FileDO::getPath, reqVO.getPath())
                .likeIfPresent(FileDO::getType, reqVO.getType())
                .eqIfPresent(FileDO::getTenantId, reqVO.getTenantId())
                .betweenIfPresent(FileDO::getCreateTime, reqVO.getCreateTime())
                .orderByDesc(FileDO::getCreateTime));
    }

    /**
     * 按存储路径查询已登记的文件记录（用于下载路径合法性校验）
     */
    default FileDO selectByPath(String path) {
        if (path == null || path.isEmpty()) {
            return null;
        }
        return selectOne(new LambdaQueryWrapper<FileDO>()
                .eq(FileDO::getPath, path)
                .last("LIMIT 1"));
    }

}
