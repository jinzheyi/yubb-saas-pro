package com.shengyu.module.system.controller.app.im.vo.sticker;

import io.swagger.v3.oas.annotations.media.Schema;
import lombok.AllArgsConstructor;
import lombok.Builder;
import lombok.Data;
import lombok.NoArgsConstructor;

import java.util.List;

@Schema(description = "移动端 - 斗图表情 Response VO")
@Data
@Builder
@NoArgsConstructor
@AllArgsConstructor
public class AppImMemeRespVO {

    @Schema(description = "表情唯一ID", example = "meme_1001")
    private String id;

    @Schema(description = "标题/关键词", example = "摸鱼")
    private String title;

    @Schema(description = "图片URL", example = "https://cdn.example.com/im/meme/moyu.gif")
    private String url;

    @Schema(description = "缩略图URL", example = "https://cdn.example.com/im/meme/moyu_thumb.gif")
    private String thumbUrl;

    @Schema(description = "宽度", example = "200")
    private Integer width;

    @Schema(description = "高度", example = "200")
    private Integer height;

    @Schema(description = "媒体类型", example = "image/gif")
    private String mimeType;

    @Schema(description = "分类", example = "摸鱼")
    private String category;

    @Schema(description = "关联标签列表", example = "[\"摸鱼\", \"打工人\", \"上班\"]")
    private List<String> tags;
}
