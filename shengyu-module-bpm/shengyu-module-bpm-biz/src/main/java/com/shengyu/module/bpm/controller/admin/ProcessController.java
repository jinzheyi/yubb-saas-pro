package com.shengyu.module.bpm.controller.admin;

import com.baomidou.mybatisplus.extension.plugins.pagination.Page;
import javax.validation.groups.Default;
import com.shengyu.framework.common.pojo.CommonResult;
import com.shengyu.module.bpm.framework.bpm.FlowHelper;
import com.shengyu.module.bpm.controller.admin.vo.dto.FlwCategorySortDTO;
import com.shengyu.module.bpm.controller.admin.vo.dto.BpmProcessDTO;
import com.shengyu.module.bpm.controller.admin.vo.dto.BpmProcessHistoryDTO;
import com.shengyu.module.bpm.controller.admin.vo.dto.ListCategoryDTO;
import com.shengyu.module.bpm.controller.admin.vo.dto.ProcessStartDTO;
import com.shengyu.module.bpm.controller.admin.vo.vo.BpmProcessCategoryVO;
import com.shengyu.framework.bpm.core.core.ApiController;
import com.shengyu.framework.bpm.core.entity.BpmProcess;
import com.shengyu.module.bpm.service.IBpmProcessService;
import com.shengyu.framework.bpm.core.core.PageParam;
import io.swagger.v3.oas.annotations.tags.Tag;
import io.swagger.v3.oas.annotations.Operation;
import io.swagger.v3.oas.annotations.Parameter;
import java.util.List;
import lombok.AllArgsConstructor;
import org.springframework.validation.annotation.Validated;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PathVariable;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.RequestBody;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RequestParam;
import org.springframework.web.bind.annotation.RestController;

/**
 * 流程定义 前端控制器
 *
 * @author 圣钰科技
 * @since 2023-09-07
 */
@Tag(name = "流程定义")
@RestController
@AllArgsConstructor
@RequestMapping("/bpm/process")
public class ProcessController extends ApiController {
    private IBpmProcessService flwProcessService;
    @Operation(summary ="历史分页列表")
    //@RequiresPermissions("flw:process:page")
    @PostMapping("/page-history")
    public CommonResult<Page<BpmProcess>> getPageHistory(@RequestBody PageParam<BpmProcessHistoryDTO> dto) {
        return CommonResult.success(flwProcessService.pageHistory(dto.page(), dto.getData()));
    }
    @Operation(summary ="获取所有分类流程定义列表")
    //@RequiresPermissions("flw:process:listCategory")
    @PostMapping("/list-category")
    public CommonResult<List<BpmProcessCategoryVO>> listCategory(@RequestBody(required = false) ListCategoryDTO dto) {
        return CommonResult.success(flwProcessService.listCategoryAll(dto != null ? dto : new ListCategoryDTO()));
    }
    @Operation(summary ="获取可发起分类流程定义列表")
    //@RequiresPermissions("flw:process:listLaunch")
    @PostMapping("/list-launch")
    public CommonResult<List<BpmProcessCategoryVO>> listLaunch(@RequestBody(required = false) ListCategoryDTO dto) {
        return CommonResult.success(flwProcessService.listLaunch(dto != null ? dto : new ListCategoryDTO()));
    }
    @Operation(summary ="查询满足条件前10条子流程列表")
    //@RequiresPermissions("flw:process:listStart")
    @PostMapping("/list-child-top10")
    public CommonResult<List<BpmProcess>> listChildTop10(@RequestParam(required = false) @Parameter(description = "keyword", name = "关键词") String keyword) {
        return CommonResult.success(flwProcessService.listChildTop10(keyword));
    }
    @Operation(summary ="发起流程")
    //@RequiresPermissions("flw:process:launch")
    @PostMapping("/launch")
    public CommonResult<Boolean> launchProcess(@RequestBody @Validated ProcessStartDTO dto) {
        return CommonResult.success(flwProcessService.launchProcess(dto, FlowHelper.getBpmCreator(), false) != null);
    }
    @Operation(summary ="根据 id 获取模型")
    //@RequiresPermissions("flw:process:nodeModel")
    @PostMapping("/node-model")
    public CommonResult<String> nodeModel(@RequestParam @Parameter(description = "id", name = "流程ID") Long id) {
        return CommonResult.success(flwProcessService.getNodeModelById(id));
    }
    @Operation(summary ="查询 id 信息")
    //@RequiresPermissions("flw:process:get")
    @GetMapping("/get")
    public CommonResult<BpmProcessDTO> get(@RequestParam @Parameter(description = "id", name = "流程ID") Long id) {
        return CommonResult.success(flwProcessService.getDtoById(id));
    }
    @Operation(summary ="查询 key 业务流程信息")
    //@RequiresPermissions("flw:process:business")
    @GetMapping("/business")
    public CommonResult<BpmProcessDTO> business(@RequestParam @Parameter(description = "key", name = "流程KEY") String key) {
        return CommonResult.success(flwProcessService.getDtoByKey(key));
    }
    @Operation(summary ="查询 id 克隆流程定义信息")
    //@RequiresPermissions("flw:process:clone")
    @GetMapping("/clone")
    public CommonResult<Boolean> clone(@RequestParam @Parameter(description = "id", name = "流程ID") Long id) {
        return CommonResult.success(flwProcessService.cloneById(id));
    }
    @Operation(summary ="创建添加")
    //@RequiresPermissions("flw:process:create")
    @PostMapping("/create")
    public CommonResult<Long> create(@Validated @RequestBody BpmProcessDTO dto) {
        return CommonResult.success(flwProcessService.saveDto(dto));
    }
    @Operation(summary ="根据流程定义ID删除流程定义相关信息")
    //@RequiresPermissions("flw:process:delete")
    @PostMapping("/delete")
    public CommonResult<Boolean> delete(@RequestParam @Parameter(description = "id", name = "主键ID") Long id) {
        return CommonResult.success(flwProcessService.removeProcessInfo(id));
    }
    @Operation(summary ="流程排序")
    //@RequiresPermissions("flw:process:sort")
    @PostMapping("/sort")
    public CommonResult<Boolean> sort(@Validated(Default.class) @RequestBody List<FlwCategorySortDTO> dtoList) {
        return CommonResult.success(flwProcessService.sort(dtoList));
    }
    @Operation(summary ="根据流程定义ID更新流程状态")
    //@RequiresPermissions("flw:process:updateSate")
    @PostMapping("/update-state-{id}")
    public CommonResult<Boolean> updateSate(@PathVariable("id") @Parameter(description = "id", name = "主键ID") Long id,
      @RequestParam @Parameter(description = "state", name = "流程状态 0，不可用 1，可用") Integer state) {
        return CommonResult.success(flwProcessService.updateSateById(id, state));
    }
    @Operation(summary ="根据指定ID签出历史流程")
    //@RequiresPermissions("flw:process:checkout")
    @PostMapping("/checkout")
    public CommonResult<Boolean> checkout(@RequestParam @Parameter(description = "id", name = "流程ID") Long id) {
        return CommonResult.success(flwProcessService.checkoutById(id));
    }

}
