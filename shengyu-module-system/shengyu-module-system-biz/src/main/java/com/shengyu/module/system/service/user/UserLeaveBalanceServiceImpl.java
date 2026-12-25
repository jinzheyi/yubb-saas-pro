package com.shengyu.module.system.service.user;

import com.shengyu.framework.common.exception.ServiceException;
import com.shengyu.module.system.api.user.dto.UserLeaveBalanceRespDTO;
import com.shengyu.module.system.dal.dataobject.user.UserLeaveBalanceDO;
import com.shengyu.module.system.dal.mysql.user.UserLeaveBalanceMapper;
import lombok.extern.slf4j.Slf4j;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import jakarta.annotation.Resource;
import java.math.BigDecimal;
import java.time.Year;
import java.util.List;
import java.util.stream.Collectors;

@Slf4j
@Service
public class UserLeaveBalanceServiceImpl implements UserLeaveBalanceService {

    @Resource
    private UserLeaveBalanceMapper leaveBalanceMapper;

    @Override
    public UserLeaveBalanceRespDTO getBalance(Long userId, Integer year, String leaveType) {
        int y = year != null ? year : Year.now().getValue();
        UserLeaveBalanceDO record = leaveBalanceMapper.selectOneByUserYearType(userId, y, leaveType);
        if (record == null) {
            UserLeaveBalanceRespDTO empty = new UserLeaveBalanceRespDTO();
            empty.setUserId(userId);
            empty.setLeaveYear(y);
            empty.setLeaveType(leaveType);
            empty.setTotalDays(BigDecimal.ZERO);
            empty.setUsedDays(BigDecimal.ZERO);
            empty.setFrozenDays(BigDecimal.ZERO);
            empty.setAvailableDays(BigDecimal.ZERO);
            return empty;
        }
        return toDTO(record);
    }

    @Override
    public List<UserLeaveBalanceRespDTO> listUserBalances(Long userId, Integer year) {
        int y = year != null ? year : Year.now().getValue();
        return leaveBalanceMapper.selectListByUserYear(userId, y).stream()
                .map(this::toDTO)
                .collect(Collectors.toList());
    }

    @Override
    @Transactional(rollbackFor = Exception.class)
    public void freezeDays(Long userId, Integer year, String leaveType, BigDecimal days) {
        if (userId == null || days == null || days.compareTo(BigDecimal.ZERO) <= 0) {
            return;
        }
        int y = year != null ? year : Year.now().getValue();
        UserLeaveBalanceDO record = leaveBalanceMapper.selectOneByUserYearType(userId, y, leaveType);
        if (record == null) {
            throw new ServiceException(400, "未初始化用户假期余额：" + leaveType);
        }
        BigDecimal available = safe(record.getTotalDays()).subtract(safe(record.getUsedDays())).subtract(safe(record.getFrozenDays()));
        if (available.compareTo(days) < 0) {
            throw new ServiceException(400, "可用假期余额不足（剩余 " + available + " 天，申请 " + days + " 天）");
        }
        record.setFrozenDays(safe(record.getFrozenDays()).add(days));
        leaveBalanceMapper.updateById(record);
        log.info("[LeaveBalance] 冻结假期成功 userId={}, type={}, days={}, frozen={}", userId, leaveType, days, record.getFrozenDays());
    }

    @Override
    @Transactional(rollbackFor = Exception.class)
    public void deductDays(Long userId, Integer year, String leaveType, BigDecimal days) {
        if (userId == null || days == null || days.compareTo(BigDecimal.ZERO) <= 0) {
            return;
        }
        int y = year != null ? year : Year.now().getValue();
        UserLeaveBalanceDO record = leaveBalanceMapper.selectOneByUserYearType(userId, y, leaveType);
        if (record == null) {
            record = new UserLeaveBalanceDO();
            record.setUserId(userId);
            record.setLeaveYear(y);
            record.setLeaveType(leaveType);
            record.setTotalDays(BigDecimal.ZERO);
            record.setUsedDays(days);
            record.setFrozenDays(BigDecimal.ZERO);
            leaveBalanceMapper.insert(record);
            return;
        }
        BigDecimal currentFrozen = safe(record.getFrozenDays());
        BigDecimal unfreezeAmount = currentFrozen.min(days);
        record.setFrozenDays(currentFrozen.subtract(unfreezeAmount));
        record.setUsedDays(safe(record.getUsedDays()).add(days));
        leaveBalanceMapper.updateById(record);
        log.info("[LeaveBalance] 正式扣减假期成功 userId={}, type={}, days={}, used={}, frozen={}",
                userId, leaveType, days, record.getUsedDays(), record.getFrozenDays());
    }

    @Override
    @Transactional(rollbackFor = Exception.class)
    public void unfreezeDays(Long userId, Integer year, String leaveType, BigDecimal days) {
        if (userId == null || days == null || days.compareTo(BigDecimal.ZERO) <= 0) {
            return;
        }
        int y = year != null ? year : Year.now().getValue();
        UserLeaveBalanceDO record = leaveBalanceMapper.selectOneByUserYearType(userId, y, leaveType);
        if (record == null) {
            return;
        }
        BigDecimal currentFrozen = safe(record.getFrozenDays());
        BigDecimal release = currentFrozen.min(days);
        record.setFrozenDays(currentFrozen.subtract(release));
        leaveBalanceMapper.updateById(record);
        log.info("[LeaveBalance] 解冻退还假期成功 userId={}, type={}, release={}, frozen={}",
                userId, leaveType, release, record.getFrozenDays());
    }

    @Override
    @Transactional(rollbackFor = Exception.class)
    public void saveBalance(Long userId, Integer year, String leaveType, BigDecimal totalDays) {
        if (userId == null || leaveType == null || leaveType.trim().isEmpty()) {
            throw new ServiceException(400, "用户ID与假期类型不能为空");
        }
        int y = year != null ? year : Year.now().getValue();
        BigDecimal targetTotal = safe(totalDays).max(BigDecimal.ZERO);
        UserLeaveBalanceDO record = leaveBalanceMapper.selectOneByUserYearType(userId, y, leaveType);
        if (record == null) {
            record = new UserLeaveBalanceDO();
            record.setUserId(userId);
            record.setLeaveYear(y);
            record.setLeaveType(leaveType);
            record.setTotalDays(targetTotal);
            record.setUsedDays(BigDecimal.ZERO);
            record.setFrozenDays(BigDecimal.ZERO);
            leaveBalanceMapper.insert(record);
        } else {
            record.setTotalDays(targetTotal);
            leaveBalanceMapper.updateById(record);
        }
    }

    private UserLeaveBalanceRespDTO toDTO(UserLeaveBalanceDO r) {
        UserLeaveBalanceRespDTO dto = new UserLeaveBalanceRespDTO();
        dto.setId(r.getId());
        dto.setUserId(r.getUserId());
        dto.setLeaveYear(r.getLeaveYear());
        dto.setLeaveType(r.getLeaveType());
        dto.setTotalDays(safe(r.getTotalDays()));
        dto.setUsedDays(safe(r.getUsedDays()));
        dto.setFrozenDays(safe(r.getFrozenDays()));
        dto.setAvailableDays(dto.getTotalDays().subtract(dto.getUsedDays()).subtract(dto.getFrozenDays()));
        return dto;
    }

    private BigDecimal safe(BigDecimal v) {
        return v != null ? v : BigDecimal.ZERO;
    }
}
