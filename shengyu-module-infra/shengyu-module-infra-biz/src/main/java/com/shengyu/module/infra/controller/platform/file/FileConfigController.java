package com.shengyu.module.infra.controller.platform.file;

import com.shengyu.framework.common.pojo.CommonResult;
import com.shengyu.framework.common.pojo.PageResult;
import com.shengyu.framework.common.util.object.BeanUtils;
import com.shengyu.framework.file.core.client.FileClientConfig;
import com.shengyu.framework.file.core.client.ftp.FtpFileClientConfig;
import com.shengyu.framework.file.core.client.s3.S3FileClientConfig;
import com.shengyu.framework.file.core.client.sftp.SftpFileClientConfig;
import com.shengyu.framework.web.core.demo.DemoSecretMasker;
import com.shengyu.module.infra.controller.platform.file.vo.config.FileConfigPageReqVO;
import com.shengyu.module.infra.controller.platform.file.vo.config.FileConfigRespVO;
import com.shengyu.module.infra.controller.platform.file.vo.config.FileConfigSaveReqVO;
import com.shengyu.module.infra.dal.dataobject.file.FileConfigDO;
import com.shengyu.module.infra.service.file.FileConfigService;
import io.swagger.v3.oas.annotations.Operation;
import io.swagger.v3.oas.annotations.Parameter;
import io.swagger.v3.oas.annotations.tags.Tag;
import org.springframework.security.access.prepost.PreAuthorize;
import org.springframework.validation.annotation.Validated;
import org.springframework.web.bind.annotation.*;

import jakarta.annotation.Resource;
import jakarta.validation.Valid;

import static com.shengyu.framework.common.pojo.CommonResult.success;

@Tag(name = "管理后台 - 文件配置")
@RestController
@RequestMapping("/infra/file-config")
@Validated
public class FileConfigController {

    @Resource
    private FileConfigService fileConfigService;
    @Resource
    private DemoSecretMasker demoSecretMasker;

    @PostMapping("/create")
    @Operation(summary = "创建文件配置")
    @PreAuthorize("@ps.hasPermission('infra:file-config:create')")
    public CommonResult<Long> createFileConfig(@Valid @RequestBody FileConfigSaveReqVO createReqVO) {
        return success(fileConfigService.createFileConfig(createReqVO));
    }

    @PutMapping("/update")
    @Operation(summary = "更新文件配置")
    @PreAuthorize("@ps.hasPermission('infra:file-config:update')")
    public CommonResult<Boolean> updateFileConfig(@Valid @RequestBody FileConfigSaveReqVO updateReqVO) {
        fileConfigService.updateFileConfig(updateReqVO);
        return success(true);
    }

    @PutMapping("/update-master")
    @Operation(summary = "更新文件配置为 Master")
    @PreAuthorize("@ps.hasPermission('infra:file-config:update')")
    public CommonResult<Boolean> updateFileConfigMaster(@RequestParam("id") Long id) {
        fileConfigService.updateFileConfigMaster(id);
        return success(true);
    }

    @DeleteMapping("/delete")
    @Operation(summary = "删除文件配置")
    @Parameter(name = "id", description = "编号", required = true)
    @PreAuthorize("@ps.hasPermission('infra:file-config:delete')")
    public CommonResult<Boolean> deleteFileConfig(@RequestParam("id") Long id) {
        fileConfigService.deleteFileConfig(id);
        return success(true);
    }

    @GetMapping("/get")
    @Operation(summary = "获得文件配置")
    @Parameter(name = "id", description = "编号", required = true, example = "1024")
    @PreAuthorize("@ps.hasPermission('infra:file-config:query')")
    public CommonResult<FileConfigRespVO> getFileConfig(@RequestParam("id") Long id) {
        FileConfigDO config = fileConfigService.getFileConfig(id);
        return success(maskFileConfig(BeanUtils.toBean(config, FileConfigRespVO.class)));
    }

    @GetMapping("/page")
    @Operation(summary = "获得文件配置分页")
    @PreAuthorize("@ps.hasPermission('infra:file-config:query')")
    public CommonResult<PageResult<FileConfigRespVO>> getFileConfigPage(@Valid FileConfigPageReqVO pageVO) {
        PageResult<FileConfigDO> pageResult = fileConfigService.getFileConfigPage(pageVO);
        PageResult<FileConfigRespVO> resp = BeanUtils.toBean(pageResult, FileConfigRespVO.class);
        if (resp.getList() != null) {
            resp.getList().forEach(this::maskFileConfig);
        }
        return success(resp);
    }

    private FileConfigRespVO maskFileConfig(FileConfigRespVO resp) {
        if (resp == null || !demoSecretMasker.isDemoEnabled() || resp.getConfig() == null) {
            return resp;
        }
        FileClientConfig cloned = BeanUtils.toBean(resp.getConfig(), resp.getConfig().getClass());
        if (cloned instanceof S3FileClientConfig s3) {
            s3.setAccessKey(demoSecretMasker.mask(s3.getAccessKey()));
            s3.setAccessSecret(demoSecretMasker.mask(s3.getAccessSecret()));
        } else if (cloned instanceof FtpFileClientConfig ftp) {
            ftp.setPassword(demoSecretMasker.mask(ftp.getPassword()));
        } else if (cloned instanceof SftpFileClientConfig sftp) {
            sftp.setPassword(demoSecretMasker.mask(sftp.getPassword()));
        }
        resp.setConfig(cloned);
        return resp;
    }

    @GetMapping("/test")
    @Operation(summary = "测试文件配置是否正确")
    @PreAuthorize("@ps.hasPermission('infra:file-config:query')")
    public CommonResult<String> testFileConfig(@RequestParam("id") Long id) throws Exception {
        String url = fileConfigService.testFileConfig(id);
        return success(url);
    }
}
