package com.shengyu.module.bpm.framework.bpm;

import com.shengyu.framework.bpm.core.core.BpmContext;
import com.shengyu.framework.bpm.core.entity.BpmMatrix;
import com.shengyu.framework.bpm.core.entity.BpmMatrixRow;
import com.shengyu.framework.bpm.core.entity.BpmProcess;
import com.shengyu.framework.bpm.core.mapper.BpmMatrixMapper;
import com.shengyu.framework.bpm.core.mapper.BpmMatrixRowMapper;
import com.shengyu.framework.bpm.core.mapper.BpmProcessMapper;
import com.shengyu.framework.bpm.core.matrix.BpmMatrixRuleEngine;
import com.shengyu.framework.bpm.core.model.NodeAssignee;
import com.shengyu.framework.bpm.core.spring.adaptive.FlowJacksonHandler;
import com.shengyu.framework.common.exception.ServiceException;
import com.shengyu.module.bpm.controller.admin.vo.dto.BpmMatrixSaveDTO;
import com.shengyu.module.bpm.dal.dataobject.BpmMatrixHitLog;
import com.shengyu.module.bpm.dal.dataobject.BpmMatrixVersion;
import com.shengyu.module.bpm.dal.mysql.BpmMatrixHitLogMapper;
import com.shengyu.module.bpm.dal.mysql.BpmMatrixVersionMapper;
import com.shengyu.module.bpm.service.impl.BpmMatrixServiceImpl;
import org.junit.jupiter.api.BeforeAll;
import org.junit.jupiter.api.BeforeEach;
import org.junit.jupiter.api.Test;
import org.mockito.ArgumentCaptor;
import org.springframework.test.util.ReflectionTestUtils;

import java.util.Arrays;
import java.util.Collections;
import java.util.HashMap;
import java.util.List;
import java.util.Map;

import static org.junit.jupiter.api.Assertions.*;
import static org.mockito.ArgumentMatchers.any;
import static org.mockito.Mockito.*;

/**
 * W6 矩阵规则中心回归单测：唯一校验、服务端校验、引用禁止删除、缓存失效、
 * 命中日志、版本快照与回滚、或条件组匹配。
 */
class BpmMatrixCenterTest {

    private BpmMatrixServiceImpl service;
    private BpmMatrixMapper matrixMapper;
    private BpmMatrixRowMapper rowMapper;
    private BpmProcessMapper processMapper;
    private BpmMatrixVersionMapper versionMapper;
    private BpmMatrixHitLogMapper hitLogMapper;

    @BeforeAll
    static void init() {
        BpmContext.setFlowJsonHandler(new FlowJacksonHandler());
        org.apache.ibatis.builder.MapperBuilderAssistant assistant = new org.apache.ibatis.builder.MapperBuilderAssistant(
                new com.baomidou.mybatisplus.core.MybatisConfiguration(), "");
        com.baomidou.mybatisplus.core.metadata.TableInfoHelper.initTableInfo(assistant, BpmMatrix.class);
        com.baomidou.mybatisplus.core.metadata.TableInfoHelper.initTableInfo(assistant, BpmMatrixRow.class);
        com.baomidou.mybatisplus.core.metadata.TableInfoHelper.initTableInfo(assistant, BpmMatrixVersion.class);
        com.baomidou.mybatisplus.core.metadata.TableInfoHelper.initTableInfo(assistant, BpmMatrixHitLog.class);
    }

    @BeforeEach
    void setUp() {
        matrixMapper = mock(BpmMatrixMapper.class);
        rowMapper = mock(BpmMatrixRowMapper.class);
        processMapper = mock(BpmProcessMapper.class);
        versionMapper = mock(BpmMatrixVersionMapper.class);
        hitLogMapper = mock(BpmMatrixHitLogMapper.class);
        service = new BpmMatrixServiceImpl();
        ReflectionTestUtils.setField(service, "bpmMatrixRuleEngine", new BpmMatrixRuleEngine(matrixMapper, rowMapper, null));
        ReflectionTestUtils.setField(service, "bpmMatrixMapper", matrixMapper);
        ReflectionTestUtils.setField(service, "bpmMatrixRowMapper", rowMapper);
        ReflectionTestUtils.setField(service, "bpmProcessMapper", processMapper);
        ReflectionTestUtils.setField(service, "bpmMatrixVersionMapper", versionMapper);
        ReflectionTestUtils.setField(service, "bpmMatrixHitLogMapper", hitLogMapper);
    }

