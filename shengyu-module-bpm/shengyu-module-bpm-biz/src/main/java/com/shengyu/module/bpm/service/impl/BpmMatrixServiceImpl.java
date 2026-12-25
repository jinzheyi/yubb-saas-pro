package com.shengyu.module.bpm.service.impl;

import cn.hutool.core.collection.CollUtil;
import cn.hutool.core.text.CharSequenceUtil;
import com.baomidou.mybatisplus.core.conditions.query.LambdaQueryWrapper;
import com.baomidou.mybatisplus.core.toolkit.Wrappers;
import com.fasterxml.jackson.core.type.TypeReference;
import com.shengyu.framework.bpm.core.core.BpmContext;
import com.shengyu.framework.bpm.core.entity.BpmMatrix;
import com.shengyu.framework.bpm.core.entity.BpmMatrixRow;
import com.shengyu.framework.bpm.core.entity.BpmProcess;
import com.shengyu.framework.bpm.core.mapper.BpmMatrixMapper;
import com.shengyu.framework.bpm.core.mapper.BpmMatrixRowMapper;
import com.shengyu.framework.bpm.core.mapper.BpmProcessMapper;
import com.shengyu.framework.bpm.core.matrix.BpmMatrixRuleEngine;
import com.shengyu.framework.bpm.core.model.ConditionNode;
import com.shengyu.framework.bpm.core.model.NodeAssignee;
import com.shengyu.framework.bpm.core.model.NodeModel;
import com.shengyu.framework.bpm.core.model.ProcessModel;
import com.shengyu.framework.common.exception.ServiceException;
import com.shengyu.framework.common.util.json.JsonUtils;
import com.shengyu.framework.tenant.core.context.TenantContextHolder;
import com.shengyu.module.bpm.controller.admin.vo.dto.BpmMatrixSaveDTO;
import com.shengyu.module.bpm.dal.dataobject.BpmMatrixHitLog;
import com.shengyu.module.bpm.dal.dataobject.BpmMatrixVersion;
import com.shengyu.module.bpm.dal.mysql.BpmMatrixHitLogMapper;
import com.shengyu.module.bpm.dal.mysql.BpmMatrixVersionMapper;
import com.shengyu.module.bpm.service.IBpmMatrixService;
import lombok.extern.slf4j.Slf4j;
import org.springframework.dao.DuplicateKeyException;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import jakarta.annotation.Resource;
import java.math.BigDecimal;
import java.util.*;
import java.util.concurrent.ConcurrentHashMap;
import java.util.regex.Pattern;

/**
 * 多维审批矩阵规则中心：
 * - 保存服务端校验、编码唯一约束、被流程引用禁止删除
 * - 按 matrixCode 缓存（保存/删除/状态变更立即失效）
 * - 每次解析写命中日志（命中矩阵/行/输出/耗时）
 * - 每次保存生成版本快照，可查看与回滚
 * - 条件支持且/或嵌套（conditions._or 为条件组数组）
 */
@Slf4j
@Service
public class BpmMatrixServiceImpl implements IBpmMatrixService {

    private static final long CACHE_TTL_MS = 60_000L;
    private static final Pattern CODE_PATTERN = Pattern.compile("^[A-Za-z][A-Za-z0-9_-]{1,63}$");
    private static final Set<String> VALID_OPS = new HashSet<>(Arrays.asList(
            "eq", "ne", "gt", "gte", "lt", "lte", "contains", "in", "not_in",
            "like", "empty", "not_empty", "range", "dept_tree"));

    @Resource
    private BpmMatrixRuleEngine bpmMatrixRuleEngine;

    @Resource
    private BpmProcessMapper bpmProcessMapper;

    @Resource
    private BpmMatrixMapper bpmMatrixMapper;

    @Resource
    private BpmMatrixRowMapper bpmMatrixRowMapper;

    @Resource
    private BpmMatrixVersionMapper bpmMatrixVersionMapper;

    @Resource
    private BpmMatrixHitLogMapper bpmMatrixHitLogMapper;

    private final Map<String, CachedMatrix> matrixCache = new ConcurrentHashMap<>();

    private static class CachedMatrix {
        final BpmMatrix matrix;
        final List<BpmMatrixRow> rows;
        final long expireAt;

        CachedMatrix(BpmMatrix matrix, List<BpmMatrixRow> rows, long expireAt) {
            this.matrix = matrix;
            this.rows = rows;
            this.expireAt = expireAt;
        }
    }

    @Override
    public List<BpmMatrix> listMatrices(String keyword) {
        return bpmMatrixRuleEngine.listMatrices(keyword);
    }

    @Override
    public Map<String, Object> getMatrixDetail(Long id) {
        return bpmMatrixRuleEngine.getMatrixDetail(id);
    }

