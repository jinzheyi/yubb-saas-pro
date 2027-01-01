package com.shengyu.module.bpm.framework.bpm;

import com.baomidou.mybatisplus.core.metadata.TableInfoHelper;
import com.shengyu.framework.common.exception.ServiceException;
import com.shengyu.module.bpm.controller.admin.vo.dto.BpmWorkCalendarSaveDTO;
import com.shengyu.module.bpm.dal.dataobject.BpmDataSourceDO;
import com.shengyu.module.bpm.dal.dataobject.BpmWorkCalendar;
import com.shengyu.module.bpm.dal.mysql.BpmDataSourceMapper;
import com.shengyu.module.bpm.dal.mysql.BpmWorkCalendarMapper;
import com.shengyu.module.bpm.service.impl.BpmDataSourceServiceImpl;
import com.shengyu.module.bpm.service.impl.BpmWorkCalendarServiceImpl;
import org.apache.ibatis.builder.MapperBuilderAssistant;
import org.apache.ibatis.session.Configuration;
import org.junit.jupiter.api.BeforeAll;
import org.junit.jupiter.api.Test;
import org.springframework.test.util.ReflectionTestUtils;

import java.time.LocalDate;

import static org.junit.jupiter.api.Assertions.*;
import static org.mockito.ArgumentMatchers.any;
import static org.mockito.Mockito.*;

/**
 * 演示基线数据 is_preset 只读保护单元测试
 */
class PresetDataProtectionTest {

    @BeforeAll
    static void initTableInfo() {
        Configuration config = new Configuration();
        TableInfoHelper.initTableInfo(new MapperBuilderAssistant(config, ""), BpmWorkCalendar.class);
        TableInfoHelper.initTableInfo(new MapperBuilderAssistant(config, ""), BpmDataSourceDO.class);
    }

    @Test
    void testPresetDatasourceCannotBeUpdatedOrDeleted() {
        BpmDataSourceMapper mapper = mock(BpmDataSourceMapper.class);
        BpmDataSourceServiceImpl service = new BpmDataSourceServiceImpl();
        ReflectionTestUtils.setField(service, "bpmDataSourceMapper", mapper);
        ReflectionTestUtils.setField(service, "demoProtectionEnabled", true);

        BpmDataSourceDO preset = new BpmDataSourceDO();
        preset.setId(99100101L);
        preset.setDsCode("bpm_work_duration_calc");
        preset.setIsPreset(Boolean.TRUE);

        when(mapper.selectById(99100101L)).thenReturn(preset);

        BpmDataSourceDO updateReq = new BpmDataSourceDO();
        updateReq.setId(99100101L);
        updateReq.setDsCode("bpm_work_duration_calc");
        ServiceException updateEx = assertThrows(ServiceException.class, () -> service.update(updateReq));
        assertTrue(updateEx.getMessage().contains("演示基线数据受保护"));
        verify(mapper, never()).updateById(any(BpmDataSourceDO.class));

        ServiceException delEx = assertThrows(ServiceException.class, () -> service.delete(99100101L));
        assertTrue(delEx.getMessage().contains("演示基线数据受保护"));
        verify(mapper, never()).deleteById(99100101L);
    }

    @Test
    void testNonPresetDatasourceCanBeDeleted() {
        BpmDataSourceMapper mapper = mock(BpmDataSourceMapper.class);
        BpmDataSourceServiceImpl service = new BpmDataSourceServiceImpl();
        ReflectionTestUtils.setField(service, "bpmDataSourceMapper", mapper);
        ReflectionTestUtils.setField(service, "demoProtectionEnabled", true);

        BpmDataSourceDO normal = new BpmDataSourceDO();
        normal.setId(1001L);
        normal.setDsCode("custom_ds");
        normal.setIsPreset(Boolean.FALSE);

        when(mapper.selectById(1001L)).thenReturn(normal);
        assertDoesNotThrow(() -> service.delete(1001L));
        verify(mapper).deleteById(1001L);
    }

    @Test
    void testPresetWorkCalendarCannotBeUpdatedOrDeleted() {
        BpmWorkCalendarMapper mapper = mock(BpmWorkCalendarMapper.class);
        BpmWorkCalendarServiceImpl service = new BpmWorkCalendarServiceImpl();
        ReflectionTestUtils.setField(service, "bpmWorkCalendarMapper", mapper);
        ReflectionTestUtils.setField(service, "demoProtectionEnabled", true);

        BpmWorkCalendar preset = new BpmWorkCalendar();
        preset.setId(5001L);
        preset.setCalendarDate(LocalDate.of(2027, 1, 1));
        preset.setDayType(1);
        preset.setIsPreset(Boolean.TRUE);

        when(mapper.selectOne(any())).thenReturn(preset);
        when(mapper.selectById(5001L)).thenReturn(preset);

        BpmWorkCalendarSaveDTO dto = new BpmWorkCalendarSaveDTO();
        dto.setCalendarDate(LocalDate.of(2027, 1, 1));
        dto.setDayType(0);

        ServiceException updateEx = assertThrows(ServiceException.class, () -> service.save(dto));
        assertTrue(updateEx.getMessage().contains("演示基线数据受保护"));
        verify(mapper, never()).updateById(any(BpmWorkCalendar.class));

        ServiceException delEx = assertThrows(ServiceException.class, () -> service.delete(5001L));
        assertTrue(delEx.getMessage().contains("演示基线数据受保护"));
        verify(mapper, never()).deleteById(5001L);
    }

    @Test
    void testPresetProtectionDisabledByDefaultForCommercialDelivery() {
        BpmDataSourceMapper mapper = mock(BpmDataSourceMapper.class);
        BpmDataSourceServiceImpl service = new BpmDataSourceServiceImpl();
        ReflectionTestUtils.setField(service, "bpmDataSourceMapper", mapper);
        // demoProtectionEnabled defaults to false

        BpmDataSourceDO preset = new BpmDataSourceDO();
        preset.setId(99100101L);
        preset.setDsCode("bpm_work_duration_calc");
        preset.setIsPreset(Boolean.TRUE);
        when(mapper.selectById(99100101L)).thenReturn(preset);

        assertDoesNotThrow(() -> service.delete(99100101L));
        verify(mapper).deleteById(99100101L);
    }
}
