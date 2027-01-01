package com.shengyu.module.bpm.framework.bpm.kernel;

import com.baomidou.mybatisplus.core.MybatisConfiguration;
import com.baomidou.mybatisplus.core.metadata.TableInfoHelper;
import com.shengyu.framework.bpm.kernel.SyBpmExecutionToken;
import com.shengyu.framework.bpm.kernel.SyBpmOutboxEvent;
import com.shengyu.module.bpm.dal.dataobject.SyBpmExecutionTokenDO;
import com.shengyu.module.bpm.dal.dataobject.SyBpmOutboxEventDO;
import com.shengyu.module.bpm.dal.mysql.SyBpmExecutionTokenMapper;
import com.shengyu.module.bpm.dal.mysql.SyBpmOutboxEventMapper;
import org.apache.ibatis.builder.MapperBuilderAssistant;
import org.junit.jupiter.api.BeforeAll;
import org.junit.jupiter.api.Test;
import org.springframework.dao.DuplicateKeyException;
import org.springframework.test.util.ReflectionTestUtils;

import java.time.Instant;
import java.util.Collections;

import static org.junit.jupiter.api.Assertions.*;
import static org.mockito.ArgumentMatchers.any;
import static org.mockito.ArgumentMatchers.isNull;
import static org.mockito.Mockito.*;

/**
 * Stage 4：验证 MyBatisSyBpmTokenStore 与 MyBatisSyBpmOutboxStore 核心行为。
 *
 * @author 圣钰科技
 */
class SyBpmPersistenceAdaptersTest {

    @BeforeAll
    static void initMybatisPlusTableInfo() {
        MapperBuilderAssistant assistant = new MapperBuilderAssistant(new MybatisConfiguration(), "");
        TableInfoHelper.initTableInfo(assistant, SyBpmExecutionTokenDO.class);
        TableInfoHelper.initTableInfo(assistant, SyBpmOutboxEventDO.class);
    }

    @Test
    void tokenStore_shouldInsertAndSupportOptimisticCas() {
        SyBpmExecutionTokenMapper mapper = mock(SyBpmExecutionTokenMapper.class);
        MyBatisSyBpmTokenStore store = new MyBatisSyBpmTokenStore();
        ReflectionTestUtils.setField(store, "tokenMapper", mapper);

        SyBpmExecutionToken token = new SyBpmExecutionToken(
                "tok_1", 10L, null, "start", null,
                SyBpmExecutionToken.ScopeKind.ROOT,
                SyBpmExecutionToken.TokenStatus.ACTIVE,
                null, 1L, Collections.singletonMap("a", 1));

        when(mapper.selectById("tok_1")).thenReturn(null);
        store.save(token);
        verify(mapper, times(1)).insert(any(SyBpmExecutionTokenDO.class));

        when(mapper.update(isNull(), any())).thenReturn(1).thenReturn(0);
        assertTrue(store.compareAndSwapStatus("tok_1", 1L, SyBpmExecutionToken.TokenStatus.JOINED));
        assertFalse(store.compareAndSwapStatus("tok_1", 1L, SyBpmExecutionToken.TokenStatus.JOINED));
    }

    @Test
    void outboxStore_shouldSwallowDuplicateIdempotentKeyAndEscalateDeadLetter() {
        SyBpmOutboxEventMapper mapper = mock(SyBpmOutboxEventMapper.class);
        MyBatisSyBpmOutboxStore store = new MyBatisSyBpmOutboxStore();
        ReflectionTestUtils.setField(store, "outboxMapper", mapper);

        SyBpmOutboxEvent event = SyBpmOutboxEvent.of(1L, 10L, 20L, "TASK_DONE", "idem:10:20", Collections.emptyMap());
        when(mapper.insert(any(SyBpmOutboxEventDO.class))).thenThrow(new DuplicateKeyException("dup"));
        assertDoesNotThrow(() -> store.append(event));

        SyBpmOutboxEventDO existing = new SyBpmOutboxEventDO();
        existing.setEventId(event.getEventId());
        existing.setRetryCount(4);
        when(mapper.selectById(event.getEventId())).thenReturn(existing);
        when(mapper.update(isNull(), any())).thenReturn(1);
        store.markFailed(event.getEventId(), "timeout", Instant.now().plusSeconds(60));
        verify(mapper, times(1)).update(isNull(), any());
    }
}
