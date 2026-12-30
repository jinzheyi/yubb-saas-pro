package com.shengyu.module.bpm.service.impl;

import cn.hutool.core.text.CharSequenceUtil;
import com.baomidou.mybatisplus.core.conditions.query.LambdaQueryWrapper;
import com.baomidou.mybatisplus.core.conditions.update.LambdaUpdateWrapper;
import com.shengyu.framework.common.exception.ServiceException;
import com.shengyu.module.bpm.dal.dataobject.BpmUserSignatureDO;
import com.shengyu.module.bpm.dal.mysql.BpmUserSignatureMapper;
import com.shengyu.module.bpm.service.IBpmUserSignatureService;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import jakarta.annotation.Resource;
import java.util.Collections;
import java.util.List;
import java.util.Objects;

/**
 * BPM 个人电子签章服务实现
 */
@Service
public class BpmUserSignatureServiceImpl implements IBpmUserSignatureService {

    @Resource
    private BpmUserSignatureMapper signatureMapper;

    @Override
    public List<BpmUserSignatureDO> listMySignatures(Long userId) {
        if (userId == null) {
            return Collections.emptyList();
        }
        return signatureMapper.selectList(new LambdaQueryWrapper<BpmUserSignatureDO>()
                .eq(BpmUserSignatureDO::getUserId, userId)
                .eq(BpmUserSignatureDO::getStatus, 0)
                .orderByDesc(BpmUserSignatureDO::getIsDefault)
                .orderByDesc(BpmUserSignatureDO::getUpdateTime));
    }

    @Override
    public BpmUserSignatureDO getDefaultSignature(Long userId) {
        if (userId == null) {
            return null;
        }
        BpmUserSignatureDO def = signatureMapper.selectOne(new LambdaQueryWrapper<BpmUserSignatureDO>()
                .eq(BpmUserSignatureDO::getUserId, userId)
                .eq(BpmUserSignatureDO::getStatus, 0)
                .eq(BpmUserSignatureDO::getIsDefault, true)
                .last("LIMIT 1"));
        if (def != null) {
            return def;
        }
        return signatureMapper.selectOne(new LambdaQueryWrapper<BpmUserSignatureDO>()
                .eq(BpmUserSignatureDO::getUserId, userId)
                .eq(BpmUserSignatureDO::getStatus, 0)
                .orderByDesc(BpmUserSignatureDO::getUpdateTime)
                .last("LIMIT 1"));
    }

    @Transactional(rollbackFor = Exception.class)
    @Override
    public Long saveSignature(Long userId, BpmUserSignatureDO signature) {
        if (userId == null) {
            throw new ServiceException(401, "未登录");
        }
        if (signature == null || CharSequenceUtil.isBlank(signature.getImageUrl())) {
            throw new ServiceException(400, "签章图片不能为空");
        }
        String name = CharSequenceUtil.isNotBlank(signature.getName()) ? signature.getName().trim() : "我的手写签名";
        Integer signType = signature.getSignType() != null ? signature.getSignType() : 1;
        boolean setDefault = Boolean.TRUE.equals(signature.getIsDefault());

        // 若该用户尚无签章，第一条自动设为默认
        if (!setDefault && signature.getId() == null) {
            Long count = signatureMapper.selectCount(new LambdaQueryWrapper<BpmUserSignatureDO>()
                    .eq(BpmUserSignatureDO::getUserId, userId)
                    .eq(BpmUserSignatureDO::getStatus, 0));
            if (count == null || count == 0L) {
                setDefault = true;
            }
        }

        if (setDefault) {
            clearDefaultFlag(userId);
        }

        if (signature.getId() == null) {
            BpmUserSignatureDO entity = new BpmUserSignatureDO();
            entity.setUserId(userId);
            entity.setName(name);
            entity.setSignType(signType);
            entity.setImageUrl(signature.getImageUrl().trim());
            entity.setIsDefault(setDefault);
            entity.setStatus(0);
            signatureMapper.insert(entity);
            return entity.getId();
        } else {
            BpmUserSignatureDO existing = signatureMapper.selectById(signature.getId());
            if (existing == null || !Objects.equals(existing.getUserId(), userId)) {
                throw new ServiceException(404, "签章不存在或无权修改");
            }
            existing.setName(name);
            existing.setSignType(signType);
            existing.setImageUrl(signature.getImageUrl().trim());
            if (signature.getIsDefault() != null) {
                existing.setIsDefault(setDefault);
            }
            signatureMapper.updateById(existing);
            return existing.getId();
        }
    }

    @Transactional(rollbackFor = Exception.class)
    @Override
    public void deleteSignature(Long userId, Long id) {
        BpmUserSignatureDO existing = signatureMapper.selectById(id);
        if (existing == null || !Objects.equals(existing.getUserId(), userId)) {
            throw new ServiceException(404, "签章不存在或无权删除");
        }
        signatureMapper.deleteById(id);
    }

    @Transactional(rollbackFor = Exception.class)
    @Override
    public void setDefaultSignature(Long userId, Long id) {
        BpmUserSignatureDO existing = signatureMapper.selectById(id);
        if (existing == null || !Objects.equals(existing.getUserId(), userId)) {
            throw new ServiceException(404, "签章不存在或无权操作");
        }
        clearDefaultFlag(userId);
        signatureMapper.update(null, new LambdaUpdateWrapper<BpmUserSignatureDO>()
                .eq(BpmUserSignatureDO::getId, id)
                .set(BpmUserSignatureDO::getIsDefault, true));
    }

    private void clearDefaultFlag(Long userId) {
        signatureMapper.update(null, new LambdaUpdateWrapper<BpmUserSignatureDO>()
                .eq(BpmUserSignatureDO::getUserId, userId)
                .eq(BpmUserSignatureDO::getIsDefault, true)
                .set(BpmUserSignatureDO::getIsDefault, false));
    }
}