    @Override
    @Transactional(rollbackFor = Exception.class)
    public Long saveMatrix(BpmMatrixSaveDTO dto) {
        validateSave(dto);
        // 唯一编码校验（含软删除过滤由 MyBatis-Plus 逻辑删除处理）
        Long dupCount = bpmMatrixMapper.selectCount(Wrappers.<BpmMatrix>lambdaQuery()
                .eq(BpmMatrix::getMatrixCode, dto.getMatrixCode())
                .ne(dto.getId() != null, BpmMatrix::getId, dto.getId()));
        if (dupCount != null && dupCount > 0) {
            throw new ServiceException(400, "矩阵编码已存在：" + dto.getMatrixCode());
        }
        BpmMatrix oldMatrix = dto.getId() != null ? bpmMatrixMapper.selectById(dto.getId()) : null;
        if (dto.getId() != null && oldMatrix == null) {
            throw new ServiceException(400, "审批矩阵不存在，可能已被删除");
        }
        String oldCode = oldMatrix != null ? oldMatrix.getMatrixCode() : null;

        List<BpmMatrixRuleEngine.MatrixRowInput> rowInputs = new ArrayList<>();
        if (CollUtil.isNotEmpty(dto.getRows())) {
            for (BpmMatrixSaveDTO.MatrixRowItem item : dto.getRows()) {
                BpmMatrixRuleEngine.MatrixRowInput row = new BpmMatrixRuleEngine.MatrixRowInput();
                row.setId(item.getId());
                row.setPriority(item.getPriority());
                row.setConditions(item.getConditions());
                row.setActorIds(item.getActorIds());
                row.setOutputs(item.getOutputs());
                rowInputs.add(row);
            }
        }
        Long id;
        try {
            id = bpmMatrixRuleEngine.saveMatrix(
                    dto.getId(),
                    dto.getMatrixCode(),
                    dto.getMatrixName(),
                    dto.getStatus(),
                    dto.getRemark(),
                    dto.getDimensions(),
                    dto.getOutputs(),
                    rowInputs
            );
        } catch (DuplicateKeyException e) {
            throw new ServiceException(400, "矩阵编码已存在：" + dto.getMatrixCode());
        }
        evictCache(dto.getMatrixCode());
        if (oldCode != null && !oldCode.equals(dto.getMatrixCode())) {
            evictCache(oldCode);
        }
        // 保存后生成版本快照（历史可追溯、可回滚）
        saveVersionSnapshot(id, dto.getMatrixCode(), dto.getChangeSummary());
        return id;
    }

    @Override
    @Transactional(rollbackFor = Exception.class)
    public boolean deleteMatrix(Long id) {
        BpmMatrix matrix = bpmMatrixMapper.selectById(id);
        if (matrix == null) {
            throw new ServiceException(400, "审批矩阵不存在");
        }
        List<Map<String, Object>> refs = listMatrixReferences(matrix.getMatrixCode());
        if (CollUtil.isNotEmpty(refs)) {
            StringBuilder sb = new StringBuilder("该审批矩阵已被以下流程引用，禁止删除：");
            int limit = Math.min(refs.size(), 5);
            for (int i = 0; i < limit; i++) {
                Object name = refs.get(i).get("processName");
                Object key = refs.get(i).get("processKey");
                if (i > 0) {
                    sb.append("、");
                }
                sb.append(name != null ? name : key);
            }
            if (refs.size() > limit) {
                sb.append(" 等 ").append(refs.size()).append(" 个流程");
            }
            throw new ServiceException(400, sb.toString());
        }
        // 规避 (tenant_id, matrix_code, deleted) 唯一索引在多次软删除同编码时的冲突
        String originalCode = matrix.getMatrixCode();
        String renamed = originalCode + "#del#" + id;
        if (renamed.length() > 128) {
            renamed = renamed.substring(renamed.length() - 128);
        }
        BpmMatrix patch = new BpmMatrix();
        patch.setId(id);
        patch.setMatrixCode(renamed);
        bpmMatrixMapper.updateById(patch);
        boolean result = bpmMatrixRuleEngine.deleteMatrix(id);
        evictCache(originalCode);
        return result;
    }

    @Override
    @Transactional(rollbackFor = Exception.class)
    public boolean updateStatus(Long id, Integer status) {
        BpmMatrix matrix = bpmMatrixMapper.selectById(id);
        if (matrix == null) {
            throw new ServiceException(400, "审批矩阵不存在");
        }
        boolean result = bpmMatrixRuleEngine.updateStatus(id, status);
        evictCache(matrix.getMatrixCode());
        return result;
    }

    @Override
    public List<Map<String, Object>> listMatrixReferences(String matrixCode) {
        if (CharSequenceUtil.isBlank(matrixCode)) {
            return Collections.emptyList();
        }
        List<BpmProcess> processes = bpmProcessMapper.selectList(Wrappers.<BpmProcess>lambdaQuery()
                .orderByDesc(BpmProcess::getUpdateTime));
        List<Map<String, Object>> refs = new ArrayList<>();
        for (BpmProcess proc : processes) {
            if (CharSequenceUtil.isBlank(proc.getModelContent())) {
                continue;
            }
            try {
                ProcessModel model = BpmContext.fromJson(proc.getModelContent(), ProcessModel.class);
                if (model == null || model.getNodeConfig() == null) {
                    continue;
                }
                List<Map<String, String>> matchedNodes = new ArrayList<>();
                collectMatrixRefs(model.getNodeConfig(), matrixCode, matchedNodes);
                if (!matchedNodes.isEmpty()) {
                    Map<String, Object> item = new HashMap<>(6);
                    item.put("processId", proc.getId());
                    item.put("processKey", proc.getProcessKey());
                    item.put("processName", proc.getProcessName());
                    item.put("processState", proc.getProcessState());
                    item.put("nodes", matchedNodes);
                    refs.add(item);
                }
            } catch (Exception ignored) {
                // 忽略解析异常的旧版模型
            }
        }
        return refs;
    }

