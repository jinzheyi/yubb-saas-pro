package com.shengyu.module.infra.framework.job.core;

import com.shengyu.framework.quartz.core.scheduler.SchedulerManager;
import com.shengyu.module.infra.dal.dataobject.job.JobDO;
import com.shengyu.module.infra.enums.job.JobStatusEnum;
import com.shengyu.module.infra.dal.mysql.job.JobMapper;
import lombok.extern.slf4j.Slf4j;
import org.quartz.JobKey;
import org.quartz.Scheduler;
import org.quartz.SchedulerException;
import org.springframework.boot.ApplicationArguments;
import org.springframework.boot.ApplicationRunner;
import org.springframework.stereotype.Component;

import jakarta.annotation.Resource;
import java.util.List;

/**
 * 启动时对账 infra_job 表与 Quartz 调度器。
 *
 * <p>框架只在通过管理端 {@code createJob} 创建任务时注册 Quartz，SQL 种子直接插入
 * infra_job 的记录（基线初始化、升级脚本）不会被调度。本组件在每次启动时补齐：
 * 存在于 infra_job 但不存在于 Quartz 的任务 → 注册；状态为暂停的任务 → 注册后立即暂停。</p>
 *
 * <p>已注册的任务不做任何处理（Quartz 触发器状态以 DB 为权威，避免覆盖管理端手工暂停等状态）。
 * 单个任务注册失败只记录告警，不阻断应用启动。</p>
 *
 * @author shengyu
 */
@Component
@Slf4j
public class JobQuartzSyncRunner implements ApplicationRunner {

    @Resource
    private JobMapper jobMapper;
    @Resource
    private SchedulerManager schedulerManager;
    @Resource
    private Scheduler scheduler;

    @Override
    public void run(ApplicationArguments args) {
        List<JobDO> jobs = jobMapper.selectList();
        int registered = 0;
        int failed = 0;
        for (JobDO job : jobs) {
            JobKey jobKey = JobKey.jobKey(job.getHandlerName());
            try {
                if (scheduler.checkExists(jobKey)) {
                    continue;
                }
                // 与管理端 createJob 对齐：注册到 Quartz
                schedulerManager.addJob(job.getId(), job.getHandlerName(), job.getHandlerParam(),
                        job.getCronExpression(), job.getRetryCount(), job.getRetryInterval());
                registered++;
                // 种子可能直接以暂停状态入库：注册后保持暂停，与管理端语义一致
                if (JobStatusEnum.STOP.getStatus().equals(job.getStatus())) {
                    schedulerManager.pauseJob(job.getHandlerName());
                    log.info("[run][任务({}/{}) 已注册并保持暂停]", job.getId(), job.getHandlerName());
                } else {
                    log.info("[run][任务({}/{}) 已注册，cron={}]", job.getId(), job.getHandlerName(), job.getCronExpression());
                }
            } catch (Exception ex) {
                failed++;
                log.error("[run][任务({}/{}) 注册失败，跳过]", job.getId(), job.getHandlerName(), ex);
            }
        }
        if (registered > 0 || failed > 0) {
            log.info("[run][infra_job 与 Quartz 对账完成：总数 {}，新注册 {}，失败 {}]", jobs.size(), registered, failed);
        }
    }

}
