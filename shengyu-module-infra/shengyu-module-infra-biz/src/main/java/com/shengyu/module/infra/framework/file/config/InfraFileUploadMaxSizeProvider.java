package com.shengyu.module.infra.framework.file.config;

import cn.hutool.core.util.StrUtil;
import com.shengyu.framework.file.core.validate.FileUploadMaxSizeProvider;
import com.shengyu.module.infra.dal.dataobject.config.ConfigDO;
import com.shengyu.module.infra.service.config.ConfigService;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.stereotype.Component;

import java.util.OptionalLong;

/**
 * 基于系统参数表（file.upload.max-size-mb）的动态文件大小上限提供者
 */
@Component
public class InfraFileUploadMaxSizeProvider implements FileUploadMaxSizeProvider {

    @Autowired(required = false)
    private ConfigService configService;

    @Override
    public OptionalLong getMaxSizeBytes() {
        if (configService == null) {
            return OptionalLong.empty();
        }
        ConfigDO cfg = configService.getConfigByKey("file.upload.max-size-mb");
        if (cfg != null && StrUtil.isNotBlank(cfg.getValue())) {
            try {
                long mb = Long.parseLong(cfg.getValue().trim());
                return OptionalLong.of(mb <= 0 ? 0L : mb * 1024L * 1024L);
            } catch (NumberFormatException ignored) {
            }
        }
        return OptionalLong.empty();
    }

}