    @SuppressWarnings("unchecked")
    private void collectMatrixRefs(NodeModel node, String matrixCode, List<Map<String, String>> out) {
        if (node == null) {
            return;
        }
        if (node.getExtendConfig() != null) {
            Object rawCfg = node.getExtendConfig().get("matrixConfig");
            if (rawCfg instanceof Map) {
                Map<String, Object> cfg = (Map<String, Object>) rawCfg;
                if (matrixCode.equals(cfg.get("matrixCode"))) {
                    Map<String, String> n = new HashMap<>(4);
                    n.put("nodeKey", node.getNodeKey());
                    n.put("nodeName", node.getNodeName());
                    n.put("targetOutputKey", cfg.get("targetOutputKey") != null ? String.valueOf(cfg.get("targetOutputKey")) : "");
                    out.add(n);
                }
            }
        }
        collectMatrixRefs(node.getChildNode(), matrixCode, out);
        scanConditionNodes(node.getConditionNodes(), matrixCode, out);
        scanConditionNodes(node.getParallelNodes(), matrixCode, out);
        scanConditionNodes(node.getInclusiveNodes(), matrixCode, out);
        scanConditionNodes(node.getRouteNodes(), matrixCode, out);
    }

    private void scanConditionNodes(List<ConditionNode> nodes, String matrixCode, List<Map<String, String>> out) {
        if (CollUtil.isEmpty(nodes)) {
            return;
        }
        for (ConditionNode cn : nodes) {
            if (cn != null) {
                collectMatrixRefs(cn.getChildNode(), matrixCode, out);
            }
        }
    }

    @Override
    public List<NodeAssignee> resolveMatrixActors(String matrixCode, String targetOutputKey,
                                                  Map<String, Object> variables, List<String> fallbackUserIds) {
        long startMs = System.currentTimeMillis();
        Map<String, Object> vars = variables != null ? variables : Collections.emptyMap();
        if (CharSequenceUtil.isBlank(matrixCode)) {
            recordHit(null, targetOutputKey, false, null, null, Collections.emptyList(), vars, startMs, "未配置矩阵编码");
            return buildFallback(fallbackUserIds, vars);
        }
        try {
            CachedMatrix cached = loadMatrixCached(matrixCode);
            if (cached == null || cached.matrix == null) {
                recordHit(matrixCode, targetOutputKey, false, null, null, Collections.emptyList(), vars, startMs, "矩阵不存在");
                log.warn("[BpmMatrix] 矩阵 {} 不存在，使用兜底审批人", matrixCode);
                return buildFallback(fallbackUserIds, vars);
            }
            if (Objects.equals(1, cached.matrix.getStatus())) {
                recordHit(matrixCode, targetOutputKey, false, null, null, Collections.emptyList(), vars, startMs, "矩阵已停用");
                log.warn("[BpmMatrix] 矩阵 {} 已停用，使用兜底审批人", matrixCode);
                return buildFallback(fallbackUserIds, vars);
            }
            for (BpmMatrixRow row : cached.rows) {
                Map<String, Object> conditions = parseMap(row.getConditionJson(), new TypeReference<Map<String, Object>>() {});
                if (matchesConditions(conditions, vars)) {
                    List<String> actorIds = extractTargetActors(row, targetOutputKey);
                    List<NodeAssignee> resolved = bpmMatrixRuleEngine.buildAssignees(actorIds, vars);
                    if (CollUtil.isNotEmpty(resolved)) {
                        recordHit(matrixCode, targetOutputKey, true, row.getId(), row.getPriority(), actorIds, vars, startMs, null);
                        return resolved;
                    }
                }
            }
            recordHit(matrixCode, targetOutputKey, false, null, null, Collections.emptyList(), vars, startMs,
                    "未命中任何有效规则行，已降级兜底审批人");
            log.warn("[BpmMatrix] 矩阵 {} (outputKey={}) 未命中任何有效规则行，已降级至兜底审批人", matrixCode, targetOutputKey);
            return buildFallback(fallbackUserIds, vars);
        } catch (Exception e) {
            recordHit(matrixCode, targetOutputKey, false, null, null, Collections.emptyList(), vars, startMs, e.getMessage());
            log.error("[BpmMatrix] 矩阵 {} 解析异常，已降级兜底审批人", matrixCode, e);
            return buildFallback(fallbackUserIds, vars);
        }
    }

    @Override
    public Map<String, Object> simulateMatch(String matrixCode, String targetOutputKey,
                                             Map<String, Object> variables, List<String> fallbackUserIds) {
        Map<String, Object> out = new HashMap<>(10);
        out.put("matched", false);
        out.put("matchedPriority", null);
        out.put("matchedRowIndex", null);
        out.put("matchedRowId", null);
        out.put("actors", Collections.emptyList());
        out.put("allOutputs", Collections.emptyMap());
        Map<String, Object> vars = variables != null ? variables : Collections.emptyMap();
        try {
            CachedMatrix cached = loadMatrixCached(matrixCode);
            if (cached == null || cached.matrix == null) {
                out.put("actors", buildFallback(fallbackUserIds, vars));
                out.put("reason", "矩阵不存在");
                return out;
            }
            if (Objects.equals(1, cached.matrix.getStatus())) {
                out.put("actors", buildFallback(fallbackUserIds, vars));
                out.put("reason", "矩阵已停用");
                return out;
            }
            int idx = 0;
            for (BpmMatrixRow row : cached.rows) {
                idx++;
                Map<String, Object> conditions = parseMap(row.getConditionJson(), new TypeReference<Map<String, Object>>() {});
                if (matchesConditions(conditions, vars)) {
                    List<String> actorIds = extractTargetActors(row, targetOutputKey);
                    Map<String, List<String>> rowOutputs = parseMap(row.getOutputsJson(), new TypeReference<Map<String, List<String>>>() {});
                    if (CollUtil.isNotEmpty(actorIds) || CollUtil.isNotEmpty(rowOutputs)) {
                        out.put("matched", true);
                        out.put("matchedPriority", row.getPriority());
                        out.put("matchedRowIndex", idx);
                        out.put("matchedRowId", row.getId());
                        out.put("actors", bpmMatrixRuleEngine.buildAssignees(actorIds, vars));
                        Map<String, List<NodeAssignee>> allResolved = new LinkedHashMap<>();
                        rowOutputs.forEach((k, ids) -> allResolved.put(k, bpmMatrixRuleEngine.buildAssignees(ids, vars)));
                        out.put("allOutputs", allResolved);
                        return out;
                    }
                }
            }
            out.put("actors", buildFallback(fallbackUserIds, vars));
            out.put("reason", "未命中任何有效规则行");
            return out;
        } catch (Exception e) {
            out.put("actors", buildFallback(fallbackUserIds, vars));
            out.put("reason", "解析异常：" + e.getMessage());
            return out;
        }
    }

