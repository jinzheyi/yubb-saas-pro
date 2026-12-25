package com.shengyu.module.bpm.controller.admin;

import com.shengyu.framework.common.exception.ServiceException;
import com.shengyu.framework.common.pojo.CommonResult;
import com.shengyu.framework.security.core.LoginUser;
import com.shengyu.module.bpm.controller.admin.vo.vo.BpmLaunchOverviewVO;
import com.shengyu.module.bpm.framework.bpm.UserSession;
import com.shengyu.module.bpm.service.IBpmLaunchFavoriteService;
import io.swagger.v3.oas.annotations.Operation;
import io.swagger.v3.oas.annotations.Parameter;
import io.swagger.v3.oas.annotations.tags.Tag;
import org.springframework.web.bind.annotation.*;

import jakarta.annotation.Resource;
import java.util.Objects;

import static com.shengyu.framework.common.pojo.CommonResult.success;

/**
 * 流程发起快捷入口（收藏 / 最近发起）Controller
 *
 * @author 圣钰科技
 */
@Tag(name = "管理后台 - 流程发起快捷入口")
@RestController
@RequestMapping("/bpm/launch-favorite")
public class BpmLaunchFavoriteController {

    @Resource
    private IBpmLaunchFavoriteService bpmLaunchFavoriteService;

    @GetMapping("/overview")
    @Operation(summary = "获取当前用户的收藏与最近发起")
    public CommonResult<BpmLaunchOverviewVO> getOverview() {
        return success(bpmLaunchFavoriteService.getOverview(requireUserId()));
    }

    @PostMapping("/toggle")
    @Operation(summary = "收藏或取消收藏流程")
    @Parameter(name = "processId", description = "流程模型编号", required = true)
    public CommonResult<Boolean> toggleFavorite(@RequestParam("processId") Long processId) {
        return success(bpmLaunchFavoriteService.toggleFavorite(requireUserId(), processId));
    }

    @PostMapping("/record-recent")
    @Operation(summary = "记录最近一次发起")
    @Parameter(name = "processId", description = "流程模型编号", required = true)
    public CommonResult<Boolean> recordRecent(@RequestParam("processId") Long processId) {
        LoginUser loginUser = UserSession.getLoginUser();
        if (loginUser != null) {
            bpmLaunchFavoriteService.recordRecent(loginUser.getId(), processId);
        }
        return success(true);
    }

    private Long requireUserId() {
        LoginUser loginUser = UserSession.getLoginUser();
        if (loginUser == null || loginUser.getId() == null) {
            throw new ServiceException(401, "请先登录");
        }
        return loginUser.getId();
    }
}
