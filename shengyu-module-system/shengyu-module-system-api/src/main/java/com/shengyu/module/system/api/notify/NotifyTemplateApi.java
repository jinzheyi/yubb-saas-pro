package com.shengyu.module.system.api.notify;

import com.shengyu.module.system.api.notify.dto.NotifyTemplateSaveReqDTO;

import jakarta.validation.Valid;

/**
 * 站内信模版 API 接口
 *
 * @author 圣钰科技
 */
public interface NotifyTemplateApi {

    /**
     * 创建站内信模版
     *
     * @param createReqDTO 创建信息
     * @return 编号
     */
    Long createNotifyTemplate(@Valid NotifyTemplateSaveReqDTO createReqDTO);

}