    @Override
    public List<Map<String, Object>> listVersions(Long matrixId) {
        if (matrixId == null) {
            return Collections.emptyList();
        }
        List<BpmMatrixVersion> versions = bpmMatrixVersionMapper.selectList(new LambdaQueryWrapper<BpmMatrixVersion>()
                .eq(BpmMatrixVersion::getMatrixId, matrixId)
                .orderByDesc(BpmMatrixVersion::getVersionNo)
                .last("LIMIT 50"));
        List<Map<String, Object>> result = new ArrayList<>();
        for (BpmMatrixVersion v : versions) {
            Map<String, Object> item = new HashMap<>(8);
            item.put("id", v.getId());
            item.put("matrixId", v.getMatrixId());
            item.put("matrixCode", v.getMatrixCode());
            item.put("versionNo", v.getVersionNo());
            item.put("changeSummary", v.getChangeSummary());
            item.put("creator", v.getCreator());
            item.put("creatorName", v.getCreatorName());
            item.put("createTime", v.getCreateTime());
            result.add(item);
        }
        return result;
    }

    @Override
    @SuppressWarnings("unchecked")
    public Map<String, Object> getVersion(Long versionId) {
        BpmMatrixVersion version = bpmMatrixVersionMapper.selectById(versionId);
        if (version == null) {
            throw new ServiceException(400, "矩阵版本不存在");
        }
        Map<String, Object> result = new HashMap<>(8);
        result.put("id", version.getId());
        result.put("matrixId", version.getMatrixId());
        result.put("matrixCode", version.getMatrixCode());
        result.put("versionNo", version.getVersionNo());
        result.put("changeSummary", version.getChangeSummary());
        result.put("createTime", version.getCreateTime());
        result.put("snapshot", JsonUtils.parseObject(version.getSnapshotJson(), Map.class));
        return result;
    }

    @Override
    @Transactional(rollbackFor = Exception.class)
    @SuppressWarnings("unchecked")
    public boolean rollbackVersion(Long versionId) {
        BpmMatrixVersion version = bpmMatrixVersionMapper.selectById(versionId);
        if (version == null) {
            throw new ServiceException(400, "矩阵版本不存在");
        }
        BpmMatrix matrix = bpmMatrixMapper.selectById(version.getMatrixId());
        if (matrix == null) {
            throw new ServiceException(400, "矩阵已被删除，无法回滚");
        }
        Map<String, Object> snapshot = JsonUtils.parseObject(version.getSnapshotJson(), Map.class);
        if (snapshot == null) {
            throw new ServiceException(400, "版本快照内容为空，无法回滚");
        }
        BpmMatrixSaveDTO dto = new BpmMatrixSaveDTO();
        dto.setId(version.getMatrixId());
        dto.setMatrixCode(matrix.getMatrixCode());
        dto.setMatrixName(snapshot.get("matrixName") != null ? String.valueOf(snapshot.get("matrixName")) : matrix.getMatrixName());
        dto.setStatus(snapshot.get("status") instanceof Number ? ((Number) snapshot.get("status")).intValue() : 0);
        dto.setRemark(snapshot.get("remark") != null ? String.valueOf(snapshot.get("remark")) : null);
        dto.setChangeSummary("回滚至版本 v" + version.getVersionNo());
        Object dims = snapshot.get("dimensions");
        if (dims instanceof List) {
            List<String> dimensionList = new ArrayList<>();
            for (Object d : (List<?>) dims) {
                if (d != null) {
                    dimensionList.add(String.valueOf(d));
                }
            }
            dto.setDimensions(dimensionList);
        }
        Object outputs = snapshot.get("outputs");
        if (outputs instanceof List) {
            dto.setOutputs((List<Map<String, Object>>) outputs);
        }
        List<BpmMatrixSaveDTO.MatrixRowItem> rows = new ArrayList<>();
        Object rawRows = snapshot.get("rows");
        if (rawRows instanceof List) {
            for (Object r : (List<?>) rawRows) {
                if (!(r instanceof Map)) {
                    continue;
                }
                Map<String, Object> rowMap = (Map<String, Object>) r;
                BpmMatrixSaveDTO.MatrixRowItem item = new BpmMatrixSaveDTO.MatrixRowItem();
                item.setPriority(rowMap.get("priority") instanceof Number ? ((Number) rowMap.get("priority")).intValue() : null);
                item.setConditions((Map<String, Object>) rowMap.get("conditions"));
                item.setOutputs((Map<String, List<String>>) rowMap.get("outputs"));
                Object actors = rowMap.get("actorIds");
                if (actors instanceof List) {
                    List<String> actorIds = new ArrayList<>();
                    for (Object a : (List<?>) actors) {
                        if (a != null) {
                            actorIds.add(String.valueOf(a));
                        }
                    }
                    item.setActorIds(actorIds);
                }
                rows.add(item);
            }
        }
        dto.setRows(rows);
        saveMatrix(dto);
        return true;
    }

