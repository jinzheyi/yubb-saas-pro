package com.shengyu.module.bpm.framework.bpm.trigger;

import cn.hutool.core.util.StrUtil;
import com.shengyu.framework.bpm.core.WorkCalendarService;
import com.shengyu.framework.bpm.core.hook.BpmAction;
import lombok.extern.slf4j.Slf4j;
import org.springframework.stereotype.Component;

import jakarta.annotation.Resource;
import java.math.BigDecimal;
import java.math.RoundingMode;
import java.time.LocalDate;
import java.time.LocalTime;
import java.time.format.DateTimeFormatter;
import java.util.HashMap;
import java.util.Map;

/**
 * 通用工作日历工时/天数计算服务（供请假、加班、出差、外勤等任意考勤表单通过 @BpmAction 调用）
 */
@Slf4j
@Component("bpmWorkDurationCalculator")
public class BpmWorkDurationCalculator {

    @Resource
    private WorkCalendarService workCalendarService;

    private static final DateTimeFormatter TIME_FMT_SHORT = DateTimeFormatter.ofPattern("HH:mm");
    private static final DateTimeFormatter TIME_FMT_FULL = DateTimeFormatter.ofPattern("HH:mm:ss");

    @BpmAction(
            code = "bpm_calc_work_duration",
            name = "通用工作日历工时/天数计算",
            description = "结合租户工作日历自动排除周末与法定节假日、扣除午休时段，计算有效小时数或半天/整天数",
            inputParams = {
                    "startDate:开始日期(YYYY-MM-DD):formField:startDate",
                    "startTime:开始时间(HH:mm或AM/PM):formField:startTime",
                    "endDate:结束日期(YYYY-MM-DD):formField:endDate",
                    "endTime:结束时间(HH:mm或AM/PM):formField:endTime",
                    "unitMode:计算模式(hour/half_day/day):fixed:hour",
                    "workStart:上班时间:fixed:09:00",
                    "workEnd:下班时间:fixed:17:30",
                    "lunchStart:午休开始:fixed:12:00",
                    "lunchEnd:午休结束:fixed:13:30"
            },
            outputParams = {"duration:有效时长(小时或天)", "workDays:有效工作日天数"}
    )
    public Map<String, Object> calcWorkDuration(Map<String, Object> params) {
        Map<String, Object> res = new HashMap<>(4);
        LocalDate startDate = parseDate(params != null ? params.get("startDate") : null);
        LocalDate endDate = parseDate(params != null ? params.get("endDate") : null);
        if (startDate == null || endDate == null || endDate.isBefore(startDate)) {
            res.put("duration", 0);
            res.put("workDays", 0);
            return res;
        }
        String unitMode = StrUtil.blankToDefault(str(params.get("unitMode")), "hour");
        String startTimeStr = str(params.get("startTime"));
        String endTimeStr = str(params.get("endTime"));

        int totalNaturalDays = 0;
        int actualWorkDays = 0;
        for (LocalDate cursor = startDate; !cursor.isAfter(endDate); cursor = cursor.plusDays(1)) {
            totalNaturalDays++;
            if (isWorkday(cursor)) {
                actualWorkDays++;
            }
        }
        int skippedNonWorkDays = Math.max(0, totalNaturalDays - actualWorkDays);
        res.put("totalNaturalDays", totalNaturalDays);
        res.put("skippedNonWorkDays", skippedNonWorkDays);
        res.put("calendarSummary", skippedNonWorkDays > 0
                ? String.format("共 %d 个自然日，工作日 %d 天（已按工作日历排除非工作日 %d 天）", totalNaturalDays, actualWorkDays, skippedNonWorkDays)
                : String.format("共 %d 个工作日", actualWorkDays));

        if ("half_day".equalsIgnoreCase(unitMode)) {
            double totalDays = calcHalfDays(startDate, startTimeStr, endDate, endTimeStr);
            res.put("duration", BigDecimal.valueOf(totalDays).setScale(1, RoundingMode.HALF_UP).doubleValue());
            res.put("workDays", res.get("duration"));
            return res;
        }
        if ("day".equalsIgnoreCase(unitMode)) {
            res.put("duration", actualWorkDays);
            res.put("workDays", actualWorkDays);
            return res;
        }

        LocalTime workStart = parseTimeOrDefault(params.get("workStart"), LocalTime.of(9, 0));
        LocalTime workEnd = parseTimeOrDefault(params.get("workEnd"), LocalTime.of(17, 30));
        LocalTime lunchStart = parseTimeOrDefault(params.get("lunchStart"), LocalTime.of(12, 0));
        LocalTime lunchEnd = parseTimeOrDefault(params.get("lunchEnd"), LocalTime.of(13, 30));

        LocalTime reqStart = parseTimeOrDefault(startTimeStr, workStart);
        LocalTime reqEnd = parseTimeOrDefault(endTimeStr, workEnd);

        long totalMinutes = 0;
        int workDays = 0;
        for (LocalDate cursor = startDate; !cursor.isAfter(endDate); cursor = cursor.plusDays(1)) {
            if (!isWorkday(cursor)) {
                continue;
            }
            workDays++;
            LocalTime dayStart = cursor.equals(startDate) ? maxTime(reqStart, workStart) : workStart;
            LocalTime dayEnd = cursor.equals(endDate) ? minTime(reqEnd, workEnd) : workEnd;
            if (!dayEnd.isAfter(dayStart)) {
                continue;
            }
            long minutes = java.time.Duration.between(dayStart, dayEnd).toMinutes();
            // 扣除与午休的重叠分钟数
            LocalTime overlapStart = maxTime(dayStart, lunchStart);
            LocalTime overlapEnd = minTime(dayEnd, lunchEnd);
            if (overlapEnd.isAfter(overlapStart)) {
                minutes -= java.time.Duration.between(overlapStart, overlapEnd).toMinutes();
            }
            totalMinutes += Math.max(0, minutes);
        }

        double hours = BigDecimal.valueOf(totalMinutes / 60.0).setScale(1, RoundingMode.HALF_UP).doubleValue();
        res.put("duration", hours);
        res.put("workDays", workDays);
        return res;
    }

