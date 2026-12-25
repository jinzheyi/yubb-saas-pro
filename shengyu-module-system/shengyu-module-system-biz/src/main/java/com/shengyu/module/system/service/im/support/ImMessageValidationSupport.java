package com.shengyu.module.system.service.im.support;

import cn.hutool.core.util.StrUtil;
import cn.hutool.json.JSONObject;
import cn.hutool.json.JSONUtil;
import com.shengyu.framework.common.exception.ServiceException;
import com.shengyu.framework.common.exception.util.ServiceExceptionUtil;
import com.shengyu.framework.websocket.core.protocol.MentionUser;
import com.shengyu.module.infra.api.file.FileApi;
import com.shengyu.module.infra.api.file.dto.FileDTO;
import com.shengyu.module.system.controller.app.im.vo.message.AppImMessageSendReqVO;
import com.shengyu.module.system.enums.im.ImMessageTypeEnum;
import org.springframework.beans.factory.annotation.Value;
import org.springframework.stereotype.Component;
import org.springframework.web.util.UriComponentsBuilder;

import jakarta.annotation.Resource;
import java.util.*;

/**
 * IM 消息参数校验、标准化与载荷构建支撑类
 */
@Component
public class ImMessageValidationSupport {

    private static final long MAX_VOICE_SIZE_BYTES = 10L * 1024 * 1024;
    private static final long MAX_VOICE_DURATION_MS = 60000L;
    private static final int LOCATION_MAP_DEFAULT_ZOOM = 16;
    private static final String LOCATION_MAP_DEFAULT_SIZE = "640*320";
    private static final String LOCATION_MAP_DEFAULT_SCALE = "2";
    private static final String LOCATION_MAP_DEFAULT_MARKER_COLOR = "0x2F88FF";
    private static final String LOCATION_MAP_DEFAULT_MARKER_SIZE = "large";

    @Resource
    private FileApi fileApi;

    @Value("${im.location.tencent-lbs-key:}")
    private String tencentLbsKey;

    @Value("${im.location.static-map-url:https://apis.map.qq.com/ws/staticmap/v2/}")
    private String locationStaticMapUrl;

    public static class MentionParseResult {
        private final boolean atAll;
        private final Set<Long> userIds;

        public MentionParseResult(boolean atAll, Set<Long> userIds) {
            this.atAll = atAll;
            this.userIds = userIds;
        }

        public boolean isAtAll() {
            return atAll;
        }

        public Set<Long> getUserIds() {
            return userIds;
        }
    }

    public List<MentionUser> parseMentionUsers(String mentionsJson) {
        if (StrUtil.isBlank(mentionsJson)) {
            return Collections.emptyList();
        }
        try {
            List<JSONObject> mentions = JSONUtil.parseArray(mentionsJson).toList(JSONObject.class);
            if (mentions == null || mentions.isEmpty()) {
                return Collections.emptyList();
            }
            List<MentionUser> result = new ArrayList<>();
            for (JSONObject m : mentions) {
                if (m == null) {
                    continue;
                }
                Long userId = m.getLong("userId");
                if (userId == null) {
                    continue;
                }
                String nickname = m.getStr("nickname", "");
                Integer startIndex = m.getInt("startIndex", 0);
                Integer endIndex = m.getInt("endIndex", 0);
                MentionUser mu = MentionUser.newBuilder()
                        .setUserId(userId)
                        .setNickname(nickname != null ? nickname : "")
                        .setStartIndex(startIndex != null ? startIndex : 0)
                        .setEndIndex(endIndex != null ? endIndex : 0)
                        .build();
                result.add(mu);
            }
            return result;
        } catch (Exception ignore) {
            return Collections.emptyList();
        }
    }