    @Override
    public List<Map<String, Object>> listHitLogs(String matrixCode, Integer limit) {
        int max = limit == null || limit <= 0 ? 100 : Math.min(limit, 500);
        List<BpmMatrixHitLog> logs = bpmMatrixHitLogMapper.selectList(new LambdaQueryWrapper<BpmMatrixHitLog>()
                .eq(CharSequenceUtil.isNotBlank(matrixCode), BpmMatrixHitLog::getMatrixCode, matrixCode)
                .orderByDesc(BpmMatrixHitLog::getCreateTime)
                .last("LIMIT " + max));
        List<Map<String, Object>> result = new ArrayList<>();
        for (BpmMatrixHitLog hit : logs) {
            Map<String, Object> item = new HashMap<>(12);
            item.put("id", hit.getId());
            item.put("matrixCode", hit.getMatrixCode());
            item.put("targetOutputKey", hit.getTargetOutputKey());
            item.put("matched", hit.getMatched());
            item.put("rowId", hit.getRowId());
            item.put("rowPriority", hit.getRowPriority());
            item.put("actorIds", hit.getActorIds());
            item.put("inputJson", hit.getInputJson());
            item.put("durationMs", hit.getDurationMs());
            item.put("errorMsg", hit.getErrorMsg());
            item.put("createTime", hit.getCreateTime());
            result.add(item);
        }
        return result;
    }

    // ===================== 缓存 =====================

    private String cacheKey(String matrixCode) {
        Long tenantId = TenantContextHolder.getTenantId();
        return (tenantId != null ? tenantId : 0L) + ":" + matrixCode;
    }

    private void evictCache(String matrixCode) {
        if (CharSequenceUtil.isBlank(matrixCode)) {
            matrixCache.clear();
            return;
        }
        matrixCache.remove(cacheKey(matrixCode));
    }

    private CachedMatrix loadMatrixCached(String matrixCode) {
        String key = cacheKey(matrixCode);
        long now = System.currentTimeMillis();
        CachedMatrix cached = matrixCache.get(key);
        if (cached != null && cached.expireAt > now) {
            return cached;
        }
        BpmMatrix matrix = bpmMatrixMapper.selectOne(Wrappers.<BpmMatrix>lambdaQuery()
                .eq(BpmMatrix::getMatrixCode, matrixCode)
                .last("LIMIT 1"));
        if (matrix == null) {
            matrixCache.put(key, new CachedMatrix(null, Collections.emptyList(), now + CACHE_TTL_MS));
            return matrixCache.get(key);
        }
        List<BpmMatrixRow> rows = bpmMatrixRowMapper.selectList(Wrappers.<BpmMatrixRow>lambdaQuery()
                .eq(BpmMatrixRow::getMatrixId, matrix.getId())
                .orderByAsc(BpmMatrixRow::getPriority));
        CachedMatrix fresh = new CachedMatrix(matrix, rows != null ? rows : Collections.emptyList(), now + CACHE_TTL_MS);
        matrixCache.put(key, fresh);
        return fresh;
    }

    // ===================== 版本 =====================

    private void saveVersionSnapshot(Long matrixId, String matrixCode, String changeSummary) {
        if (matrixId == null || bpmMatrixVersionMapper == null) {
            return;
        }
        try {
            Map<String, Object> detail = bpmMatrixRuleEngine.getMatrixDetail(matrixId);
            BpmMatrixVersion last = bpmMatrixVersionMapper.selectOne(new LambdaQueryWrapper<BpmMatrixVersion>()
                    .eq(BpmMatrixVersion::getMatrixId, matrixId)
                    .orderByDesc(BpmMatrixVersion::getVersionNo)
                    .last("LIMIT 1"));
            int nextVersion = last != null && last.getVersionNo() != null ? last.getVersionNo() + 1 : 1;
            BpmMatrixVersion version = new BpmMatrixVersion();
            version.setMatrixId(matrixId);
            version.setMatrixCode(matrixCode);
            version.setVersionNo(nextVersion);
            version.setSnapshotJson(JsonUtils.toJsonString(detail));
            version.setChangeSummary(CharSequenceUtil.isBlank(changeSummary) ? "保存矩阵配置" : changeSummary);
            bpmMatrixVersionMapper.insert(version);
        } catch (Exception e) {
            log.warn("[BpmMatrix] 保存矩阵版本快照失败, matrixId={}, err={}", matrixId, e.getMessage());
        }
    }

    // ===================== 命中日志 =====================

    private void recordHit(String matrixCode, String targetOutputKey, boolean matched, Long rowId, Integer rowPriority,
                           List<String> actorIds, Map<String, Object> vars, long startMs, String errorMsg) {
        if (bpmMatrixHitLogMapper == null) {
            return;
        }
        try {
            BpmMatrixHitLog hit = new BpmMatrixHitLog();
            hit.setMatrixCode(matrixCode);
            hit.setTargetOutputKey(targetOutputKey);
            hit.setMatched(matched ? 1 : 0);
            hit.setRowId(rowId);
            hit.setRowPriority(rowPriority);
            if (CollUtil.isNotEmpty(actorIds)) {
                String joined = String.join(",", actorIds);
                hit.setActorIds(joined.length() > 1000 ? joined.substring(0, 1000) : joined);
            }
            String inputJson = JsonUtils.toJsonString(vars);
            hit.setInputJson(inputJson != null && inputJson.length() > 4000 ? inputJson.substring(0, 4000) : inputJson);
            hit.setDurationMs((int) Math.max(0, System.currentTimeMillis() - startMs));
            if (CharSequenceUtil.isNotBlank(errorMsg)) {
                hit.setErrorMsg(errorMsg.length() > 900 ? errorMsg.substring(0, 900) : errorMsg);
            }
            bpmMatrixHitLogMapper.insert(hit);
        } catch (Exception e) {
            log.debug("[BpmMatrix] 写入命中日志失败: {}", e.getMessage());
        }
    }

