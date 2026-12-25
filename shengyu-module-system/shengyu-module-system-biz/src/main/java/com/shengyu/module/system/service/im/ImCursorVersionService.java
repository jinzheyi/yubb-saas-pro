package com.shengyu.module.system.service.im;

import com.shengyu.framework.tenant.core.context.TenantContextHolder;
import com.shengyu.module.system.dal.dataobject.im.ImUserCursorDO;
import com.shengyu.module.system.dal.mysql.im.ImUserCursorMapper;
import lombok.extern.slf4j.Slf4j;
import org.springframework.data.redis.core.RedisCallback;
import org.springframework.data.redis.core.StringRedisTemplate;
import org.springframework.data.redis.core.script.DefaultRedisScript;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import jakarta.annotation.Resource;
import java.nio.charset.StandardCharsets;
import java.util.ArrayList;
import java.util.Collections;
import java.util.HashMap;
import java.util.List;
import java.util.Map;
import java.util.concurrent.ConcurrentHashMap;
import java.util.concurrent.TimeUnit;
import java.util.stream.Collectors;

/**
 * 用户级增量同步游标服务
 * 优先使用 Redis 原子 INCR 消除 im_user_cursor 行锁竞争，冷启动自动从 DB 恢复水位。
 */
@Service
@Slf4j
public class ImCursorVersionService {

    private static final String CURSOR_KEY_PREFIX = "im:user:cursor:";
    private static final long CURSOR_TTL_DAYS = 7L;

    private static final DefaultRedisScript<Long> INCR_IF_EXISTS_SCRIPT = new DefaultRedisScript<>(
            "if redis.call('exists', KEYS[1]) == 1 then " +
            "  local v = redis.call('incr', KEYS[1]); " +
            "  redis.call('expire', KEYS[1], tonumber(ARGV[1])); " +
            "  return v; " +
            "else return -1; end",
            Long.class
    );

    @Resource
    private ImUserCursorMapper userCursorMapper;

    @Resource
    private StringRedisTemplate stringRedisTemplate;

    private final ConcurrentHashMap<String, Object> initLocks = new ConcurrentHashMap<>();

    public Long allocateNextCursorVersion(Long userId) {
        if (userId == null || userId <= 0) {
            return 0L;
        }
        Long tenantId = TenantContextHolder.getTenantId();
        if (tenantId == null) {
            tenantId = 0L;
        }
        return allocateNextCursorVersion(tenantId, userId);
    }

    public Long allocateNextCursorVersion(Long tenantId, Long userId) {
        if (userId == null || userId <= 0) {
            return 0L;
        }
        long tId = tenantId != null ? tenantId : 0L;
        String key = CURSOR_KEY_PREFIX + tId + ":" + userId;
        String ttlSeconds = String.valueOf(TimeUnit.DAYS.toSeconds(CURSOR_TTL_DAYS));
        try {
            Long val = stringRedisTemplate.execute(INCR_IF_EXISTS_SCRIPT, Collections.singletonList(key), ttlSeconds);
            if (val != null && val > 0) {
                return val;
            }
            Object lock = initLocks.computeIfAbsent(key, k -> new Object());
            synchronized (lock) {
                try {
                    val = stringRedisTemplate.execute(INCR_IF_EXISTS_SCRIPT, Collections.singletonList(key), ttlSeconds);
                    if (val != null && val > 0) {
                        return val;
                    }
                    long base = 0L;
                    List<ImUserCursorDO> list = userCursorMapper.selectListByUserIds(tId, Collections.singletonList(userId));
                    if (list != null && !list.isEmpty() && list.get(0).getNextCursorVersion() != null) {
                        base = list.get(0).getNextCursorVersion();
                    }
                    stringRedisTemplate.opsForValue().setIfAbsent(key, String.valueOf(base), CURSOR_TTL_DAYS, TimeUnit.DAYS);
                    Long next = stringRedisTemplate.opsForValue().increment(key);
                    return next != null ? next : base + 1L;
                } finally {
                    initLocks.remove(key, lock);
                }
            }
        } catch (Exception e) {
            log.warn("[ImCursorVersion] Redis cursor failed, fallback to DB, userId={}", userId, e);
            return allocateFromDb(tId, userId);
        }
    }