    private BpmMatrixSaveDTO validDto() {
        BpmMatrixSaveDTO dto = new BpmMatrixSaveDTO();
        dto.setMatrixCode("expense_matrix");
        dto.setMatrixName("费用报销矩阵");
        dto.setStatus(0);
        dto.setDimensions(Arrays.asList("deptId", "amount"));
        Map<String, Object> col = new HashMap<>();
        col.put("key", "deptManager");
        col.put("label", "部门经理");
        dto.setOutputs(Collections.singletonList(col));
        BpmMatrixSaveDTO.MatrixRowItem row = new BpmMatrixSaveDTO.MatrixRowItem();
        row.setPriority(10);
        Map<String, Object> conditions = new HashMap<>();
        conditions.put("deptId", "1");
        row.setConditions(conditions);
        Map<String, List<String>> outputs = new HashMap<>();
        outputs.put("deptManager", Collections.singletonList("1001"));
        row.setOutputs(outputs);
        dto.setRows(Collections.singletonList(row));
        return dto;
    }

    @Test
    void saveShouldRejectInvalidCodeAndEmptyDimensions() {
        BpmMatrixSaveDTO dto = validDto();
        dto.setMatrixCode("1bad code");
        ServiceException e1 = assertThrows(ServiceException.class, () -> service.saveMatrix(dto));
        assertTrue(e1.getMessage().contains("矩阵编码格式不合法"));

        BpmMatrixSaveDTO dto2 = validDto();
        dto2.setDimensions(Collections.emptyList());
        ServiceException e2 = assertThrows(ServiceException.class, () -> service.saveMatrix(dto2));
        assertTrue(e2.getMessage().contains("条件列"));
    }

    @Test
    void saveShouldRejectUnknownConditionKeyAndRowWithoutActor() {
        BpmMatrixSaveDTO dto = validDto();
        dto.getRows().get(0).getConditions().put("notDefined", "x");
        ServiceException e1 = assertThrows(ServiceException.class, () -> service.saveMatrix(dto));
        assertTrue(e1.getMessage().contains("未定义的条件列"));

        BpmMatrixSaveDTO dto2 = validDto();
        Map<String, List<String>> emptyOutputs = new HashMap<>();
        emptyOutputs.put("deptManager", new java.util.ArrayList<>());
        dto2.getRows().get(0).setOutputs(emptyOutputs);
        ServiceException e2 = assertThrows(ServiceException.class, () -> service.saveMatrix(dto2));
        assertTrue(e2.getMessage().contains("未配置任何审批人"));
    }

    @Test
    void saveShouldRejectDuplicateCode() {
        when(matrixMapper.selectCount(any())).thenReturn(1L);
        ServiceException e = assertThrows(ServiceException.class, () -> service.saveMatrix(validDto()));
        assertTrue(e.getMessage().contains("矩阵编码已存在"));
    }

    @Test
    void saveShouldCreateVersionSnapshotAndEvictCache() {
        when(matrixMapper.selectCount(any())).thenReturn(0L);
        BpmMatrix saved = new BpmMatrix();
        saved.setId(88L);
        saved.setMatrixCode("expense_matrix");
        saved.setMatrixName("费用报销矩阵");
        when(matrixMapper.selectById(88L)).thenReturn(saved);
        when(matrixMapper.insert(any(BpmMatrix.class))).thenAnswer(inv -> {
            BpmMatrix m = inv.getArgument(0);
            m.setId(88L);
            return 1;
        });
        when(rowMapper.selectList(any())).thenReturn(Collections.emptyList());
        when(versionMapper.selectOne(any())).thenReturn(null);
        when(matrixMapper.selectList(any())).thenReturn(Collections.emptyList());

        Long id = service.saveMatrix(validDto());
        assertEquals(88L, id);
        ArgumentCaptor<BpmMatrixVersion> captor = ArgumentCaptor.forClass(BpmMatrixVersion.class);
        verify(versionMapper, times(1)).insert(captor.capture());
        assertEquals(1, captor.getValue().getVersionNo());
        assertEquals(88L, captor.getValue().getMatrixId());
        assertTrue(captor.getValue().getSnapshotJson().contains("expense_matrix"));
    }

    @Test
    void deleteShouldBeRejectedWhenMatrixReferencedByProcess() {
        BpmMatrix matrix = new BpmMatrix();
        matrix.setId(5L);
        matrix.setMatrixCode("expense_matrix");
        when(matrixMapper.selectById(5L)).thenReturn(matrix);
        BpmProcess process = new BpmProcess();
        process.setId(1L);
        process.setProcessKey("expense");
        process.setProcessName("费用报销流程");
        process.setModelContent("{\"nodeConfig\":{\"nodeKey\":\"n1\",\"nodeName\":\"部门审批\",\"type\":1,"
                + "\"extendConfig\":{\"matrixConfig\":{\"matrixCode\":\"expense_matrix\",\"targetOutputKey\":\"deptManager\"}}}}");
        when(processMapper.selectList(any())).thenReturn(Collections.singletonList(process));

        ServiceException e = assertThrows(ServiceException.class, () -> service.deleteMatrix(5L));
        assertEquals(400, e.getCode());
        assertTrue(e.getMessage().contains("禁止删除"));
        assertTrue(e.getMessage().contains("费用报销流程"));
        verify(matrixMapper, never()).updateById(any(BpmMatrix.class));
    }

