package com.shengyu.module.system.service.workbench;

import com.shengyu.module.system.controller.app.workbench.vo.AppWorkbenchHomeRespVO;
import com.shengyu.module.system.controller.app.workbench.vo.AppWorkbenchPrefSaveReqVO;
import com.shengyu.module.system.controller.app.workbench.vo.AppWorkbenchSearchRespVO;

/**
 * 移动端工作台聚合 Service
 *
 * @author 圣钰科技
 */
public interface WorkbenchService {

    AppWorkbenchHomeRespVO getHome(Long userId);

    void savePreference(Long userId, AppWorkbenchPrefSaveReqVO reqVO);

    AppWorkbenchSearchRespVO search(Long userId, String keyword);

    long countUnreadNotices(Long userId);

}
