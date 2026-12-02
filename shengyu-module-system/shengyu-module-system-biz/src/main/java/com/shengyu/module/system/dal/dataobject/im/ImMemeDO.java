package com.shengyu.module.system.dal.dataobject.im;

import com.baomidou.mybatisplus.annotation.KeySequence;
import com.baomidou.mybatisplus.annotation.TableId;
import com.baomidou.mybatisplus.annotation.TableName;
import com.shengyu.framework.mybatis.core.dataobject.BaseDO;
import lombok.AllArgsConstructor;
import lombok.Builder;
import lombok.Data;
import lombok.EqualsAndHashCode;
import lombok.NoArgsConstructor;
import lombok.ToString;

/**
 * 斗图表情素材 DO
 * 全局共享素材（不区分租户）
 *
 * @author 圣钰科技
 */
@TableName("im_meme")
@KeySequence("im_meme_seq")
@Data
@EqualsAndHashCode(callSuper = true)
@ToString(callSuper = true)
@Builder
@NoArgsConstructor
@AllArgsConstructor
public class ImMemeDO extends BaseDO {

    /**
     * 表情素材ID
     */
    @TableId
    private Long id;

    /**
     * 标题 / 意图（如：摸鱼、早安打工人）
     */
    private String title;

    /**
     * 图片原图URL
     */
    private String url;

    /**
     * 缩略图URL
     */
    private String thumbUrl;

    /**
     * 宽度
     */
    private Integer width;

    /**
     * 高度
     */
    private Integer height;

    /**
     * 媒体类型（如 image/gif, image/png, image/jpeg）
     */
    private String mimeType;

    /**
     * 搜索标签（英文逗号分隔）
     */
    private String tags;

    /**
     * 排序序号（越大越靠前）
     */
    private Integer sortNo;

    /**
     * 累计使用次数
     */
    private Long usageCount;

    /**
     * 状态（0 正常，1 停用）
     */
    private Integer status;
}
