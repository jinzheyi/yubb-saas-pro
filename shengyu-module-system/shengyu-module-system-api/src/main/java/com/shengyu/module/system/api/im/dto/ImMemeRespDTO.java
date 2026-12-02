package com.shengyu.module.system.api.im.dto;

import lombok.Data;

import java.time.LocalDateTime;

/**
 * 斗图表情 Response DTO
 */
@Data
public class ImMemeRespDTO {

    private Long id;
    private String title;
    private String url;
    private String thumbUrl;
    private Integer width;
    private Integer height;
    private String mimeType;
    private String tags;
    private Integer sortNo;
    private Long usageCount;
    private Integer status;
    private LocalDateTime createTime;
}