    public List<Long> buildAtUserIdsFromMentions(String mentionsJson) {
        if (StrUtil.isBlank(mentionsJson)) {
            return Collections.emptyList();
        }
        try {
            List<JSONObject> mentions = JSONUtil.parseArray(mentionsJson).toList(JSONObject.class);
            if (mentions == null || mentions.isEmpty()) {
                return Collections.emptyList();
            }
            List<Long> ids = new ArrayList<>();
            for (JSONObject m : mentions) {
                if (m == null) {
                    continue;
                }
                Long id = m.getLong("userId");
                if (id == null) {
                    continue;
                }
                ids.add(id);
            }
            return ids;
        } catch (Exception ignore) {
            return Collections.emptyList();
        }
    }

    public MentionParseResult parseMentions(String mentionsJson) {
        if (StrUtil.isBlank(mentionsJson)) {
            return new MentionParseResult(false, Collections.emptySet());
        }
        try {
            List<JSONObject> mentions = JSONUtil.parseArray(mentionsJson).toList(JSONObject.class);
            if (mentions == null || mentions.isEmpty()) {
                return new MentionParseResult(false, Collections.emptySet());
            }
            boolean atAll = false;
            Set<Long> ids = new HashSet<>();
            for (JSONObject m : mentions) {
                if (m == null) {
                    continue;
                }
                Long id = m.getLong("userId");
                if (id == null) {
                    continue;
                }
                if (id == -1L) {
                    atAll = true;
                    continue;
                }
                ids.add(id);
            }
            return new MentionParseResult(atAll, ids);
        } catch (Exception e) {
            return new MentionParseResult(false, Collections.emptySet());
        }
    }

    public void validateMentionRange(String content, String nickname, Integer startIndex, Integer endIndex) {
        if (content == null) {
            return;
        }
        if (startIndex == null && endIndex == null) {
            return;
        }
        if (startIndex == null || endIndex == null) {
            throw ServiceExceptionUtil.invalidParamException("mentions 索引不完整");
        }
        if (startIndex < 0 || endIndex <= startIndex || endIndex > content.length()) {
            throw ServiceExceptionUtil.invalidParamException("mentions 索引越界");
        }
        String expected = "@" + StrUtil.nullToEmpty(nickname);
        if (StrUtil.isBlank(expected.trim())) {
            throw ServiceExceptionUtil.invalidParamException("mentions.nickname 不能为空");
        }
        String actual = content.substring(startIndex, endIndex);
        if (!StrUtil.equals(actual, expected)) {
            throw ServiceExceptionUtil.invalidParamException("mentions 与消息内容不匹配");
        }
    }

    public Integer normalizeDbMessageType(Integer messageType) {
        if (messageType == null) {
            return null;
        }
        // Protobuf/WebSocket 业务消息（100+）映射到 REST/DB（1-10）
        switch (messageType) {
            case 100:
                return 1;
            case 101:
                return 2;
            case 102:
                return 3;
            case 103:
                return 4;
            case 104:
                return 5;
            case 105:
                return 6;
            case 106:
                return ImMessageTypeEnum.CUSTOM.getType();
            case 107:
                return ImMessageTypeEnum.EMOJI.getType();
            case 108:
                return ImMessageTypeEnum.STICKER.getType();
            case 205:
                // 引用回复本质上仍然是文本（前端用 quote 渲染），DB 侧按文本存储
                return 1;
            default:
                return messageType;
        }
    }

    public String buildImageExtra(AppImMessageSendReqVO sendReqVO) {
        String extra = sendReqVO.getExtra();
        if (StrUtil.isBlank(extra)) {
            JSONObject obj = JSONUtil.createObj();
            obj.set("url", sendReqVO.getContent() != null ? sendReqVO.getContent() : "");
            obj.set("thumbnailUrl", sendReqVO.getContent() != null ? sendReqVO.getContent() : "");
            obj.set("width", 0);
            obj.set("height", 0);
            obj.set("size", 0);
            return obj.toString();
        }
        try {
            JSONObject obj = JSONUtil.parseObj(extra);
            String url = obj.getStr("url", sendReqVO.getContent());
            String thumbnailUrl = obj.getStr("thumbnailUrl", url);
            String fileName = obj.getStr("fileName", "");
            int width = obj.getInt("width", 0);
            int height = obj.getInt("height", 0);
            long size = obj.getLong("size", 0L);
            if (StrUtil.isBlank(fileName) && StrUtil.isNotBlank(url)) {
                int idx = url.lastIndexOf('/');
                fileName = idx >= 0 ? url.substring(idx + 1) : url;
            }
            JSONObject result = JSONUtil.createObj();
            result.set("fileId", obj.get("fileId"));
            result.set("url", url);
            result.set("thumbnailUrl", thumbnailUrl);
            result.set("fileName", fileName);
            result.set("width", width);
            result.set("height", height);
            result.set("size", size);
            return result.toString();
        } catch (Exception e) {
            return extra;
        }
    }