    @Transactional(rollbackFor = Exception.class)
    protected Long allocateFromDb(long tId, Long userId) {
        userCursorMapper.insertIgnore(tId, userId);
        ImUserCursorDO cursor = userCursorMapper.selectForUpdate(tId, userId);
        long next = 1L;
        if (cursor != null && cursor.getNextCursorVersion() != null) {
            next = cursor.getNextCursorVersion() + 1L;
        }
        userCursorMapper.updateNext(tId, userId, next);
        return next;
    }

    public Map<Long, Long> allocateNextCursorVersions(Long tenantId, List<Long> userIds) {
        if (userIds == null || userIds.isEmpty()) {
            return Collections.emptyMap();
        }
        long tId = tenantId != null ? tenantId : 0L;
        List<Long> validUserIds = userIds.stream()
                .filter(uid -> uid != null && uid > 0)
                .distinct()
                .collect(Collectors.toList());
        if (validUserIds.isEmpty()) {
            return Collections.emptyMap();
        }

        try {
            long ttlSeconds = TimeUnit.DAYS.toSeconds(CURSOR_TTL_DAYS);
            List<Object> pipeRes = stringRedisTemplate.executePipelined((RedisCallback<Object>) connection -> {
                for (Long uid : validUserIds) {
                    byte[] k = (CURSOR_KEY_PREFIX + tId + ":" + uid).getBytes(StandardCharsets.UTF_8);
                    connection.stringCommands().incr(k);
                    connection.keyCommands().expire(k, ttlSeconds);
                }
                return null;
            });

            Map<Long, Long> result = new HashMap<>((int) (validUserIds.size() / 0.75f) + 1);
            List<Long> coldUserIds = new ArrayList<>();
            for (int i = 0; i < validUserIds.size(); i++) {
                Long uid = validUserIds.get(i);
                Object raw = i * 2 < pipeRes.size() ? pipeRes.get(i * 2) : null;
                long val = raw instanceof Number ? ((Number) raw).longValue() : 0L;
                if (val <= 1L) {
                    // 可能是首次创建（INCR 返回 1），需与 DB 基准对齐一次
                    coldUserIds.add(uid);
                } else {
                    result.put(uid, val);
                }
            }
            if (!coldUserIds.isEmpty()) {
                List<ImUserCursorDO> dbList = userCursorMapper.selectListByUserIds(tId, coldUserIds);
                Map<Long, Long> dbMap = new HashMap<>();
                if (dbList != null) {
                    for (ImUserCursorDO item : dbList) {
                        if (item != null && item.getUserId() != null && item.getNextCursorVersion() != null) {
                            dbMap.put(item.getUserId(), item.getNextCursorVersion());
                        }
                    }
                }
                for (Long uid : coldUserIds) {
                    long dbVal = dbMap.getOrDefault(uid, 0L);
                    if (dbVal > 0L) {
                        String key = CURSOR_KEY_PREFIX + tId + ":" + uid;
                        Long bumped = stringRedisTemplate.opsForValue().increment(key, dbVal);
                        result.put(uid, bumped != null ? bumped : dbVal + 1L);
                    } else {
                        result.put(uid, 1L);
                    }
                }
            }
            return result;
        } catch (Exception e) {
            log.warn("[ImCursorVersion] Redis batch cursor failed, fallback to DB, tenantId={}", tId, e);
            return allocateBatchFromDb(tId, validUserIds);
        }
    }

    @Transactional(rollbackFor = Exception.class)
    protected Map<Long, Long> allocateBatchFromDb(long tId, List<Long> validUserIds) {
        userCursorMapper.insertIgnoreBatch(tId, validUserIds);
        userCursorMapper.incrementNextBatch(tId, validUserIds);

        List<ImUserCursorDO> list = userCursorMapper.selectListByUserIds(tId, validUserIds);
        if (list == null || list.isEmpty()) {
            return Collections.emptyMap();
        }
        Map<Long, Long> result = new HashMap<>((int) (list.size() / 0.75f) + 1);
        for (ImUserCursorDO item : list) {
            if (item == null || item.getUserId() == null) {
                continue;
            }
            result.put(item.getUserId(), item.getNextCursorVersion() != null ? item.getNextCursorVersion() : 0L);
        }
        return result;
    }

    public Map<Long, Long> allocateNextCursorVersions(List<Long> userIds) {
        Long tenantId = TenantContextHolder.getTenantId();
        if (tenantId == null) {
            tenantId = 0L;
        }
        return allocateNextCursorVersions(tenantId, userIds);
    }
}
