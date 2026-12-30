package com.shengyu.module.bpm.controller.app;

import com.shengyu.framework.common.pojo.CommonResult;
import com.shengyu.module.bpm.controller.admin.BpmUserSignatureController;
import com.shengyu.module.bpm.dal.dataobject.BpmUserSignatureDO;
import io.swagger.v3.oas.annotations.Operation;
import io.swagger.v3.oas.annotations.tags.Tag;
import jakarta.annotation.Resource;
import org.springframework.validation.annotation.Validated;
import org.springframework.web.bind.annotation.*;

import java.util.List;
import java.util.Map;

/**
 * App 端个人电子签章与用户上下文 Controller（自动挂载于 /app-api/bpm/signature/**）
 */
@Tag(name = "App 端 BPM 个人电子签章")
@RestController
@RequestMapping("/bpm/signature")
@Validated
public class AppBpmUserSignatureController {

    @Resource
    private BpmUserSignatureController delegate;

    @Operation(summary = "获取当前登录用户上下文（姓名/部门/岗位/手机）")
    @GetMapping("/user-context")
    public CommonResult<Map<String, Object>> userContext() {
        return delegate.userContext();
    }

    @Operation(summary = "获取我的电子签章列表")
    @GetMapping("/my-list")
    public CommonResult<List<BpmUserSignatureDO>> myList() {
        return delegate.myList();
    }

    @Operation(summary = "获取我的默认电子签章")
    @GetMapping("/my-default")
    public CommonResult<BpmUserSignatureDO> myDefault() {
        return delegate.myDefault();
    }

    @Operation(summary = "保存个人电子签章")
    @PostMapping("/save")
    public CommonResult<Long> save(@RequestBody BpmUserSignatureDO signature) {
        return delegate.save(signature);
    }

    @Operation(summary = "删除个人电子签章")
    @DeleteMapping("/delete")
    public CommonResult<Boolean> delete(@RequestParam("id") Long id) {
        return delegate.delete(id);
    }

    @Operation(summary = "设为默认电子签章")
    @PostMapping("/set-default")
    public CommonResult<Boolean> setDefault(@RequestParam("id") Long id) {
        return delegate.setDefault(id);
    }
}
