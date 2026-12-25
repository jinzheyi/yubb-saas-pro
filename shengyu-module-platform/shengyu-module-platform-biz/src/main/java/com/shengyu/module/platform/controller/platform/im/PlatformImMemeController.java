package com.shengyu.module.platform.controller.platform.im;

import cn.hutool.core.io.IoUtil;
import cn.hutool.core.util.StrUtil;
import com.shengyu.framework.common.pojo.CommonResult;
import com.shengyu.framework.common.pojo.PageResult;
import com.shengyu.module.infra.api.file.FileApi;
import com.shengyu.module.system.api.im.ImMemeApi;
import com.shengyu.module.system.api.im.dto.ImMemeCreateReqDTO;
import com.shengyu.module.system.api.im.dto.ImMemeInitImportRespDTO;
import com.shengyu.module.system.api.im.dto.ImMemePageReqDTO;
import com.shengyu.module.system.api.im.dto.ImMemeRespDTO;
import com.shengyu.module.system.api.im.dto.ImMemeUpdateReqDTO;
import io.swagger.v3.oas.annotations.Operation;
import io.swagger.v3.oas.annotations.Parameter;
import io.swagger.v3.oas.annotations.tags.Tag;
import org.springframework.security.access.prepost.PreAuthorize;
import org.springframework.validation.annotation.Validated;
import org.springframework.web.bind.annotation.DeleteMapping;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.PutMapping;
import org.springframework.web.bind.annotation.RequestBody;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RequestParam;
import org.springframework.web.bind.annotation.RestController;
import org.springframework.web.multipart.MultipartFile;

import jakarta.annotation.Resource;
import javax.imageio.ImageIO;
import jakarta.validation.Valid;
import java.awt.image.BufferedImage;
import java.io.ByteArrayInputStream;
import java.util.HashMap;
import java.util.Map;

import static com.shengyu.framework.common.pojo.CommonResult.success;

@Tag(name = "平台管理后台 - 斗图表情管理")
@RestController
@RequestMapping("/system/im-meme")
@Validated
public class PlatformImMemeController {

    @Resource
    private ImMemeApi imMemeApi;

    @Resource
    private FileApi fileApi;

    @GetMapping("/page")
    @Operation(summary = "获得斗图表情分页")
    @PreAuthorize("@ps.hasPermission('system:im-meme:query')")
    public CommonResult<PageResult<ImMemeRespDTO>> getMemePage(@Valid ImMemePageReqDTO pageReqDTO) {
        return success(imMemeApi.getMemePage(pageReqDTO));
    }

    @GetMapping("/get")
    @Operation(summary = "获得斗图表情详情")
    @Parameter(name = "id", description = "编号", required = true, example = "1")
    @PreAuthorize("@ps.hasPermission('system:im-meme:query')")
    public CommonResult<ImMemeRespDTO> getMeme(@RequestParam("id") Long id) {
        return success(imMemeApi.getMeme(id));
    }

    @PostMapping("/create")
    @Operation(summary = "创建斗图表情")
    @PreAuthorize("@ps.hasPermission('system:im-meme:create')")
    public CommonResult<Long> createMeme(@Valid @RequestBody ImMemeCreateReqDTO createReqDTO) {
        return success(imMemeApi.createMeme(createReqDTO));
    }

    @PutMapping("/update")
    @Operation(summary = "更新斗图表情")
    @PreAuthorize("@ps.hasPermission('system:im-meme:update')")
    public CommonResult<Boolean> updateMeme(@Valid @RequestBody ImMemeUpdateReqDTO updateReqDTO) {
        imMemeApi.updateMeme(updateReqDTO);
        return success(true);
    }

    @PutMapping("/update-status")
    @Operation(summary = "修改斗图表情状态")
    @PreAuthorize("@ps.hasPermission('system:im-meme:update')")
    public CommonResult<Boolean> updateMemeStatus(@RequestParam("id") Long id,
                                                  @RequestParam("status") Integer status) {
        imMemeApi.updateMemeStatus(id, status);
        return success(true);
    }

    @DeleteMapping("/delete")
    @Operation(summary = "删除斗图表情")
    @Parameter(name = "id", description = "编号", required = true, example = "1")
    @PreAuthorize("@ps.hasPermission('system:im-meme:delete')")
    public CommonResult<Boolean> deleteMeme(@RequestParam("id") Long id) {
        imMemeApi.deleteMeme(id);
        return success(true);
    }

    @PostMapping("/upload-image")
    @Operation(summary = "上传斗图表情图片", description = "按当前主文件配置上传并返回 URL 与图片尺寸")
    @PreAuthorize("@ps.hasAnyPermissions('system:im-meme:create', 'system:im-meme:update')")
    public CommonResult<Map<String, Object>> uploadImage(@RequestParam("file") MultipartFile file) throws Exception {
        byte[] content = IoUtil.readBytes(file.getInputStream());
        String fileName = StrUtil.blankToDefault(file.getOriginalFilename(), "meme.jpg");
        String mimeType = StrUtil.blankToDefault(file.getContentType(), "image/jpeg");
        String url = fileApi.createFile(content, fileName, "im-meme", mimeType);

        int width = 0;
        int height = 0;
        try (ByteArrayInputStream bais = new ByteArrayInputStream(content)) {
            BufferedImage img = ImageIO.read(bais);
            if (img != null) {
                width = img.getWidth();
                height = img.getHeight();
            }
        } catch (Exception ignore) {
        }

        Map<String, Object> result = new HashMap<>(4);
        result.put("url", url);
        result.put("mimeType", mimeType);
        result.put("width", width);
        result.put("height", height);
        return success(result);
    }

    @PostMapping("/init-import")
    @Operation(summary = "初始化导入斗图表情包资源", description = "从 Gitee 导入精选斗图资源并通过主文件配置上传")
    @PreAuthorize("@ps.hasPermission('system:im-meme:import')")
    public CommonResult<ImMemeInitImportRespDTO> initImport() {
        return success(imMemeApi.initImportFromGitee());
    }
}
