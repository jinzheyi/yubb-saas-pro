package com.shengyu.module.infra.framework.file.config;

import lombok.Data;
import org.springframework.boot.context.properties.ConfigurationProperties;
import org.springframework.stereotype.Component;

import java.util.Arrays;
import java.util.HashSet;
import java.util.Set;

/**
 * 文件上传安全校验配置
 *
 * @author 圣钰科技
 */
@Component
@ConfigurationProperties(prefix = "shengyu.file.upload")
@Data
public class FileUploadProperties {

    /**
     * 单文件大小上限（字节），默认 50MB
     */
    private long maxSize = 50L * 1024 * 1024;

    /**
     * 禁止上传的扩展名（小写，不含点）
     */
    private Set<String> deniedExtensions = new HashSet<>(Arrays.asList(
            "exe", "bat", "cmd", "com", "msi", "scr", "pif", "sh", "bash", "zsh",
            "ps1", "vbs", "vbe", "jar", "war", "jsp", "jspx", "php", "phtml",
            "asp", "aspx", "cer", "hta", "dll", "reg", "lnk"));

    /**
     * 允许上传的扩展名白名单（小写，不含点）；为空表示不启用白名单，仅走黑名单
     */
    private Set<String> allowedExtensions = new HashSet<>();

    /**
     * 读取文件时是否校验路径已在文件表中登记（防止猜测路径读取任意文件），默认开启
     */
    private boolean validateDownloadPath = true;
}
