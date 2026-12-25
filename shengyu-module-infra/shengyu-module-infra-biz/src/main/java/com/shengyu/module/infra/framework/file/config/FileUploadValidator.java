package com.shengyu.module.infra.framework.file.config;

import cn.hutool.core.io.FileUtil;
import cn.hutool.core.util.StrUtil;
import com.shengyu.framework.common.exception.ServiceException;
import org.springframework.stereotype.Component;

import jakarta.annotation.Resource;
import java.util.Locale;
import java.util.Set;
import java.util.stream.Collectors;

/**
 * 文件上传安全校验器：服务端统一校验文件大小与扩展名，防止绕过前端限制上传危险文件
 *
 * @author 圣钰科技
 */
@Component
public class FileUploadValidator {

    @Resource
    private FileUploadProperties properties;

    @org.springframework.beans.factory.annotation.Autowired(required = false)
    private com.shengyu.module.infra.service.config.ConfigService configService;

    private long getEffectiveMaxSize() {
        if (configService != null) {
            com.shengyu.module.infra.dal.dataobject.config.ConfigDO cfg = configService.getConfigByKey("file.upload.max-size-mb");
            if (cfg != null && StrUtil.isNotBlank(cfg.getValue())) {
                try {
                    long mb = Long.parseLong(cfg.getValue().trim());
                    return mb <= 0 ? 0L : mb * 1024L * 1024L;
                } catch (NumberFormatException ignored) {
                }
            }
        }
        return properties.getMaxSize();
    }

    /**
     * 校验上传内容（内存字节）与文件名
     */
    public void validate(byte[] content, String name) {
        if (content == null || content.length == 0) {
            throw new ServiceException(400, "上传文件不能为空");
        }
        validateSize((long) content.length);
        validateExtension(name);
    }

    /**
     * 校验上传大小（分片上传初始化时只有大小没有内容）与文件名
     */
    public void validate(Long size, String name) {
        if (size != null) {
            validateSize(size);
        }
        validateExtension(name);
    }

    /**
     * 校验文件大小上限
     */
    public void validateSize(long size) {
        long maxSize = getEffectiveMaxSize();
        if (maxSize > 0 && size > maxSize) {
            throw new ServiceException(400, String.format("文件大小超出限制，最大允许 %s", formatSize(maxSize)));
        }
    }

    /**
     * 消毒存储目录：过滤路径穿越片段（. / ..）、反斜杠、开头与连续斜杠，
     * 只保留安全的多级目录片段；无有效片段时返回 null
     */
    public String sanitizeDirectory(String directory) {
        if (StrUtil.isBlank(directory)) {
            return null;
        }
        String joined = java.util.Arrays.stream(directory.trim().replace("\\", "/").split("/"))
                .filter(seg -> !seg.isEmpty() && !".".equals(seg) && !"..".equals(seg))
                .collect(Collectors.joining("/"));
        return StrUtil.isBlank(joined) ? null : joined;
    }

    /**
     * 校验扩展名：黑名单优先，白名单非空时再校验白名单
     */
    public void validateExtension(String name) {
        if (StrUtil.isBlank(name)) {
            if (!properties.getAllowedExtensions().isEmpty()) {
                throw new ServiceException(400, "上传文件缺少文件名或扩展名，不允许上传");
            }
            return;
        }
        String ext = FileUtil.extName(name) == null ? null
                : FileUtil.extName(name).toLowerCase(Locale.ROOT);
        if (StrUtil.isBlank(ext)) {
            if (!properties.getAllowedExtensions().isEmpty()) {
                throw new ServiceException(400, "上传文件缺少扩展名，不允许上传");
            }
            return;
        }
        if (properties.getDeniedExtensions().contains(ext)) {
            throw new ServiceException(400, "不支持上传该类型文件（." + ext + "）");
        }
        Set<String> allowed = properties.getAllowedExtensions();
        if (!allowed.isEmpty() && !allowed.contains(ext)) {
            String allowedText = allowed.stream().map(e -> "." + e).sorted().collect(Collectors.joining("、"));
            throw new ServiceException(400, "仅支持上传以下类型文件：" + allowedText);
        }
    }

    private String formatSize(long bytes) {
        if (bytes >= 1024 * 1024) {
            return (bytes / (1024 * 1024)) + "MB";
        }
        if (bytes >= 1024) {
            return (bytes / 1024) + "KB";
        }
        return bytes + "B";
    }
}
