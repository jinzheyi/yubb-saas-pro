package com.shengyu.module.system.api.im;

import cn.hutool.core.io.IoUtil;
import cn.hutool.core.util.StrUtil;
import com.shengyu.framework.common.pojo.PageResult;
import com.shengyu.framework.common.util.object.BeanUtils;
import com.shengyu.module.infra.api.file.FileApi;
import com.shengyu.module.system.api.im.dto.ImMemeCreateReqDTO;
import com.shengyu.module.system.api.im.dto.ImMemeInitImportRespDTO;
import com.shengyu.module.system.api.im.dto.ImMemePageReqDTO;
import com.shengyu.module.system.api.im.dto.ImMemeRespDTO;
import com.shengyu.module.system.api.im.dto.ImMemeUpdateReqDTO;
import com.shengyu.module.system.dal.dataobject.im.ImMemeDO;
import com.shengyu.module.system.dal.mysql.im.ImMemeMapper;
import com.shengyu.module.system.service.im.ImMemeGiteeCatalog;
import lombok.extern.slf4j.Slf4j;
import org.springframework.stereotype.Service;
import org.springframework.validation.annotation.Validated;

import jakarta.annotation.Resource;
import javax.imageio.ImageIO;
import java.awt.image.BufferedImage;
import java.io.ByteArrayInputStream;
import java.io.InputStream;
import java.net.HttpURLConnection;
import java.net.URL;
import java.util.ArrayList;
import java.util.List;
import java.util.Locale;
import java.util.concurrent.Callable;
import java.util.concurrent.ExecutorService;
import java.util.concurrent.Executors;
import java.util.concurrent.Future;
import java.util.concurrent.atomic.AtomicInteger;

/**
 * IM 斗图表情素材 API 实现类
 *
 * @author 圣钰科技
 */
@Service
@Validated
@Slf4j
public class ImMemeApiImpl implements ImMemeApi {

    private static final String FILE_DIRECTORY = "im-meme";

    @Resource
    private ImMemeMapper memeMapper;

    @Resource
    private FileApi fileApi;

    @Override
    public PageResult<ImMemeRespDTO> getMemePage(ImMemePageReqDTO pageReqDTO) {
        PageResult<ImMemeDO> pageResult = memeMapper.selectPage(pageReqDTO);
        return BeanUtils.toBean(pageResult, ImMemeRespDTO.class);
    }

    @Override
    public ImMemeRespDTO getMeme(Long id) {
        ImMemeDO meme = memeMapper.selectById(id);
        return BeanUtils.toBean(meme, ImMemeRespDTO.class);
    }

    @Override
    public Long createMeme(ImMemeCreateReqDTO createReqDTO) {
        ImMemeDO meme = BeanUtils.toBean(createReqDTO, ImMemeDO.class);
        if (StrUtil.isBlank(meme.getThumbUrl())) {
            meme.setThumbUrl(meme.getUrl());
        }
        if (meme.getWidth() == null) {
            meme.setWidth(0);
        }
        if (meme.getHeight() == null) {
            meme.setHeight(0);
        }
        if (StrUtil.isBlank(meme.getMimeType())) {
            meme.setMimeType("image/jpeg");
        }
        if (meme.getSortNo() == null) {
            meme.setSortNo(0);
        }
        if (meme.getStatus() == null) {
            meme.setStatus(0);
        }
        if (meme.getUsageCount() == null) {
            meme.setUsageCount(0L);
        }
        memeMapper.insert(meme);
        return meme.getId();
    }

    @Override
    public void updateMeme(ImMemeUpdateReqDTO updateReqDTO) {
        ImMemeDO existing = memeMapper.selectById(updateReqDTO.getId());
        if (existing == null) {
            return;
        }
        ImMemeDO updateObj = BeanUtils.toBean(updateReqDTO, ImMemeDO.class);
        if (StrUtil.isBlank(updateObj.getThumbUrl())) {
            updateObj.setThumbUrl(updateObj.getUrl());
        }
        memeMapper.updateById(updateObj);
    }

    @Override
    public void updateMemeStatus(Long id, Integer status) {
        ImMemeDO existing = memeMapper.selectById(id);
        if (existing == null) {
            return;
        }
        ImMemeDO updateObj = new ImMemeDO();
        updateObj.setId(id);
        updateObj.setStatus(status);
        memeMapper.updateById(updateObj);
    }

    @Override
    public void deleteMeme(Long id) {
        memeMapper.deleteById(id);
    }

