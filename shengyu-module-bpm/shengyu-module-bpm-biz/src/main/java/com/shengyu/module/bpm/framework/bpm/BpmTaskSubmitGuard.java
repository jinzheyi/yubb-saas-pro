package com.shengyu.module.bpm.framework.bpm;

import com.shengyu.framework.common.exception.ServiceException;
import lombok.extern.slf4j.Slf4j;
import org.redisson.api.RLock;
import org.redisson.api.RedissonClient;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.stereotype.Component;
import org.springframework.transaction.support.TransactionSynchronization;
import org.springframework.transaction.support.TransactionSynchronizationManager;

import java.util.Map;
import java.util.concurrent.ConcurrentHashMap;
import java.util.concurrent.TimeUnit;
import java.util.concurrent.locks.ReentrantLock;

/**
 * 审批任务提交并发防护：
 * 同一任务（同意/驳回/拒绝/转交/加签/跳转）在同一时刻只允许一个提交进入，
 * 优先使用 Redisson 分布式锁支持多节点集群部署，无 Redis 时自动降级为本地 ReentrantLock。
 * 锁在事务完成后释放，避免并发重复提交导致流程被二次推进。
 */
@Slf4j
@Component
public class BpmTaskSubmitGuard {

    private static final String LOCK_KEY_PREFIX = "bpm:task:submit:";
    private static final long LOCK_LEASE_SECONDS = 30L;

    @Autowired(required = false)
    private RedissonClient redissonClient;

    private final Map<Long, ReentrantLock> locks = new ConcurrentHashMap<>();
    private final Map<Long, RLock> distributedLocks = new ConcurrentHashMap<>();

    public void acquire(Long taskId) {
        if (taskId == null) {
            return;
        }
        if (redissonClient != null) {
            RLock rLock = redissonClient.getLock(LOCK_KEY_PREFIX + taskId);
            boolean locked;
            try {
                locked = rLock.tryLock(0, LOCK_LEASE_SECONDS, TimeUnit.SECONDS);
            } catch (InterruptedException e) {
                Thread.currentThread().interrupt();
                throw new ServiceException(400, "获取任务提交锁被中断，请重试");
            }
            if (!locked) {
                throw new ServiceException(400, "该任务正在处理中，请勿重复提交");
            }
            distributedLocks.put(taskId, rLock);
            if (TransactionSynchronizationManager.isSynchronizationActive()) {
                TransactionSynchronizationManager.registerSynchronization(new TransactionSynchronization() {
                    @Override
                    public void afterCompletion(int status) {
                        releaseDistributed(taskId, rLock);
                    }
                });
            }
            return;
        }
        ReentrantLock lock = locks.computeIfAbsent(taskId, k -> new ReentrantLock());
        if (!lock.tryLock()) {
            throw new ServiceException(400, "该任务正在处理中，请勿重复提交");
        }
        if (TransactionSynchronizationManager.isSynchronizationActive()) {
            TransactionSynchronizationManager.registerSynchronization(new TransactionSynchronization() {
                @Override
                public void afterCompletion(int status) {
                    release(taskId, lock);
                }
            });
        }
    }

    /**
     * 非事务场景下在 finally 中释放锁；若存在活跃事务同步，则交由 afterCompletion 释放。
     */
    public void releaseIfNoTransaction(Long taskId) {
        if (taskId == null || TransactionSynchronizationManager.isSynchronizationActive()) {
            return;
        }
        RLock rLock = distributedLocks.get(taskId);
        if (rLock != null) {
            releaseDistributed(taskId, rLock);
            return;
        }
        ReentrantLock lock = locks.get(taskId);
        if (lock != null) {
            release(taskId, lock);
        }
    }

    private void releaseDistributed(Long taskId, RLock rLock) {
        try {
            if (rLock.isHeldByCurrentThread()) {
                rLock.unlock();
            }
        } catch (Exception e) {
            log.warn("[BpmTaskSubmitGuard] 释放分布式锁异常, taskId={}", taskId, e);
        } finally {
            distributedLocks.remove(taskId, rLock);
        }
    }

    private void release(Long taskId, ReentrantLock lock) {
        if (lock.isHeldByCurrentThread()) {
            lock.unlock();
            if (!lock.isLocked() && !lock.hasQueuedThreads()) {
                locks.remove(taskId, lock);
            }
        }
    }
}
