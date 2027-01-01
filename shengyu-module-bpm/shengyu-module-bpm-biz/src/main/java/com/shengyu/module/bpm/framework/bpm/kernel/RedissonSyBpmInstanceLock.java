package com.shengyu.module.bpm.framework.bpm.kernel;

import com.shengyu.framework.bpm.common.exception.BpmException;
import com.shengyu.framework.bpm.kernel.SyBpmInstanceLock;
import com.shengyu.framework.bpm.kernel.support.LocalSyBpmInstanceLock;
import lombok.extern.slf4j.Slf4j;
import org.redisson.api.RLock;
import org.redisson.api.RedissonClient;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.stereotype.Component;

import java.util.concurrent.TimeUnit;
import java.util.function.Supplier;

/**
 * 基于 Redisson 的 SyBpm 集群实例级互斥锁实现（无 Redis 时自动降级本地分段锁）。
 *
 * <p>解决多节点集群部署下同一流程实例内并行分支不同任务同时审批汇合的并发竞争问题。</p>
 *
 * @author 圣钰科技
 */
@Slf4j
@Component
public class RedissonSyBpmInstanceLock implements SyBpmInstanceLock {

    private static final String LOCK_KEY_PREFIX = "bpm:instance:exec:";
    private static final long WAIT_SECONDS = 10L;
    private static final long LEASE_SECONDS = 30L;

    @Autowired(required = false)
    private RedissonClient redissonClient;

    private final LocalSyBpmInstanceLock localFallback = new LocalSyBpmInstanceLock();

    @Override
    public <T> T executeWithLock(Long instanceId, Supplier<T> action) {
        if (instanceId == null) {
            return action.get();
        }
        if (redissonClient == null) {
            return localFallback.executeWithLock(instanceId, action);
        }
        RLock lock = redissonClient.getLock(LOCK_KEY_PREFIX + instanceId);
        boolean acquired = false;
        try {
            acquired = lock.tryLock(WAIT_SECONDS, LEASE_SECONDS, TimeUnit.SECONDS);
        } catch (InterruptedException e) {
            Thread.currentThread().interrupt();
            throw new BpmException("流程实例锁获取被中断，请稍后重试");
        } catch (Exception e) {
            log.warn("[RedissonSyBpmInstanceLock] Redis 不可用，降级本地实例锁 instanceId={}", instanceId, e);
            return localFallback.executeWithLock(instanceId, action);
        }
        if (!acquired) {
            throw new BpmException("当前流程正在处理中，请勿并发操作");
        }
        try {
            return action.get();
        } finally {
            try {
                if (lock.isHeldByCurrentThread()) {
                    lock.unlock();
                }
            } catch (Exception e) {
                log.warn("[RedissonSyBpmInstanceLock] 释放实例锁异常 instanceId={}", instanceId, e);
            }
        }
    }
}
