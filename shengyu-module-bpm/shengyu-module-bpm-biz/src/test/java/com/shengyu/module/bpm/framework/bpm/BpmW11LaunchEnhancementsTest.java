package com.shengyu.module.bpm.framework.bpm;

import com.baomidou.mybatisplus.core.conditions.Wrapper;
import com.baomidou.mybatisplus.core.metadata.TableInfoHelper;
import com.shengyu.module.bpm.controller.admin.vo.vo.BpmLaunchOverviewVO;
import com.shengyu.module.bpm.dal.dataobject.BpmInstanceExtInfo;
import com.shengyu.module.bpm.dal.dataobject.BpmLaunchFavorite;
import com.shengyu.module.bpm.dal.dataobject.BpmLaunchRecent;
import com.shengyu.module.bpm.dal.mysql.BpmInstanceExtInfoMapper;
import com.shengyu.module.bpm.dal.mysql.BpmLaunchFavoriteMapper;
import com.shengyu.module.bpm.dal.mysql.BpmLaunchRecentMapper;
import com.shengyu.module.bpm.service.impl.BpmInstanceExtInfoServiceImpl;
import com.shengyu.module.bpm.service.impl.BpmLaunchFavoriteServiceImpl;
import org.apache.ibatis.builder.MapperBuilderAssistant;
import org.apache.ibatis.session.Configuration;
import org.junit.jupiter.api.BeforeAll;
import org.junit.jupiter.api.Test;
import org.mockito.ArgumentCaptor;
import org.mockito.ArgumentMatchers;
import org.springframework.test.util.ReflectionTestUtils;

import java.util.Arrays;
import java.util.Collections;
import java.util.Map;

import static org.junit.jupiter.api.Assertions.*;
import static org.mockito.ArgumentMatchers.any;
import static org.mockito.Mockito.*;

/**
 * W11 发起增强测试：实例标题/紧急程度、收藏与最近发起后端化
 */
class BpmW11LaunchEnhancementsTest {

    @BeforeAll
    static void initTableInfo() {
        MapperBuilderAssistant assistant = new MapperBuilderAssistant(new Configuration(), "");
        TableInfoHelper.initTableInfo(assistant, BpmInstanceExtInfo.class);
        TableInfoHelper.initTableInfo(assistant, BpmLaunchFavorite.class);
        TableInfoHelper.initTableInfo(assistant, BpmLaunchRecent.class);
    }

    private BpmInstanceExtInfoServiceImpl newExtInfoService(BpmInstanceExtInfoMapper mapper) {
        BpmInstanceExtInfoServiceImpl service = new BpmInstanceExtInfoServiceImpl();
        ReflectionTestUtils.setField(service, "bpmInstanceExtInfoMapper", mapper);
        return service;
    }

    private BpmLaunchFavoriteServiceImpl newFavoriteService(BpmLaunchFavoriteMapper favoriteMapper,
                                                            BpmLaunchRecentMapper recentMapper) {
        BpmLaunchFavoriteServiceImpl service = new BpmLaunchFavoriteServiceImpl();
        ReflectionTestUtils.setField(service, "bpmLaunchFavoriteMapper", favoriteMapper);
        ReflectionTestUtils.setField(service, "bpmLaunchRecentMapper", recentMapper);
        return service;
    }

    private BpmInstanceExtInfo info(Long id, String title, Boolean urgent) {
        BpmInstanceExtInfo info = new BpmInstanceExtInfo();
        info.setId(1L);
        info.setInstanceId(id);
        info.setTitle(title);
        info.setUrgent(urgent);
        return info;
    }

    @Test
    void saveInfoTrimsTitleTruncatesAndInserts() {
        BpmInstanceExtInfoMapper mapper = mock(BpmInstanceExtInfoMapper.class);
        when(mapper.selectList(any(Wrapper.class))).thenReturn(Collections.emptyList());
        BpmInstanceExtInfoServiceImpl service = newExtInfoService(mapper);

        StringBuilder longTitle = new StringBuilder();
        for (int i = 0; i < 220; i++) {
            longTitle.append('标');
        }
        service.saveInfo(100L, "  加急采购申请  ", true);

        ArgumentCaptor<BpmInstanceExtInfo> captor = ArgumentCaptor.forClass(BpmInstanceExtInfo.class);
        verify(mapper).insert(captor.capture());
        assertEquals(100L, captor.getValue().getInstanceId());
        assertEquals("加急采购申请", captor.getValue().getTitle());
        assertTrue(captor.getValue().getUrgent());

        service.saveInfo(101L, longTitle.toString(), false);
        ArgumentCaptor<BpmInstanceExtInfo> captor2 = ArgumentCaptor.forClass(BpmInstanceExtInfo.class);
        verify(mapper, times(2)).insert(captor2.capture());
        assertEquals(200, captor2.getValue().getTitle().length());
        assertFalse(captor2.getValue().getUrgent());
    }

    @Test
    void saveInfoUpdatesExistingAndSkipsUnchanged() {
        BpmInstanceExtInfoMapper mapper = mock(BpmInstanceExtInfoMapper.class);
        when(mapper.selectList(any(Wrapper.class)))
                .thenAnswer(inv -> Collections.singletonList(info(100L, "旧标题", false)));
        BpmInstanceExtInfoServiceImpl service = newExtInfoService(mapper);

        service.saveInfo(100L, "新标题", true);
        verify(mapper).updateById(ArgumentMatchers.<BpmInstanceExtInfo>argThat(v -> "新标题".equals(v.getTitle()) && Boolean.TRUE.equals(v.getUrgent())));

        service.saveInfo(100L, "旧标题", false);
        verify(mapper, times(1)).updateById(any(BpmInstanceExtInfo.class));
    }