    @Override
    public ImMemeInitImportRespDTO initImportFromGitee() {
        List<ImMemeGiteeCatalog.MemeSeedItem> seeds = ImMemeGiteeCatalog.getSeeds();
        AtomicInteger importedCount = new AtomicInteger(0);
        AtomicInteger skippedCount = new AtomicInteger(0);
        AtomicInteger failedCount = new AtomicInteger(0);

        ExecutorService pool = Executors.newFixedThreadPool(5);
        try {
            List<Callable<Void>> tasks = new ArrayList<>(seeds.size());
            for (ImMemeGiteeCatalog.MemeSeedItem seed : seeds) {
                tasks.add(() -> {
                    processSeedItem(seed, importedCount, skippedCount, failedCount);
                    return null;
                });
            }
            List<Future<Void>> futures = pool.invokeAll(tasks);
            for (Future<Void> future : futures) {
                try {
                    future.get();
                } catch (Exception ex) {
                    log.warn("[initImportFromGitee] task error", ex);
                }
            }
        } catch (InterruptedException ex) {
            Thread.currentThread().interrupt();
            log.warn("[initImportFromGitee] interrupted", ex);
        } finally {
            pool.shutdown();
        }

        return ImMemeInitImportRespDTO.builder()
                .totalCount(seeds.size())
                .importedCount(importedCount.get())
                .skippedCount(skippedCount.get())
                .failedCount(failedCount.get())
                .build();
    }

    private void processSeedItem(ImMemeGiteeCatalog.MemeSeedItem seed,
                                 AtomicInteger importedCount,
                                 AtomicInteger skippedCount,
                                 AtomicInteger failedCount) {
        try {
            ImMemeDO existing = memeMapper.selectByTitle(seed.getTitle());
            if (existing != null && isInternalSystemFileUrl(existing.getUrl())) {
                skippedCount.incrementAndGet();
                return;
            }

            String rawUrl = seed.buildEncodedRawUrl();
            byte[] content = downloadImageBytes(rawUrl);
            if (content == null || content.length == 0) {
                failedCount.incrementAndGet();
                return;
            }

            String fileName = seed.extractFileName();
            String mimeType = resolveMimeType(fileName);
            int[] dimensions = readImageDimensions(content);

            // 使用系统主文件配置（master=1）上传文件，返回本系统真实可访问地址
            String storedUrl = fileApi.createFile(content, fileName, FILE_DIRECTORY, mimeType);
            if (StrUtil.isBlank(storedUrl)) {
                failedCount.incrementAndGet();
                return;
            }

            if (existing != null) {
                ImMemeDO updateObj = new ImMemeDO();
                updateObj.setId(existing.getId());
                updateObj.setUrl(storedUrl);
                updateObj.setThumbUrl(storedUrl);
                updateObj.setWidth(dimensions[0]);
                updateObj.setHeight(dimensions[1]);
                updateObj.setMimeType(mimeType);
                updateObj.setTags(seed.getTags());
                updateObj.setSortNo(seed.getSortNo());
                memeMapper.updateById(updateObj);
            } else {
                ImMemeDO insertObj = ImMemeDO.builder()
                        .title(seed.getTitle())
                        .url(storedUrl)
                        .thumbUrl(storedUrl)
                        .width(dimensions[0])
                        .height(dimensions[1])
                        .mimeType(mimeType)
                        .tags(seed.getTags())
                        .sortNo(seed.getSortNo())
                        .usageCount(0L)
                        .status(0)
                        .build();
                memeMapper.insert(insertObj);
            }
            importedCount.incrementAndGet();
        } catch (Exception ex) {
            failedCount.incrementAndGet();
            log.warn("[initImportFromGitee] import failed, title={}, path={}",
                    seed.getTitle(), seed.getRepoPath(), ex);
        }
    }

    private boolean isInternalSystemFileUrl(String url) {
        return StrUtil.isNotBlank(url) && url.contains("/infra/file/");
    }

    private byte[] downloadImageBytes(String rawUrl) throws Exception {
        HttpURLConnection conn = (HttpURLConnection) new URL(rawUrl).openConnection();
        conn.setRequestMethod("GET");
        conn.setConnectTimeout(8000);
        conn.setReadTimeout(12000);
        conn.setRequestProperty("User-Agent", "Mozilla/5.0");
        conn.setInstanceFollowRedirects(true);
        int status = conn.getResponseCode();
        if (status != HttpURLConnection.HTTP_OK) {
            log.warn("[initImportFromGitee] download status={}, url={}", status, rawUrl);
            return null;
        }
        try (InputStream is = conn.getInputStream()) {
            return IoUtil.readBytes(is);
        } finally {
            conn.disconnect();
        }
    }

    private String resolveMimeType(String fileName) {
        String lower = StrUtil.blankToDefault(fileName, "").toLowerCase(Locale.ROOT);
        if (lower.endsWith(".gif")) {
            return "image/gif";
        }
        if (lower.endsWith(".png")) {
            return "image/png";
        }
        if (lower.endsWith(".webp")) {
            return "image/webp";
        }
        return "image/jpeg";
    }

    private int[] readImageDimensions(byte[] content) {
        try (ByteArrayInputStream bais = new ByteArrayInputStream(content)) {
            BufferedImage img = ImageIO.read(bais);
            if (img != null) {
                return new int[]{img.getWidth(), img.getHeight()};
            }
        } catch (Exception ignore) {
        }
        return new int[]{0, 0};
    }
}
