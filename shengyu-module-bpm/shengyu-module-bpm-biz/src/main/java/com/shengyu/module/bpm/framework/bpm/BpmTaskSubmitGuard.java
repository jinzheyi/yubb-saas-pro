package com.shengyu.module.bpm.framework.bpm;

import com.shengyu.framework.common.exception.ServiceException;
import lombok.extern.slf4j.Slf4j;
import org.springframework.stereotype.Component;
import org.springframework.transaction.support.TransactionSynchronization;
import org.springframework.transaction.support.TransactionSynchronizationManager;

import java.util.Map;
import java.util.concurrent.ConcurrentHashMap;
import java.util.concurrent.locks.ReentrantLock;

/**
 * 审批任务提交并发防护：
 * 同一任务（同意/驳回/拒绝/转交/加签/跳转）在同一时刻只允许一个提交进入，
 * 锁在事务完成后释放，避免并发重复提交导致流程被二次推进。
 */
@Slf4j
@Component
public class BpmTaskSubmitGuard {

    private final Map<Long, ReentrantLock> locks = new ConcurrentHashMap<>();

    public void acquire(Long taskId) {
        if (taskId == null) {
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
        } else {
            release(taskId, lock);
        }
    }

    private void release(Long taskId, ReentrantLock lock) {
        try {
            if (lock.isHeldByCurrentThread()) {
                lock.unlock();
            }
        } finally {
            locks.remove(taskId, lock);
        }
    }
}
