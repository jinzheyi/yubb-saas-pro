package com.shengyu.module.bpm.dal.mysql;

import com.github.yulichang.base.MPJBaseMapper;
import com.shengyu.module.bpm.dal.dataobject.BpmAuditLog;
import org.apache.ibatis.annotations.Mapper;

@Mapper
public interface BpmAuditLogMapper extends MPJBaseMapper<BpmAuditLog> {
}
