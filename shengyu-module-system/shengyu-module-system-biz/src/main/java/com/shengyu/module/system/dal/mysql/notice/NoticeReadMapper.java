package com.shengyu.module.system.dal.mysql.notice;

import com.shengyu.framework.mybatis.core.mapper.BaseMapperX;
import com.shengyu.framework.mybatis.core.query.LambdaQueryWrapperX;
import com.shengyu.module.system.dal.dataobject.notice.NoticeReadDO;
import org.apache.ibatis.annotations.Mapper;

import java.util.Collection;
import java.util.Collections;
import java.util.List;

/**
 * 企业公告已读回执 Mapper
 *
 * @author 圣钰科技
 */
@Mapper
public interface NoticeReadMapper extends BaseMapperX<NoticeReadDO> {

    default NoticeReadDO selectByNoticeAndUser(Long noticeId, Long userId) {
        return selectOne(new LambdaQueryWrapperX<NoticeReadDO>()
                .eq(NoticeReadDO::getNoticeId, noticeId)
                .eq(NoticeReadDO::getUserId, userId));
    }

    default List<NoticeReadDO> selectListByUserAndNoticeIds(Long userId, Collection<Long> noticeIds) {
        if (userId == null || noticeIds == null || noticeIds.isEmpty()) {
            return Collections.emptyList();
        }
        return selectList(new LambdaQueryWrapperX<NoticeReadDO>()
                .eq(NoticeReadDO::getUserId, userId)
                .in(NoticeReadDO::getNoticeId, noticeIds));
    }

    default List<NoticeReadDO> selectListByUser(Long userId) {
        if (userId == null) {
            return Collections.emptyList();
        }
        return selectList(new LambdaQueryWrapperX<NoticeReadDO>()
                .eq(NoticeReadDO::getUserId, userId));
    }

}