    public String buildVideoExtra(AppImMessageSendReqVO sendReqVO) {
        String extra = sendReqVO.getExtra();
        if (StrUtil.isBlank(extra)) {
            JSONObject obj = JSONUtil.createObj();
            obj.set("url", sendReqVO.getContent() != null ? sendReqVO.getContent() : "");
            obj.set("thumbnailUrl", "");
            obj.set("fileName", "");
            obj.set("width", 0);
            obj.set("height", 0);
            obj.set("size", 0);
            obj.set("duration", 0);
            return obj.toString();
        }
        try {
            JSONObject obj = JSONUtil.parseObj(extra);
            String url = obj.getStr("url", sendReqVO.getContent());
            String thumbnailUrl = obj.getStr("thumbnailUrl", "");
            String fileName = obj.getStr("fileName", "");
            int width = obj.getInt("width", 0);
            int height = obj.getInt("height", 0);
            long size = obj.getLong("size", 0L);
            int duration = obj.getInt("duration", 0);
            if (StrUtil.isBlank(fileName) && StrUtil.isNotBlank(url)) {
                int idx = url.lastIndexOf('/');
                fileName = idx >= 0 ? url.substring(idx + 1) : url;
            }
            JSONObject result = JSONUtil.createObj();
            result.set("fileId", obj.get("fileId"));
            result.set("url", url);
            result.set("thumbnailUrl", thumbnailUrl);
            result.set("fileName", fileName);
            result.set("width", width);
            result.set("height", height);
            result.set("size", size);
            result.set("duration", duration);
            return result.toString();
        } catch (Exception e) {
            return extra;
        }
    }

    public JSONObject validateVoiceExtra(String extra, Long userId, Long chatId, Long groupId) {
        if (StrUtil.isBlank(extra)) {
            throw ServiceExceptionUtil.invalidParamException("VOICE message extra is required: fileId/duration/durationMs/size/format");
        }
        try {
            JSONObject obj = JSONUtil.parseObj(extra);
            Long fileId = obj.getLong("fileId", null);
            Long size = obj.getLong("size", null);
            Integer duration = obj.getInt("duration", null);
            Long durationMs = obj.getLong("durationMs", null);
            String format = obj.getStr("format", "");
            if (fileId == null || fileId <= 0 || size == null || size <= 0
                    || duration == null || duration <= 0 || durationMs == null || durationMs <= 0
                    || StrUtil.isBlank(format)) {
                throw ServiceExceptionUtil.invalidParamException("VOICE message extra must contain fileId/duration/durationMs/size/format");
            }
            if (durationMs < 1000L || durationMs > MAX_VOICE_DURATION_MS) {
                throw ServiceExceptionUtil.invalidParamException("VOICE duration must be between 1000ms and 60000ms");
            }
            int normalizedDuration = (int) Math.max(1L, Math.round(durationMs / 1000.0d));
            if (duration.intValue() != normalizedDuration) {
                throw ServiceExceptionUtil.invalidParamException("VOICE duration does not match durationMs");
            }
            if (size > MAX_VOICE_SIZE_BYTES) {
                throw ServiceExceptionUtil.invalidParamException("VOICE size cannot exceed 10MB");
            }
            if (!isAllowedVoiceFormat(format)) {
                throw ServiceExceptionUtil.invalidParamException("VOICE format only supports mp3/aac/m4a/amr/wav");
            }

            FileDTO fileDTO = fileApi.getFile(fileId);
            if (fileDTO == null) {
                throw ServiceExceptionUtil.invalidParamException("VOICE fileId does not exist: {}", fileId);
            }
            VoiceFileOwnershipValidator.validate(fileDTO, userId, chatId, groupId);
            if (fileDTO.getSize() != null && fileDTO.getSize() > 0 && size.longValue() != fileDTO.getSize().longValue()) {
                throw ServiceExceptionUtil.invalidParamException("VOICE size does not match uploaded file record");
            }
            if (StrUtil.isNotBlank(fileDTO.getType()) && !isAllowedVoiceFormat(fileDTO.getType())) {
                throw ServiceExceptionUtil.invalidParamException("VOICE file type is invalid: {}", fileDTO.getType());
            }

            obj.set("duration", normalizedDuration);
            obj.set("durationMs", durationMs);
            obj.set("size", size);
            obj.set("format", format.trim());
            return obj;
        } catch (ServiceException ex) {
            throw ex;
        } catch (Exception ex) {
            throw ServiceExceptionUtil.invalidParamException("VOICE extra must be valid JSON: {}", ex.getMessage());
        }
    }

