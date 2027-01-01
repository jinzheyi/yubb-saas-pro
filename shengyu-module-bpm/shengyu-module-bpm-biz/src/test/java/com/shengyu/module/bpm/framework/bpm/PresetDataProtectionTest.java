package com.shengyu.module.bpm.framework.bpm;

import com.baomidou.mybatisplus.core.metadata.TableInfoHelper;
import com.shengyu.framework.bpm.common.enums.ProcessType;
import com.shengyu.framework.bpm.core.entity.BpmProcess;
import com.shengyu.framework.bpm.core.entity.BpmProcessConfigure;
import com.shengyu.framework.common.exception.ServiceException;
import com.shengyu.module.bpm.controller.admin.vo.dto.BpmWorkCalendarSaveDTO;
import com.shengyu.module.bpm.controller.admin.vo.vo.formtemplate.FormTemplateUsageVO;
import com.shengyu.module.bpm.dal.dataobject.BpmDataSourceDO;
import com.shengyu.module.bpm.dal.dataobject.BpmWorkCalendar;
import com.shengyu.module.bpm.dal.mysql.BpmDataSourceMapper;
import com.shengyu.module.bpm.dal.mysql.BpmProcessConfigureExtMapper;
import com.shengyu.module.bpm.dal.mysql.BpmProcessExtMapper;
import com.shengyu.module.bpm.dal.mysql.BpmWorkCalendarMapper;
import com.shengyu.module.bpm.service.impl.BpmDataSourceServiceImpl;
import com.shengyu.module.bpm.service.impl.BpmFormTemplateServiceImpl;
import com.shengyu.module.bpm.service.impl.BpmWorkCalendarServiceImpl;
import java.util.Arrays;
import java.util.Collections;
import java.util.Map;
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

    @Test
    void testFormTemplateCountReferencesOnlyCountsMainFormForBusinessProcess() {
        BpmProcessConfigureExtMapper configureMapper = mock(BpmProcessConfigureExtMapper.class);
        BpmProcessExtMapper processMapper = mock(BpmProcessExtMapper.class);
        BpmFormTemplateServiceImpl service = new BpmFormTemplateServiceImpl();
        ReflectionTestUtils.setField(service, "flwProcessConfigureExtMapper", configureMapper);
        ReflectionTestUtils.setField(service, "flwProcessExtMapper", processMapper);

        BpmProcess mainProc = new BpmProcess();
        mainProc.setId(1L);
        mainProc.setProcessName("自主审批流程");
        mainProc.setProcessType(ProcessType.main.name());
        mainProc.setProcessVersion(1);

        BpmProcess bizProc = new BpmProcess();
        bizProc.setId(2L);
        bizProc.setProcessName("业务关联流程");
        bizProc.setProcessType(ProcessType.business.name());
        bizProc.setProcessVersion(1);

        BpmProcessConfigure mainCfg = new BpmProcessConfigure();
        mainCfg.setProcessId(1L);
        mainCfg.setProcessForm("{\"formId\":99300101,\"formStructure\":{}}");

        BpmProcessConfigure bizCfg = new BpmProcessConfigure();
        bizCfg.setProcessId(2L);
        bizCfg.setProcessForm("{\"formId\":99300102}");

        when(configureMapper.selectList(any())).thenReturn(Arrays.asList(mainCfg, bizCfg));
        when(processMapper.selectBatchIds(any())).thenReturn(Arrays.asList(mainProc, bizProc));

        Map<Long, Integer> counts = service.countReferences(Arrays.asList(99300101L, 99300102L));
        assertEquals(0, counts.getOrDefault(99300101L, 0));
        assertEquals(1, counts.getOrDefault(99300102L, 0));
    }

    @Test
    void testGetUsageSeparatesActiveAndHistoryAndSortsCurrentFirst() {
        BpmProcessConfigureExtMapper configureMapper = mock(BpmProcessConfigureExtMapper.class);
        BpmProcessExtMapper processMapper = mock(BpmProcessExtMapper.class);
        BpmFormTemplateServiceImpl service = new BpmFormTemplateServiceImpl();
        ReflectionTestUtils.setField(service, "flwProcessConfigureExtMapper", configureMapper);
        ReflectionTestUtils.setField(service, "flwProcessExtMapper", processMapper);

        BpmProcess hisProc = new BpmProcess();
        hisProc.setId(10L);
        hisProc.setProcessName("请假业务流程");
        hisProc.setProcessType(ProcessType.business.name());
        hisProc.setProcessVersion(1);
        hisProc.setProcessState(2); // history

        BpmProcess activeProc = new BpmProcess();
        activeProc.setId(11L);
        activeProc.setProcessName("请假业务流程");
        activeProc.setProcessType(ProcessType.business.name());
        activeProc.setProcessVersion(2);
        activeProc.setProcessState(1); // active

        BpmProcessConfigure cfg1 = new BpmProcessConfigure();
        cfg1.setProcessId(10L);
        cfg1.setProcessForm("{\"formId\":99300102}");

        BpmProcessConfigure cfg2 = new BpmProcessConfigure();
        cfg2.setProcessId(11L);
        cfg2.setProcessForm("{\"formId\":99300102}");

        when(configureMapper.selectList(any())).thenReturn(Arrays.asList(cfg1, cfg2));
        when(processMapper.selectBatchIds(any())).thenReturn(Arrays.asList(hisProc, activeProc));

        FormTemplateUsageVO usage = service.getUsage(99300102L);
        assertEquals(2, usage.getCount());
        assertEquals(1, usage.getActiveCount());
        assertEquals(1, usage.getHistoryCount());
        assertEquals(2, usage.getReferences().size());
        assertFalse(Boolean.TRUE.equals(usage.getReferences().get(0).getIsHistory()));
        assertEquals(2, usage.getReferences().get(0).getProcessVersion());
        assertTrue(Boolean.TRUE.equals(usage.getReferences().get(1).getIsHistory()));
        assertEquals(1, usage.getReferences().get(1).getProcessVersion());
    }
}