    private double calcHalfDays(LocalDate startDate, String startHalf, LocalDate endDate, String endHalf) {
        boolean startPm = "PM".equalsIgnoreCase(startHalf) || "下午".equals(startHalf);
        boolean endAm = "AM".equalsIgnoreCase(endHalf) || "上午".equals(endHalf);
        if (startDate.equals(endDate)) {
            if (!isWorkday(startDate)) {
                return 0.0;
            }
            if ((startPm && endAm)) {
                return 0.0;
            }
            return (startPm || endAm) ? 0.5 : 1.0;
        }
        double total = 0.0;
        for (LocalDate cursor = startDate; !cursor.isAfter(endDate); cursor = cursor.plusDays(1)) {
            if (!isWorkday(cursor)) {
                continue;
            }
            if (cursor.equals(startDate)) {
                total += startPm ? 0.5 : 1.0;
            } else if (cursor.equals(endDate)) {
                total += endAm ? 0.5 : 1.0;
            } else {
                total += 1.0;
            }
        }
        return total;
    }

    private int countWorkDays(LocalDate startDate, LocalDate endDate) {
        int count = 0;
        for (LocalDate cursor = startDate; !cursor.isAfter(endDate); cursor = cursor.plusDays(1)) {
            if (isWorkday(cursor)) {
                count++;
            }
        }
        return count;
    }

    private boolean isWorkday(LocalDate date) {
        if (workCalendarService != null) {
            return workCalendarService.isWorkday(date);
        }
        int dow = date.getDayOfWeek().getValue();
        return dow >= 1 && dow <= 5;
    }

    private LocalDate parseDate(Object val) {
        if (val == null) return null;
        if (val instanceof Number) {
            long ts = ((Number) val).longValue();
            return epochToLocalDate(ts);
        }
        String s = str(val);
        if (StrUtil.isBlank(s)) return null;
        try {
            if (s.matches("^-?\\d+$")) {
                return epochToLocalDate(Long.parseLong(s));
            }
            String normalized = s.replace('/', '-');
            if (normalized.length() >= 10) {
                return LocalDate.parse(normalized.substring(0, 10));
            }
            return LocalDate.parse(normalized);
        } catch (Exception e) {
            return null;
        }
    }

    private LocalDate epochToLocalDate(long ts) {
        if (ts <= 0) return null;
        java.time.Instant instant = ts >= 1_000_000_000_000L
                ? java.time.Instant.ofEpochMilli(ts)
                : java.time.Instant.ofEpochSecond(ts);
        return instant.atZone(java.time.ZoneId.systemDefault()).toLocalDate();
    }

    private LocalTime parseTimeOrDefault(Object val, LocalTime def) {
        String s = str(val);
        if (StrUtil.isBlank(s)) return def;
        try {
            if (s.length() == 5) {
                return LocalTime.parse(s, TIME_FMT_SHORT);
            }
            if (s.length() >= 8) {
                return LocalTime.parse(s.substring(0, 8), TIME_FMT_FULL);
            }
            return LocalTime.parse(s);
        } catch (Exception e) {
            return def;
        }
    }

    private LocalTime maxTime(LocalTime a, LocalTime b) {
        return a.isAfter(b) ? a : b;
    }

    private LocalTime minTime(LocalTime a, LocalTime b) {
        return a.isBefore(b) ? a : b;
    }

    private String str(Object v) {
        return v != null ? String.valueOf(v).trim() : null;
    }
}
