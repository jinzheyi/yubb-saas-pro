package com.shengyu.module.bpm.service.impl;

import com.baomidou.mybatisplus.core.toolkit.Wrappers;
import com.baomidou.mybatisplus.extension.plugins.pagination.Page;
import com.shengyu.framework.common.util.json.JsonUtils;
import com.shengyu.framework.bpm.common.util.BpmAssert;
import com.shengyu.module.bpm.controller.admin.vo.dto.BpmOpenAppSaveDTO;
import com.shengyu.module.bpm.dal.dataobject.BpmOpenApp;
import com.shengyu.module.bpm.dal.mysql.BpmOpenAppMapper;
import com.shengyu.module.bpm.service.IBpmOpenAppService;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import jakarta.annotation.Resource;
import java.nio.charset.StandardCharsets;
import java.security.SecureRandom;
import java.util.UUID;

/**
 * 流程 OpenAPI 应用 Service 实现
 */
@Service
public class BpmOpenAppServiceImpl implements IBpmOpenAppService {

    private static final SecureRandom RANDOM = new SecureRandom();

    @Resource
    private BpmOpenAppMapper openAppMapper;

    @Override
    public Page<BpmOpenApp> page(String name, Integer pageNo, Integer pageSize) {
        return openAppMapper.selectPage(new Page<>(pageNo, pageSize),
                Wrappers.<BpmOpenApp>lambdaQuery()
                        .like(name != null && !name.isEmpty(), BpmOpenApp::getName, name)
                        .orderByDesc(BpmOpenApp::getUpdateTime));
    }

    @Override
    public BpmOpenApp getById(Long id) {
        return id == null ? null : openAppMapper.selectById(id);
    }

    @Override
    public BpmOpenApp getByAppKey(String appKey) {
        return openAppMapper.selectOne(Wrappers.<BpmOpenApp>lambdaQuery().eq(BpmOpenApp::getAppKey, appKey));
    }

    @Transactional(rollbackFor = Exception.class)
    @Override
    public Long save(BpmOpenAppSaveDTO dto) {
        BpmOpenApp entity = JsonUtils.parseObject(JsonUtils.toJsonString(dto), BpmOpenApp.class);
        if (dto.getId() == null) {
            entity.setAppKey(generateAppKey());
            entity.setAppSecret(generateAppSecret());
            if (entity.getScopes() == null || entity.getScopes().isEmpty()) {
                entity.setScopes("*");
            }
            openAppMapper.insert(entity);
        } else {
            openAppMapper.updateById(entity);
        }
        return entity.getId();
    }

    @Transactional(rollbackFor = Exception.class)
    @Override
    public String resetSecret(Long id) {
        BpmAssert.isNull(id, "应用ID不能为空");
        BpmOpenApp entity = openAppMapper.selectById(id);
        BpmAssert.isNull(entity, "应用不存在");
        String newSecret = generateAppSecret();
        BpmOpenApp update = new BpmOpenApp();
        update.setId(id);
        update.setAppSecret(newSecret);
        openAppMapper.updateById(update);
        return newSecret;
    }

    @Transactional(rollbackFor = Exception.class)
    @Override
    public void delete(Long id) {
        BpmAssert.isNull(id, "应用ID不能为空");
        openAppMapper.deleteById(id);
    }

    private String generateAppKey() {
        return "bpm_" + UUID.randomUUID().toString().replace("-", "").substring(0, 20);
    }

    private String generateAppSecret() {
        byte[] bytes = new byte[24];
        RANDOM.nextBytes(bytes);
        StringBuilder sb = new StringBuilder();
        for (byte b : bytes) {
            sb.append(String.format("%02x", b));
        }
        return sb.toString();
    }
}
