package com.shengyu.module.bpm.framework.bpm.trigger;

import com.shengyu.framework.bpm.core.WorkCalendarService;
import org.junit.jupiter.api.Test;
import org.springframework.test.util.ReflectionTestUtils;

import java.time.LocalDate;
import java.time.ZoneId;
import java.util.HashMap;
import java.util.Map;

import static org.junit.jupiter.api.Assertions.assertEquals;

class BpmWorkDurationCalculatorTest {

    private BpmWorkDurationCalculator createCalculator() {
        BpmWorkDurationCalculator calc = new BpmWorkDurationCalculator();
        WorkCalendarService weekdayOnly = date -> {
            int dow = date.getDayOfWeek().getValue();
            return dow >= 1 && dow <= 5;
        };
        ReflectionTestUtils.setField(calc, "workCalendarService", weekdayOnly);
        return calc;
    }

    @Test
    void testHourModeWithIsoDateAndUnixTimestamp() {
        BpmWorkDurationCalculator calc = createCalculator();
        long epochSec = LocalDate.of(2026, 12, 28).atStartOfDay(ZoneId.systemDefault()).toEpochSecond();

        Map<String, Object> isoParams = new HashMap<>();
        isoParams.put("startDate", "2026-12-28");
        isoParams.put("endDate", "2026-12-28");
        isoParams.put("startTime", "09:00");
        isoParams.put("endTime", "17:30");
        isoParams.put("unitMode", "hour");
        Map<String, Object> isoRes = calc.calcWorkDuration(isoParams);
        assertEquals(7.0, isoRes.get("duration"));
        assertEquals(1, isoRes.get("workDays"));

        Map<String, Object> secParams = new HashMap<>();
        secParams.put("startDate", String.valueOf(epochSec));
        secParams.put("endDate", epochSec);
        secParams.put("startTime", "09:00");
        secParams.put("endTime", "17:30");
        secParams.put("unitMode", "hour");
        Map<String, Object> secRes = calc.calcWorkDuration(secParams);
        assertEquals(7.0, secRes.get("duration"));

        Map<String, Object> msParams = new HashMap<>();
        msParams.put("startDate", epochSec * 1000L);
        msParams.put("endDate", epochSec * 1000L);
        msParams.put("startTime", "09:00");
        msParams.put("endTime", "17:30");
        msParams.put("unitMode", "hour");
        Map<String, Object> msRes = calc.calcWorkDuration(msParams);
        assertEquals(7.0, msRes.get("duration"));
    }

    @Test
    void testHalfDayMode() {
        BpmWorkDurationCalculator calc = createCalculator();
        long epochSec = LocalDate.of(2026, 12, 28).atStartOfDay(ZoneId.systemDefault()).toEpochSecond();

        Map<String, Object> pmParams = new HashMap<>();
        pmParams.put("startDate", epochSec);
        pmParams.put("endDate", epochSec);
        pmParams.put("startTime", "下午");
        pmParams.put("endTime", "下午");
        pmParams.put("unitMode", "half_day");
        assertEquals(0.5, calc.calcWorkDuration(pmParams).get("duration"));

        Map<String, Object> fullDayParams = new HashMap<>();
        fullDayParams.put("startDate", epochSec);
        fullDayParams.put("endDate", epochSec);
        fullDayParams.put("startTime", "上午");
        fullDayParams.put("endTime", "下午");
        fullDayParams.put("unitMode", "half_day");
        assertEquals(1.0, calc.calcWorkDuration(fullDayParams).get("duration"));
    }
}
