package com.shengyu.module.bpm.framework.bpm.kernel;

import com.baomidou.mybatisplus.core.conditions.query.LambdaQueryWrapper;
import com.baomidou.mybatisplus.core.conditions.update.LambdaUpdateWrapper;
import com.shengyu.framework.bpm.kernel.SyBpmOutboxEvent;
import com.shengyu.framework.bpm.kernel.SyBpmOutboxStore;
import com.shengyu.framework.common.util.json.JsonUtils;
import com.shengyu.module.bpm.dal.dataobject.SyBpmOutboxEventDO;
import com.shengyu.module.bpm.dal.mysql.SyBpmOutboxEventMapper;
import lombok.extern.slf4j.Slf4j;
import org.springframework.dao.DuplicateKeyException;
import org.springframework.stereotype.Component;

import jakarta.annotation.Resource;
import java.time.Instant;
import java.time.LocalDateTime;
import java.time.ZoneId;
import java.util.Arrays;
import java.util.Collections;
import java.util.List;
import java.util.Map;
import java.util.stream.Collectors;

/**
 * 基于 MyBatis-Plus 的 SyBpm 事务性 Outbox 存储实现（幂等写入 + 退避重试）。
 *
 * @author 圣钰科技
 */
@Slf4j
@Component
public class MyBatisSyBpmOutboxStore implements SyBpmOutboxStore {

    private static final int MAX_ERROR_LEN = 1000;
    private static final int MAX_RETRY = 5;

    @Resource
    private SyBpmOutboxEventMapper outboxMapper;

    @Override
    public void append(SyBpmOutboxEvent event) {
        SyBpmOutboxEventDO entity = new SyBpmOutboxEventDO();
        entity.setEventId(event.getEventId());
        entity.setTenantId(event.getTenantId() != null ? event.getTenantId() : 0L);
        entity.setInstanceId(event.getInstanceId());
        entity.setTaskId(event.getTaskId());
        entity.setEventType(event.getEventType());
        entity.setIdempotentKey(event.getIdempotentKey());
        entity.setPayloadJson(JsonUtils.toJsonString(event.getPayload()));
        entity.setStatus(0);
        entity.setRetryCount(0);
        entity.setOccurredAt(toLocalDateTime(event.getOccurredAt()));
        try {
            outboxMapper.insert(entity);
        } catch (DuplicateKeyException dup) {
            log.info("[MyBatisSyBpmOutboxStore] 幂等跳过重复事件, idempotentKey={}", event.getIdempotentKey());
        }
    }

    @Override
    public List<SyBpmOutboxEvent> findPending(int limit) {
        int safeLimit = limit <= 0 ? 50 : Math.min(limit, 500);
        LocalDateTime now = LocalDateTime.now();
        List<SyBpmOutboxEventDO> rows = outboxMapper.selectList(new LambdaQueryWrapper<SyBpmOutboxEventDO>()
                .in(SyBpmOutboxEventDO::getStatus, Arrays.asList(0, 2))
                .and(w -> w.isNull(SyBpmOutboxEventDO::getNextRetryTime)
                        .or().le(SyBpmOutboxEventDO::getNextRetryTime, now))
                .orderByAsc(SyBpmOutboxEventDO::getOccurredAt)
                .last("LIMIT " + safeLimit));
        return rows == null ? Collections.emptyList()
                : rows.stream().map(this::toDomain).collect(Collectors.toList());
    }

    @Override
    public void markDelivered(String eventId, Instant deliveredAt) {
        outboxMapper.update(null, new LambdaUpdateWrapper<SyBpmOutboxEventDO>()
                .eq(SyBpmOutboxEventDO::getEventId, eventId)
                .set(SyBpmOutboxEventDO::getStatus, 1)
                .set(SyBpmOutboxEventDO::getDeliveredAt, toLocalDateTime(deliveredAt)));
    }

    @Override
    public void markFailed(String eventId, String errorMessage, Instant nextRetryAt) {
        SyBpmOutboxEventDO current = outboxMapper.selectById(eventId);
        int nextRetryCount = (current != null && current.getRetryCount() != null ? current.getRetryCount() : 0) + 1;
        int nextStatus = nextRetryCount >= MAX_RETRY ? 3 : 2;
        String truncatedError = errorMessage == null ? ""
                : (errorMessage.length() > MAX_ERROR_LEN ? errorMessage.substring(0, MAX_ERROR_LEN) : errorMessage);
        outboxMapper.update(null, new LambdaUpdateWrapper<SyBpmOutboxEventDO>()
                .eq(SyBpmOutboxEventDO::getEventId, eventId)
                .set(SyBpmOutboxEventDO::getStatus, nextStatus)
                .set(SyBpmOutboxEventDO::getRetryCount, nextRetryCount)
                .set(SyBpmOutboxEventDO::getLastError, truncatedError)
                .set(SyBpmOutboxEventDO::getNextRetryTime, nextRetryAt != null ? toLocalDateTime(nextRetryAt) : null));
    }

    @SuppressWarnings("unchecked")
    private SyBpmOutboxEvent toDomain(SyBpmOutboxEventDO entity) {
        Map<String, Object> payload = Collections.emptyMap();
        if (entity.getPayloadJson() != null && !entity.getPayloadJson().isBlank()) {
            try {
                Map<String, Object> parsed = JsonUtils.parseObject(entity.getPayloadJson(), Map.class);
                if (parsed != null) {
                    payload = parsed;
                }
            } catch (Exception ignored) {
            }
        }
        Instant occurred = entity.getOccurredAt() != null
                ? entity.getOccurredAt().atZone(ZoneId.systemDefault()).toInstant()
                : Instant.now();
        return new SyBpmOutboxEvent(
                entity.getEventId(),
                entity.getTenantId(),
                entity.getInstanceId(),
                entity.getTaskId(),
                entity.getEventType(),
                entity.getIdempotentKey(),
                payload,
                occurred
        );
    }

    private LocalDateTime toLocalDateTime(Instant instant) {
        return LocalDateTime.ofInstant(instant != null ? instant : Instant.now(), ZoneId.systemDefault());
    }
}
