package com.shengyu.module.bpm.framework.bpm;

import com.baomidou.mybatisplus.core.conditions.Wrapper;
import com.baomidou.mybatisplus.core.conditions.query.LambdaQueryWrapper;
import com.baomidou.mybatisplus.core.metadata.TableInfoHelper;
import com.shengyu.module.bpm.controller.admin.vo.dto.BpmWorkCalendarSaveDTO;
import com.shengyu.module.bpm.dal.dataobject.BpmWorkCalendar;
import com.shengyu.module.bpm.dal.mysql.BpmWorkCalendarMapper;
import com.shengyu.module.bpm.service.impl.BpmWorkCalendarServiceImpl;
import org.apache.ibatis.builder.MapperBuilderAssistant;
import org.apache.ibatis.session.Configuration;
import org.junit.jupiter.api.BeforeAll;
import org.junit.jupiter.api.Test;
import org.mockito.Mockito;
import org.springframework.test.util.ReflectionTestUtils;

import java.time.LocalDate;
import java.util.Arrays;
import java.util.Collections;
import java.util.List;

import static org.junit.jupiter.api.Assertions.*;
import static org.mockito.ArgumentMatchers.any;
import static org.mockito.Mockito.*;

/**
 * 业务侧工作日历扩展测试（core 默认实现 + 业务租户日历配置）
 */
class BpmW10WorkCalendarTest {

    @BeforeAll
    static void initTableInfo() {
        TableInfoHelper.initTableInfo(new MapperBuilderAssistant(new Configuration(), ""), BpmWorkCalendar.class);
    }

    private BpmWorkCalendarServiceImpl newService(BpmWorkCalendarMapper mapper) {
        BpmWorkCalendarServiceImpl service = new BpmWorkCalendarServiceImpl();
        ReflectionTestUtils.setField(service, "bpmWorkCalendarMapper", mapper);
        return service;
    }

    private BpmWorkCalendar entry(long id, String date, int dayType) {
        BpmWorkCalendar c = new BpmWorkCalendar();
        c.setId(id);
        c.setCalendarDate(LocalDate.parse(date));
        c.setDayType(dayType);
        return c;
    }

    @Test
    void workdayUsesTenantCalendarConfigAndFallsBackToWeekend() {
        BpmWorkCalendarMapper mapper = Mockito.mock(BpmWorkCalendarMapper.class);
        List<BpmWorkCalendar> rows = Arrays.asList(
                entry(1L, "2026-10-01", 1),
                entry(2L, "2026-10-10", 2)
        );
        when(mapper.selectList(any(Wrapper.class))).thenReturn(rows);

        BpmWorkCalendarServiceImpl service = newService(mapper);
        assertFalse(service.isWorkday(LocalDate.of(2026, 10, 1)), "法定节假日应为非工作日");
        assertTrue(service.isWorkday(LocalDate.of(2026, 10, 10)), "调休补班应为工作日");
        assertFalse(service.isWorkday(LocalDate.of(2026, 10, 3)), "未配置的周六按周末规则为非工作日");
        assertTrue(service.isWorkday(LocalDate.of(2026, 10, 9)), "未配置的周五按周末规则为工作日");
    }

    @Test
    void workdayFallsBackWhenMapperFails() {
        BpmWorkCalendarMapper mapper = Mockito.mock(BpmWorkCalendarMapper.class);
        when(mapper.selectList(any(Wrapper.class))).thenThrow(new RuntimeException("table missing"));
        BpmWorkCalendarServiceImpl service = newService(mapper);
        assertTrue(service.isWorkday(LocalDate.of(2026, 10, 9)));
        assertFalse(service.isWorkday(LocalDate.of(2026, 10, 10)));
    }

    @Test
    void saveUpdatesExistingDateAndInsertsNewDate() {
        BpmWorkCalendarMapper mapper = Mockito.mock(BpmWorkCalendarMapper.class);
        BpmWorkCalendar existing = entry(9L, "2026-10-01", 1);
        when(mapper.selectOne(any(Wrapper.class))).thenReturn(existing, (BpmWorkCalendar) null);
        when(mapper.insert(any(BpmWorkCalendar.class))).thenAnswer(inv -> {
            BpmWorkCalendar entity = inv.getArgument(0);
            entity.setId(10L);
            return 1;
        });
        BpmWorkCalendarServiceImpl service = newService(mapper);

        BpmWorkCalendarSaveDTO updateDto = new BpmWorkCalendarSaveDTO();
        updateDto.setCalendarDate(LocalDate.parse("2026-10-01"));
        updateDto.setDayType(2);
        updateDto.setName("国庆调休");
        assertEquals(9L, service.save(updateDto));
        verify(mapper, times(1)).updateById(existing);
        assertEquals(2, existing.getDayType());

        BpmWorkCalendarSaveDTO insertDto = new BpmWorkCalendarSaveDTO();
        insertDto.setCalendarDate(LocalDate.parse("2026-10-02"));
        insertDto.setDayType(1);
        insertDto.setName("国庆节");
        assertEquals(10L, service.save(insertDto));
        verify(mapper, times(1)).insert(any(BpmWorkCalendar.class));
    }

    @Test
    void saveBatchManuallyAddsSelectedDatesAndOverwritesExisting() {
        BpmWorkCalendarMapper mapper = Mockito.mock(BpmWorkCalendarMapper.class);
        BpmWorkCalendar existing = entry(9L, "2026-10-01", 1);
        when(mapper.selectOne(any(Wrapper.class))).thenReturn(existing, (BpmWorkCalendar) null, (BpmWorkCalendar) null);
        when(mapper.insert(any(BpmWorkCalendar.class))).thenAnswer(inv -> 1);
        BpmWorkCalendarServiceImpl service = newService(mapper);

        com.shengyu.module.bpm.controller.admin.vo.dto.BpmWorkCalendarBatchSaveDTO dto =
                new com.shengyu.module.bpm.controller.admin.vo.dto.BpmWorkCalendarBatchSaveDTO();
        dto.setDates(Arrays.asList(LocalDate.parse("2026-10-01"), LocalDate.parse("2026-10-02"), LocalDate.parse("2026-10-02")));
        dto.setDayType(1);
        dto.setName("国庆节");
        assertEquals(2, service.saveBatch(dto));
        verify(mapper, times(1)).updateById(existing);
        verify(mapper, times(1)).insert(any(BpmWorkCalendar.class));

        // 非法类型被拒绝
        dto.setDayType(9);
        assertThrows(com.shengyu.framework.common.exception.ServiceException.class, () -> service.saveBatch(dto));
    }

    @Test
    void listByYearQueriesWholeYearRange() {
        BpmWorkCalendarMapper mapper = Mockito.mock(BpmWorkCalendarMapper.class);
        when(mapper.selectList(any(Wrapper.class))).thenReturn(Collections.emptyList());
        BpmWorkCalendarServiceImpl service = newService(mapper);
        assertTrue(service.listByYear(2026).isEmpty());
        verify(mapper, times(1)).selectList(any(Wrapper.class));
    }
}
