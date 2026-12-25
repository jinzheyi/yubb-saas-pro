package com.shengyu.module.system.api.im.dto;

import lombok.Data;

import jakarta.validation.constraints.NotBlank;
import jakarta.validation.constraints.Size;

/**
 * 斗图表情创建 Request DTO
 */
@Data
public class ImMemeCreateReqDTO {

    @NotBlank(message = "表情标题不能为空")
    @Size(max = 128, message = "表情标题长度不能超过128个字符")
    private String title;

    @NotBlank(message = "图片地址不能为空")
    @Size(max = 512, message = "图片地址长度不能超过512个字符")
    private String url;

    @Size(max = 512, message = "缩略图地址长度不能超过512个字符")
    private String thumbUrl;

    private Integer width;

    private Integer height;

    @Size(max = 32, message = "媒体类型长度不能超过32个字符")
    private String mimeType;

    @Size(max = 512, message = "搜索标签长度不能超过512个字符")
    private String tags;

    private Integer sortNo;

    private Integer status;
}