    @Test
    void resolveShouldSupportOrGroupsAndWriteHitLog() {
        BpmMatrix matrix = new BpmMatrix();
        matrix.setId(9L);
        matrix.setMatrixCode("expense_matrix");
        matrix.setStatus(0);
        when(matrixMapper.selectOne(any())).thenReturn(matrix);
        BpmMatrixRow row = new BpmMatrixRow();
        row.setId(77L);
        row.setMatrixId(9L);
        row.setPriority(10);
        // (amount >= 1000) AND (deptId = 1 OR deptId = 2)
        row.setConditionJson("{\"amount\":{\"op\":\"gte\",\"value\":1000},\"_or\":[{\"deptId\":\"1\"},{\"deptId\":\"2\"}]}");
        row.setOutputsJson("{\"deptManager\":[\"1001\"]}");
        when(rowMapper.selectList(any())).thenReturn(Collections.singletonList(row));

        Map<String, Object> vars = new HashMap<>();
        vars.put("amount", 1500);
        vars.put("deptId", "2");
        List<NodeAssignee> actors = service.resolveMatrixActors("expense_matrix", "deptManager", vars, Collections.emptyList());
        assertEquals(1, actors.size());
        assertEquals("1001", actors.get(0).getId());

        ArgumentCaptor<BpmMatrixHitLog> hitCaptor = ArgumentCaptor.forClass(BpmMatrixHitLog.class);
        verify(hitLogMapper, times(1)).insert(hitCaptor.capture());
        assertEquals(1, hitCaptor.getValue().getMatched());
        assertEquals(77L, hitCaptor.getValue().getRowId());
        assertEquals("1001", hitCaptor.getValue().getActorIds());
        assertNotNull(hitCaptor.getValue().getDurationMs());

        // 不满足或条件组 → 未命中并降级兜底
        vars.put("deptId", "9");
        List<NodeAssignee> fallback = service.resolveMatrixActors("expense_matrix", "deptManager", vars, Collections.singletonList("2002"));
        assertEquals("2002", fallback.get(0).getId());
        verify(hitLogMapper, times(2)).insert(any(BpmMatrixHitLog.class));
        // 第二次解析命中缓存，不重复查库
        verify(matrixMapper, times(1)).selectOne(any());
    }

    @Test
    void statusUpdateShouldEvictCache() {
        BpmMatrix matrix = new BpmMatrix();
        matrix.setId(9L);
        matrix.setMatrixCode("expense_matrix");
        matrix.setStatus(0);
        when(matrixMapper.selectOne(any())).thenReturn(matrix);
        when(matrixMapper.selectById(9L)).thenReturn(matrix);
        when(matrixMapper.updateById(any(BpmMatrix.class))).thenReturn(1);
        when(rowMapper.selectList(any())).thenReturn(Collections.emptyList());

        service.resolveMatrixActors("expense_matrix", "deptManager", Collections.emptyMap(), Collections.emptyList());
        service.updateStatus(9L, 1);
        service.resolveMatrixActors("expense_matrix", "deptManager", Collections.emptyMap(), Collections.emptyList());
        verify(matrixMapper, times(2)).selectOne(any());
    }

    @Test
    void rollbackShouldRestoreSnapshotAsNewVersion() {
        BpmMatrixVersion version = new BpmMatrixVersion();
        version.setId(3L);
        version.setMatrixId(88L);
        version.setVersionNo(2);
        version.setSnapshotJson("{\"matrixCode\":\"expense_matrix\",\"matrixName\":\"费用报销矩阵\",\"status\":0,"
                + "\"dimensions\":[\"deptId\"],\"outputs\":[{\"key\":\"deptManager\",\"label\":\"部门经理\"}],"
                + "\"rows\":[{\"priority\":10,\"conditions\":{\"deptId\":\"1\"},\"outputs\":{\"deptManager\":[\"1001\"]}}]}");
        when(versionMapper.selectById(3L)).thenReturn(version);
        BpmMatrix matrix = new BpmMatrix();
        matrix.setId(88L);
        matrix.setMatrixCode("expense_matrix");
        matrix.setMatrixName("费用报销矩阵");
        when(matrixMapper.selectById(88L)).thenReturn(matrix);
        when(matrixMapper.selectCount(any())).thenReturn(0L);
        when(matrixMapper.updateById(any(BpmMatrix.class))).thenReturn(1);
        when(versionMapper.selectOne(any())).thenReturn(version);
        when(matrixMapper.selectList(any())).thenReturn(Collections.emptyList());
        when(rowMapper.selectList(any())).thenReturn(Collections.emptyList());

        assertTrue(service.rollbackVersion(3L));

        ArgumentCaptor<BpmMatrixVersion> captor = ArgumentCaptor.forClass(BpmMatrixVersion.class);
        verify(versionMapper, times(1)).insert(captor.capture());
        assertEquals(3, captor.getValue().getVersionNo());
        assertTrue(captor.getValue().getChangeSummary().contains("回滚至版本 v2"));
    }
}
