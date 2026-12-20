package com.shengyu.module.system.framework.plug;

import org.springframework.stereotype.Component;

import java.util.List;
import java.util.Map;
import java.util.concurrent.ConcurrentHashMap;
import java.util.function.Supplier;

/**
 * 租户插件授权快照的本地缓存。
 * <p>
 * 权限热路径（{@code @ss.hasPermission} → 插件权益防线）每个请求都会读取租户的插件授权集合，
 * 为避免每次请求都回源查询（plug_tenant 全表 + 插件信息），这里以租户为粒度做 30 秒本地快照：
 * <ul>
 *   <li>到期停用（PlugExpireJob 每日 02:30）场景：最多 30 秒延迟后自动感知，可接受；</li>
 *   <li>手动变更（订购审批通过 / 平台停用广播 / 租户自停）：变更点主动 {@link #invalidate} 立即生效。</li>
 * </ul>
 * 缓存的是租户的全部授权记录，过期判断（expire_time）在业务侧实时过滤，不受缓存窗口影响。
 *
 * @author 圣钰科技
 */
@Component
public class PlugAuthorizationLocalCache {

    /**
     * 快照有效期（毫秒）
     */
    private static final long EXPIRE_MILLIS = 30_000L;

    private final Map<Long, Entry> cache = new ConcurrentHashMap<>();

    /**
     * 获取租户的授权记录快照，未命中或已过期时回源加载
     *
     * @param tenantId 租户编号
     * @param loader   回源加载逻辑（查全量授权记录）
     * @return 授权记录列表（不过滤有效期，由业务侧实时过滤）
     */
    public <T> List<T> get(Long tenantId, Supplier<List<T>> loader) {
        long now = System.currentTimeMillis();
        Entry entry = cache.get(tenantId);
        if (entry != null && now - entry.loadTime < EXPIRE_MILLIS) {
            @SuppressWarnings("unchecked")
            List<T> hit = (List<T>) entry.data;
            return hit;
        }
        List<T> data = loader.get();
        synchronized (this) {
            cache.put(tenantId, new Entry(now, data));
        }
        return data;
    }

    /**
     * 失效指定租户的授权快照（变更点主动调用）
     */
    public void invalidate(Long tenantId) {
        if (tenantId != null) {
            cache.remove(tenantId);
        }
    }

    /**
     * 失效全部快照（全量广播 / 批量变更后调用）
     */
    public void invalidateAll() {
        cache.clear();
    }

    private static class Entry {

        private final long loadTime;
        private final List<?> data;

        private Entry(long loadTime, List<?> data) {
            this.loadTime = loadTime;
            this.data = data;
        }
    }
}
