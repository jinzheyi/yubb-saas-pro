package com.shengyu.module.infra.api.config;

/**
 * 参数配置 API 接口
 *
 * @author 圣钰科技
 */
public interface ConfigApi {

    /**
     * 根据参数键名查询参数值
     *
     * @param key 参数键名
     * @return 参数值（不存在时返回 null）
     */
    String getConfigValueByKey(String key);

    /**
     * 新增或更新参数配置
     *
     * @param category 分类
     * @param name     参数名称
     * @param key      参数键名
     * @param value    参数值
     * @param visible  是否对前端公开可见
     * @param remark   备注
     */
    void saveOrUpdateConfig(String category, String name, String key, String value, Boolean visible, String remark);

}
