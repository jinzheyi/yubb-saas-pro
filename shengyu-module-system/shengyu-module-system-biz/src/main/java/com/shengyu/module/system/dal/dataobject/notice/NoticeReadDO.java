package com.shengyu.module.system.dal.dataobject.notice;

import com.baomidou.mybatisplus.annotation.IdType;
import com.baomidou.mybatisplus.annotation.TableId;
import com.baomidou.mybatisplus.annotation.TableName;
import lombok.Data;

import java.time.LocalDateTime;

/**
 * 企业公告已读回执 DO（表内含 tenant_id，由 MyBatis-Plus 多租户插件自动隔离）
 *
 * @author 圣钰科技
 */
@TableName("system_notice_read")
@Data
public class NoticeReadDO {

    @TableId(type = IdType.AUTO)
    private Long id;

    private Long tenantId;

    private Long noticeId;

    private Long userId;

    private LocalDateTime readTime;

}