    @Test
    void saveInfoIgnoresNullInstanceIdAndBlankTitle() {
        BpmInstanceExtInfoMapper mapper = mock(BpmInstanceExtInfoMapper.class);
        BpmInstanceExtInfoServiceImpl service = newExtInfoService(mapper);
        service.saveInfo(null, "标题", true);
        verifyNoInteractions(mapper);

        when(mapper.selectList(any(Wrapper.class))).thenReturn(Collections.emptyList());
        service.saveInfo(200L, "   ", null);
        verify(mapper).insert(ArgumentMatchers.<BpmInstanceExtInfo>argThat(v -> v.getTitle() == null && Boolean.FALSE.equals(v.getUrgent())));
    }

    @Test
    void getMapByInstanceIdsDeduplicates() {
        BpmInstanceExtInfoMapper mapper = mock(BpmInstanceExtInfoMapper.class);
        when(mapper.selectList(any(Wrapper.class))).thenReturn(Arrays.asList(
                info(1L, "A", false), info(1L, "A-dup", false), info(2L, "B", true)));
        BpmInstanceExtInfoServiceImpl service = newExtInfoService(mapper);

        Map<Long, BpmInstanceExtInfo> map = service.getMapByInstanceIds(Arrays.asList(1L, 2L));
        assertEquals(2, map.size());
        assertEquals("A", map.get(1L).getTitle());
        assertTrue(map.get(2L).getUrgent());
        assertTrue(service.getMapByInstanceIds(Collections.emptyList()).isEmpty());
    }

    @Test
    void overviewReturnsDistinctFavoriteAndRecentIds() {
        BpmLaunchFavoriteMapper favoriteMapper = mock(BpmLaunchFavoriteMapper.class);
        BpmLaunchRecentMapper recentMapper = mock(BpmLaunchRecentMapper.class);
        BpmLaunchFavorite f1 = new BpmLaunchFavorite();
        f1.setProcessId(11L);
        BpmLaunchFavorite f2 = new BpmLaunchFavorite();
        f2.setProcessId(11L);
        BpmLaunchFavorite f3 = new BpmLaunchFavorite();
        f3.setProcessId(12L);
        when(favoriteMapper.selectListByUser(7L)).thenReturn(Arrays.asList(f1, f2, f3));
        BpmLaunchRecent r1 = new BpmLaunchRecent();
        r1.setProcessId(21L);
        BpmLaunchRecent r2 = new BpmLaunchRecent();
        r2.setProcessId(21L);
        when(recentMapper.selectListByUser(eq(7L), anyInt())).thenReturn(Arrays.asList(r1, r2));

        BpmLaunchOverviewVO vo = newFavoriteService(favoriteMapper, recentMapper).getOverview(7L);
        assertEquals(Arrays.asList(11L, 12L), vo.getFavoriteProcessIds());
        assertEquals(Collections.singletonList(21L), vo.getRecentProcessIds());

        BpmLaunchOverviewVO empty = newFavoriteService(favoriteMapper, recentMapper).getOverview(null);
        assertTrue(empty.getFavoriteProcessIds().isEmpty());
        assertTrue(empty.getRecentProcessIds().isEmpty());
    }

    @Test
    void toggleFavoriteAddsAndRemoves() {
        BpmLaunchFavoriteMapper favoriteMapper = mock(BpmLaunchFavoriteMapper.class);
        BpmLaunchRecentMapper recentMapper = mock(BpmLaunchRecentMapper.class);
        BpmLaunchFavoriteServiceImpl service = newFavoriteService(favoriteMapper, recentMapper);

        assertTrue(service.toggleFavorite(7L, 11L));
        verify(favoriteMapper).insert(ArgumentMatchers.<BpmLaunchFavorite>argThat(v -> v.getUserId().equals(7L) && v.getProcessId().equals(11L)));

        BpmLaunchFavorite existing = new BpmLaunchFavorite();
        existing.setId(99L);
        when(favoriteMapper.selectByUserAndProcess(7L, 11L)).thenReturn(existing);
        assertFalse(service.toggleFavorite(7L, 11L));
        verify(favoriteMapper).deleteById(99L);

        assertFalse(service.toggleFavorite(null, 11L));
        verifyNoMoreInteractions(recentMapper);
    }

    @Test
    void recordRecentUpdatesTimestampOrInserts() {
        BpmLaunchFavoriteMapper favoriteMapper = mock(BpmLaunchFavoriteMapper.class);
        BpmLaunchRecentMapper recentMapper = mock(BpmLaunchRecentMapper.class);
        BpmLaunchFavoriteServiceImpl service = newFavoriteService(favoriteMapper, recentMapper);

        BpmLaunchRecent existing = new BpmLaunchRecent();
        existing.setId(5L);
        existing.setUserId(7L);
        existing.setProcessId(11L);
        when(recentMapper.selectByUserAndProcess(7L, 11L)).thenReturn(existing);
        service.recordRecent(7L, 11L);
        verify(recentMapper).updateById(ArgumentMatchers.<BpmLaunchRecent>argThat(v -> v.getLastLaunchTime() != null));
        verify(recentMapper, never()).insert(any(BpmLaunchRecent.class));

        when(recentMapper.selectByUserAndProcess(7L, 12L)).thenReturn(null);
        service.recordRecent(7L, 12L);
        verify(recentMapper).insert(ArgumentMatchers.<BpmLaunchRecent>argThat(v -> v.getUserId().equals(7L)
                && v.getProcessId().equals(12L) && v.getLastLaunchTime() != null));

        service.recordRecent(null, 12L);
        verify(recentMapper, times(2)).selectByUserAndProcess(any(), any());
    }
}
