package com.shengyu.module.bpm.controller.admin;

import com.baomidou.mybatisplus.extension.plugins.pagination.Page;
import com.shengyu.framework.common.pojo.CommonResult;
import com.shengyu.module.bpm.framework.bpm.UserSession;
import com.shengyu.module.bpm.controller.admin.vo.dto.BpmProcessInstanceDTO;
import com.shengyu.module.bpm.controller.admin.vo.vo.BpmInstanceSimpleVO;
import com.shengyu.module.bpm.controller.admin.vo.vo.BpmInstanceVO;
import com.shengyu.module.bpm.service.IBpmProcessService;
import com.shengyu.module.bpm.service.IBpmProcessTaskService;
import com.shengyu.framework.bpm.core.core.ApiController;
import com.shengyu.framework.bpm.core.core.PageParam;
import com.shengyu.framework.bpm.common.util.BpmAssert;
import io.swagger.v3.oas.annotations.tags.Tag;
import io.swagger.v3.oas.annotations.Operation;
import io.swagger.v3.oas.annotations.Parameter;
import java.util.List;
import jakarta.annotation.Resource;
import jakarta.validation.constraints.NotEmpty;
import org.apache.commons.lang3.ObjectUtils;
import com.shengyu.framework.security.core.LoginUser;
import org.springframework.validation.annotation.Validated;
import org.springframework.web.bind.annotation.PathVariable;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.RequestBody;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RestController;

/**
 * 流程实例 前端控制器
 *
 * @author 圣钰科技
 * @since 2023-09-07
 */
@Tag(name = "属于我得流程实例")
@Validated
@RestController
@RequestMapping("/bpm/process-instance")
public class ProcessInstanceController extends ApiController {
    @Resource
    private IBpmProcessService flwProcessService;
    @Resource
    private IBpmProcessTaskService flwProcessTaskService;
    @Operation(summary ="属于我得流程实例分页列表")
//    @RequiresPermissions("flw:processInstance:page")
    @PostMapping("/page")
    public CommonResult<Page<BpmInstanceVO>> pageInstance(@RequestBody PageParam<BpmProcessInstanceDTO> dto) {
        return CommonResult.success(flwProcessService.pageMyInstance(dto.page(), dto.getData()));
    }
    @Operation(summary ="流程实例基本信息")
    //@RequiresPermissions("flw:processInstance:approvalInstance")
    @PostMapping("/approval-instance/{instanceId}")
    public CommonResult<BpmInstanceSimpleVO> approvalInstance(@PathVariable("instanceId") @Parameter(description = "instanceId", name = "流程实例ID") Long instanceId) {
        return CommonResult.success(flwProcessTaskService.approvalInstance(instanceId));
    }
    @Operation(summary ="根据流程实例ID删除审流程实例")
    //@RequiresPermissions("flw:processInstance:remove")
    @PostMapping("/remove")
    public CommonResult<Boolean> remove(@NotEmpty @RequestBody List<Long> instanceIds) {
        LoginUser userSession = UserSession.getLoginUser();
        BpmAssert.isTrue(ObjectUtils.isEmpty(userSession), "用户未登录");
        return CommonResult.success(flwProcessService.removeProcessByInstanceIds(instanceIds, String.valueOf(userSession.getId()), false));
    }

}