    // ===================== 条件匹配 =====================

    @SuppressWarnings("unchecked")
    private boolean matchesConditions(Map<String, Object> conditions, Map<String, Object> vars) {
        if (CollUtil.isEmpty(conditions)) {
            return true;
        }
        Object orRaw = conditions.containsKey("_or") ? conditions.get("_or") : conditions.get("orGroups");
        for (Map.Entry<String, Object> entry : conditions.entrySet()) {
            String key = entry.getKey();
            if ("_or".equals(key) || "orGroups".equals(key)) {
                continue;
            }
            Object expected = entry.getValue();
            if (isEmptyExpected(expected)) {
                continue;
            }
            if (!matchSingleCondition(expected, vars.get(key))) {
                return false;
            }
        }
        if (orRaw instanceof List && !((List<?>) orRaw).isEmpty()) {
            boolean anyMatched = false;
            for (Object group : (List<?>) orRaw) {
                if (group instanceof Map && matchesConditions((Map<String, Object>) group, vars)) {
                    anyMatched = true;
                    break;
                }
            }
            if (!anyMatched) {
                return false;
            }
        }
        return true;
    }

    private boolean isEmptyExpected(Object expected) {
        if (expected == null) {
            return true;
        }
        if (expected instanceof String && CharSequenceUtil.isBlank((String) expected)) {
            return true;
        }
        return expected instanceof Collection && ((Collection<?>) expected).isEmpty();
    }

    @SuppressWarnings("unchecked")
    private boolean matchSingleCondition(Object expected, Object actual) {
        if (expected instanceof Map) {
            Map<String, Object> spec = (Map<String, Object>) expected;
            String op = spec.get("op") != null ? String.valueOf(spec.get("op")) : null;
            if (op == null && (spec.containsKey("min") || spec.containsKey("max"))) {
                op = "range";
            }
            if (op == null) {
                op = "eq";
            }
            switch (op) {
                case "range":
                    return matchRange(spec, actual);
                case "dept_tree":
                    // 复用核心引擎的组织树匹配（含 BpmMatrixLookupSpi 下级部门查询）
                    return bpmMatrixRuleEngine.matchesAllConditions(
                            Collections.singletonMap("__dept", spec), Collections.singletonMap("__dept", actual));
                case "in":
                    return matchIn(spec.get("value"), actual);
                case "not_in":
                    return matchNotIn(spec.get("value"), actual);
                case "ne": {
                    Object val = spec.get("value");
                    if (val == null || CharSequenceUtil.isBlank(String.valueOf(val))) {
                        return true;
                    }
                    return actual == null || !Objects.equals(String.valueOf(val).trim(), String.valueOf(actual).trim());
                }
                case "like":
                case "contains": {
                    Object val = spec.get("value");
                    if (val == null || CharSequenceUtil.isBlank(String.valueOf(val))) {
                        return true;
                    }
                    return matchContains(val, actual);
                }
                case "empty":
                    return isEmptyValue(actual);
                case "not_empty":
                    return !isEmptyValue(actual);
                case "gt":
                case "gte":
                case "lt":
                case "lte":
                    return matchCompare(op, spec.get("value"), actual);
                case "eq":
                default: {
                    Object val = spec.get("value");
                    if (val == null || (val instanceof String && CharSequenceUtil.isBlank((String) val))) {
                        return true;
                    }
                    return actual != null && Objects.equals(String.valueOf(val).trim(), String.valueOf(actual).trim());
                }
            }
        }
        if (expected instanceof Collection) {
            return matchIn(expected, actual);
        }
        return actual != null && Objects.equals(String.valueOf(expected).trim(), String.valueOf(actual).trim());
    }

    private boolean matchContains(Object expected, Object actual) {
        if (actual == null) {
            return false;
        }
        if (actual instanceof Collection) {
            String needle = String.valueOf(expected).trim();
            for (Object item : (Collection<?>) actual) {
                if (item != null && Objects.equals(needle, String.valueOf(item).trim())) {
                    return true;
                }
            }
            return false;
        }
        return String.valueOf(actual).contains(String.valueOf(expected).trim());
    }

    private boolean isEmptyValue(Object actual) {
        if (actual == null) {
            return true;
        }
        if (actual instanceof String) {
            return CharSequenceUtil.isBlank((String) actual);
        }
        return actual instanceof Collection && ((Collection<?>) actual).isEmpty();
    }

    private boolean matchCompare(String op, Object expected, Object actual) {
        if (expected == null || CharSequenceUtil.isBlank(String.valueOf(expected)) || actual == null) {
            return false;
        }
        BigDecimal expNum = toBigDecimal(expected);
        BigDecimal actNum = toBigDecimal(actual);
        int cmp;
        if (expNum != null && actNum != null) {
            cmp = actNum.compareTo(expNum);
        } else {
            cmp = String.valueOf(actual).trim().compareTo(String.valueOf(expected).trim());
        }
        switch (op) {
            case "gt":
                return cmp > 0;
            case "gte":
                return cmp >= 0;
            case "lt":
                return cmp < 0;
            case "lte":
                return cmp <= 0;
            default:
                return false;
        }
    }

