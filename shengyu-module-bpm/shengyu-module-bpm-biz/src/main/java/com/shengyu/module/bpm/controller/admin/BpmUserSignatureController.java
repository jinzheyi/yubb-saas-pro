package com.shengyu.module.bpm.controller.admin;

import com.shengyu.framework.common.pojo.CommonResult;
import com.shengyu.framework.security.core.util.SecurityFrameworkUtils;
import com.shengyu.module.bpm.dal.dataobject.BpmUserSignatureDO;
import com.shengyu.module.bpm.dal.mysql.BpmQueryMapper;
import com.shengyu.module.bpm.framework.bpm.BpmSystemUserHelper;
import com.shengyu.module.bpm.service.IBpmUserSignatureService;
import com.shengyu.module.system.api.dept.dto.DeptRespDTO;
import com.shengyu.module.system.api.user.dto.AdminUserRespDTO;
import io.swagger.v3.oas.annotations.Operation;
import io.swagger.v3.oas.annotations.tags.Tag;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.web.bind.annotation.*;

import jakarta.annotation.Resource;
import java.util.HashMap;
import java.util.List;
import java.util.Map;
import java.util.stream.Collectors;

/**
 * BPM 个人电子签章与用户上下文 Controller（面向所有已登录员工自用）
 */
@Tag(name = "BPM 个人电子签章")
@RestController
@RequestMapping("/bpm/signature")
public class BpmUserSignatureController {

    @Resource
    private IBpmUserSignatureService signatureService;
    @Autowired(required = false)
    private BpmSystemUserHelper bpmSystemUserHelper;
    @Autowired(required = false)
    private BpmQueryMapper bpmQueryMapper;

    @Operation(summary = "获取当前登录用户上下文（姓名/部门/岗位/手机）")
    @GetMapping("/user-context")
    public CommonResult<Map<String, Object>> userContext() {
        Long userId = SecurityFrameworkUtils.getLoginUserId();
        Map<String, Object> ctx = new HashMap<>(8);
        ctx.put("userId", userId);
        if (userId != null && bpmSystemUserHelper != null) {
            AdminUserRespDTO user = bpmSystemUserHelper.getUser(String.valueOf(userId));
            if (user != null) {
                ctx.put("nickname", user.getNickname());
                ctx.put("username", user.getUsername());
                ctx.put("mobile", user.getMobile());
                ctx.put("avatar", user.getAvatar());
                ctx.put("deptId", user.getDeptId());
                String deptName = "";
                if (bpmQueryMapper != null) {
                    List<String> deptNamesList = bpmQueryMapper.selectDeptNamesByUserId(userId);
                    if (deptNamesList != null && !deptNamesList.isEmpty()) {
                        deptName = deptNamesList.stream()
                                .filter(n -> n != null && !n.isEmpty())
                                .distinct()
                                .collect(Collectors.joining("、"));
                    }
                }
                if (deptName.isEmpty() && user.getDeptId() != null) {
                    DeptRespDTO dept = bpmSystemUserHelper.getDept(user.getDeptId());
                    deptName = dept != null && dept.getName() != null ? dept.getName() : "";
                }
                ctx.put("deptName", deptName);
                if (bpmQueryMapper != null) {
                    List<String> postNamesList = bpmQueryMapper.selectPostNamesByUserId(userId);
                    String postNames = postNamesList == null ? "" : postNamesList.stream()
                            .filter(n -> n != null && !n.isEmpty())
                            .collect(Collectors.joining("、"));
                    ctx.put("postName", postNames);
                } else {
                    ctx.put("postName", "");
                }
            }
        }
        return CommonResult.success(ctx);
    }

    @Operation(summary = "获取我的电子签章列表")
    @GetMapping("/my-list")
    public CommonResult<List<BpmUserSignatureDO>> myList() {
        Long userId = SecurityFrameworkUtils.getLoginUserId();
        return CommonResult.success(signatureService.listMySignatures(userId));
    }

    @Operation(summary = "获取我的默认电子签章")
    @GetMapping("/my-default")
    public CommonResult<BpmUserSignatureDO> myDefault() {
        Long userId = SecurityFrameworkUtils.getLoginUserId();
        return CommonResult.success(signatureService.getDefaultSignature(userId));
    }

    @Operation(summary = "保存个人电子签章")
    @PostMapping("/save")
    public CommonResult<Long> save(@RequestBody BpmUserSignatureDO signature) {
        Long userId = SecurityFrameworkUtils.getLoginUserId();
        return CommonResult.success(signatureService.saveSignature(userId, signature));
    }

    @Operation(summary = "删除个人电子签章")
    @DeleteMapping("/delete")
    public CommonResult<Boolean> delete(@RequestParam("id") Long id) {
        Long userId = SecurityFrameworkUtils.getLoginUserId();
        signatureService.deleteSignature(userId, id);
        return CommonResult.success(true);
    }

    @Operation(summary = "设为默认电子签章")
    @PostMapping("/set-default")
    public CommonResult<Boolean> setDefault(@RequestParam("id") Long id) {
        Long userId = SecurityFrameworkUtils.getLoginUserId();
        signatureService.setDefaultSignature(userId, id);
        return CommonResult.success(true);
    }
}
