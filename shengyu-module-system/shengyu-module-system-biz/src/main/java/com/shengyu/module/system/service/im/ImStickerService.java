package com.shengyu.module.system.service.im;

import com.shengyu.module.system.controller.app.im.vo.sticker.AppImMemeRespVO;
import com.shengyu.module.system.controller.app.im.vo.sticker.AppImStickerCollectReqVO;
import com.shengyu.module.system.controller.app.im.vo.sticker.AppImStickerListRespVO;
import com.shengyu.module.system.controller.app.im.vo.sticker.AppImStickerRespVO;
import com.shengyu.module.system.controller.app.im.vo.sticker.AppImStickerSortReqVO;
import com.shengyu.module.system.controller.app.im.vo.sticker.AppImStickerUploadReqVO;

import java.util.List;

public interface ImStickerService {

    AppImStickerListRespVO getStickerList(Long userId);

    AppImStickerRespVO uploadSticker(Long userId, AppImStickerUploadReqVO reqVO);

    AppImStickerRespVO collectSticker(Long userId, AppImStickerCollectReqVO reqVO);

    void removeSticker(Long userId, Long stickerId);

    void sortStickers(Long userId, AppImStickerSortReqVO reqVO);

    void recordRecentUse(Long userId, Long stickerId);

    /**
     * 搜索斗图表情（基于全局自建表情库与标签匹配）
     *
     * @param keyword 关键词（可选）
     * @param pageNo 页码
     * @param pageSize 每页条数
     * @return 斗图素材列表
     */
    List<AppImMemeRespVO> searchMemes(String keyword, Integer pageNo, Integer pageSize);
}
