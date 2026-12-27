package com.shengyu.module.platform.service.apprelease;

import com.shengyu.framework.common.exception.ServiceException;
import com.shengyu.module.platform.controller.app.apprelease.vo.AppReleaseCheckReqVO;
import com.shengyu.module.platform.controller.app.apprelease.vo.AppReleaseCheckRespVO;
import com.shengyu.module.platform.controller.platform.apprelease.vo.PlatformAppReleaseCreateReqVO;
import com.shengyu.module.platform.controller.platform.apprelease.vo.PlatformAppReleaseUpdateReqVO;
import com.shengyu.module.platform.dal.dataobject.apprelease.PlatformAppReleaseDO;
import com.shengyu.module.platform.dal.mysql.apprelease.PlatformAppReleaseMapper;
import org.junit.jupiter.api.Test;
import org.junit.jupiter.api.extension.ExtendWith;
import org.mockito.InjectMocks;
import org.mockito.Mock;
import org.mockito.junit.jupiter.MockitoExtension;

import static org.junit.jupiter.api.Assertions.*;
import static org.mockito.Mockito.*;

@ExtendWith(MockitoExtension.class)
class PlatformAppReleaseServiceImplTest {

    @InjectMocks
    private PlatformAppReleaseServiceImpl appReleaseService;

    @Mock
    private PlatformAppReleaseMapper appReleaseMapper;

    @Test
    void testCheckAppReleaseNullChannelAndMinSupportedVersionNullSafety() {
        when(appReleaseMapper.selectLatestPublished("shengyu_im", "android", "prod"))
                .thenReturn(null);

        AppReleaseCheckReqVO reqVO = new AppReleaseCheckReqVO();
        reqVO.setAppKey("SHENGYU_IM");
        reqVO.setPlatform("Android");
        reqVO.setChannel(null);
        reqVO.setVersionCode(10);

        AppReleaseCheckRespVO noUpdate = appReleaseService.checkAppRelease(reqVO);
        assertFalse(noUpdate.getHasUpdate());
        assertEquals("NONE", noUpdate.getPromptStrategy());

        PlatformAppReleaseDO latest = new PlatformAppReleaseDO();
        latest.setId(1L);
        latest.setVersionCode(20);
        latest.setForceUpdate(null);
        latest.setMinSupportedVersionCode(null);
        when(appReleaseMapper.selectLatestPublished("shengyu_im", "android", "prod"))
                .thenReturn(latest);

        AppReleaseCheckRespVO normalUpdate = appReleaseService.checkAppRelease(reqVO);
        assertTrue(normalUpdate.getHasUpdate());
        assertFalse(normalUpdate.getForceUpdate());
        assertEquals("NORMAL", normalUpdate.getPromptStrategy());

        latest.setMinSupportedVersionCode(15);
        AppReleaseCheckRespVO forcedByMinSupported = appReleaseService.checkAppRelease(reqVO);
        assertTrue(forcedByMinSupported.getForceUpdate());
        assertEquals("FORCE", forcedByMinSupported.getPromptStrategy());
    }

    @Test
    void testCreateRejectsPatchAndInvalidMinSupportedVersionCode() {
        PlatformAppReleaseCreateReqVO patchReq = new PlatformAppReleaseCreateReqVO();
        patchReq.setAppKey("shengyu_im");
        patchReq.setPlatform("android");
        patchReq.setUpdateType("PATCH");
        patchReq.setVersionCode(20);
        assertThrows(ServiceException.class, () -> appReleaseService.createAppRelease(patchReq));

        PlatformAppReleaseCreateReqVO badMinReq = new PlatformAppReleaseCreateReqVO();
        badMinReq.setAppKey("shengyu_im");
        badMinReq.setPlatform("android");
        badMinReq.setUpdateType("FULL");
        badMinReq.setPackageUrl("https://cdn.example.com/app.apk");
        badMinReq.setVersionCode(20);
        badMinReq.setMinSupportedVersionCode(25);
        assertThrows(ServiceException.class, () -> appReleaseService.createAppRelease(badMinReq));
    }

    @Test
    void testUpdateRejectsPublishedRelease() {
        PlatformAppReleaseDO existing = new PlatformAppReleaseDO();
        existing.setId(9L);
        existing.setStatus("PUBLISHED");
        when(appReleaseMapper.selectById(9L)).thenReturn(existing);

        PlatformAppReleaseUpdateReqVO updateReq = new PlatformAppReleaseUpdateReqVO();
        updateReq.setId(9L);
        updateReq.setAppKey("shengyu_im");
        updateReq.setPlatform("android");
        updateReq.setUpdateType("FULL");
        updateReq.setPackageUrl("https://cdn.example.com/app.apk");
        updateReq.setVersionCode(20);

        assertThrows(ServiceException.class, () -> appReleaseService.updateAppRelease(updateReq));
    }
}
