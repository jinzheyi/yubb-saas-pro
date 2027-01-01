package com.shengyu.module.bpm.service.impl;

import com.baomidou.mybatisplus.core.conditions.query.LambdaQueryWrapper;
import com.shengyu.framework.bpm.core.WorkCalendarService;
import com.shengyu.framework.bpm.kernel.support.SyBpmWorkCalendarService;
import com.shengyu.framework.common.exception.ServiceException;
import com.shengyu.framework.tenant.core.context.TenantContextHolder;
import com.shengyu.module.bpm.controller.admin.vo.dto.BpmWorkCalendarSaveDTO;
import com.shengyu.module.bpm.dal.dataobject.BpmWorkCalendar;
import com.shengyu.module.bpm.dal.mysql.BpmWorkCalendarMapper;
import com.shengyu.module.bpm.service.IBpmWorkCalendarService;
import lombok.extern.slf4j.Slf4j;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import jakarta.annotation.Resource;
import java.time.LocalDate;
import java.util.Collections;
import java.util.HashMap;
import java.util.List;
import java.util.Map;
import java.util.concurrent.ConcurrentHashMap;

/**
 * 业务侧工作日历实现：
 * <ul>
 *     <li>覆盖 core 的默认 {@link WorkCalendarService}，读取租户级 {@code sy_bpm_work_calendar} 配置；</li>
 *     <li>配置了法定节假日（dayType=1）与调休补班日（dayType=2）时按配置生效，未配置的日期回退到周末规则；</li>
 *     <li>数据库不可用或查询异常时自动回退到 core 默认实现，不影响引擎主流程。</li>
 * </ul>
 */
@Slf4j
@Service
public class BpmWorkCalendarServiceImpl implements IBpmWorkCalendarService, WorkCalendarService {

    @org.springframework.beans.factory.annotation.Value("${shengyu.demo.protection-enabled:false}")
    private boolean demoProtectionEnabled;

    /** 配置缓存有效期（毫秒） */
    private static final long CACHE_TTL_MS = 60_000L;

    @Resource
    private BpmWorkCalendarMapper bpmWorkCalendarMapper;

    /** core 默认周末规则，用于未配置日期或异常兜底 */
    private final SyBpmWorkCalendarService fallback = new SyBpmWorkCalendarService();

    /** tenantId -> 日期类型映射缓存 */
    private final ConcurrentHashMap<Long, CalendarCache> cache = new ConcurrentHashMap<>();

    @Override
    public List<BpmWorkCalendar> listByYear(int year) {
        LocalDate start = LocalDate.of(year, 1, 1);
        LocalDate end = LocalDate.of(year, 12, 31);
        return bpmWorkCalendarMapper.selectList(new LambdaQueryWrapper<BpmWorkCalendar>()
                .ge(BpmWorkCalendar::getCalendarDate, start)
                .le(BpmWorkCalendar::getCalendarDate, end)
                .orderByAsc(BpmWorkCalendar::getCalendarDate));
    }

    @Override
    public Long save(BpmWorkCalendarSaveDTO dto) {
        if (dto.getCalendarDate() == null) {
            throw new ServiceException(400, "日期不能为空");
        }
        Integer dayType = dto.getDayType();
        if (dayType == null || dayType < 0 || dayType > 2) {
            throw new ServiceException(400, "日期类型非法（0-工作日 1-法定节假日 2-调休补班）");
        }
        BpmWorkCalendar existing = bpmWorkCalendarMapper.selectOne(new LambdaQueryWrapper<BpmWorkCalendar>()
                .eq(BpmWorkCalendar::getCalendarDate, dto.getCalendarDate())
                .last("LIMIT 1"));
        if (existing != null) {
            if (demoProtectionEnabled && Boolean.TRUE.equals(existing.getIsPreset())) {
                throw new ServiceException(403, "演示基线数据受保护，请复制或新建自己的数据进行测试");
            }
            existing.setDayType(dayType);
            existing.setName(dto.getName());
            existing.setRemark(dto.getRemark());
            bpmWorkCalendarMapper.updateById(existing);
            evictCache();
            return existing.getId();
        }
        BpmWorkCalendar entity = new BpmWorkCalendar();
        entity.setCalendarDate(dto.getCalendarDate());
        entity.setDayType(dayType);
        entity.setName(dto.getName());
        entity.setRemark(dto.getRemark());
        bpmWorkCalendarMapper.insert(entity);
        evictCache();
        return entity.getId();
    }