    private BigDecimal toBigDecimal(Object val) {
        try {
            return new BigDecimal(String.valueOf(val).trim());
        } catch (Exception e) {
            return null;
        }
    }

    private boolean matchRange(Map<String, Object> spec, Object actual) {
        boolean hasMin = spec.get("min") != null && CharSequenceUtil.isNotBlank(String.valueOf(spec.get("min")));
        boolean hasMax = spec.get("max") != null && CharSequenceUtil.isNotBlank(String.valueOf(spec.get("max")));
        if (!hasMin && !hasMax) {
            return true;
        }
        if (actual == null) {
            return false;
        }
        BigDecimal actNum;
        try {
            actNum = new BigDecimal(String.valueOf(actual).trim());
        } catch (Exception e) {
            return false;
        }
        if (hasMin) {
            BigDecimal min = new BigDecimal(String.valueOf(spec.get("min")).trim());
            String minOp = spec.get("minOp") != null ? String.valueOf(spec.get("minOp")) : "gte";
            int cmp = actNum.compareTo(min);
            if ("gt".equals(minOp) ? cmp <= 0 : cmp < 0) {
                return false;
            }
        }
        if (hasMax) {
            BigDecimal max = new BigDecimal(String.valueOf(spec.get("max")).trim());
            String maxOp = spec.get("maxOp") != null ? String.valueOf(spec.get("maxOp")) : "lte";
            int cmp = actNum.compareTo(max);
            if ("lt".equals(maxOp) ? cmp >= 0 : cmp > 0) {
                return false;
            }
        }
        return true;
    }

    private boolean matchIn(Object expectedVal, Object actual) {
        List<String> candidates = extractInCandidates(expectedVal);
        if (candidates.isEmpty()) {
            return true;
        }
        return containsAnyCandidate(candidates, actual);
    }

    private boolean matchNotIn(Object expectedVal, Object actual) {
        List<String> candidates = extractInCandidates(expectedVal);
        if (candidates.isEmpty()) {
            return true;
        }
        return !containsAnyCandidate(candidates, actual);
    }

    private List<String> extractInCandidates(Object expectedVal) {
        List<String> candidates = new ArrayList<>();
        if (expectedVal == null) {
            return candidates;
        }
        if (expectedVal instanceof Collection) {
            for (Object item : (Collection<?>) expectedVal) {
                if (item != null && CharSequenceUtil.isNotBlank(String.valueOf(item))) {
                    candidates.add(String.valueOf(item).trim());
                }
            }
        } else {
            String raw = String.valueOf(expectedVal).trim();
            if (CharSequenceUtil.isNotBlank(raw)) {
                for (String s : raw.split(",")) {
                    if (CharSequenceUtil.isNotBlank(s)) {
                        candidates.add(s.trim());
                    }
                }
            }
        }
        return candidates;
    }

    private boolean containsAnyCandidate(List<String> candidates, Object actual) {
        if (actual instanceof Collection) {
            for (Object item : (Collection<?>) actual) {
                if (item != null && candidates.contains(String.valueOf(item).trim())) {
                    return true;
                }
            }
            return false;
        }
        return actual != null && candidates.contains(String.valueOf(actual).trim());
    }

    private List<String> extractTargetActors(BpmMatrixRow row, String targetOutputKey) {
        Map<String, List<String>> outputs = parseMap(row.getOutputsJson(), new TypeReference<Map<String, List<String>>>() {});
        if (CharSequenceUtil.isNotBlank(targetOutputKey) && CollUtil.isNotEmpty(outputs)) {
            List<String> list = outputs.get(targetOutputKey);
            return list != null ? list : Collections.emptyList();
        }
        List<String> legacy = parseList(row.getActorsJson(), new TypeReference<List<String>>() {});
        if (CollUtil.isNotEmpty(legacy)) {
            return legacy;
        }
        if (CollUtil.isNotEmpty(outputs)) {
            for (List<String> v : outputs.values()) {
                if (CollUtil.isNotEmpty(v)) {
                    return v;
                }
            }
        }
        return Collections.emptyList();
    }

    private List<NodeAssignee> buildFallback(List<String> fallbackUserIds, Map<String, Object> vars) {
        if (CollUtil.isEmpty(fallbackUserIds)) {
            return Collections.emptyList();
        }
        return bpmMatrixRuleEngine.buildAssignees(fallbackUserIds, vars);
    }

    // ===================== 服务端保存校验 =====================

