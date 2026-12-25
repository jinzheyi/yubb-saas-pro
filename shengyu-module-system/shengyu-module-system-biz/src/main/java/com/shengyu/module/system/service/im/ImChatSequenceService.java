package com.shengyu.module.system.service.im;

import com.shengyu.module.system.dal.dataobject.im.ImChatDO;
import com.shengyu.module.system.dal.mysql.im.ImChatMapper;
import lombok.extern.slf4j.Slf4j;
import org.springframework.data.redis.core.StringRedisTemplate;
import org.springframework.data.redis.core.script.DefaultRedisScript;
import org.springframework.stereotype.Service;

import jakarta.annotation.Resource;
import java.util.Collections;
import java.util.concurrent.ConcurrentHashMap;
import java.util.concurrent.TimeUnit;

/**
 * 基于 Redis 原子 INCR 的会话 Sequence 分配器
 * 消除高并发下 MySQL `im_chat` 行锁争抢，同时支持冷启动从 DB 恢复水位。
 */
@Service
@Slf4j
public class ImChatSequenceService {

    private static final String SEQ_KEY_PREFIX = "im:chat:seq:";
    private static final long SEQ_TTL_DAYS = 7L;

    private static final DefaultRedisScript<Long> INCR_IF_EXISTS_SCRIPT = new DefaultRedisScript<>(
            "if redis.call('exists', KEYS[1]) == 1 then " +
            "  local v = redis.call('incr', KEYS[1]); " +
            "  redis.call('expire', KEYS[1], tonumber(ARGV[1])); " +
            "  return v; " +
            "else return -1; end",
            Long.class
    );

    @Resource
    private StringRedisTemplate stringRedisTemplate;

    @Resource
    private ImChatMapper chatMapper;

    private final ConcurrentHashMap<Long, Object> initLocks = new ConcurrentHashMap<>();

    /**
     * 分配会话内单调递增 sequence（优先 Redis O(1) 无锁，冷启动自动回源 DB）
     */
    public Long nextSequence(Long chatId) {
        if (chatId == null || chatId <= 0) {
            return 1L;
        }
        String key = SEQ_KEY_PREFIX + chatId;
        String ttlSeconds = String.valueOf(TimeUnit.DAYS.toSeconds(SEQ_TTL_DAYS));
        try {
            Long seq = stringRedisTemplate.execute(INCR_IF_EXISTS_SCRIPT, Collections.singletonList(key), ttlSeconds);
            if (seq != null && seq > 0) {
                return seq;
            }
            // 冷启动或缓存过期：按 chatId 局部加锁从 DB 恢复基准水位
            Object lock = initLocks.computeIfAbsent(chatId, k -> new Object());
            synchronized (lock) {
                try {
                    seq = stringRedisTemplate.execute(INCR_IF_EXISTS_SCRIPT, Collections.singletonList(key), ttlSeconds);
                    if (seq != null && seq > 0) {
                        return seq;
                    }
                    ImChatDO chat = chatMapper.selectById(chatId);
                    long baseSeq = (chat != null && chat.getLastSequence() != null) ? chat.getLastSequence() : 0L;
                    stringRedisTemplate.opsForValue().setIfAbsent(key, String.valueOf(baseSeq), SEQ_TTL_DAYS, TimeUnit.DAYS);
                    Long next = stringRedisTemplate.opsForValue().increment(key);
                    return next != null ? next : baseSeq + 1L;
                } finally {
                    initLocks.remove(chatId, lock);
                }
            }
        } catch (Exception e) {
            log.warn("[ImChatSequence] Redis sequence failed, fallback to DB, chatId={}", chatId, e);
            return chatMapper.nextSequence(chatId);
        }
    }
}
