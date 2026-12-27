package com.shengyu.module.platform.controller.platform.sms;

import com.shengyu.framework.common.pojo.CommonResult;
import com.shengyu.framework.common.pojo.PageResult;
import com.shengyu.framework.common.util.object.BeanUtils;
import com.shengyu.module.platform.controller.platform.sms.vo.channel.SmsChannelPageReqVO;
import com.shengyu.module.platform.controller.platform.sms.vo.channel.SmsChannelRespVO;
import com.shengyu.module.platform.controller.platform.sms.vo.channel.SmsChannelSaveReqVO;
import com.shengyu.module.platform.controller.platform.sms.vo.channel.SmsChannelSimpleRespVO;
import com.shengyu.module.platform.dal.dataobject.sms.SmsChannelDO;
import com.shengyu.module.platform.service.sms.SmsChannelService;
import io.swagger.v3.oas.annotations.Operation;
import io.swagger.v3.oas.annotations.Parameter;
import io.swagger.v3.oas.annotations.tags.Tag;
import org.springframework.security.access.prepost.PreAuthorize;
import org.springframework.web.bind.annotation.*;

import jakarta.annotation.Resource;
import jakarta.validation.Valid;
import java.util.Comparator;
import java.util.List;

import static com.shengyu.framework.common.pojo.CommonResult.success;

@Tag(name = "管理后台 - 短信渠道")
@RestController
@RequestMapping("system/sms-channel")
public class SmsChannelController {

    @Resource
    private SmsChannelService smsChannelService;
    @Resource
    private com.shengyu.framework.web.core.demo.DemoSecretMasker demoSecretMasker;

    @PostMapping("/create")
    @Operation(summary = "创建短信渠道")
    @PreAuthorize("@ps.hasPermission('system:sms-channel:create')")
    public CommonResult<Long> createSmsChannel(@Valid @RequestBody SmsChannelSaveReqVO createReqVO) {
        return success(smsChannelService.createSmsChannel(createReqVO));
    }

    @PutMapping("/update")
    @Operation(summary = "更新短信渠道")
    @PreAuthorize("@ps.hasPermission('system:sms-channel:update')")
    public CommonResult<Boolean> updateSmsChannel(@Valid @RequestBody SmsChannelSaveReqVO updateReqVO) {
        smsChannelService.updateSmsChannel(updateReqVO);
        return success(true);
    }

    @DeleteMapping("/delete")
    @Operation(summary = "删除短信渠道")
    @Parameter(name = "id", description = "编号", required = true)
    @PreAuthorize("@ps.hasPermission('system:sms-channel:delete')")
    public CommonResult<Boolean> deleteSmsChannel(@RequestParam("id") Long id) {
        smsChannelService.deleteSmsChannel(id);
        return success(true);
    }

    @DeleteMapping("/delete-list")
    @Operation(summary = "批量删除短信渠道")
    @Parameter(name = "ids", description = "编号列表", required = true)
    @PreAuthorize("@ps.hasPermission('system:sms-channel:delete')")
    public CommonResult<Boolean> deleteSmsChannelList(@RequestParam("ids") List<Long> ids) {
        if (ids != null) {
            ids.forEach(smsChannelService::deleteSmsChannel);
        }
        return success(true);
    }

    @GetMapping("/get")
    @Operation(summary = "获得短信渠道")
    @Parameter(name = "id", description = "编号", required = true, example = "1024")
    @PreAuthorize("@ps.hasPermission('system:sms-channel:query')")
    public CommonResult<SmsChannelRespVO> getSmsChannel(@RequestParam("id") Long id) {
        SmsChannelDO channel = smsChannelService.getSmsChannel(id);
        SmsChannelRespVO resp = BeanUtils.toBean(channel, SmsChannelRespVO.class);
        demoSecretMasker.maskField(resp, SmsChannelRespVO::getApiKey, SmsChannelRespVO::setApiKey);
        return success(demoSecretMasker.maskField(resp, SmsChannelRespVO::getApiSecret, SmsChannelRespVO::setApiSecret));
    }

    @GetMapping("/page")
    @Operation(summary = "获得短信渠道分页")
    @PreAuthorize("@ps.hasPermission('system:sms-channel:query')")
    public CommonResult<PageResult<SmsChannelRespVO>> getSmsChannelPage(@Valid SmsChannelPageReqVO pageVO) {
        PageResult<SmsChannelDO> pageResult = smsChannelService.getSmsChannelPage(pageVO);
        PageResult<SmsChannelRespVO> resp = BeanUtils.toBean(pageResult, SmsChannelRespVO.class);
        demoSecretMasker.maskFields(resp.getList(), SmsChannelRespVO::getApiKey, SmsChannelRespVO::setApiKey);
        demoSecretMasker.maskFields(resp.getList(), SmsChannelRespVO::getApiSecret, SmsChannelRespVO::setApiSecret);
        return success(resp);
    }

    @GetMapping({"/list-all-simple", "/simple-list"})
    @Operation(summary = "获得短信渠道精简列表", description = "包含被禁用的短信渠道")
    public CommonResult<List<SmsChannelSimpleRespVO>> getSimpleSmsChannelList() {
        List<SmsChannelDO> list = smsChannelService.getSmsChannelList();
        list.sort(Comparator.comparing(SmsChannelDO::getId));
        return success(BeanUtils.toBean(list, SmsChannelSimpleRespVO.class));
    }

}
