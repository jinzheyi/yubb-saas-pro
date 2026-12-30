package com.shengyu.module.bpm.service.support;

import com.shengyu.framework.bpm.common.util.BpmAssert;
import com.shengyu.framework.bpm.kernel.SyBpmStateMachine;
import org.springframework.stereotype.Component;

/**
 * 流程实例控制守卫组件（单一职责）。
 *
 * <p>集中封装实例挂起/恢复/撤销/催办/提前放行等控制操作的前置状态校验，
 * 统一委托给 {@code shengyu-core} 闭源内核的 {@link SyBpmStateMachine}。</p>
 *
 * @author 圣钰科技
 */
@Component
public class BpmInstanceControlSupport {

    /**
     * 校验实例是否允许从源状态转移到目标状态。
     */
    public void assertTransition(Integer fromCode, Integer toCode, Long instanceId) {
        SyBpmStateMachine.InstanceLifecycleState from =
                SyBpmStateMachine.InstanceLifecycleState.fromCode(fromCode);
        SyBpmStateMachine.InstanceLifecycleState to =
                SyBpmStateMachine.InstanceLifecycleState.fromCode(toCode);
        SyBpmStateMachine.assertInstanceTransition(from, to, instanceId);
    }

    /**
     * 校验发起人或管理员权限（用于延迟节点提前放行等高敏控制操作）。
     */
    public void assertCreatorOrAdmin(boolean isAdmin, boolean isCreator, String actionName) {
        BpmAssert.isTrue(!(isAdmin || isCreator), "仅流程发起人或管理员可执行" + actionName);
    }

    /**
     * 判断实例当前是否处于活跃可办理状态（非终态、非挂起）。
     */
    public boolean isActionable(Integer instanceStateCode) {
        SyBpmStateMachine.InstanceLifecycleState state =
                SyBpmStateMachine.InstanceLifecycleState.fromCode(instanceStateCode);
        return SyBpmStateMachine.isInstanceActionable(state);
    }
}
