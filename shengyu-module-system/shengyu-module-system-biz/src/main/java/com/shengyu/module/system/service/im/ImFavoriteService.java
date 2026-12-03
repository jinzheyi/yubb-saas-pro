package com.shengyu.module.system.service.im;

import com.shengyu.framework.common.pojo.PageResult;
import com.shengyu.module.system.controller.app.im.vo.favorite.AppImFavoritePageReqVO;
import com.shengyu.module.system.controller.app.im.vo.favorite.AppImFavoriteRespVO;
import com.shengyu.module.system.controller.app.im.vo.favorite.AppImFavoriteSearchReqVO;
import com.shengyu.module.system.controller.app.im.vo.favorite.AppImFavoriteSearchRespVO;

import java.util.List;

public interface ImFavoriteService {

    void addFavorite(Long userId, Long messageId);

    int addFavoritesBatch(Long userId, List<Long> messageIds);

    void removeFavorite(Long userId, Long favoriteId);

    PageResult<AppImFavoriteRespVO> getFavoritePage(Long userId, AppImFavoritePageReqVO reqVO);

    AppImFavoriteSearchRespVO searchFavoritePage(Long userId, AppImFavoriteSearchReqVO reqVO);

    AppImFavoriteRespVO getFavoriteDetail(Long userId, Long favoriteId);

    Long resendFavorite(Long userId, Long favoriteId, Long targetChatId);
}
