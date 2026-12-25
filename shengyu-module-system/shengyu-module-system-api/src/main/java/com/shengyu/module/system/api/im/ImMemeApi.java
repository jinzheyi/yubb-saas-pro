package com.shengyu.module.system.api.im;

import com.shengyu.framework.common.pojo.PageResult;
import com.shengyu.module.system.api.im.dto.ImMemeCreateReqDTO;
import com.shengyu.module.system.api.im.dto.ImMemeInitImportRespDTO;
import com.shengyu.module.system.api.im.dto.ImMemePageReqDTO;
import com.shengyu.module.system.api.im.dto.ImMemeRespDTO;
import com.shengyu.module.system.api.im.dto.ImMemeUpdateReqDTO;

import jakarta.validation.Valid;

/**
 * IM 斗图表情素材 API 接口
 *
 * @author 圣钰科技
 */
public interface ImMemeApi {

    /**
     * 获得斗图表情分页列表
     */
    PageResult<ImMemeRespDTO> getMemePage(ImMemePageReqDTO pageReqDTO);

    /**
     * 获得斗图表情详情
     */
    ImMemeRespDTO getMeme(Long id);

    /**
     * 创建斗图表情
     */
    Long createMeme(@Valid ImMemeCreateReqDTO createReqDTO);

    /**
     * 更新斗图表情
     */
    void updateMeme(@Valid ImMemeUpdateReqDTO updateReqDTO);

    /**
     * 更新斗图表情状态
     */
    void updateMemeStatus(Long id, Integer status);

    /**
     * 删除斗图表情
     */
    void deleteMeme(Long id);

    /**
     * 从 Gitee 初始化导入斗图表情包资源到当前主文件配置
     */
    ImMemeInitImportRespDTO initImportFromGitee();
}
