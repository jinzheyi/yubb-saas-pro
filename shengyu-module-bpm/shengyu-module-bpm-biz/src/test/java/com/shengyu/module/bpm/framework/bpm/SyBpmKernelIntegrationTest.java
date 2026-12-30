package com.shengyu.module.bpm.framework.bpm;

import com.shengyu.framework.bpm.common.enums.InstanceState;
import com.shengyu.framework.bpm.kernel.SyBpmCompletionPolicy;
import com.shengyu.framework.bpm.kernel.SyBpmEngineException;
import com.shengyu.framework.bpm.kernel.SyBpmGatewayRouter;
import com.shengyu.framework.bpm.kernel.SyBpmStateMachine;
import org.junit.jupiter.api.Test;

import java.util.Arrays;
import java.util.HashMap;
import java.util.Map;

import static org.junit.jupiter.api.Assertions.*;

/**
 * Stage 3：验证 SyBpm 自主内核与业务模块枚举/策略契约 1:1 对齐。
 *
 * @author 圣钰科技
 */
class SyBpmKernelIntegrationTest {

    @Test
    void stateMachineCodes_shouldMatchAllDatabaseInstanceStateEnums() {
        for (InstanceState legacy : InstanceState.values()) {
            SyBpmStateMachine.InstanceLifecycleState mapped =
                    SyBpmStateMachine.InstanceLifecycleState.fromCode(legacy.getValue());
            assertNotNull(mapped, "InstanceState." + legacy.name() + "(" + legacy.getValue() + ") 必须在 SyBpmStateMachine 中有 1:1 映射");
        }
    }

    @Test
    void stateMachine_shouldAllowActiveSuspendResumeAndBlockTerminalMutations() {
        SyBpmStateMachine.assertInstanceTransition(
                SyBpmStateMachine.InstanceLifecycleState.fromCode(InstanceState.active.getValue()),
                SyBpmStateMachine.InstanceLifecycleState.fromCode(InstanceState.suspend.getValue()),
                1001L);
        SyBpmStateMachine.assertInstanceTransition(
                SyBpmStateMachine.InstanceLifecycleState.fromCode(InstanceState.suspend.getValue()),
                SyBpmStateMachine.InstanceLifecycleState.fromCode(InstanceState.active.getValue()),
                1001L);
        assertThrows(SyBpmEngineException.class, () ->
                SyBpmStateMachine.assertInstanceTransition(
                        SyBpmStateMachine.InstanceLifecycleState.fromCode(InstanceState.complete.getValue()),
                        SyBpmStateMachine.InstanceLifecycleState.fromCode(InstanceState.suspend.getValue()),
                        1001L));
    }

    @Test
    void voteSignAndRouteGuard_shouldWorkEndToEnd() {
        SyBpmCompletionPolicy.EvaluationResult result = SyBpmCompletionPolicy.evaluate(
                SyBpmCompletionPolicy.ApprovalMode.VOTE_SIGN,
                Arrays.asList(
                        new SyBpmCompletionPolicy.VoteEntry("1", 40, true),
                        new SyBpmCompletionPolicy.VoteEntry("2", 40, true),
                        new SyBpmCompletionPolicy.VoteEntry("3", 40, false)),
                60);
        assertTrue(result.isNodeCompleted());

        Map<String, Object> vars = new HashMap<>();
        for (int i = 0; i < SyBpmGatewayRouter.DEFAULT_MAX_ROUTE_JUMPS; i++) {
            SyBpmGatewayRouter.recordAndGuardRouteJump(vars, "r_loop", SyBpmGatewayRouter.DEFAULT_MAX_ROUTE_JUMPS);
        }
        assertThrows(SyBpmEngineException.class, () ->
                SyBpmGatewayRouter.recordAndGuardRouteJump(vars, "r_loop", SyBpmGatewayRouter.DEFAULT_MAX_ROUTE_JUMPS));
    }
}
