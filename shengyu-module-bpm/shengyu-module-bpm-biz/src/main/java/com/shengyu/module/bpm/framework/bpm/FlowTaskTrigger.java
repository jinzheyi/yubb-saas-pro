package com.shengyu.module.bpm.framework.bpm;

import cn.hutool.core.text.CharSequenceUtil;
import cn.hutool.http.HttpUtil;
import com.shengyu.framework.common.util.json.JsonUtils;
import com.shengyu.framework.bpm.core.TaskTrigger;
import com.shengyu.framework.bpm.core.core.Execution;
import com.shengyu.framework.bpm.core.core.FlowBusinessTriggerArgs;
import com.shengyu.framework.bpm.common.core.FlowTriggerArgs;
import com.shengyu.framework.bpm.core.entity.BpmTask;
import com.shengyu.framework.bpm.core.exception.ApiException;
import com.shengyu.framework.bpm.core.model.NodeModel;
import java.util.Map;
import java.util.concurrent.CompletableFuture;
import java.util.concurrent.ConcurrentHashMap;
import java.util.concurrent.locks.ReentrantLock;
import java.util.function.Function;
import lombok.extern.slf4j.Slf4j;
import org.springframework.stereotype.Component;

/**
 * 朱述勇：改动如下
 * 触发
 * 这里做了处理，传参的时、如果想要跟业务系统交互，则传参的格式如
 *  {
 *   "url": "http://127.0.0.1:8080/flow/api/flow/trigger",      //这里是业务系统的免检权接口地址
 *   "args": {}           //业务参数
 *  }
 *  触发器执行完成后，会调用业务系统的接口，参数为业务参
 */
@Slf4j
@Component
public class FlowTaskTrigger implements TaskTrigger {
    private final Map<Long, ReentrantLock> taskLocks = new ConcurrentHashMap<>();

    @Override
    public boolean execute(NodeModel nodeModel, Execution execution, Function<Execution, Boolean> finish) {
        // 定时触发器，避免定时任务重复执行设置临时状态execution.setSaveAsDraft(true); 执行 finish.apply(execution); 回调完成
        // 再去执行异步逻辑，调flowlongEngine.executeFinishTrigger 执行完成触发器任务
        String args = (String) nodeModel.getExtendConfig().get("args");
        log.info("执行了FlowTaskTrigger触发args = {}",  args);
        CompletableFuture.runAsync(() -> asyncExec(execution, finish, args));
        log.info("FlowTaskTrigger = {}", nodeModel.getNodeName());
        return true;
    }

    public void asyncExec(Execution execution, Function<Execution, Boolean> finish, String args) {
        BpmTask flwTask = execution.getBpmTask();
        // 加锁避免定时触发多次执行，分布式情况使用分布式锁
        ReentrantLock lock = taskLocks.computeIfAbsent(flwTask.getId(), k -> new ReentrantLock());
        if (lock.tryLock()) {
            try {
                lock.lock();
                if (CharSequenceUtil.isNotBlank(args)) {
                    FlowTriggerArgs flowTriggerArgs = JsonUtils.parseObject(args, FlowTriggerArgs.class);
                    if (flowTriggerArgs != null && CharSequenceUtil.isNotBlank(flowTriggerArgs.getUrl())) {
                        log.info("FlowTaskTrigger业务参数 = {}",  flowTriggerArgs);
                        FlowBusinessTriggerArgs flowBusinessTriggerArgs = new FlowBusinessTriggerArgs();
                        flowBusinessTriggerArgs.setFlowTriggerArgs(flowTriggerArgs);
                        flowBusinessTriggerArgs.setFlwInstance(execution.getBpmInstance());
                        flowBusinessTriggerArgs.setFlwTask(execution.getBpmTask());
                        HttpUtil.post(flowTriggerArgs.getUrl(), JsonUtils.toJsonString(flowBusinessTriggerArgs));
                    }
                }
            } catch (Exception e) {
                log.error("FlowTaskTrigger异常",  e);
                throw new ApiException(e);
            } finally {
                log.info("进入异步调用完成触发器完成函数");
                finish.apply(execution);
                lock.unlock();
            }
        }
    }
}