    public boolean isAllowedVoiceFormat(String format) {
        if (StrUtil.isBlank(format)) {
            return false;
        }
        String normalized = format.trim().toLowerCase(Locale.ROOT);
        return "mp3".equals(normalized)
                || "aac".equals(normalized)
                || "m4a".equals(normalized)
                || "amr".equals(normalized)
                || "wav".equals(normalized)
                || "audio/mpeg".equals(normalized)
                || "audio/mp3".equals(normalized)
                || "audio/aac".equals(normalized)
                || "audio/x-aac".equals(normalized)
                || "audio/mp4".equals(normalized)
                || "audio/m4a".equals(normalized)
                || "audio/x-m4a".equals(normalized)
                || "audio/amr".equals(normalized)
                || "audio/wav".equals(normalized)
                || "audio/x-wav".equals(normalized)
                || "audio/wave".equals(normalized);
    }

    public JSONObject validateAndNormalizeCustomPayload(AppImMessageSendReqVO sendReqVO) {
        JSONObject merged = JSONUtil.createObj();
        if (StrUtil.isNotBlank(sendReqVO.getContent())) {
            try {
                Object contentObj = JSONUtil.parse(sendReqVO.getContent());
                if (contentObj instanceof JSONObject) {
                    merged.putAll((JSONObject) contentObj);
                }
            } catch (Exception ignore) {
                // ignore non-json content
            }
        }
        if (StrUtil.isNotBlank(sendReqVO.getExtra())) {
            try {
                Object extraObj = JSONUtil.parse(sendReqVO.getExtra());
                if (extraObj instanceof JSONObject) {
                    merged.putAll((JSONObject) extraObj);
                }
            } catch (Exception ex) {
                throw ServiceExceptionUtil.invalidParamException("CUSTOM extra 不是合法 JSON");
            }
        }
        String customType = merged.getStr("type", "");
        if (StrUtil.isBlank(customType)) {
            throw ServiceExceptionUtil.invalidParamException("CUSTOM 消息缺少 type");
        }
        if ("CONTACT_CARD".equals(customType)) {
            String userId = merged.getStr("userId", "");
            String displayName = merged.getStr("displayName", merged.getStr("name", ""));
            if (StrUtil.isBlank(userId) || StrUtil.isBlank(displayName)) {
                throw ServiceExceptionUtil.invalidParamException("CONTACT_CARD 缺少 userId/displayName");
            }
            JSONObject normalized = JSONUtil.createObj();
            normalized.set("type", "CONTACT_CARD");
            normalized.set("userId", userId);
            normalized.set("displayName", displayName);
            String deptName = merged.getStr("deptName", "");
            if (StrUtil.isNotBlank(deptName)) {
                normalized.set("deptName", deptName);
            }
            String postName = merged.getStr("postName", "");
            if (StrUtil.isNotBlank(postName)) {
                normalized.set("postName", postName);
            }
            String avatar = merged.getStr("avatar", "");
            if (StrUtil.isNotBlank(avatar)) {
                normalized.set("avatar", avatar);
            }
            return normalized;
        }
        return merged;
    }

