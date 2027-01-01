package com.shengyu.module.bpm.service.support;

import com.shengyu.module.bpm.framework.bpm.BpmTaskSubmitGuard;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.stereotype.Component;

import java.util.function.Supplier;

/**
 * 审批任务写操作统一执行管道（封装分布式并发提交锁 Acquire / Release）。
 *
 * <p>配合 {@code SyBpm} 内核的 {@code SyBpmStateMachine} 与乐观锁，构成「前端防连点 + 网关幂等 +
 * 分布式提交锁 + DB 状态机」四重并发防护。</p>
 *
 * @author 圣钰科技
 */
@Component
public class BpmTaskCommandPipeline {

    @Autowired(required = false)
    private BpmTaskSubmitGuard taskSubmitGuard;

    /**
     * 在任务提交并发锁保护下执行写操作，异常时自动释放无事务锁。
     */
    public <T> T executeGuarded(Long taskId, Supplier<T> command) {
        acquire(taskId);
        try {
            return command.get();
        } finally {
            releaseIfNoTransaction(taskId);
        }
    }

    public void acquire(Long taskId) {
        if (taskSubmitGuard != null) {
            taskSubmitGuard.acquire(taskId);
        }
    }

    public void releaseIfNoTransaction(Long taskId) {
        if (taskSubmitGuard != null) {
            taskSubmitGuard.releaseIfNoTransaction(taskId);
        }
    }
}