    @Transactional(rollbackFor = Exception.class)
    @Override
    public int saveBatch(com.shengyu.module.bpm.controller.admin.vo.dto.BpmWorkCalendarBatchSaveDTO dto) {
        if (dto == null) {
            throw new ServiceException(400, "参数不能为空");
        }
        Integer dayType = dto.getDayType();
        if (dayType == null || dayType < 0 || dayType > 2) {
            throw new ServiceException(400, "日期类型非法（0-工作日 1-法定节假日 2-调休补班）");
        }
        java.util.LinkedHashSet<LocalDate> targets = new java.util.LinkedHashSet<>();
        if (dto.getDates() != null && !dto.getDates().isEmpty()) {
            for (LocalDate date : dto.getDates()) {
                if (date != null) {
                    targets.add(date);
                }
            }
        } else if (dto.getStartDate() != null && dto.getEndDate() != null) {
            if (dto.getStartDate().isAfter(dto.getEndDate())) {
                throw new ServiceException(400, "开始日期不能晚于结束日期");
            }
            long span = java.time.temporal.ChronoUnit.DAYS.between(dto.getStartDate(), dto.getEndDate());
            if (span > 62) {
                throw new ServiceException(400, "单次手动维护日期跨度不能超过 62 天");
            }
            for (LocalDate cursor = dto.getStartDate(); !cursor.isAfter(dto.getEndDate()); cursor = cursor.plusDays(1)) {
                targets.add(cursor);
            }
        }
        if (targets.isEmpty()) {
            throw new ServiceException(400, "请至少选择一个日期");
        }
        if (targets.size() > 100) {
            throw new ServiceException(400, "单次手动维护日期数量不能超过 100 个");
        }
        int count = 0;
        for (LocalDate date : targets) {
            BpmWorkCalendarSaveDTO single = new BpmWorkCalendarSaveDTO();
            single.setCalendarDate(date);
            single.setDayType(dayType);
            single.setName(dto.getName());
            single.setRemark(dto.getRemark());
            save(single);
            count++;
        }
        return count;
    }

    @Override
    public void delete(Long id) {
        if (demoProtectionEnabled) {
            BpmWorkCalendar existing = bpmWorkCalendarMapper.selectById(id);
            if (existing != null && Boolean.TRUE.equals(existing.getIsPreset())) {
                throw new ServiceException(403, "演示基线数据受保护，请复制或新建自己的数据进行测试");
            }
        }
        bpmWorkCalendarMapper.deleteById(id);
        evictCache();
    }

    @Override
    public boolean isWorkday(LocalDate date) {
        if (date == null) {
            return false;
        }
        Map<LocalDate, Integer> dayTypes = loadDayTypes();
        Integer dayType = dayTypes.get(date);
        if (dayType != null) {
            // 0-工作日 / 2-调休补班 均视为工作日；1-法定节假日 视为非工作日
            return dayType != 1;
        }
        return fallback.isWorkday(date);
    }

    private Map<LocalDate, Integer> loadDayTypes() {
        Long tenantId = TenantContextHolder.getTenantId();
        long cacheKey = tenantId != null ? tenantId : 0L;
        long now = System.currentTimeMillis();
        CalendarCache entry = cache.get(cacheKey);
        if (entry != null && entry.expireAt > now) {
            return entry.dayTypes;
        }
        try {
            // 一次加载当前租户的全部日历配置（数据量极小，年度节假日 + 调休），配合 60s 本地缓存
            List<BpmWorkCalendar> list = bpmWorkCalendarMapper.selectList(new LambdaQueryWrapper<BpmWorkCalendar>());
            Map<LocalDate, Integer> dayTypes = new HashMap<>();
            if (list != null) {
                for (BpmWorkCalendar item : list) {
                    if (item.getCalendarDate() != null && item.getDayType() != null) {
                        dayTypes.put(item.getCalendarDate(), item.getDayType());
                    }
                }
            }
            cache.put(cacheKey, new CalendarCache(dayTypes, now + CACHE_TTL_MS));
            return dayTypes;
        } catch (Exception e) {
            log.warn("[BpmWorkCalendar] 加载工作日历配置失败，回退默认周末规则: {}", e.getMessage());
            return Collections.emptyMap();
        }
    }

    private void evictCache() {
        Long tenantId = TenantContextHolder.getTenantId();
        cache.remove(tenantId != null ? tenantId : 0L);
    }

    private static class CalendarCache {
        private final Map<LocalDate, Integer> dayTypes;
        private final long expireAt;

        private CalendarCache(Map<LocalDate, Integer> dayTypes, long expireAt) {
            this.dayTypes = dayTypes;
            this.expireAt = expireAt;
        }
    }
}