    public JSONObject buildAndValidateLocationPayload(AppImMessageSendReqVO sendReqVO) {
        JSONObject merged = JSONUtil.createObj();
        Object rawContent = null;
        if (StrUtil.isNotBlank(sendReqVO.getContent())) {
            try {
                rawContent = JSONUtil.parse(sendReqVO.getContent());
            } catch (Exception ignore) {
                rawContent = sendReqVO.getContent();
            }
        }
        if (rawContent instanceof JSONObject) {
            merged.putAll((JSONObject) rawContent);
        }
        if (StrUtil.isNotBlank(sendReqVO.getExtra())) {
            try {
                Object extraObj = JSONUtil.parse(sendReqVO.getExtra());
                if (extraObj instanceof JSONObject) {
                    merged.putAll((JSONObject) extraObj);
                }
            } catch (Exception e) {
                throw ServiceExceptionUtil.invalidParamException("LOCATION extra 不是合法 JSON");
            }
        }

        Double latitude = merged.getDouble("latitude");
        Double longitude = merged.getDouble("longitude");
        if (latitude == null || longitude == null) {
            throw ServiceExceptionUtil.invalidParamException("LOCATION 缺少经纬度");
        }
        if (latitude < -90D || latitude > 90D) {
            throw ServiceExceptionUtil.invalidParamException("LOCATION latitude 超出范围");
        }
        if (longitude < -180D || longitude > 180D) {
            throw ServiceExceptionUtil.invalidParamException("LOCATION longitude 超出范围");
        }

        String address = merged.getStr("address", "");
        String name = merged.getStr("name", merged.getStr("locationName", ""));
        if (StrUtil.isBlank(address) && StrUtil.isBlank(name)) {
            throw ServiceExceptionUtil.invalidParamException("LOCATION address/name 至少一个非空");
        }

        JSONObject normalized = JSONUtil.createObj();
        normalized.set("latitude", latitude);
        normalized.set("longitude", longitude);
        normalized.set("address", StrUtil.nullToDefault(address, ""));
        if (StrUtil.isNotBlank(name)) {
            normalized.set("name", name);
        }
        String provider = merged.getStr("provider", "");
        if (StrUtil.isNotBlank(provider)) {
            normalized.set("provider", provider);
        }
        String mapUrl = merged.getStr("mapUrl", "");
        if (StrUtil.isBlank(mapUrl)) {
            mapUrl = buildTencentStaticMapUrl(latitude, longitude);
        }
        if (StrUtil.isNotBlank(mapUrl)) {
            normalized.set("mapUrl", mapUrl);
        }
        return normalized;
    }

    private String buildTencentStaticMapUrl(Double latitude, Double longitude) {
        if (latitude == null || longitude == null || StrUtil.isBlank(tencentLbsKey)) {
            return "";
        }
        String marker = "size:" + LOCATION_MAP_DEFAULT_MARKER_SIZE
                + "|color:" + LOCATION_MAP_DEFAULT_MARKER_COLOR
                + "|" + latitude + "," + longitude;
        return UriComponentsBuilder.fromUriString(locationStaticMapUrl)
                .queryParam("center", latitude + "," + longitude)
                .queryParam("zoom", LOCATION_MAP_DEFAULT_ZOOM)
                .queryParam("size", LOCATION_MAP_DEFAULT_SIZE)
                .queryParam("scale", LOCATION_MAP_DEFAULT_SCALE)
                .queryParam("markers", marker)
                .queryParam("key", tencentLbsKey)
                .build()
                .encode()
                .toUriString();
    }
}