    private void validateSave(BpmMatrixSaveDTO dto) {
        if (dto == null) {
            throw new ServiceException(400, "矩阵配置不能为空");
        }
        if (CharSequenceUtil.isBlank(dto.getMatrixCode()) || !CODE_PATTERN.matcher(dto.getMatrixCode().trim()).matches()) {
            throw new ServiceException(400, "矩阵编码格式不合法：需以字母开头，仅包含字母/数字/下划线/中划线，长度 2-64");
        }
        if (CharSequenceUtil.isBlank(dto.getMatrixName())) {
            throw new ServiceException(400, "矩阵名称不能为空");
        }
        if (dto.getMatrixName().length() > 128) {
            throw new ServiceException(400, "矩阵名称长度不能超过 128 个字符");
        }
        List<String> dims = dto.getDimensions();
        if (CollUtil.isEmpty(dims)) {
            throw new ServiceException(400, "请至少配置一个条件列（维度）");
        }
        Set<String> dimSet = new LinkedHashSet<>();
        for (String dim : dims) {
            if (CharSequenceUtil.isBlank(dim)) {
                throw new ServiceException(400, "条件列 Key 不能为空");
            }
            if (!dimSet.add(dim.trim())) {
                throw new ServiceException(400, "条件列 Key 重复：" + dim);
            }
        }
        List<Map<String, Object>> outputs = dto.getOutputs();
        if (CollUtil.isEmpty(outputs)) {
            throw new ServiceException(400, "请至少配置一个结果列");
        }
        Set<String> outputKeys = new LinkedHashSet<>();
        for (Map<String, Object> col : outputs) {
            Object key = col != null ? col.get("key") : null;
            if (key == null || CharSequenceUtil.isBlank(String.valueOf(key))) {
                throw new ServiceException(400, "结果列 Key 不能为空");
            }
            if (!outputKeys.add(String.valueOf(key).trim())) {
                throw new ServiceException(400, "结果列 Key 重复：" + key);
            }
        }
        List<BpmMatrixSaveDTO.MatrixRowItem> rows = dto.getRows();
        if (CollUtil.isEmpty(rows)) {
            if (!Objects.equals(dto.getStatus(), 1)) {
                throw new ServiceException(400, "启用状态的矩阵至少需要配置一条规则行");
            }
            return;
        }
        Set<Integer> priorities = new HashSet<>();
        int rowNo = 0;
        for (BpmMatrixSaveDTO.MatrixRowItem row : rows) {
            rowNo++;
            if (row == null) {
                throw new ServiceException(400, "第 " + rowNo + " 条规则行为空");
            }
            Integer priority = row.getPriority();
            if (priority != null) {
                if (priority <= 0) {
                    throw new ServiceException(400, "第 " + rowNo + " 条规则行优先级必须为正整数");
                }
                if (!priorities.add(priority)) {
                    throw new ServiceException(400, "规则行优先级重复：" + priority + "（第 " + rowNo + " 行）");
                }
            }
            validateConditions(row.getConditions(), dimSet, "第 " + rowNo + " 条规则行");
            boolean hasOutput = false;
            if (row.getOutputs() != null) {
                for (Map.Entry<String, List<String>> entry : row.getOutputs().entrySet()) {
                    if (!outputKeys.contains(entry.getKey())) {
                        throw new ServiceException(400, "第 " + rowNo + " 条规则行引用了未定义的结果列：" + entry.getKey());
                    }
                    if (CollUtil.isNotEmpty(entry.getValue())) {
                        hasOutput = true;
                    }
                }
            }
            if (CollUtil.isNotEmpty(row.getActorIds())) {
                hasOutput = true;
            }
            if (!hasOutput) {
                throw new ServiceException(400, "第 " + rowNo + " 条规则行未配置任何审批人");
            }
        }
    }

    @SuppressWarnings("unchecked")
    private void validateConditions(Map<String, Object> conditions, Set<String> dims, String prefix) {
        if (CollUtil.isEmpty(conditions)) {
            return;
        }
        for (Map.Entry<String, Object> entry : conditions.entrySet()) {
            String key = entry.getKey();
            Object expected = entry.getValue();
            if ("_or".equals(key) || "orGroups".equals(key)) {
                if (!(expected instanceof List)) {
                    throw new ServiceException(400, prefix + " 的或条件组格式不合法，应为条件组数组");
                }
                List<?> groups = (List<?>) expected;
                int idx = 0;
                for (Object g : groups) {
                    idx++;
                    if (!(g instanceof Map)) {
                        throw new ServiceException(400, prefix + " 的第 " + idx + " 个或条件组格式不合法");
                    }
                    validateConditions((Map<String, Object>) g, dims, prefix + " 或条件组" + idx);
                }
                continue;
            }
            if (!dims.contains(key)) {
                throw new ServiceException(400, prefix + " 使用了未定义的条件列：" + key);
            }
            if (expected instanceof Map) {
                Map<String, Object> spec = (Map<String, Object>) expected;
                String op = spec.get("op") != null ? String.valueOf(spec.get("op")) : null;
                if (op == null && (spec.containsKey("min") || spec.containsKey("max"))) {
                    op = "range";
                }
                if (op != null && !VALID_OPS.contains(op)) {
                    throw new ServiceException(400, prefix + " 条件列 " + key + " 使用了不支持的运算符：" + op);
                }
                if ("range".equals(op)) {
                    checkNumeric(spec.get("min"), prefix + " 条件列 " + key + " 的最小值");
                    checkNumeric(spec.get("max"), prefix + " 条件列 " + key + " 的最大值");
                }
            }
        }
    }

    private void checkNumeric(Object val, String label) {
        if (val == null || CharSequenceUtil.isBlank(String.valueOf(val))) {
            return;
        }
        try {
            new BigDecimal(String.valueOf(val).trim());
        } catch (Exception e) {
            throw new ServiceException(400, label + " 必须为数字");
        }
    }

    private <T> List<T> parseList(String json, TypeReference<List<T>> typeRef) {
        if (CharSequenceUtil.isBlank(json)) {
            return Collections.emptyList();
        }
        List<T> parsed = JsonUtils.parseObject(json, typeRef);
        return parsed != null ? parsed : Collections.emptyList();
    }

    private <K, V> Map<K, V> parseMap(String json, TypeReference<Map<K, V>> typeRef) {
        if (CharSequenceUtil.isBlank(json)) {
            return Collections.emptyMap();
        }
        Map<K, V> parsed = JsonUtils.parseObject(json, typeRef);
        return parsed != null ? parsed : Collections.emptyMap();
    }
}
