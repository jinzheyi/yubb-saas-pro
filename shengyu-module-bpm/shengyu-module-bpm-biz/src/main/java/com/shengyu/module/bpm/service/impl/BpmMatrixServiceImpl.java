package com.shengyu.module.bpm.service.impl;

import cn.hutool.core.collection.CollUtil;
import cn.hutool.core.util.StrUtil;
import com.baomidou.mybatisplus.core.toolkit.Wrappers;
import com.shengyu.framework.bpm.core.core.BpmContext;
import com.shengyu.framework.bpm.core.entity.BpmMatrix;
import com.shengyu.framework.bpm.core.entity.BpmProcess;
import com.shengyu.framework.bpm.core.mapper.BpmProcessMapper;
import com.shengyu.framework.bpm.core.matrix.BpmMatrixRuleEngine;
import com.shengyu.framework.bpm.core.model.ConditionNode;
import com.shengyu.framework.bpm.core.model.NodeModel;
import com.shengyu.framework.bpm.core.model.ProcessModel;
import com.shengyu.framework.bpm.core.model.NodeAssignee;
import com.shengyu.module.bpm.controller.admin.vo.dto.BpmMatrixSaveDTO;
import com.shengyu.module.bpm.service.IBpmMatrixService;
import lombok.extern.slf4j.Slf4j;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import javax.annotation.Resource;
import java.util.*;

@Slf4j
@Service
public class BpmMatrixServiceImpl implements IBpmMatrixService {

    @Resource
    private BpmMatrixRuleEngine bpmMatrixRuleEngine;

    @Resource
    private BpmProcessMapper bpmProcessMapper;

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
        return bpmMatrixRuleEngine.saveMatrix(
                dto.getId(),
                dto.getMatrixCode(),
                dto.getMatrixName(),
                dto.getStatus(),
                dto.getRemark(),
                dto.getDimensions(),
                dto.getOutputs(),
                rowInputs
        );
    }

    @Override
    @Transactional(rollbackFor = Exception.class)
    public boolean deleteMatrix(Long id) {
        return bpmMatrixRuleEngine.deleteMatrix(id);
    }

    @Override
    public boolean updateStatus(Long id, Integer status) {
        return bpmMatrixRuleEngine.updateStatus(id, status);
    }

    @Override
    public List<Map<String, Object>> listMatrixReferences(String matrixCode) {
        if (StrUtil.isBlank(matrixCode)) {
            return Collections.emptyList();
        }
        List<BpmProcess> processes = bpmProcessMapper.selectList(Wrappers.<BpmProcess>lambdaQuery()
                .orderByDesc(BpmProcess::getUpdateTime));
        List<Map<String, Object>> refs = new ArrayList<>();
        for (BpmProcess proc : processes) {
            if (StrUtil.isBlank(proc.getModelContent())) {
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
        return bpmMatrixRuleEngine.resolveMatrixActors(matrixCode, targetOutputKey, variables, fallbackUserIds);
    }

    @Override
    public Map<String, Object> simulateMatch(String matrixCode, String targetOutputKey,
                                             Map<String, Object> variables, List<String> fallbackUserIds) {
        return bpmMatrixRuleEngine.simulateMatch(matrixCode, targetOutputKey, variables, fallbackUserIds);
    }
}
