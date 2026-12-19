-- =========================================================
-- ShengYu SaaS + YuXin IM (shengyu-saas) Clean Init Script
-- Open-Source Distribution: Schema + Essential Seed Data
-- =========================================================
CREATE DATABASE IF NOT EXISTS `shengyu-saas` DEFAULT CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci;
USE `shengyu-saas`;
SET NAMES utf8mb4;
SET FOREIGN_KEY_CHECKS = 0;


/*!40101 SET @OLD_CHARACTER_SET_CLIENT=@@CHARACTER_SET_CLIENT */;
/*!40101 SET @OLD_CHARACTER_SET_RESULTS=@@CHARACTER_SET_RESULTS */;
/*!40101 SET @OLD_COLLATION_CONNECTION=@@COLLATION_CONNECTION */;
/*!50503 SET NAMES utf8mb4 */;
/*!40103 SET @OLD_TIME_ZONE=@@TIME_ZONE */;
/*!40103 SET TIME_ZONE='+00:00' */;
/*!40014 SET @OLD_UNIQUE_CHECKS=@@UNIQUE_CHECKS, UNIQUE_CHECKS=0 */;
/*!40014 SET @OLD_FOREIGN_KEY_CHECKS=@@FOREIGN_KEY_CHECKS, FOREIGN_KEY_CHECKS=0 */;
/*!40101 SET @OLD_SQL_MODE=@@SQL_MODE, SQL_MODE='NO_AUTO_VALUE_ON_ZERO' */;
/*!40111 SET @OLD_SQL_NOTES=@@SQL_NOTES, SQL_NOTES=0 */;
DROP TABLE IF EXISTS `im_audit_log`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!50503 SET character_set_client = utf8mb4 */;
CREATE TABLE `im_audit_log` (
  `id` bigint NOT NULL AUTO_INCREMENT COMMENT '主键',
  `tenant_id` bigint NOT NULL DEFAULT '0' COMMENT '租户编号',
  `user_id` bigint NOT NULL COMMENT '用户编号',
  `event_type` varchar(64) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci NOT NULL COMMENT '事件类型(LOGIN/LOGOUT/KICKED/DEVICE_MANAGE/AUTH_FAILURE 等)',
  `event_name` varchar(128) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci NOT NULL COMMENT '事件名称(中文描述)',
  `device_id` varchar(128) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci DEFAULT NULL COMMENT '设备ID',
  `device_type` int DEFAULT NULL COMMENT '设备类型(1-Web 2-Android 3-iOS 4-Desktop)',
  `ip_address` varchar(64) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci DEFAULT NULL COMMENT 'IP地址',
  `user_agent` varchar(500) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci DEFAULT NULL COMMENT '客户端信息',
  `details` longtext CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci COMMENT '详细信息(JSON格式)',
  `timestamp` bigint DEFAULT NULL COMMENT '事件时间戳(毫秒)',
  `creator` varchar(64) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci DEFAULT '' COMMENT '创建者',
  `create_time` datetime NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '创建时间',
  `updater` varchar(64) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci DEFAULT '' COMMENT '更新者',
  `update_time` datetime NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP COMMENT '更新时间',
  `deleted` bit(1) NOT NULL DEFAULT b'0' COMMENT '是否删除',
  PRIMARY KEY (`id`) USING BTREE,
  KEY `idx_tenant_user_time` (`tenant_id`,`user_id`,`timestamp` DESC) USING BTREE COMMENT '租户+用户+时间索引',
  KEY `idx_tenant_event_time` (`tenant_id`,`event_type`,`timestamp` DESC) USING BTREE COMMENT '租户+事件类型+时间索引',
  KEY `idx_tenant` (`tenant_id`) USING BTREE COMMENT '租户索引'
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci ROW_FORMAT=DYNAMIC COMMENT='IM审计日志表(等保三级合规)';
/*!40101 SET character_set_client = @saved_cs_client */;
DROP TABLE IF EXISTS `im_call_event`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!50503 SET character_set_client = utf8mb4 */;
CREATE TABLE `im_call_event` (
  `id` bigint NOT NULL AUTO_INCREMENT COMMENT '事件ID',
  `call_id` varchar(64) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci NOT NULL COMMENT '通话ID',
  `event_id` varchar(64) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci NOT NULL COMMENT '事件ID（messageId，用于幂等）',
  `signal_type` tinyint NOT NULL COMMENT '信令类型(1-呼叫 2-接听 3-拒绝 4-挂断 5-忙线 6-切换摄像头)',
  `sender_id` bigint NOT NULL COMMENT '发送者用户ID',
  `device_id` varchar(64) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci DEFAULT NULL COMMENT '设备ID',
  `payload_json` text CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci COMMENT '事件载荷（extraData，JSON格式）',
  `create_time` datetime NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '创建时间',
  `tenant_id` bigint NOT NULL DEFAULT '0' COMMENT '租户编号',
  PRIMARY KEY (`id`) USING BTREE,
  UNIQUE KEY `uk_call_event` (`call_id`,`event_id`) USING BTREE COMMENT '通话+事件唯一索引',
  KEY `idx_call_id` (`call_id`) USING BTREE COMMENT '通话ID索引',
  KEY `idx_tenant` (`tenant_id`) USING BTREE COMMENT '租户索引'
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci ROW_FORMAT=DYNAMIC COMMENT='IM通话事件表';
/*!40101 SET character_set_client = @saved_cs_client */;
DROP TABLE IF EXISTS `im_call_event_outbox`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!50503 SET character_set_client = utf8mb4 */;
CREATE TABLE `im_call_event_outbox` (
  `id` bigint NOT NULL AUTO_INCREMENT,
  `tenant_id` bigint NOT NULL,
  `call_id` varchar(64) NOT NULL,
  `event_type` varchar(64) NOT NULL,
  `event_version` int NOT NULL,
  `recipient_id` bigint DEFAULT NULL,
  `payload` json NOT NULL,
  `status` varchar(16) NOT NULL DEFAULT 'PENDING',
  `retry_count` int NOT NULL DEFAULT '0',
  `next_retry_at` datetime DEFAULT NULL,
  `published_at` datetime DEFAULT NULL,
  `created_at` datetime NOT NULL DEFAULT CURRENT_TIMESTAMP,
  `updated_at` datetime NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
  PRIMARY KEY (`id`),
  UNIQUE KEY `uk_im_call_outbox_event` (`call_id`,`event_version`,`event_type`,`recipient_id`),
  KEY `idx_im_call_outbox_pending` (`status`,`next_retry_at`),
  KEY `idx_status_published_at` (`status`,`published_at`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci COMMENT='IM é€šè¯äº‹ä»¶äº‹åŠ¡ outbox';
/*!40101 SET character_set_client = @saved_cs_client */;
DROP TABLE IF EXISTS `im_call_participant`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!50503 SET character_set_client = utf8mb4 */;
CREATE TABLE `im_call_participant` (
  `id` bigint NOT NULL AUTO_INCREMENT COMMENT '主键ID',
  `call_id` varchar(64) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci NOT NULL COMMENT '通话ID',
  `user_id` bigint NOT NULL COMMENT '参与者用户ID',
  `device_id` varchar(128) COLLATE utf8mb4_unicode_ci DEFAULT NULL COMMENT 'å®žé™…åŠ å…¥è®¾å¤‡',
  `role` tinyint NOT NULL DEFAULT '1' COMMENT '角色：1-主叫 2-被叫',
  `join_time` datetime NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '加入时间',
  `leave_time` datetime DEFAULT NULL COMMENT '离开时间',
  `status` tinyint NOT NULL DEFAULT '1' COMMENT '状态：1-在线 2-离线 3-已离开',
  `invite_state` varchar(16) COLLATE utf8mb4_unicode_ci NOT NULL DEFAULT 'PENDING' COMMENT 'PENDING/ACCEPTED/REJECTED/BUSY/TIMEOUT',
  `join_state` varchar(16) COLLATE utf8mb4_unicode_ci NOT NULL DEFAULT 'NOT_JOINED' COMMENT 'NOT_JOINED/JOINED/LEFT',
  `joined_at` datetime DEFAULT NULL,
  `left_at` datetime DEFAULT NULL,
  `creator` varchar(64) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci DEFAULT '' COMMENT '创建者',
  `create_time` datetime NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '创建时间',
  `updater` varchar(64) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci DEFAULT '' COMMENT '更新者',
  `update_time` datetime NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP COMMENT '更新时间',
  `deleted` bit(1) NOT NULL DEFAULT b'0' COMMENT '是否删除',
  `tenant_id` bigint NOT NULL DEFAULT '0' COMMENT '租户编号',
  PRIMARY KEY (`id`) USING BTREE,
  UNIQUE KEY `uk_call_user_device` (`call_id`,`user_id`,`device_id`,`deleted`) USING BTREE,
  KEY `idx_call_id` (`call_id`) USING BTREE,
  KEY `idx_user_id` (`user_id`) USING BTREE,
  KEY `idx_tenant` (`tenant_id`) USING BTREE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci ROW_FORMAT=DYNAMIC COMMENT='IM 通话参与者表（群组通话）';
/*!40101 SET character_set_client = @saved_cs_client */;
DROP TABLE IF EXISTS `im_call_record`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!50503 SET character_set_client = utf8mb4 */;
CREATE TABLE `im_call_record` (
  `id` bigint NOT NULL AUTO_INCREMENT COMMENT '通话记录ID',
  `call_id` varchar(64) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci NOT NULL COMMENT '通话ID(唯一标识)',
  `call_type` tinyint NOT NULL COMMENT '通话类型(1-语音通话 2-视频通话)',
  `caller_id` bigint NOT NULL COMMENT '呼叫者ID',
  `callee_id` bigint NOT NULL COMMENT '被叫者ID',
  `start_time` datetime NOT NULL COMMENT '通话开始时间',
  `end_time` datetime DEFAULT NULL COMMENT '通话结束时间',
  `connected_at` datetime DEFAULT NULL COMMENT 'åª’ä½“åŒæ–¹/é¦–ä¸ªç¾¤æˆå‘˜è¿žæŽ¥æ—¶é—´',
  `duration` int NOT NULL DEFAULT '0' COMMENT '通话时长(秒)',
  `status` tinyint NOT NULL COMMENT '通话状态(1-未接听 2-已接听 3-已拒绝 4-忙线 5-已取消)',
  `state` varchar(20) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci NOT NULL DEFAULT 'INIT' COMMENT '状态机状态(INIT/RINGING/CONNECTING/CONNECTED/ENDED)',
  `state_version` int NOT NULL DEFAULT '0' COMMENT 'é€šè¯äº‹ä»¶ç‰ˆæœ¬ï¼Œå®¢æˆ·ç«¯åŽ»é‡ä¸ŽçŠ¶æ€å¯¹è´¦',
  `end_reason` varchar(20) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci DEFAULT NULL COMMENT '结束原因(HANGUP/REJECT/TIMEOUT/BUSY/CANCEL/CALLEE_OFFLINE/ERROR)',
  `accepted_device_id` varchar(64) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci DEFAULT NULL COMMENT '接听设备ID（CAS 裁决写入，用于 SDP/ICE 定向转发）',
  `chat_id` bigint DEFAULT NULL COMMENT '关联会话ID（通话结束时填入）',
  `group_id` bigint DEFAULT NULL COMMENT '群组ID（群通话时使用）',
  `record_message_id` bigint DEFAULT NULL COMMENT '通话记录消息ID（CALL_RECORD=209 生成后回填）',
  `caller_name` varchar(64) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci DEFAULT NULL COMMENT '主叫方昵称',
  `caller_avatar` varchar(512) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci DEFAULT NULL COMMENT '主叫方头像',
  `callee_name` varchar(64) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci DEFAULT NULL COMMENT '被叫方昵称',
  `callee_avatar` varchar(512) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci DEFAULT NULL COMMENT '被叫方头像',
  `room_id` varchar(64) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci DEFAULT NULL COMMENT 'Janus 房间ID',
  `provider` varchar(24) COLLATE utf8mb4_unicode_ci NOT NULL DEFAULT 'LIVEKIT' COMMENT 'RTC æä¾›æ–¹ï¼šLIVEKITï¼›åŽ†å²æ•°æ®ä»…ç”¨äºŽå±•ç¤º',
  `call_mode` varchar(16) COLLATE utf8mb4_unicode_ci NOT NULL DEFAULT 'DIRECT' COMMENT 'DIRECT/GROUP',
  `owner_id` bigint DEFAULT NULL COMMENT 'é€šè¯åˆ›å»ºè€…ï¼Œç¾¤é€šè¯æ‹¥æœ‰ç»“æŸå…¨ä½“æƒé™',
  `livekit_room` varchar(128) COLLATE utf8mb4_unicode_ci DEFAULT NULL COMMENT 'LiveKit æˆ¿é—´å',
  `creator` varchar(64) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci DEFAULT '' COMMENT '创建者',
  `create_time` datetime NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '创建时间',
  `updater` varchar(64) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci DEFAULT '' COMMENT '更新者',
  `update_time` datetime NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP COMMENT '更新时间',
  `deleted` bit(1) NOT NULL DEFAULT b'0' COMMENT '是否删除',
  `tenant_id` bigint NOT NULL DEFAULT '0' COMMENT '租户编号',
  PRIMARY KEY (`id`) USING BTREE,
  UNIQUE KEY `idx_tenant_call_id` (`tenant_id`,`call_id`) USING BTREE COMMENT '租户+通话ID唯一索引',
  UNIQUE KEY `uk_im_call_livekit_room` (`livekit_room`),
  KEY `idx_caller` (`caller_id`,`start_time` DESC) USING BTREE COMMENT '呼叫者+时间索引',
  KEY `idx_callee` (`callee_id`,`start_time` DESC) USING BTREE COMMENT '被叫者+时间索引',
  KEY `idx_callee_state` (`callee_id`,`state`) USING BTREE COMMENT '被叫者+状态索引（忙线检测）',
  KEY `idx_chat_started_at` (`chat_id`,`start_time` DESC) USING BTREE COMMENT '会话+时间索引（通话记录查询）',
  KEY `idx_tenant` (`tenant_id`) USING BTREE COMMENT '租户索引',
  KEY `idx_im_call_provider_state` (`tenant_id`,`provider`,`state`),
  KEY `idx_im_call_owner_state` (`tenant_id`,`owner_id`,`state`),
  KEY `idx_caller_state` (`caller_id`,`state`),
  KEY `idx_state_start_time` (`state`,`start_time`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci ROW_FORMAT=DYNAMIC COMMENT='IM通话记录表';
/*!40101 SET character_set_client = @saved_cs_client */;
DROP TABLE IF EXISTS `im_chat`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!50503 SET character_set_client = utf8mb4 */;
CREATE TABLE `im_chat` (
  `id` bigint NOT NULL AUTO_INCREMENT COMMENT 'ChatID',
  `chat_type` tinyint NOT NULL COMMENT '会话类型(1-单聊 2-群聊)',
  `single_user1` bigint DEFAULT NULL COMMENT '单聊用户1(较小ID)',
  `single_user2` bigint DEFAULT NULL COMMENT '单聊用户2(较大ID)',
  `group_id` bigint DEFAULT NULL COMMENT '群ID',
  `last_sequence` bigint NOT NULL DEFAULT '0' COMMENT '会话内消息序列号水位（自增）',
  `status` tinyint NOT NULL DEFAULT '1' COMMENT '状态(1-正常 2-已解散)',
  `creator` varchar(64) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci DEFAULT '' COMMENT '创建者',
  `create_time` datetime NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '创建时间',
  `updater` varchar(64) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci DEFAULT '' COMMENT '更新者',
  `update_time` datetime NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP COMMENT '更新时间',
  `deleted` bit(1) NOT NULL DEFAULT b'0' COMMENT '是否删除',
  `tenant_id` bigint NOT NULL DEFAULT '0' COMMENT '租户编号',
  PRIMARY KEY (`id`) USING BTREE,
  UNIQUE KEY `uk_single_chat` (`tenant_id`,`chat_type`,`single_user1`,`single_user2`,`deleted`) USING BTREE,
  UNIQUE KEY `uk_group_chat` (`tenant_id`,`chat_type`,`group_id`,`deleted`) USING BTREE,
  KEY `idx_tenant` (`tenant_id`) USING BTREE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci ROW_FORMAT=DYNAMIC COMMENT='IM全局会话表';
/*!40101 SET character_set_client = @saved_cs_client */;
DROP TABLE IF EXISTS `im_chat_clear_watermark`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!50503 SET character_set_client = utf8mb4 */;
CREATE TABLE `im_chat_clear_watermark` (
  `id` bigint NOT NULL AUTO_INCREMENT COMMENT '主键ID',
  `chat_id` bigint NOT NULL COMMENT 'ChatID',
  `user_id` bigint NOT NULL COMMENT '用户ID',
  `clear_sequence` bigint NOT NULL DEFAULT '0' COMMENT '清空水位（单调递增）：消息 sequence <= clear_sequence 对该用户不可见',
  `cleared_at` datetime NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '清空时间',
  `creator` varchar(64) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci DEFAULT '' COMMENT '创建者',
  `create_time` datetime NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '创建时间',
  `updater` varchar(64) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci DEFAULT '' COMMENT '更新者',
  `update_time` datetime NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP COMMENT '更新时间',
  `deleted` bit(1) NOT NULL DEFAULT b'0' COMMENT '是否删除',
  `tenant_id` bigint NOT NULL DEFAULT '0' COMMENT '租户编号',
  PRIMARY KEY (`id`) USING BTREE,
  UNIQUE KEY `uk_user_chat` (`tenant_id`,`user_id`,`chat_id`,`deleted`) USING BTREE,
  KEY `idx_user_time` (`tenant_id`,`user_id`,`update_time` DESC) USING BTREE,
  KEY `idx_chat` (`tenant_id`,`chat_id`,`deleted`) USING BTREE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci ROW_FORMAT=DYNAMIC COMMENT='IM会话清空水位表(对我清空，多端一致)';
/*!40101 SET character_set_client = @saved_cs_client */;
DROP TABLE IF EXISTS `im_chat_message`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!50503 SET character_set_client = utf8mb4 */;
CREATE TABLE `im_chat_message` (
  `id` bigint NOT NULL AUTO_INCREMENT COMMENT '消息ID',
  `chat_id` bigint NOT NULL COMMENT 'ChatID',
  `sequence` bigint NOT NULL DEFAULT '0' COMMENT '会话内序列号（单调递增，用于排序与断线补偿）',
  `sender_id` bigint NOT NULL COMMENT '发送者ID',
  `message_type` tinyint NOT NULL COMMENT '消息类型(1-文本 2-图片 3-语音 4-视频 5-文件 6-位置 7-表情包 8-自定义贴纸 10-系统消息)',
  `content` longtext CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci NOT NULL COMMENT '消息内容',
  `extra` longtext CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci COMMENT '扩展信息(JSON格式,存储文件URL、时长、大小等)',
  `send_time` datetime NOT NULL COMMENT '发送时间',
  `rev` bigint NOT NULL DEFAULT '1' COMMENT '消息版本号（最终态：撤回/编辑/删除等变更时 rev+1，用于乱序合并）',
  `status` tinyint NOT NULL DEFAULT '2' COMMENT '消息状态(2-已发送 6-已撤回)',
  `recall_time` datetime DEFAULT NULL COMMENT '撤回时间',
  `recall_by` bigint DEFAULT NULL COMMENT '撤回人ID',
  `quote_message_id` bigint DEFAULT NULL COMMENT '引用消息ID',
  `forwarded_from` json DEFAULT NULL COMMENT '转发来源信息(JSON: {originalMessageId, originalChatId, originalSenderId, originalSenderName, forwardTime})',
  `client_message_id` varchar(64) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci DEFAULT NULL COMMENT '客户端消息ID(幂等键，用于重发)',
  `mentions` json DEFAULT NULL COMMENT '被@提及用户列表(JSON数组: [{userId, nickname}])',
  `creator` varchar(64) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci DEFAULT '' COMMENT '创建者',
  `create_time` datetime NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '创建时间',
  `updater` varchar(64) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci DEFAULT '' COMMENT '更新者',
  `update_time` datetime NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP COMMENT '更新时间',
  `deleted` bit(1) NOT NULL DEFAULT b'0' COMMENT '是否删除',
  `tenant_id` bigint NOT NULL DEFAULT '0' COMMENT '租户编号',
  PRIMARY KEY (`id`) USING BTREE,
  UNIQUE KEY `uk_client_message_id` (`client_message_id`),
  KEY `idx_chat_seq` (`tenant_id`,`chat_id`,`sequence` DESC) USING BTREE,
  KEY `idx_sender_time` (`tenant_id`,`sender_id`,`send_time` DESC) USING BTREE,
  KEY `idx_tenant` (`tenant_id`) USING BTREE,
  KEY `idx_search_scope` (`tenant_id`,`chat_id`,`message_type`,`send_time` DESC,`deleted`),
  KEY `idx_chat_type_sendtime` (`chat_id`,`deleted`,`message_type`,`send_time` DESC),
  KEY `idx_tenant_chat_sendtime` (`tenant_id`,`chat_id`,`send_time` DESC),
  KEY `idx_tenant_type_sendtime` (`tenant_id`,`deleted`,`message_type`,`send_time` DESC)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci ROW_FORMAT=DYNAMIC COMMENT='IM消息表(全局会话单份存储)';
/*!40101 SET character_set_client = @saved_cs_client */;
DROP TABLE IF EXISTS `im_chat_message_tombstone`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!50503 SET character_set_client = utf8mb4 */;
CREATE TABLE `im_chat_message_tombstone` (
  `id` bigint NOT NULL AUTO_INCREMENT COMMENT '主键ID',
  `chat_id` bigint NOT NULL COMMENT 'ChatID',
  `user_id` bigint NOT NULL COMMENT '用户ID',
  `message_id` bigint NOT NULL COMMENT '消息ID',
  `deleted_at` datetime NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '对我删除时间',
  `creator` varchar(64) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci DEFAULT '' COMMENT '创建者',
  `create_time` datetime NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '创建时间',
  `updater` varchar(64) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci DEFAULT '' COMMENT '更新者',
  `update_time` datetime NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP COMMENT '更新时间',
  `deleted` bit(1) NOT NULL DEFAULT b'0' COMMENT '是否删除',
  `tenant_id` bigint NOT NULL DEFAULT '0' COMMENT '租户编号',
  PRIMARY KEY (`id`) USING BTREE,
  UNIQUE KEY `uk_user_message` (`tenant_id`,`user_id`,`message_id`,`deleted`) USING BTREE,
  KEY `idx_user_chat` (`tenant_id`,`user_id`,`chat_id`,`deleted`) USING BTREE,
  KEY `idx_chat_message` (`tenant_id`,`chat_id`,`message_id`,`deleted`) USING BTREE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci ROW_FORMAT=DYNAMIC COMMENT='IM消息对我删除墓碑表(多端一致)';
/*!40101 SET character_set_client = @saved_cs_client */;
DROP TABLE IF EXISTS `im_chat_user`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!50503 SET character_set_client = utf8mb4 */;
CREATE TABLE `im_chat_user` (
  `id` bigint NOT NULL AUTO_INCREMENT COMMENT '用户会话ID',
  `chat_id` bigint NOT NULL COMMENT 'ChatID',
  `user_id` bigint NOT NULL COMMENT '用户ID',
  `unread_count` int NOT NULL DEFAULT '0' COMMENT '未读消息数',
  `last_read_message_id` bigint DEFAULT NULL COMMENT '最后已读消息ID',
  `last_read_sequence` bigint NOT NULL DEFAULT '0' COMMENT '最后已读序列号水位（单调递增）',
  `last_message_id` bigint DEFAULT NULL COMMENT '最后一条消息ID',
  `last_message_sequence` bigint NOT NULL DEFAULT '0' COMMENT '最后一条消息序列号水位（单调递增）',
  `last_message_sender_id` bigint DEFAULT NULL COMMENT '最后一条消息发送者ID（冗余字段，避免回表查询 im_chat_message）',
  `last_message_type` tinyint DEFAULT NULL COMMENT '最后一条消息类型(同 im_chat_message.message_type)',
  `last_message_content` varchar(500) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci DEFAULT NULL COMMENT '最后一条消息预览',
  `last_message_has_at_me` bit(1) NOT NULL DEFAULT b'0' COMMENT '最后一条消息是否@了我（用于会话列表[有人@我]标记）',
  `last_message_time` datetime DEFAULT NULL COMMENT '最后一条消息时间',
  `is_pinned` bit(1) NOT NULL DEFAULT b'0' COMMENT '是否置顶',
  `no_disturb` bit(1) NOT NULL DEFAULT b'0' COMMENT '是否免打扰',
  `draft` varchar(1000) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci DEFAULT NULL COMMENT '草稿内容',
  `deleted_by_user` bit(1) NOT NULL DEFAULT b'0' COMMENT '用户是否删除会话',
  `group_member_status` tinyint NOT NULL DEFAULT '0' COMMENT '群组成员状态：0=正常(在群内), 1=已退出(主动退群), 2=已被踢(被群主/管理员踢出), 3=群已解散',
  `left_at` datetime DEFAULT NULL COMMENT '离群时间（被踢/退群时间，用于限制只能查询离群前的消息）',
  `snapshot_data` json DEFAULT NULL COMMENT '群组快照数据JSON（被踢/退群/解散时冻结，包含群名称、公告、成员列表关键信息等）',
  `creator` varchar(64) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci DEFAULT '' COMMENT '创建者',
  `create_time` datetime NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '创建时间',
  `updater` varchar(64) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci DEFAULT '' COMMENT '更新者',
  `update_time` datetime NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP COMMENT '更新时间',
  `deleted` bit(1) NOT NULL DEFAULT b'0' COMMENT '是否删除',
  `tenant_id` bigint NOT NULL DEFAULT '0' COMMENT '租户编号',
  PRIMARY KEY (`id`) USING BTREE,
  UNIQUE KEY `uk_user_chat` (`tenant_id`,`user_id`,`chat_id`,`deleted`) USING BTREE,
  KEY `idx_user_time` (`tenant_id`,`user_id`,`last_message_time` DESC) USING BTREE,
  KEY `idx_chat` (`tenant_id`,`chat_id`) USING BTREE,
  KEY `idx_user_group_status` (`tenant_id`,`user_id`,`group_member_status`) USING BTREE,
  KEY `idx_user_pinned_time` (`tenant_id`,`user_id`,`deleted_by_user`,`is_pinned`,`last_message_time` DESC),
  KEY `idx_chat_user_deleted` (`tenant_id`,`chat_id`,`user_id`,`deleted`,`deleted_by_user`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci ROW_FORMAT=DYNAMIC COMMENT='IM用户会话状态表';
/*!40101 SET character_set_client = @saved_cs_client */;
DROP TABLE IF EXISTS `im_contact_setting`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!50503 SET character_set_client = utf8mb4 */;
CREATE TABLE `im_contact_setting` (
  `id` bigint NOT NULL AUTO_INCREMENT COMMENT '设置ID',
  `user_id` bigint NOT NULL COMMENT '用户ID',
  `contact_id` bigint NOT NULL COMMENT '联系人ID',
  `remark_name` varchar(50) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci DEFAULT NULL COMMENT '备注名(保留字段,当前版本未使用)',
  `star` bit(1) NOT NULL DEFAULT b'0' COMMENT '是否星标',
  `no_disturb` bit(1) NOT NULL DEFAULT b'0' COMMENT '是否免打扰',
  `creator` varchar(64) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci DEFAULT '' COMMENT '创建者',
  `create_time` datetime NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '创建时间',
  `updater` varchar(64) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci DEFAULT '' COMMENT '更新者',
  `update_time` datetime NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP COMMENT '更新时间',
  `deleted` bit(1) NOT NULL DEFAULT b'0' COMMENT '是否删除',
  `tenant_id` bigint NOT NULL DEFAULT '0' COMMENT '租户编号',
  PRIMARY KEY (`id`) USING BTREE,
  UNIQUE KEY `idx_user_contact_deleted` (`user_id`,`contact_id`,`tenant_id`,`deleted`) USING BTREE COMMENT '用户+联系人+删除状态唯一索引',
  KEY `idx_tenant` (`tenant_id`) USING BTREE COMMENT '租户索引'
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci ROW_FORMAT=DYNAMIC COMMENT='IM联系人设置表';
/*!40101 SET character_set_client = @saved_cs_client */;
DROP TABLE IF EXISTS `im_conversation_user_state`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!50503 SET character_set_client = utf8mb4 */;
CREATE TABLE `im_conversation_user_state` (
  `id` bigint NOT NULL AUTO_INCREMENT COMMENT '主键ID',
  `chat_id` bigint NOT NULL COMMENT 'ChatID',
  `user_id` bigint NOT NULL COMMENT '用户ID',
  `cursor_version` bigint NOT NULL DEFAULT '0' COMMENT '会话同步游标版本号（用户维度）',
  `conversation_version` bigint NOT NULL DEFAULT '0' COMMENT '会话版本号（会话级，用于合并快照）',
  `unread_count` int NOT NULL DEFAULT '0' COMMENT '未读消息数',
  `last_read_sequence` bigint NOT NULL DEFAULT '0' COMMENT '最后已读序列号水位（单调递增）',
  `last_read_time` datetime DEFAULT NULL COMMENT '最后已读时间',
  `last_message_id` bigint DEFAULT NULL COMMENT '最后一条消息ID',
  `last_message_sequence` bigint NOT NULL DEFAULT '0' COMMENT '最后一条消息序列号水位（单调递增）',
  `last_message_sender_id` bigint DEFAULT NULL COMMENT '最后一条消息发送者ID（冗余字段，避免回表查询 im_chat_message）',
  `last_message_type` tinyint DEFAULT NULL COMMENT '最后一条消息类型(同 im_chat_message.message_type)',
  `last_message_content` varchar(500) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci DEFAULT NULL COMMENT '最后一条消息预览',
  `last_message_has_at_me` bit(1) NOT NULL DEFAULT b'0' COMMENT '最后一条消息是否@了我（用于会话列表[有人@我]标记）',
  `last_message_time` datetime DEFAULT NULL COMMENT '最后一条消息时间',
  `is_pinned` bit(1) NOT NULL DEFAULT b'0' COMMENT '是否置顶',
  `no_disturb` bit(1) NOT NULL DEFAULT b'0' COMMENT '是否免打扰',
  `draft` varchar(1000) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci DEFAULT NULL COMMENT '草稿内容',
  `deleted_by_user` bit(1) NOT NULL DEFAULT b'0' COMMENT '用户是否删除会话',
  `group_member_status` tinyint DEFAULT NULL COMMENT '群组成员状态：0=正常(在群内), 1=已退出(主动退群), 2=已被踢(被群主/管理员踢出), 3=群已解散',
  `left_at` datetime DEFAULT NULL COMMENT '离群时间（被踢/退群时间，用于会话列表展示）',
  `snapshot_data` json DEFAULT NULL COMMENT '群组快照数据JSON（被踢/退群/解散时冻结，用于会话列表和聊天页展示）',
  `member_snapshot_json` json DEFAULT NULL COMMENT '群成员快照JSON（在踢人/退群/群解散时保存，用于不在群内的用户查看历史成员）',
  `creator` varchar(64) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci DEFAULT '' COMMENT '创建者',
  `create_time` datetime NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '创建时间',
  `updater` varchar(64) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci DEFAULT '' COMMENT '更新者',
  `update_time` datetime NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP COMMENT '更新时间',
  `deleted` bit(1) NOT NULL DEFAULT b'0' COMMENT '是否删除',
  `tenant_id` bigint NOT NULL DEFAULT '0' COMMENT '租户编号',
  PRIMARY KEY (`id`) USING BTREE,
  UNIQUE KEY `uk_user_chat_state` (`tenant_id`,`user_id`,`chat_id`,`deleted`) USING BTREE,
  KEY `idx_user_cursor` (`tenant_id`,`user_id`,`cursor_version`) USING BTREE,
  KEY `idx_chat` (`tenant_id`,`chat_id`) USING BTREE,
  KEY `idx_user_group_status` (`tenant_id`,`user_id`,`group_member_status`) USING BTREE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci ROW_FORMAT=DYNAMIC COMMENT='IM会话-用户态表';
/*!40101 SET character_set_client = @saved_cs_client */;
DROP TABLE IF EXISTS `im_group`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!50503 SET character_set_client = utf8mb4 */;
CREATE TABLE `im_group` (
  `id` bigint NOT NULL AUTO_INCREMENT COMMENT '群ID',
  `name` varchar(50) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci NOT NULL COMMENT '群名称',
  `avatar` varchar(512) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci DEFAULT NULL COMMENT '群头像',
  `owner_id` bigint NOT NULL COMMENT '群主ID',
  `group_type` tinyint NOT NULL DEFAULT '1' COMMENT '群类型(1-普通群 2-工作群)',
  `member_count` int NOT NULL DEFAULT '0' COMMENT '成员数量',
  `max_member_count` int NOT NULL DEFAULT '500' COMMENT '最大成员数量',
  `notice` varchar(1000) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci DEFAULT NULL COMMENT '群公告',
  `notice_pinned` bit(1) NOT NULL DEFAULT b'0' COMMENT '群公告是否置顶',
  `introduction` varchar(500) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci DEFAULT NULL COMMENT '群简介',
  `status` tinyint NOT NULL DEFAULT '1' COMMENT '群状态(1-正常 2-已解散)',
  `allow_member_invite` bit(1) NOT NULL DEFAULT b'1' COMMENT '是否允许成员邀请',
  `need_approval` bit(1) NOT NULL DEFAULT b'0' COMMENT '加群是否需要审批',
  `mute_all` bit(1) NOT NULL DEFAULT b'0' COMMENT '是否全员禁言',
  `creator` varchar(64) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci DEFAULT '' COMMENT '创建者',
  `create_time` datetime NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '创建时间',
  `updater` varchar(64) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci DEFAULT '' COMMENT '更新者',
  `update_time` datetime NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP COMMENT '更新时间',
  `deleted` bit(1) NOT NULL DEFAULT b'0' COMMENT '是否删除',
  `tenant_id` bigint NOT NULL DEFAULT '0' COMMENT '租户编号',
  PRIMARY KEY (`id`) USING BTREE,
  KEY `idx_owner` (`owner_id`) USING BTREE COMMENT '群主索引',
  KEY `idx_tenant` (`tenant_id`) USING BTREE COMMENT '租户索引'
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci ROW_FORMAT=DYNAMIC COMMENT='IM群组表';
/*!40101 SET character_set_client = @saved_cs_client */;
DROP TABLE IF EXISTS `im_group_file`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!50503 SET character_set_client = utf8mb4 */;
CREATE TABLE `im_group_file` (
  `id` bigint NOT NULL AUTO_INCREMENT COMMENT '主键ID',
  `group_id` bigint NOT NULL COMMENT '群组ID',
  `file_id` bigint NOT NULL COMMENT '文件ID(关联 infra_file.id)',
  `uploader_id` bigint NOT NULL COMMENT '上传者ID',
  `folder_id` bigint DEFAULT '0' COMMENT '文件夹ID(0表示根目录)',
  `is_favorite` bit(1) DEFAULT b'0' COMMENT '是否收藏',
  `download_count` int DEFAULT '0' COMMENT '下载次数',
  `creator` varchar(64) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci DEFAULT '' COMMENT '创建者',
  `create_time` datetime NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '创建时间',
  `updater` varchar(64) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci DEFAULT '' COMMENT '更新者',
  `update_time` datetime NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP COMMENT '更新时间',
  `deleted` bit(1) NOT NULL DEFAULT b'0' COMMENT '是否删除',
  `tenant_id` bigint NOT NULL DEFAULT '0' COMMENT '租户编号',
  PRIMARY KEY (`id`) USING BTREE,
  UNIQUE KEY `uk_group_file_deleted` (`group_id`,`file_id`,`tenant_id`,`deleted`) USING BTREE COMMENT '群组文件唯一索引(包含deleted)',
  KEY `idx_group` (`group_id`,`tenant_id`) USING BTREE COMMENT '群组索引',
  KEY `idx_uploader` (`uploader_id`) USING BTREE COMMENT '上传者索引',
  KEY `idx_folder` (`folder_id`) USING BTREE COMMENT '文件夹索引',
  KEY `idx_tenant` (`tenant_id`) USING BTREE COMMENT '租户索引',
  KEY `idx_group_del_ctime` (`group_id`,`deleted`,`create_time`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci ROW_FORMAT=DYNAMIC COMMENT='IM群文件关联表';
/*!40101 SET character_set_client = @saved_cs_client */;
DROP TABLE IF EXISTS `im_group_folder`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!50503 SET character_set_client = utf8mb4 */;
CREATE TABLE `im_group_folder` (
  `id` bigint NOT NULL AUTO_INCREMENT COMMENT '主键ID',
  `group_id` bigint NOT NULL COMMENT '群组ID',
  `folder_name` varchar(100) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci NOT NULL COMMENT '文件夹名称',
  `parent_id` bigint DEFAULT '0' COMMENT '父文件夹ID(0表示根目录)',
  `creator` varchar(64) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci DEFAULT '' COMMENT '创建者',
  `create_time` datetime NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '创建时间',
  `updater` varchar(64) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci DEFAULT '' COMMENT '更新者',
  `update_time` datetime NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP COMMENT '更新时间',
  `deleted` bit(1) NOT NULL DEFAULT b'0' COMMENT '是否删除',
  `tenant_id` bigint NOT NULL DEFAULT '0' COMMENT '租户编号',
  PRIMARY KEY (`id`) USING BTREE,
  KEY `idx_group` (`group_id`,`tenant_id`) USING BTREE COMMENT '群组索引',
  KEY `idx_parent` (`parent_id`) USING BTREE COMMENT '父文件夹索引',
  KEY `idx_tenant` (`tenant_id`) USING BTREE COMMENT '租户索引'
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci ROW_FORMAT=DYNAMIC COMMENT='IM群文件夹表';
/*!40101 SET character_set_client = @saved_cs_client */;
DROP TABLE IF EXISTS `im_group_invite`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!50503 SET character_set_client = utf8mb4 */;
CREATE TABLE `im_group_invite` (
  `id` bigint NOT NULL AUTO_INCREMENT COMMENT '邀请ID',
  `group_id` bigint NOT NULL COMMENT '群ID',
  `invite_code` varchar(64) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci NOT NULL COMMENT '邀请码(唯一)',
  `creator_id` bigint NOT NULL COMMENT '创建者ID',
  `expire_time` datetime NOT NULL COMMENT '过期时间',
  `max_use_count` int NOT NULL DEFAULT '0' COMMENT '最大使用次数(0表示不限制)',
  `used_count` int NOT NULL DEFAULT '0' COMMENT '已使用次数',
  `status` tinyint NOT NULL DEFAULT '1' COMMENT '状态(1-有效 2-已过期 3-已禁用)',
  `creator` varchar(64) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci DEFAULT '' COMMENT '创建者',
  `create_time` datetime NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '创建时间',
  `updater` varchar(64) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci DEFAULT '' COMMENT '更新者',
  `update_time` datetime NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP COMMENT '更新时间',
  `deleted` bit(1) NOT NULL DEFAULT b'0' COMMENT '是否删除',
  `tenant_id` bigint NOT NULL DEFAULT '0' COMMENT '租户编号',
  PRIMARY KEY (`id`) USING BTREE,
  UNIQUE KEY `idx_tenant_invite_code` (`tenant_id`,`invite_code`) USING BTREE COMMENT '租户+邀请码唯一索引',
  KEY `idx_group` (`group_id`) USING BTREE COMMENT '群组索引',
  KEY `idx_expire` (`expire_time`,`status`) USING BTREE COMMENT '过期时间+状态索引',
  KEY `idx_tenant` (`tenant_id`) USING BTREE COMMENT '租户索引'
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci ROW_FORMAT=DYNAMIC COMMENT='IM群邀请码表';
/*!40101 SET character_set_client = @saved_cs_client */;
DROP TABLE IF EXISTS `im_group_join_request`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!50503 SET character_set_client = utf8mb4 */;
CREATE TABLE `im_group_join_request` (
  `id` bigint NOT NULL AUTO_INCREMENT COMMENT '申请单ID',
  `group_id` bigint NOT NULL COMMENT '群ID',
  `applicant_user_id` bigint NOT NULL COMMENT '申请人用户ID',
  `invite_code` varchar(64) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci DEFAULT NULL COMMENT '触发申请的邀请码',
  `status` tinyint NOT NULL DEFAULT '1' COMMENT '状态(1-待审批 2-已通过 3-已拒绝)',
  `reject_reason` varchar(255) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci DEFAULT NULL COMMENT '拒绝原因',
  `handled_by` bigint DEFAULT NULL COMMENT '处理人用户ID',
  `handled_time` datetime DEFAULT NULL COMMENT '处理时间',
  `creator` varchar(64) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci DEFAULT '' COMMENT '创建者',
  `create_time` datetime NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '创建时间',
  `updater` varchar(64) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci DEFAULT '' COMMENT '更新者',
  `update_time` datetime NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP COMMENT '更新时间',
  `deleted` bit(1) NOT NULL DEFAULT b'0' COMMENT '是否删除',
  `tenant_id` bigint NOT NULL DEFAULT '0' COMMENT '租户编号',
  PRIMARY KEY (`id`) USING BTREE,
  KEY `idx_group_status` (`group_id`,`status`) USING BTREE COMMENT '群组+状态索引',
  KEY `idx_group_applicant_status` (`group_id`,`applicant_user_id`,`status`) USING BTREE COMMENT '群组+申请人+状态索引',
  KEY `idx_tenant` (`tenant_id`) USING BTREE COMMENT '租户索引'
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci ROW_FORMAT=DYNAMIC COMMENT='IM群加群申请表';
/*!40101 SET character_set_client = @saved_cs_client */;
DROP TABLE IF EXISTS `im_group_member`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!50503 SET character_set_client = utf8mb4 */;
CREATE TABLE `im_group_member` (
  `id` bigint NOT NULL AUTO_INCREMENT COMMENT '成员ID',
  `group_id` bigint NOT NULL COMMENT '群ID',
  `user_id` bigint NOT NULL COMMENT '用户ID',
  `role` tinyint NOT NULL DEFAULT '3' COMMENT '角色(1-群主 2-管理员 3-普通成员)',
  `nickname` varchar(50) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci DEFAULT NULL COMMENT '群昵称',
  `join_time` datetime NOT NULL COMMENT '加入时间',
  `mute_end_time` datetime DEFAULT NULL COMMENT '禁言结束时间',
  `creator` varchar(64) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci DEFAULT '' COMMENT '创建者',
  `create_time` datetime NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '创建时间',
  `updater` varchar(64) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci DEFAULT '' COMMENT '更新者',
  `update_time` datetime NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP COMMENT '更新时间',
  `deleted` bit(1) NOT NULL DEFAULT b'0' COMMENT '是否删除',
  `tenant_id` bigint NOT NULL DEFAULT '0' COMMENT '租户编号',
  PRIMARY KEY (`id`) USING BTREE,
  UNIQUE KEY `idx_group_user_deleted` (`group_id`,`user_id`,`tenant_id`,`deleted`) USING BTREE COMMENT '群+用户+删除状态唯一索引',
  KEY `idx_user` (`user_id`) USING BTREE COMMENT '用户索引',
  KEY `idx_tenant` (`tenant_id`) USING BTREE COMMENT '租户索引',
  KEY `idx_group_deleted` (`group_id`,`deleted`),
  KEY `idx_group_role_deleted` (`group_id`,`role`,`deleted`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci ROW_FORMAT=DYNAMIC COMMENT='IM群成员表';
/*!40101 SET character_set_client = @saved_cs_client */;
DROP TABLE IF EXISTS `im_meme`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!50503 SET character_set_client = utf8mb4 */;
CREATE TABLE `im_meme` (
  `id` bigint NOT NULL AUTO_INCREMENT COMMENT 'ä¸»é”®ID',
  `title` varchar(128) COLLATE utf8mb4_unicode_ci NOT NULL DEFAULT '' COMMENT 'è¡¨æƒ…æ ‡é¢˜/æè¿°',
  `url` varchar(512) COLLATE utf8mb4_unicode_ci NOT NULL DEFAULT '' COMMENT 'é«˜æ¸…åŽŸå›¾/åŠ¨å›¾URL',
  `thumb_url` varchar(512) COLLATE utf8mb4_unicode_ci NOT NULL DEFAULT '' COMMENT 'ç¼©ç•¥å›¾URL',
  `width` int NOT NULL DEFAULT '0' COMMENT 'å®½åº¦',
  `height` int NOT NULL DEFAULT '0' COMMENT 'é«˜åº¦',
  `mime_type` varchar(32) COLLATE utf8mb4_unicode_ci NOT NULL DEFAULT 'image/jpeg' COMMENT 'åª’ä½“ç±»åž‹',
  `tags` varchar(512) COLLATE utf8mb4_unicode_ci NOT NULL DEFAULT '' COMMENT 'é€—å·åˆ†éš”æ ‡ç­¾',
  `sort_no` int NOT NULL DEFAULT '0' COMMENT 'æŽ’åºæƒé‡',
  `usage_count` bigint NOT NULL DEFAULT '0' COMMENT 'ä½¿ç”¨æ¬¡æ•°ç»Ÿè®¡',
  `status` tinyint NOT NULL DEFAULT '0' COMMENT 'çŠ¶æ€: 0æ­£å¸¸, 1ç¦ç”¨',
  `creator` varchar(64) COLLATE utf8mb4_unicode_ci DEFAULT '' COMMENT 'åˆ›å»ºè€…',
  `create_time` datetime NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT 'åˆ›å»ºæ—¶é—´',
  `updater` varchar(64) COLLATE utf8mb4_unicode_ci DEFAULT '' COMMENT 'æ›´æ–°è€…',
  `update_time` datetime NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP COMMENT 'æ›´æ–°æ—¶é—´',
  `deleted` bit(1) NOT NULL DEFAULT b'0' COMMENT 'æ˜¯å¦åˆ é™¤',
  PRIMARY KEY (`id`),
  KEY `idx_status_sort` (`status`,`sort_no`,`deleted`),
  KEY `idx_title` (`title`),
  KEY `idx_tags` (`tags`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci COMMENT='IM æ–—å›¾è¡¨æƒ…ç´ æè¡¨';
/*!40101 SET character_set_client = @saved_cs_client */;
DROP TABLE IF EXISTS `im_message_favorite`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!50503 SET character_set_client = utf8mb4 */;
CREATE TABLE `im_message_favorite` (
  `id` bigint NOT NULL AUTO_INCREMENT COMMENT '主键ID',
  `user_id` bigint NOT NULL COMMENT '收藏用户ID',
  `message_id` bigint NOT NULL COMMENT '消息ID',
  `chat_id` bigint NOT NULL COMMENT '会话ID',
  `anchor_sequence` bigint NOT NULL DEFAULT '0' COMMENT '收藏时锚点序列号',
  `message_type` tinyint DEFAULT NULL COMMENT '收藏时消息类型快照',
  `message_preview` varchar(500) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci DEFAULT NULL COMMENT '收藏时消息预览快照',
  `message_content` longtext CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci COMMENT '收藏时消息内容快照',
  `message_extra` longtext CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci COMMENT '收藏时消息扩展快照',
  `message_snapshot` longtext CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci COMMENT '收藏时完整消息快照(JSON)',
  `source_send_time` datetime DEFAULT NULL COMMENT '收藏时原消息发送时间',
  `creator` varchar(64) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci DEFAULT '' COMMENT '创建者',
  `create_time` datetime NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '创建时间',
  `updater` varchar(64) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci DEFAULT '' COMMENT '更新者',
  `update_time` datetime NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP COMMENT '更新时间',
  `deleted` bit(1) NOT NULL DEFAULT b'0' COMMENT '是否删除',
  `tenant_id` bigint NOT NULL DEFAULT '0' COMMENT '租户编号',
  PRIMARY KEY (`id`) USING BTREE,
  KEY `idx_user_message_deleted` (`tenant_id`,`user_id`,`message_id`,`deleted`) USING BTREE,
  KEY `idx_user_created` (`tenant_id`,`user_id`,`create_time`,`deleted`) USING BTREE,
  KEY `idx_chat_anchor` (`tenant_id`,`chat_id`,`anchor_sequence`,`deleted`) USING BTREE,
  KEY `idx_tenant_user_del_ctime` (`tenant_id`,`user_id`,`deleted`,`create_time`,`id`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci ROW_FORMAT=DYNAMIC COMMENT='IM消息收藏表';
/*!40101 SET character_set_client = @saved_cs_client */;
DROP TABLE IF EXISTS `im_message_read`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!50503 SET character_set_client = utf8mb4 */;
CREATE TABLE `im_message_read` (
  `id` bigint NOT NULL AUTO_INCREMENT COMMENT '已读ID',
  `message_id` bigint NOT NULL COMMENT '消息ID',
  `user_id` bigint NOT NULL COMMENT '用户ID',
  `read_time` datetime NOT NULL COMMENT '已读时间',
  `creator` varchar(64) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci DEFAULT '' COMMENT '创建者',
  `create_time` datetime NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '创建时间',
  `deleted` bit(1) NOT NULL DEFAULT b'0' COMMENT '是否删除',
  `tenant_id` bigint NOT NULL DEFAULT '0' COMMENT '租户编号',
  PRIMARY KEY (`id`) USING BTREE,
  UNIQUE KEY `idx_message_user_deleted` (`message_id`,`user_id`,`tenant_id`,`deleted`) USING BTREE COMMENT '消息+用户+删除状态唯一索引',
  KEY `idx_user` (`user_id`) USING BTREE COMMENT '用户索引',
  KEY `idx_tenant` (`tenant_id`) USING BTREE COMMENT '租户索引',
  KEY `idx_message_deleted` (`message_id`,`deleted`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci ROW_FORMAT=DYNAMIC COMMENT='IM消息已读表(群聊)';
/*!40101 SET character_set_client = @saved_cs_client */;
DROP TABLE IF EXISTS `im_message_voice_play`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!50503 SET character_set_client = utf8mb4 */;
CREATE TABLE `im_message_voice_play` (
  `id` bigint NOT NULL AUTO_INCREMENT COMMENT '主键ID',
  `message_id` bigint NOT NULL COMMENT '语音消息ID',
  `chat_id` bigint NOT NULL COMMENT '会话ID',
  `user_id` bigint NOT NULL COMMENT '播放用户ID',
  `played_time` datetime NOT NULL COMMENT '首次播放时间',
  `creator` varchar(64) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci DEFAULT '' COMMENT '创建者',
  `create_time` datetime NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '创建时间',
  `updater` varchar(64) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci DEFAULT '' COMMENT '更新者',
  `update_time` datetime NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP COMMENT '更新时间',
  `deleted` bit(1) NOT NULL DEFAULT b'0' COMMENT '是否删除',
  `tenant_id` bigint NOT NULL DEFAULT '0' COMMENT '租户编号',
  PRIMARY KEY (`id`) USING BTREE,
  UNIQUE KEY `idx_message_user_deleted` (`message_id`,`user_id`,`tenant_id`,`deleted`) USING BTREE COMMENT '消息+用户+删除状态唯一索引',
  KEY `idx_user_chat` (`user_id`,`chat_id`,`tenant_id`,`deleted`) USING BTREE COMMENT '用户会话查询索引',
  KEY `idx_played_time` (`played_time`,`tenant_id`,`deleted`) USING BTREE COMMENT '首次播放时间查询索引',
  KEY `idx_tenant` (`tenant_id`) USING BTREE COMMENT '租户索引'
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci ROW_FORMAT=DYNAMIC COMMENT='IM语音消息播放状态表';
/*!40101 SET character_set_client = @saved_cs_client */;
DROP TABLE IF EXISTS `im_notification`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!50503 SET character_set_client = utf8mb4 */;
CREATE TABLE `im_notification` (
  `id` bigint NOT NULL AUTO_INCREMENT COMMENT '通知ID',
  `user_id` bigint NOT NULL COMMENT '接收用户ID',
  `notify_type` tinyint NOT NULL COMMENT '通知类型(1-系统公告 2-流程审批 3-待办提醒 4-自定义通知)',
  `title` varchar(200) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci NOT NULL COMMENT '通知标题',
  `content` longtext CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci NOT NULL COMMENT '通知内容',
  `icon` varchar(512) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci DEFAULT NULL COMMENT '通知图标URL',
  `extra` longtext CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci COMMENT '扩展信息(JSON格式,存储操作按钮、跳转配置、业务数据等)',
  `is_read` bit(1) NOT NULL DEFAULT b'0' COMMENT '是否已读',
  `read_time` datetime DEFAULT NULL COMMENT '已读时间',
  `is_important` bit(1) NOT NULL DEFAULT b'0' COMMENT '是否重要(重要通知需强制阅读)',
  `expire_time` datetime DEFAULT NULL COMMENT '过期时间',
  `status` tinyint NOT NULL DEFAULT '1' COMMENT '通知状态(1-正常 2-已过期 3-已撤回)',
  `creator` varchar(64) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci DEFAULT '' COMMENT '创建者',
  `create_time` datetime NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '创建时间',
  `updater` varchar(64) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci DEFAULT '' COMMENT '更新者',
  `update_time` datetime NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP COMMENT '更新时间',
  `deleted` bit(1) NOT NULL DEFAULT b'0' COMMENT '是否删除',
  `tenant_id` bigint NOT NULL DEFAULT '0' COMMENT '租户编号',
  PRIMARY KEY (`id`) USING BTREE,
  KEY `idx_user_time` (`user_id`,`create_time` DESC) USING BTREE COMMENT '用户+时间索引',
  KEY `idx_user_read` (`user_id`,`is_read`) USING BTREE COMMENT '用户+已读状态索引',
  KEY `idx_type` (`notify_type`) USING BTREE COMMENT '通知类型索引',
  KEY `idx_tenant` (`tenant_id`) USING BTREE COMMENT '租户索引'
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci ROW_FORMAT=DYNAMIC COMMENT='IM通知表';
/*!40101 SET character_set_client = @saved_cs_client */;
DROP TABLE IF EXISTS `im_user_cursor`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!50503 SET character_set_client = utf8mb4 */;
CREATE TABLE `im_user_cursor` (
  `id` bigint NOT NULL AUTO_INCREMENT COMMENT '主键ID',
  `tenant_id` bigint NOT NULL DEFAULT '0' COMMENT '租户编号',
  `user_id` bigint NOT NULL COMMENT '用户ID',
  `next_cursor_version` bigint NOT NULL DEFAULT '0' COMMENT '下一个会话同步游标版本号',
  `creator` varchar(64) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci DEFAULT '' COMMENT '创建者',
  `create_time` datetime NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '创建时间',
  `updater` varchar(64) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci DEFAULT '' COMMENT '更新者',
  `update_time` datetime NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP COMMENT '更新时间',
  `deleted` bit(1) NOT NULL DEFAULT b'0' COMMENT '是否删除',
  PRIMARY KEY (`id`) USING BTREE,
  UNIQUE KEY `uk_user_cursor` (`tenant_id`,`user_id`,`deleted`) USING BTREE,
  KEY `idx_tenant` (`tenant_id`) USING BTREE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci ROW_FORMAT=DYNAMIC COMMENT='IM用户会话游标分配器';
/*!40101 SET character_set_client = @saved_cs_client */;
DROP TABLE IF EXISTS `im_user_sticker`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!50503 SET character_set_client = utf8mb4 */;
CREATE TABLE `im_user_sticker` (
  `id` bigint NOT NULL AUTO_INCREMENT COMMENT '主键ID',
  `user_id` bigint NOT NULL COMMENT '用户ID',
  `file_id` bigint NOT NULL COMMENT '原图文件ID',
  `thumb_file_id` bigint DEFAULT NULL COMMENT '缩略图文件ID',
  `name` varchar(128) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci DEFAULT NULL COMMENT '表情名称',
  `md5` varchar(64) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci NOT NULL COMMENT '文件MD5或幂等键',
  `width` int DEFAULT NULL COMMENT '宽度',
  `height` int DEFAULT NULL COMMENT '高度',
  `mime_type` varchar(64) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci DEFAULT NULL COMMENT '媒体类型',
  `source_type` tinyint NOT NULL DEFAULT '1' COMMENT '来源(1-上传 2-聊天收藏 3-商店)',
  `source_message_id` bigint DEFAULT NULL COMMENT '来源消息ID',
  `sort_no` int NOT NULL DEFAULT '0' COMMENT '排序号',
  `status` tinyint NOT NULL DEFAULT '1' COMMENT '状态(1-正常 2-已移除)',
  `creator` varchar(64) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci DEFAULT '' COMMENT '创建者',
  `create_time` datetime NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '创建时间',
  `updater` varchar(64) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci DEFAULT '' COMMENT '更新者',
  `update_time` datetime NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP COMMENT '更新时间',
  `deleted` bit(1) NOT NULL DEFAULT b'0' COMMENT '是否删除',
  `tenant_id` bigint NOT NULL DEFAULT '0' COMMENT '租户编号',
  PRIMARY KEY (`id`) USING BTREE,
  UNIQUE KEY `uk_user_md5_deleted` (`tenant_id`,`user_id`,`md5`,`deleted`) USING BTREE,
  KEY `idx_user_sort_deleted` (`tenant_id`,`user_id`,`sort_no`,`deleted`) USING BTREE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci ROW_FORMAT=DYNAMIC COMMENT='IM用户自定义表情表';
/*!40101 SET character_set_client = @saved_cs_client */;
DROP TABLE IF EXISTS `im_user_sticker_recent`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!50503 SET character_set_client = utf8mb4 */;
CREATE TABLE `im_user_sticker_recent` (
  `id` bigint NOT NULL AUTO_INCREMENT COMMENT '主键ID',
  `user_id` bigint NOT NULL COMMENT '用户ID',
  `sticker_id` bigint NOT NULL COMMENT '表情ID',
  `last_used_at` datetime NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '最近使用时间',
  `use_count` int NOT NULL DEFAULT '1' COMMENT '使用次数',
  `creator` varchar(64) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci DEFAULT '' COMMENT '创建者',
  `create_time` datetime NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '创建时间',
  `updater` varchar(64) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci DEFAULT '' COMMENT '更新者',
  `update_time` datetime NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP COMMENT '更新时间',
  `deleted` bit(1) NOT NULL DEFAULT b'0' COMMENT '是否删除',
  `tenant_id` bigint NOT NULL DEFAULT '0' COMMENT '租户编号',
  PRIMARY KEY (`id`) USING BTREE,
  UNIQUE KEY `uk_user_sticker_deleted` (`tenant_id`,`user_id`,`sticker_id`,`deleted`) USING BTREE,
  KEY `idx_user_last_used_deleted` (`tenant_id`,`user_id`,`last_used_at`,`deleted`) USING BTREE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci ROW_FORMAT=DYNAMIC COMMENT='IM用户最近使用表情表';
/*!40101 SET character_set_client = @saved_cs_client */;
DROP TABLE IF EXISTS `infra_api_access_log`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!50503 SET character_set_client = utf8mb4 */;
CREATE TABLE `infra_api_access_log` (
  `id` bigint NOT NULL AUTO_INCREMENT COMMENT '日志主键',
  `trace_id` varchar(64) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci NOT NULL DEFAULT '' COMMENT '链路追踪编号',
  `user_id` bigint NOT NULL DEFAULT '0' COMMENT '用户编号',
  `user_type` tinyint NOT NULL DEFAULT '0' COMMENT '用户类型',
  `application_name` varchar(50) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci NOT NULL COMMENT '应用名',
  `request_method` varchar(16) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci NOT NULL DEFAULT '' COMMENT '请求方法名',
  `request_url` varchar(255) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci NOT NULL DEFAULT '' COMMENT '请求地址',
  `request_params` varchar(8000) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci NOT NULL DEFAULT '' COMMENT '请求参数',
  `user_ip` varchar(50) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci NOT NULL COMMENT '用户 IP',
  `user_agent` varchar(512) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci NOT NULL COMMENT '浏览器 UA',
  `begin_time` datetime NOT NULL COMMENT '开始请求时间',
  `end_time` datetime NOT NULL COMMENT '结束请求时间',
  `duration` int NOT NULL COMMENT '执行时长',
  `result_code` int NOT NULL DEFAULT '0' COMMENT '结果码',
  `result_msg` varchar(512) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci DEFAULT '' COMMENT '结果提示',
  `creator` varchar(64) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci DEFAULT '' COMMENT '创建者',
  `create_time` datetime NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '创建时间',
  `updater` varchar(64) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci DEFAULT '' COMMENT '更新者',
  `update_time` datetime NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP COMMENT '更新时间',
  `deleted` bit(1) NOT NULL DEFAULT b'0' COMMENT '是否删除',
  `tenant_id` bigint NOT NULL DEFAULT '0' COMMENT '租户编号',
  PRIMARY KEY (`id`) USING BTREE,
  KEY `idx_create_time` (`create_time`) USING BTREE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci ROW_FORMAT=DYNAMIC COMMENT='API 访问日志表';
/*!40101 SET character_set_client = @saved_cs_client */;
DROP TABLE IF EXISTS `infra_api_error_log`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!50503 SET character_set_client = utf8mb4 */;
CREATE TABLE `infra_api_error_log` (
  `id` bigint NOT NULL AUTO_INCREMENT COMMENT '编号',
  `trace_id` varchar(64) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci NOT NULL COMMENT '链路追踪编号\n     *\n     * 一般来说，通过链路追踪编号，可以将访问日志，错误日志，链路追踪日志，logger 打印日志等，结合在一起，从而进行排错。',
  `user_id` bigint NOT NULL DEFAULT '0' COMMENT '用户编号',
  `user_type` tinyint NOT NULL DEFAULT '0' COMMENT '用户类型',
  `application_name` varchar(50) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci NOT NULL COMMENT '应用名\n     *\n     * 目前读取 spring.application.name',
  `request_method` varchar(16) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci NOT NULL COMMENT '请求方法名',
  `request_url` varchar(255) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci NOT NULL COMMENT '请求地址',
  `request_params` varchar(8000) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci NOT NULL COMMENT '请求参数',
  `user_ip` varchar(50) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci NOT NULL COMMENT '用户 IP',
  `user_agent` varchar(512) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci NOT NULL COMMENT '浏览器 UA',
  `exception_time` datetime NOT NULL COMMENT '异常发生时间',
  `exception_name` varchar(128) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci NOT NULL DEFAULT '' COMMENT '异常名\n     *\n     * {@link Throwable#getClass()} 的类全名',
  `exception_message` text CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci NOT NULL COMMENT '异常导致的消息\n     *\n     * {@link cn.iocoder.common.framework.util.ExceptionUtil#getMessage(Throwable)}',
  `exception_root_cause_message` text CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci NOT NULL COMMENT '异常导致的根消息\n     *\n     * {@link cn.iocoder.common.framework.util.ExceptionUtil#getRootCauseMessage(Throwable)}',
  `exception_stack_trace` text CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci NOT NULL COMMENT '异常的栈轨迹\n     *\n     * {@link cn.iocoder.common.framework.util.ExceptionUtil#getServiceException(Exception)}',
  `exception_class_name` varchar(512) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci NOT NULL COMMENT '异常发生的类全名\n     *\n     * {@link StackTraceElement#getClassName()}',
  `exception_file_name` varchar(512) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci NOT NULL COMMENT '异常发生的类文件\n     *\n     * {@link StackTraceElement#getFileName()}',
  `exception_method_name` varchar(512) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci NOT NULL COMMENT '异常发生的方法名\n     *\n     * {@link StackTraceElement#getMethodName()}',
  `exception_line_number` int NOT NULL COMMENT '异常发生的方法所在行\n     *\n     * {@link StackTraceElement#getLineNumber()}',
  `process_status` tinyint NOT NULL COMMENT '处理状态',
  `process_time` datetime DEFAULT NULL COMMENT '处理时间',
  `process_user_id` bigint DEFAULT '0' COMMENT '处理用户编号',
  `creator` varchar(64) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci DEFAULT '' COMMENT '创建者',
  `create_time` datetime NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '创建时间',
  `updater` varchar(64) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci DEFAULT '' COMMENT '更新者',
  `update_time` datetime NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP COMMENT '更新时间',
  `deleted` bit(1) NOT NULL DEFAULT b'0' COMMENT '是否删除',
  `tenant_id` bigint NOT NULL DEFAULT '0' COMMENT '租户编号',
  PRIMARY KEY (`id`) USING BTREE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci ROW_FORMAT=DYNAMIC COMMENT='系统异常日志';
/*!40101 SET character_set_client = @saved_cs_client */;
DROP TABLE IF EXISTS `infra_codegen_column`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!50503 SET character_set_client = utf8mb4 */;
CREATE TABLE `infra_codegen_column` (
  `id` bigint NOT NULL AUTO_INCREMENT COMMENT '编号',
  `table_id` bigint NOT NULL COMMENT '表编号',
  `column_name` varchar(200) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci NOT NULL COMMENT '字段名',
  `data_type` varchar(100) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci NOT NULL COMMENT '字段类型',
  `column_comment` varchar(500) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci NOT NULL COMMENT '字段描述',
  `nullable` bit(1) NOT NULL COMMENT '是否允许为空',
  `primary_key` bit(1) NOT NULL COMMENT '是否主键',
  `auto_increment` char(1) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci NOT NULL COMMENT '是否自增',
  `ordinal_position` int NOT NULL COMMENT '排序',
  `java_type` varchar(32) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci NOT NULL COMMENT 'Java 属性类型',
  `java_field` varchar(64) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci NOT NULL COMMENT 'Java 属性名',
  `dict_type` varchar(200) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci DEFAULT '' COMMENT '字典类型',
  `example` varchar(64) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci DEFAULT NULL COMMENT '数据示例',
  `create_operation` bit(1) NOT NULL COMMENT '是否为 Create 创建操作的字段',
  `update_operation` bit(1) NOT NULL COMMENT '是否为 Update 更新操作的字段',
  `list_operation` bit(1) NOT NULL COMMENT '是否为 List 查询操作的字段',
  `list_operation_condition` varchar(32) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci NOT NULL DEFAULT '=' COMMENT 'List 查询操作的条件类型',
  `list_operation_result` bit(1) NOT NULL COMMENT '是否为 List 查询操作的返回字段',
  `html_type` varchar(32) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci NOT NULL COMMENT '显示类型',
  `creator` varchar(64) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci DEFAULT '' COMMENT '创建者',
  `create_time` datetime NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '创建时间',
  `updater` varchar(64) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci DEFAULT '' COMMENT '更新者',
  `update_time` datetime NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP COMMENT '更新时间',
  `deleted` bit(1) NOT NULL DEFAULT b'0' COMMENT '是否删除',
  PRIMARY KEY (`id`) USING BTREE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci ROW_FORMAT=DYNAMIC COMMENT='代码生成表字段定义';
/*!40101 SET character_set_client = @saved_cs_client */;
DROP TABLE IF EXISTS `infra_codegen_table`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!50503 SET character_set_client = utf8mb4 */;
CREATE TABLE `infra_codegen_table` (
  `id` bigint NOT NULL AUTO_INCREMENT COMMENT '编号',
  `data_source_config_id` bigint NOT NULL COMMENT '数据源配置的编号',
  `scene` tinyint NOT NULL DEFAULT '1' COMMENT '生成场景',
  `table_name` varchar(200) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci NOT NULL DEFAULT '' COMMENT '表名称',
  `table_comment` varchar(500) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci NOT NULL DEFAULT '' COMMENT '表描述',
  `remark` varchar(500) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci DEFAULT NULL COMMENT '备注',
  `module_name` varchar(30) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci NOT NULL COMMENT '模块名',
  `business_name` varchar(30) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci NOT NULL COMMENT '业务名',
  `class_name` varchar(100) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci NOT NULL DEFAULT '' COMMENT '类名称',
  `class_comment` varchar(50) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci NOT NULL COMMENT '类描述',
  `author` varchar(50) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci NOT NULL COMMENT '作者',
  `template_type` tinyint NOT NULL DEFAULT '1' COMMENT '模板类型',
  `front_type` tinyint NOT NULL COMMENT '前端类型',
  `parent_menu_id` bigint DEFAULT NULL COMMENT '父菜单编号',
  `master_table_id` bigint DEFAULT NULL COMMENT '主表的编号',
  `sub_join_column_id` bigint DEFAULT NULL COMMENT '子表关联主表的字段编号',
  `sub_join_many` bit(1) DEFAULT NULL COMMENT '主表与子表是否一对多',
  `tree_parent_column_id` bigint DEFAULT NULL COMMENT '树表的父字段编号',
  `tree_name_column_id` bigint DEFAULT NULL COMMENT '树表的名字字段编号',
  `creator` varchar(64) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci DEFAULT '' COMMENT '创建者',
  `create_time` datetime NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '创建时间',
  `updater` varchar(64) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci DEFAULT '' COMMENT '更新者',
  `update_time` datetime NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP COMMENT '更新时间',
  `deleted` bit(1) NOT NULL DEFAULT b'0' COMMENT '是否删除',
  PRIMARY KEY (`id`) USING BTREE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci ROW_FORMAT=DYNAMIC COMMENT='代码生成表定义';
/*!40101 SET character_set_client = @saved_cs_client */;
DROP TABLE IF EXISTS `infra_config`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!50503 SET character_set_client = utf8mb4 */;
CREATE TABLE `infra_config` (
  `id` int NOT NULL AUTO_INCREMENT COMMENT '参数主键',
  `category` varchar(50) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci NOT NULL COMMENT '参数分组',
  `type` tinyint NOT NULL COMMENT '参数类型',
  `name` varchar(100) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci NOT NULL DEFAULT '' COMMENT '参数名称',
  `config_key` varchar(100) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci NOT NULL DEFAULT '' COMMENT '参数键名',
  `value` varchar(500) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci NOT NULL DEFAULT '' COMMENT '参数键值',
  `visible` bit(1) NOT NULL COMMENT '是否可见',
  `remark` varchar(500) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci DEFAULT NULL COMMENT '备注',
  `creator` varchar(64) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci DEFAULT '' COMMENT '创建者',
  `create_time` datetime NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '创建时间',
  `updater` varchar(64) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci DEFAULT '' COMMENT '更新者',
  `update_time` datetime NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP COMMENT '更新时间',
  `deleted` bit(1) NOT NULL DEFAULT b'0' COMMENT '是否删除',
  PRIMARY KEY (`id`) USING BTREE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci ROW_FORMAT=DYNAMIC COMMENT='参数配置表';
/*!40101 SET character_set_client = @saved_cs_client */;
DROP TABLE IF EXISTS `infra_data_source_config`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!50503 SET character_set_client = utf8mb4 */;
CREATE TABLE `infra_data_source_config` (
  `id` bigint NOT NULL AUTO_INCREMENT COMMENT '主键编号',
  `name` varchar(100) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci NOT NULL DEFAULT '' COMMENT '参数名称',
  `url` varchar(1024) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci NOT NULL COMMENT '数据源连接',
  `username` varchar(255) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci NOT NULL COMMENT '用户名',
  `password` varchar(255) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci NOT NULL DEFAULT '' COMMENT '密码',
  `creator` varchar(64) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci DEFAULT '' COMMENT '创建者',
  `create_time` datetime NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '创建时间',
  `updater` varchar(64) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci DEFAULT '' COMMENT '更新者',
  `update_time` datetime NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP COMMENT '更新时间',
  `deleted` bit(1) NOT NULL DEFAULT b'0' COMMENT '是否删除',
  PRIMARY KEY (`id`) USING BTREE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci ROW_FORMAT=DYNAMIC COMMENT='数据源配置表';
/*!40101 SET character_set_client = @saved_cs_client */;
DROP TABLE IF EXISTS `infra_demo01_contact`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!50503 SET character_set_client = utf8mb4 */;
CREATE TABLE `infra_demo01_contact` (
  `id` bigint NOT NULL AUTO_INCREMENT COMMENT '编号',
  `name` varchar(100) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci NOT NULL DEFAULT '' COMMENT '名字',
  `sex` tinyint(1) NOT NULL COMMENT '性别',
  `birthday` datetime NOT NULL COMMENT '出生年',
  `description` varchar(255) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci NOT NULL COMMENT '简介',
  `avatar` varchar(512) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci DEFAULT NULL COMMENT '头像',
  `creator` varchar(64) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci DEFAULT '' COMMENT '创建者',
  `create_time` datetime NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '创建时间',
  `updater` varchar(64) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci DEFAULT '' COMMENT '更新者',
  `update_time` datetime NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP COMMENT '更新时间',
  `deleted` bit(1) NOT NULL DEFAULT b'0' COMMENT '是否删除',
  `tenant_id` bigint NOT NULL DEFAULT '0' COMMENT '租户编号',
  PRIMARY KEY (`id`) USING BTREE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci ROW_FORMAT=DYNAMIC COMMENT='示例联系人表';
/*!40101 SET character_set_client = @saved_cs_client */;
DROP TABLE IF EXISTS `infra_demo02_category`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!50503 SET character_set_client = utf8mb4 */;
CREATE TABLE `infra_demo02_category` (
  `id` bigint NOT NULL AUTO_INCREMENT COMMENT '编号',
  `name` varchar(100) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci NOT NULL DEFAULT '' COMMENT '名字',
  `parent_id` bigint NOT NULL COMMENT '父级编号',
  `creator` varchar(64) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci DEFAULT '' COMMENT '创建者',
  `create_time` datetime NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '创建时间',
  `updater` varchar(64) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci DEFAULT '' COMMENT '更新者',
  `update_time` datetime NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP COMMENT '更新时间',
  `deleted` bit(1) NOT NULL DEFAULT b'0' COMMENT '是否删除',
  `tenant_id` bigint NOT NULL DEFAULT '0' COMMENT '租户编号',
  PRIMARY KEY (`id`) USING BTREE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci ROW_FORMAT=DYNAMIC COMMENT='示例分类表';
/*!40101 SET character_set_client = @saved_cs_client */;
DROP TABLE IF EXISTS `infra_demo03_course`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!50503 SET character_set_client = utf8mb4 */;
CREATE TABLE `infra_demo03_course` (
  `id` bigint NOT NULL AUTO_INCREMENT COMMENT '编号',
  `student_id` bigint NOT NULL COMMENT '学生编号',
  `name` varchar(100) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci NOT NULL DEFAULT '' COMMENT '名字',
  `score` tinyint NOT NULL COMMENT '分数',
  `creator` varchar(64) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci DEFAULT '' COMMENT '创建者',
  `create_time` datetime NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '创建时间',
  `updater` varchar(64) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci DEFAULT '' COMMENT '更新者',
  `update_time` datetime NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP COMMENT '更新时间',
  `deleted` bit(1) NOT NULL DEFAULT b'0' COMMENT '是否删除',
  `tenant_id` bigint NOT NULL DEFAULT '0' COMMENT '租户编号',
  PRIMARY KEY (`id`) USING BTREE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci ROW_FORMAT=DYNAMIC COMMENT='学生课程表';
/*!40101 SET character_set_client = @saved_cs_client */;
DROP TABLE IF EXISTS `infra_demo03_grade`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!50503 SET character_set_client = utf8mb4 */;
CREATE TABLE `infra_demo03_grade` (
  `id` bigint NOT NULL AUTO_INCREMENT COMMENT '编号',
  `student_id` bigint NOT NULL COMMENT '学生编号',
  `name` varchar(100) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci NOT NULL DEFAULT '' COMMENT '名字',
  `teacher` varchar(255) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci NOT NULL COMMENT '班主任',
  `creator` varchar(64) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci DEFAULT '' COMMENT '创建者',
  `create_time` datetime NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '创建时间',
  `updater` varchar(64) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci DEFAULT '' COMMENT '更新者',
  `update_time` datetime NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP COMMENT '更新时间',
  `deleted` bit(1) NOT NULL DEFAULT b'0' COMMENT '是否删除',
  `tenant_id` bigint NOT NULL DEFAULT '0' COMMENT '租户编号',
  PRIMARY KEY (`id`) USING BTREE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci ROW_FORMAT=DYNAMIC COMMENT='学生班级表';
/*!40101 SET character_set_client = @saved_cs_client */;
DROP TABLE IF EXISTS `infra_demo03_student`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!50503 SET character_set_client = utf8mb4 */;
CREATE TABLE `infra_demo03_student` (
  `id` bigint NOT NULL AUTO_INCREMENT COMMENT '编号',
  `name` varchar(100) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci NOT NULL DEFAULT '' COMMENT '名字',
  `sex` tinyint NOT NULL COMMENT '性别',
  `birthday` datetime NOT NULL COMMENT '出生日期',
  `description` varchar(255) CHARACTER SET utf8mb4 COLLATE utf8mb4_0900_ai_ci NOT NULL COMMENT '简介',
  `creator` varchar(64) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci DEFAULT '' COMMENT '创建者',
  `create_time` datetime NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '创建时间',
  `updater` varchar(64) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci DEFAULT '' COMMENT '更新者',
  `update_time` datetime NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP COMMENT '更新时间',
  `deleted` bit(1) NOT NULL DEFAULT b'0' COMMENT '是否删除',
  `tenant_id` bigint NOT NULL DEFAULT '0' COMMENT '租户编号',
  PRIMARY KEY (`id`) USING BTREE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci ROW_FORMAT=DYNAMIC COMMENT='学生表';
/*!40101 SET character_set_client = @saved_cs_client */;
DROP TABLE IF EXISTS `infra_file`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!50503 SET character_set_client = utf8mb4 */;
CREATE TABLE `infra_file` (
  `id` bigint NOT NULL AUTO_INCREMENT COMMENT '文件编号',
  `config_id` bigint DEFAULT NULL COMMENT '配置编号',
  `name` varchar(256) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci DEFAULT NULL COMMENT '文件名',
  `path` varchar(512) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci NOT NULL COMMENT '文件路径',
  `url` varchar(1024) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci NOT NULL COMMENT '文件 URL',
  `type` varchar(128) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci DEFAULT NULL COMMENT '文件类型',
  `size` int NOT NULL COMMENT '文件大小',
  `creator` varchar(64) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci DEFAULT '' COMMENT '创建者',
  `create_time` datetime NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '创建时间',
  `updater` varchar(64) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci DEFAULT '' COMMENT '更新者',
  `update_time` datetime NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP COMMENT '更新时间',
  `deleted` bit(1) NOT NULL DEFAULT b'0' COMMENT '是否删除',
  PRIMARY KEY (`id`) USING BTREE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci ROW_FORMAT=DYNAMIC COMMENT='文件表';
/*!40101 SET character_set_client = @saved_cs_client */;
DROP TABLE IF EXISTS `infra_file_config`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!50503 SET character_set_client = utf8mb4 */;
CREATE TABLE `infra_file_config` (
  `id` bigint NOT NULL AUTO_INCREMENT COMMENT '编号',
  `name` varchar(63) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci NOT NULL COMMENT '配置名',
  `storage` tinyint NOT NULL COMMENT '存储器',
  `remark` varchar(255) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci DEFAULT NULL COMMENT '备注',
  `master` bit(1) NOT NULL COMMENT '是否为主配置',
  `config` varchar(4096) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci NOT NULL COMMENT '存储配置',
  `creator` varchar(64) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci DEFAULT '' COMMENT '创建者',
  `create_time` datetime NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '创建时间',
  `updater` varchar(64) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci DEFAULT '' COMMENT '更新者',
  `update_time` datetime NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP COMMENT '更新时间',
  `deleted` bit(1) NOT NULL DEFAULT b'0' COMMENT '是否删除',
  PRIMARY KEY (`id`) USING BTREE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci ROW_FORMAT=DYNAMIC COMMENT='文件配置表';
/*!40101 SET character_set_client = @saved_cs_client */;
DROP TABLE IF EXISTS `infra_file_content`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!50503 SET character_set_client = utf8mb4 */;
CREATE TABLE `infra_file_content` (
  `id` bigint NOT NULL AUTO_INCREMENT COMMENT '编号',
  `config_id` bigint NOT NULL COMMENT '配置编号',
  `path` varchar(512) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci NOT NULL COMMENT '文件路径',
  `content` mediumblob NOT NULL COMMENT '文件内容',
  `creator` varchar(64) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci DEFAULT '' COMMENT '创建者',
  `create_time` datetime NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '创建时间',
  `updater` varchar(64) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci DEFAULT '' COMMENT '更新者',
  `update_time` datetime NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP COMMENT '更新时间',
  `deleted` bit(1) NOT NULL DEFAULT b'0' COMMENT '是否删除',
  PRIMARY KEY (`id`) USING BTREE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci ROW_FORMAT=DYNAMIC COMMENT='文件表';
/*!40101 SET character_set_client = @saved_cs_client */;
DROP TABLE IF EXISTS `infra_file_upload_chunk`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!50503 SET character_set_client = utf8mb4 */;
CREATE TABLE `infra_file_upload_chunk` (
  `id` bigint NOT NULL AUTO_INCREMENT COMMENT '分片编号',
  `upload_id` varchar(128) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci NOT NULL COMMENT '关联的分片上传唯一标识',
  `chunk_number` int NOT NULL COMMENT '分片序号，从 1 开始',
  `chunk_size` bigint NOT NULL COMMENT '分片大小（字节）',
  `etag` varchar(128) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci DEFAULT NULL COMMENT '分片 ETag 或 S3 分片 ID',
  `status` tinyint NOT NULL DEFAULT '0' COMMENT '状态: 0-上传中, 1-已完成',
  `creator` varchar(64) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci DEFAULT '' COMMENT '创建者',
  `create_time` datetime NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '创建时间',
  `updater` varchar(64) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci DEFAULT '' COMMENT '更新者',
  `update_time` datetime NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP COMMENT '更新时间',
  `deleted` bit(1) NOT NULL DEFAULT b'0' COMMENT '是否删除',
  PRIMARY KEY (`id`) USING BTREE,
  UNIQUE KEY `uk_upload_id_chunk_number` (`upload_id`,`chunk_number`) USING BTREE,
  KEY `idx_upload_id_status` (`upload_id`,`status`) USING BTREE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci ROW_FORMAT=DYNAMIC COMMENT='分片上传记录表';
/*!40101 SET character_set_client = @saved_cs_client */;
DROP TABLE IF EXISTS `infra_file_upload_task`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!50503 SET character_set_client = utf8mb4 */;
CREATE TABLE `infra_file_upload_task` (
  `id` bigint NOT NULL AUTO_INCREMENT COMMENT '任务编号',
  `upload_id` varchar(128) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci NOT NULL COMMENT '分片上传唯一标识',
  `config_id` bigint DEFAULT NULL COMMENT '文件配置编号',
  `name` varchar(256) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci DEFAULT NULL COMMENT '原始文件名',
  `path` varchar(512) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci NOT NULL COMMENT '目标文件路径',
  `type` varchar(128) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci DEFAULT NULL COMMENT 'MIME 类型',
  `total_size` bigint NOT NULL COMMENT '文件总大小（字节）',
  `chunk_size` int NOT NULL COMMENT '分片大小（字节）',
  `total_chunks` int NOT NULL COMMENT '总分片数',
  `uploaded_chunks` int NOT NULL DEFAULT '0' COMMENT '已上传分片数',
  `status` tinyint NOT NULL DEFAULT '0' COMMENT '状态: 0-初始化, 1-上传中, 2-已完成, 3-已取消, 4-已过期',
  `expire_time` datetime NOT NULL COMMENT '过期时间',
  `s3_upload_id` varchar(256) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci DEFAULT NULL COMMENT 'S3 分片上传 ID',
  `creator` varchar(64) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci DEFAULT '' COMMENT '创建者',
  `create_time` datetime NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '创建时间',
  `updater` varchar(64) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci DEFAULT '' COMMENT '更新者',
  `update_time` datetime NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP COMMENT '更新时间',
  `deleted` bit(1) NOT NULL DEFAULT b'0' COMMENT '是否删除',
  PRIMARY KEY (`id`) USING BTREE,
  UNIQUE KEY `uk_upload_id` (`upload_id`) USING BTREE,
  KEY `idx_expire_time` (`expire_time`) USING BTREE,
  KEY `idx_status_update_time` (`status`,`update_time`) USING BTREE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci ROW_FORMAT=DYNAMIC COMMENT='分片上传任务表';
/*!40101 SET character_set_client = @saved_cs_client */;
DROP TABLE IF EXISTS `infra_job`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!50503 SET character_set_client = utf8mb4 */;
CREATE TABLE `infra_job` (
  `id` bigint NOT NULL AUTO_INCREMENT COMMENT '任务编号',
  `name` varchar(32) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci NOT NULL COMMENT '任务名称',
  `status` tinyint NOT NULL COMMENT '任务状态',
  `handler_name` varchar(64) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci NOT NULL COMMENT '处理器的名字',
  `handler_param` varchar(255) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci DEFAULT NULL COMMENT '处理器的参数',
  `cron_expression` varchar(32) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci NOT NULL COMMENT 'CRON 表达式',
  `retry_count` int NOT NULL DEFAULT '0' COMMENT '重试次数',
  `retry_interval` int NOT NULL DEFAULT '0' COMMENT '重试间隔',
  `monitor_timeout` int NOT NULL DEFAULT '0' COMMENT '监控超时时间',
  `creator` varchar(64) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci DEFAULT '' COMMENT '创建者',
  `create_time` datetime NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '创建时间',
  `updater` varchar(64) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci DEFAULT '' COMMENT '更新者',
  `update_time` datetime NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP COMMENT '更新时间',
  `deleted` bit(1) NOT NULL DEFAULT b'0' COMMENT '是否删除',
  PRIMARY KEY (`id`) USING BTREE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci ROW_FORMAT=DYNAMIC COMMENT='定时任务表';
/*!40101 SET character_set_client = @saved_cs_client */;
DROP TABLE IF EXISTS `infra_job_log`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!50503 SET character_set_client = utf8mb4 */;
CREATE TABLE `infra_job_log` (
  `id` bigint NOT NULL AUTO_INCREMENT COMMENT '日志编号',
  `job_id` bigint NOT NULL COMMENT '任务编号',
  `handler_name` varchar(64) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci NOT NULL COMMENT '处理器的名字',
  `handler_param` varchar(255) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci DEFAULT NULL COMMENT '处理器的参数',
  `execute_index` tinyint NOT NULL DEFAULT '1' COMMENT '第几次执行',
  `begin_time` datetime NOT NULL COMMENT '开始执行时间',
  `end_time` datetime DEFAULT NULL COMMENT '结束执行时间',
  `duration` int DEFAULT NULL COMMENT '执行时长',
  `status` tinyint NOT NULL COMMENT '任务状态',
  `result` varchar(4000) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci DEFAULT '' COMMENT '结果数据',
  `creator` varchar(64) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci DEFAULT '' COMMENT '创建者',
  `create_time` datetime NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '创建时间',
  `updater` varchar(64) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci DEFAULT '' COMMENT '更新者',
  `update_time` datetime NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP COMMENT '更新时间',
  `deleted` bit(1) NOT NULL DEFAULT b'0' COMMENT '是否删除',
  PRIMARY KEY (`id`) USING BTREE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci ROW_FORMAT=DYNAMIC COMMENT='定时任务日志表';
/*!40101 SET character_set_client = @saved_cs_client */;
DROP TABLE IF EXISTS `platform_app_release`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!50503 SET character_set_client = utf8mb4 */;
CREATE TABLE `platform_app_release` (
  `id` bigint NOT NULL AUTO_INCREMENT COMMENT 'ç¼–å·',
  `app_key` varchar(64) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci NOT NULL COMMENT 'åº”ç”¨æ ‡è¯†',
  `platform` varchar(32) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci NOT NULL COMMENT 'å¹³å° android/ios/harmony',
  `channel` varchar(32) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci NOT NULL DEFAULT 'prod' COMMENT 'æ¸ é“',
  `version_name` varchar(32) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci NOT NULL COMMENT 'ç‰ˆæœ¬å',
  `version_code` int NOT NULL COMMENT 'æž„å»ºå·',
  `min_supported_version_code` int NOT NULL COMMENT 'æœ€ä½Žå¯ç”¨æž„å»ºå·',
  `update_type` varchar(16) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci NOT NULL DEFAULT 'FULL' COMMENT 'æ›´æ–°ç±»åž‹ FULL/PATCH',
  `force_update` bit(1) NOT NULL DEFAULT b'0' COMMENT 'æ˜¯å¦å¼ºåˆ¶æ›´æ–°',
  `title` varchar(100) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci NOT NULL COMMENT 'æ›´æ–°æ ‡é¢˜',
  `changelog` text CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci NOT NULL COMMENT 'æ›´æ–°æ—¥å¿—',
  `package_url` varchar(500) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci DEFAULT NULL COMMENT 'ä¸‹è½½æˆ–è·³è½¬åœ°å€',
  `package_size` bigint DEFAULT NULL COMMENT 'åŒ…å¤§å°',
  `sha256` varchar(128) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci DEFAULT NULL COMMENT 'Android APK SHA-256',
  `status` varchar(16) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci NOT NULL DEFAULT 'DRAFT' COMMENT 'çŠ¶æ€ DRAFT/PUBLISHED/PAUSED',
  `remark` varchar(500) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci DEFAULT NULL COMMENT 'å†…éƒ¨å¤‡æ³¨',
  `patch_provider` varchar(32) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci DEFAULT NULL COMMENT 'è¡¥ä¸æä¾›å•†',
  `patch_release_id` varchar(128) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci DEFAULT NULL COMMENT 'è¡¥ä¸åŸºçº¿ç‰ˆæœ¬',
  `patch_no` int DEFAULT NULL COMMENT 'è¡¥ä¸å·',
  `creator` varchar(64) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci DEFAULT '' COMMENT 'åˆ›å»ºè€…',
  `create_time` datetime NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT 'åˆ›å»ºæ—¶é—´',
  `updater` varchar(64) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci DEFAULT '' COMMENT 'æ›´æ–°è€…',
  `update_time` datetime NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP COMMENT 'æ›´æ–°æ—¶é—´',
  `deleted` bit(1) NOT NULL DEFAULT b'0' COMMENT 'æ˜¯å¦åˆ é™¤',
  PRIMARY KEY (`id`) USING BTREE,
  UNIQUE KEY `uk_app_platform_channel_version` (`app_key`,`platform`,`channel`,`version_code`,`deleted`) USING BTREE,
  KEY `idx_app_platform_channel_status` (`app_key`,`platform`,`channel`,`status`) USING BTREE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci ROW_FORMAT=DYNAMIC COMMENT='å¹³å°åº”ç”¨ç‰ˆæœ¬å‘å¸ƒè¡¨';
/*!40101 SET character_set_client = @saved_cs_client */;
DROP TABLE IF EXISTS `platform_dept`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!50503 SET character_set_client = utf8mb4 */;
CREATE TABLE `platform_dept` (
  `id` bigint NOT NULL AUTO_INCREMENT COMMENT '部门id',
  `name` varchar(30) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci NOT NULL DEFAULT '' COMMENT '部门名称',
  `parent_id` bigint NOT NULL DEFAULT '0' COMMENT '父部门id',
  `sort` int NOT NULL DEFAULT '0' COMMENT '显示顺序',
  `leader_user_id` bigint DEFAULT NULL COMMENT '负责人',
  `phone` varchar(11) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci DEFAULT NULL COMMENT '联系电话',
  `email` varchar(50) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci DEFAULT NULL COMMENT '邮箱',
  `status` tinyint NOT NULL COMMENT '部门状态（0正常 1停用）',
  `creator` varchar(64) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci DEFAULT '' COMMENT '创建者',
  `create_time` datetime NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '创建时间',
  `updater` varchar(64) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci DEFAULT '' COMMENT '更新者',
  `update_time` datetime NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP COMMENT '更新时间',
  `deleted` bit(1) NOT NULL DEFAULT b'0' COMMENT '是否删除',
  PRIMARY KEY (`id`) USING BTREE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci ROW_FORMAT=DYNAMIC COMMENT='部门表';
/*!40101 SET character_set_client = @saved_cs_client */;
DROP TABLE IF EXISTS `platform_dict_data`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!50503 SET character_set_client = utf8mb4 */;
CREATE TABLE `platform_dict_data` (
  `id` bigint NOT NULL AUTO_INCREMENT COMMENT '字典编码',
  `sort` int NOT NULL DEFAULT '0' COMMENT '字典排序',
  `label` varchar(100) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci NOT NULL DEFAULT '' COMMENT '字典标签',
  `value` varchar(100) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci NOT NULL DEFAULT '' COMMENT '字典键值',
  `dict_type` varchar(100) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci NOT NULL DEFAULT '' COMMENT '字典类型',
  `status` tinyint NOT NULL DEFAULT '0' COMMENT '状态（0正常 1停用）',
  `color_type` varchar(100) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci DEFAULT '' COMMENT '颜色类型',
  `css_class` varchar(100) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci DEFAULT '' COMMENT 'css 样式',
  `remark` varchar(500) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci DEFAULT NULL COMMENT '备注',
  `creator` varchar(64) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci DEFAULT '' COMMENT '创建者',
  `create_time` datetime NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '创建时间',
  `updater` varchar(64) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci DEFAULT '' COMMENT '更新者',
  `update_time` datetime NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP COMMENT '更新时间',
  `deleted` bit(1) NOT NULL DEFAULT b'0' COMMENT '是否删除',
  PRIMARY KEY (`id`) USING BTREE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci ROW_FORMAT=DYNAMIC COMMENT='字典数据表';
/*!40101 SET character_set_client = @saved_cs_client */;
DROP TABLE IF EXISTS `platform_dict_type`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!50503 SET character_set_client = utf8mb4 */;
CREATE TABLE `platform_dict_type` (
  `id` bigint NOT NULL AUTO_INCREMENT COMMENT '字典主键',
  `name` varchar(100) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci NOT NULL DEFAULT '' COMMENT '字典名称',
  `type` varchar(100) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci NOT NULL DEFAULT '' COMMENT '字典类型',
  `status` tinyint NOT NULL DEFAULT '0' COMMENT '状态（0正常 1停用）',
  `remark` varchar(500) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci DEFAULT NULL COMMENT '备注',
  `creator` varchar(64) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci DEFAULT '' COMMENT '创建者',
  `create_time` datetime NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '创建时间',
  `updater` varchar(64) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci DEFAULT '' COMMENT '更新者',
  `update_time` datetime NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP COMMENT '更新时间',
  `deleted` bit(1) NOT NULL DEFAULT b'0' COMMENT '是否删除',
  `deleted_time` datetime DEFAULT NULL COMMENT '删除时间',
  PRIMARY KEY (`id`) USING BTREE,
  UNIQUE KEY `dict_type` (`type`) USING BTREE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci ROW_FORMAT=DYNAMIC COMMENT='字典类型表';
/*!40101 SET character_set_client = @saved_cs_client */;
DROP TABLE IF EXISTS `platform_error_code`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!50503 SET character_set_client = utf8mb4 */;
CREATE TABLE `platform_error_code` (
  `id` bigint NOT NULL AUTO_INCREMENT COMMENT '错误码编号',
  `type` tinyint NOT NULL DEFAULT '0' COMMENT '错误码类型',
  `application_name` varchar(50) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci NOT NULL COMMENT '应用名',
  `code` int NOT NULL DEFAULT '0' COMMENT '错误码编码',
  `message` varchar(512) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci NOT NULL DEFAULT '' COMMENT '错误码错误提示',
  `memo` varchar(512) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci DEFAULT '' COMMENT '备注',
  `creator` varchar(64) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci DEFAULT '' COMMENT '创建者',
  `create_time` datetime NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '创建时间',
  `updater` varchar(64) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci DEFAULT '' COMMENT '更新者',
  `update_time` datetime NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP COMMENT '更新时间',
  `deleted` bit(1) NOT NULL DEFAULT b'0' COMMENT '是否删除',
  PRIMARY KEY (`id`) USING BTREE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci ROW_FORMAT=DYNAMIC COMMENT='错误码表';
/*!40101 SET character_set_client = @saved_cs_client */;
DROP TABLE IF EXISTS `platform_login_log`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!50503 SET character_set_client = utf8mb4 */;
CREATE TABLE `platform_login_log` (
  `id` bigint NOT NULL AUTO_INCREMENT COMMENT '访问ID',
  `log_type` bigint NOT NULL COMMENT '日志类型',
  `trace_id` varchar(64) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci NOT NULL DEFAULT '' COMMENT '链路追踪编号',
  `user_id` bigint NOT NULL DEFAULT '0' COMMENT '用户编号',
  `user_type` tinyint NOT NULL DEFAULT '0' COMMENT '用户类型',
  `username` varchar(50) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci NOT NULL DEFAULT '' COMMENT '用户账号',
  `result` tinyint NOT NULL COMMENT '登陆结果',
  `user_ip` varchar(50) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci NOT NULL COMMENT '用户 IP',
  `user_agent` varchar(512) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci NOT NULL COMMENT '浏览器 UA',
  `creator` varchar(64) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci DEFAULT '' COMMENT '创建者',
  `create_time` datetime NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '创建时间',
  `updater` varchar(64) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci DEFAULT '' COMMENT '更新者',
  `update_time` datetime NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP COMMENT '更新时间',
  `deleted` bit(1) NOT NULL DEFAULT b'0' COMMENT '是否删除',
  PRIMARY KEY (`id`) USING BTREE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci ROW_FORMAT=DYNAMIC COMMENT='系统访问记录';
/*!40101 SET character_set_client = @saved_cs_client */;
DROP TABLE IF EXISTS `platform_menu`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!50503 SET character_set_client = utf8mb4 */;
CREATE TABLE `platform_menu` (
  `id` bigint NOT NULL AUTO_INCREMENT COMMENT '菜单ID',
  `name` varchar(50) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci NOT NULL COMMENT '菜单名称',
  `permission` varchar(100) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci NOT NULL DEFAULT '' COMMENT '权限标识',
  `type` tinyint NOT NULL COMMENT '菜单类型',
  `sort` int NOT NULL DEFAULT '0' COMMENT '显示顺序',
  `parent_id` bigint NOT NULL DEFAULT '0' COMMENT '父菜单ID',
  `path` varchar(200) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci DEFAULT '' COMMENT '路由地址',
  `icon` varchar(100) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci DEFAULT '#' COMMENT '菜单图标',
  `component` varchar(255) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci DEFAULT NULL COMMENT '组件路径',
  `component_name` varchar(255) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci DEFAULT NULL COMMENT '组件名',
  `status` tinyint NOT NULL DEFAULT '0' COMMENT '菜单状态',
  `visible` bit(1) NOT NULL DEFAULT b'1' COMMENT '是否可见',
  `keep_alive` bit(1) NOT NULL DEFAULT b'1' COMMENT '是否缓存',
  `always_show` bit(1) NOT NULL DEFAULT b'1' COMMENT '是否总是显示',
  `creator` varchar(64) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci DEFAULT '' COMMENT '创建者',
  `create_time` datetime NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '创建时间',
  `updater` varchar(64) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci DEFAULT '' COMMENT '更新者',
  `update_time` datetime NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP COMMENT '更新时间',
  `deleted` bit(1) NOT NULL DEFAULT b'0' COMMENT '是否删除',
  PRIMARY KEY (`id`) USING BTREE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci ROW_FORMAT=DYNAMIC COMMENT='菜单权限表';
/*!40101 SET character_set_client = @saved_cs_client */;
DROP TABLE IF EXISTS `platform_notice`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!50503 SET character_set_client = utf8mb4 */;
CREATE TABLE `platform_notice` (
  `id` bigint NOT NULL AUTO_INCREMENT COMMENT '公告ID',
  `title` varchar(50) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci NOT NULL COMMENT '公告标题',
  `content` text CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci NOT NULL COMMENT '公告内容',
  `type` tinyint NOT NULL COMMENT '公告类型（1通知 2公告）',
  `status` tinyint NOT NULL DEFAULT '0' COMMENT '公告状态（0正常 1关闭）',
  `creator` varchar(64) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci DEFAULT '' COMMENT '创建者',
  `create_time` datetime NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '创建时间',
  `updater` varchar(64) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci DEFAULT '' COMMENT '更新者',
  `update_time` datetime NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP COMMENT '更新时间',
  `deleted` bit(1) NOT NULL DEFAULT b'0' COMMENT '是否删除',
  PRIMARY KEY (`id`) USING BTREE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci ROW_FORMAT=DYNAMIC COMMENT='通知公告表';
/*!40101 SET character_set_client = @saved_cs_client */;
DROP TABLE IF EXISTS `platform_oauth2_access_token`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!50503 SET character_set_client = utf8mb4 */;
CREATE TABLE `platform_oauth2_access_token` (
  `id` bigint NOT NULL AUTO_INCREMENT COMMENT '编号',
  `user_id` bigint NOT NULL COMMENT '用户编号',
  `user_type` tinyint NOT NULL COMMENT '用户类型',
  `access_token` varchar(255) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci NOT NULL COMMENT '访问令牌',
  `refresh_token` varchar(32) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci NOT NULL COMMENT '刷新令牌',
  `client_id` varchar(255) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci NOT NULL COMMENT '客户端编号',
  `scopes` varchar(255) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci DEFAULT NULL COMMENT '授权范围',
  `expires_time` datetime NOT NULL COMMENT '过期时间',
  `creator` varchar(64) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci DEFAULT '' COMMENT '创建者',
  `create_time` datetime NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '创建时间',
  `updater` varchar(64) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci DEFAULT '' COMMENT '更新者',
  `update_time` datetime NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP COMMENT '更新时间',
  `deleted` bit(1) NOT NULL DEFAULT b'0' COMMENT '是否删除',
  PRIMARY KEY (`id`) USING BTREE,
  KEY `idx_access_token` (`access_token`) USING BTREE,
  KEY `idx_refresh_token` (`refresh_token`) USING BTREE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci ROW_FORMAT=DYNAMIC COMMENT='OAuth2 访问令牌';
/*!40101 SET character_set_client = @saved_cs_client */;
DROP TABLE IF EXISTS `platform_oauth2_approve`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!50503 SET character_set_client = utf8mb4 */;
CREATE TABLE `platform_oauth2_approve` (
  `id` bigint NOT NULL AUTO_INCREMENT COMMENT '编号',
  `user_id` bigint NOT NULL COMMENT '用户编号',
  `user_type` tinyint NOT NULL COMMENT '用户类型',
  `client_id` varchar(255) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci NOT NULL COMMENT '客户端编号',
  `scope` varchar(255) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci NOT NULL DEFAULT '' COMMENT '授权范围',
  `approved` bit(1) NOT NULL DEFAULT b'0' COMMENT '是否接受',
  `expires_time` datetime NOT NULL COMMENT '过期时间',
  `creator` varchar(64) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci DEFAULT '' COMMENT '创建者',
  `create_time` datetime NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '创建时间',
  `updater` varchar(64) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci DEFAULT '' COMMENT '更新者',
  `update_time` datetime NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP COMMENT '更新时间',
  `deleted` bit(1) NOT NULL DEFAULT b'0' COMMENT '是否删除',
  PRIMARY KEY (`id`) USING BTREE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci ROW_FORMAT=DYNAMIC COMMENT='OAuth2 批准表';
/*!40101 SET character_set_client = @saved_cs_client */;
DROP TABLE IF EXISTS `platform_oauth2_client`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!50503 SET character_set_client = utf8mb4 */;
CREATE TABLE `platform_oauth2_client` (
  `id` bigint NOT NULL AUTO_INCREMENT COMMENT '编号',
  `client_id` varchar(255) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci NOT NULL COMMENT '客户端编号',
  `secret` varchar(255) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci NOT NULL COMMENT '客户端密钥',
  `name` varchar(255) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci NOT NULL COMMENT '应用名',
  `logo` varchar(255) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci NOT NULL COMMENT '应用图标',
  `description` varchar(255) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci DEFAULT NULL COMMENT '应用描述',
  `status` tinyint NOT NULL COMMENT '状态',
  `access_token_validity_seconds` int NOT NULL COMMENT '访问令牌的有效期',
  `refresh_token_validity_seconds` int NOT NULL COMMENT '刷新令牌的有效期',
  `redirect_uris` varchar(255) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci NOT NULL COMMENT '可重定向的 URI 地址',
  `authorized_grant_types` varchar(255) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci NOT NULL COMMENT '授权类型',
  `scopes` varchar(255) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci DEFAULT NULL COMMENT '授权范围',
  `auto_approve_scopes` varchar(255) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci DEFAULT NULL COMMENT '自动通过的授权范围',
  `authorities` varchar(255) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci DEFAULT NULL COMMENT '权限',
  `resource_ids` varchar(255) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci DEFAULT NULL COMMENT '资源',
  `additional_information` varchar(4096) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci DEFAULT NULL COMMENT '附加信息',
  `creator` varchar(64) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci DEFAULT '' COMMENT '创建者',
  `create_time` datetime NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '创建时间',
  `updater` varchar(64) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci DEFAULT '' COMMENT '更新者',
  `update_time` datetime NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP COMMENT '更新时间',
  `deleted` bit(1) NOT NULL DEFAULT b'0' COMMENT '是否删除',
  PRIMARY KEY (`id`) USING BTREE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci ROW_FORMAT=DYNAMIC COMMENT='OAuth2 客户端表';
/*!40101 SET character_set_client = @saved_cs_client */;
DROP TABLE IF EXISTS `platform_oauth2_code`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!50503 SET character_set_client = utf8mb4 */;
CREATE TABLE `platform_oauth2_code` (
  `id` bigint NOT NULL AUTO_INCREMENT COMMENT '编号',
  `user_id` bigint NOT NULL COMMENT '用户编号',
  `user_type` tinyint NOT NULL COMMENT '用户类型',
  `code` varchar(32) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci NOT NULL COMMENT '授权码',
  `client_id` varchar(255) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci NOT NULL COMMENT '客户端编号',
  `scopes` varchar(255) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci DEFAULT '' COMMENT '授权范围',
  `expires_time` datetime NOT NULL COMMENT '过期时间',
  `redirect_uri` varchar(255) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci DEFAULT NULL COMMENT '可重定向的 URI 地址',
  `state` varchar(255) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci NOT NULL DEFAULT '' COMMENT '状态',
  `creator` varchar(64) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci DEFAULT '' COMMENT '创建者',
  `create_time` datetime NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '创建时间',
  `updater` varchar(64) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci DEFAULT '' COMMENT '更新者',
  `update_time` datetime NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP COMMENT '更新时间',
  `deleted` bit(1) NOT NULL DEFAULT b'0' COMMENT '是否删除',
  PRIMARY KEY (`id`) USING BTREE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci ROW_FORMAT=DYNAMIC COMMENT='OAuth2 授权码表';
/*!40101 SET character_set_client = @saved_cs_client */;
DROP TABLE IF EXISTS `platform_oauth2_refresh_token`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!50503 SET character_set_client = utf8mb4 */;
CREATE TABLE `platform_oauth2_refresh_token` (
  `id` bigint NOT NULL AUTO_INCREMENT COMMENT '编号',
  `user_id` bigint NOT NULL COMMENT '用户编号',
  `refresh_token` varchar(32) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci NOT NULL COMMENT '刷新令牌',
  `user_type` tinyint NOT NULL COMMENT '用户类型',
  `client_id` varchar(255) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci NOT NULL COMMENT '客户端编号',
  `scopes` varchar(255) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci DEFAULT NULL COMMENT '授权范围',
  `expires_time` datetime NOT NULL COMMENT '过期时间',
  `creator` varchar(64) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci DEFAULT '' COMMENT '创建者',
  `create_time` datetime NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '创建时间',
  `updater` varchar(64) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci DEFAULT '' COMMENT '更新者',
  `update_time` datetime NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP COMMENT '更新时间',
  `deleted` bit(1) NOT NULL DEFAULT b'0' COMMENT '是否删除',
  PRIMARY KEY (`id`) USING BTREE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci ROW_FORMAT=DYNAMIC COMMENT='OAuth2 刷新令牌';
/*!40101 SET character_set_client = @saved_cs_client */;
DROP TABLE IF EXISTS `platform_operate_log`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!50503 SET character_set_client = utf8mb4 */;
CREATE TABLE `platform_operate_log` (
  `id` bigint NOT NULL AUTO_INCREMENT COMMENT '日志主键',
  `trace_id` varchar(64) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci NOT NULL DEFAULT '' COMMENT '链路追踪编号',
  `user_id` bigint NOT NULL COMMENT '用户编号',
  `user_type` tinyint NOT NULL DEFAULT '0' COMMENT '用户类型',
  `module` varchar(50) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci NOT NULL COMMENT '模块标题',
  `name` varchar(50) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci NOT NULL COMMENT '操作名',
  `type` bigint NOT NULL DEFAULT '0' COMMENT '操作分类',
  `content` varchar(2000) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci NOT NULL DEFAULT '' COMMENT '操作内容',
  `exts` varchar(512) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci NOT NULL DEFAULT '' COMMENT '拓展字段',
  `request_method` varchar(16) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci DEFAULT '' COMMENT '请求方法名',
  `request_url` varchar(255) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci DEFAULT '' COMMENT '请求地址',
  `user_ip` varchar(50) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci DEFAULT NULL COMMENT '用户 IP',
  `user_agent` varchar(200) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci DEFAULT NULL COMMENT '浏览器 UA',
  `java_method` varchar(512) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci NOT NULL DEFAULT '' COMMENT 'Java 方法名',
  `java_method_args` varchar(8000) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci DEFAULT '' COMMENT 'Java 方法的参数',
  `start_time` datetime NOT NULL COMMENT '操作时间',
  `duration` int NOT NULL COMMENT '执行时长',
  `result_code` int NOT NULL DEFAULT '0' COMMENT '结果码',
  `result_msg` varchar(512) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci DEFAULT '' COMMENT '结果提示',
  `result_data` varchar(4000) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci DEFAULT '' COMMENT '结果数据',
  `creator` varchar(64) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci DEFAULT '' COMMENT '创建者',
  `create_time` datetime NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '创建时间',
  `updater` varchar(64) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci DEFAULT '' COMMENT '更新者',
  `update_time` datetime NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP COMMENT '更新时间',
  `deleted` bit(1) NOT NULL DEFAULT b'0' COMMENT '是否删除',
  PRIMARY KEY (`id`) USING BTREE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci ROW_FORMAT=DYNAMIC COMMENT='操作日志记录';
/*!40101 SET character_set_client = @saved_cs_client */;
DROP TABLE IF EXISTS `platform_plug_app`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!50503 SET character_set_client = utf8mb4 */;
CREATE TABLE `platform_plug_app` (
  `id` bigint NOT NULL AUTO_INCREMENT COMMENT 'id',
  `name` varchar(200) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci NOT NULL COMMENT '应用名称',
  `outline` varchar(200) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci DEFAULT NULL COMMENT '概要描述',
  `app_sn` varchar(64) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci DEFAULT NULL COMMENT '条码',
  `main_pic` varchar(500) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci DEFAULT NULL COMMENT '应用主图地址',
  `description` text CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci COMMENT '描述',
  `status` tinyint NOT NULL DEFAULT '1' COMMENT '状态（0上架 1下架）,影响的是租户不能下单购买',
  `enable` tinyint NOT NULL DEFAULT '1' COMMENT '状态（0启用 1停用）平台端操作，停用后租户不能使用该插件',
  `creator` varchar(64) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci DEFAULT '' COMMENT '创建者',
  `create_time` datetime NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '创建时间',
  `updater` varchar(64) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci DEFAULT '' COMMENT '更新者',
  `update_time` datetime NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP COMMENT '更新时间',
  `deleted` bit(1) NOT NULL DEFAULT b'0' COMMENT '是否删除',
  PRIMARY KEY (`id`) USING BTREE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci ROW_FORMAT=DYNAMIC COMMENT='插件应用';
/*!40101 SET character_set_client = @saved_cs_client */;
DROP TABLE IF EXISTS `platform_post`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!50503 SET character_set_client = utf8mb4 */;
CREATE TABLE `platform_post` (
  `id` bigint NOT NULL AUTO_INCREMENT COMMENT '岗位ID',
  `code` varchar(64) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci NOT NULL COMMENT '岗位编码',
  `name` varchar(50) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci NOT NULL COMMENT '岗位名称',
  `sort` int NOT NULL COMMENT '显示顺序',
  `status` tinyint NOT NULL COMMENT '状态（0正常 1停用）',
  `remark` varchar(500) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci DEFAULT NULL COMMENT '备注',
  `creator` varchar(64) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci DEFAULT '' COMMENT '创建者',
  `create_time` datetime NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '创建时间',
  `updater` varchar(64) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci DEFAULT '' COMMENT '更新者',
  `update_time` datetime NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP COMMENT '更新时间',
  `deleted` bit(1) NOT NULL DEFAULT b'0' COMMENT '是否删除',
  PRIMARY KEY (`id`) USING BTREE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci ROW_FORMAT=DYNAMIC COMMENT='岗位信息表';
/*!40101 SET character_set_client = @saved_cs_client */;
DROP TABLE IF EXISTS `platform_role`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!50503 SET character_set_client = utf8mb4 */;
CREATE TABLE `platform_role` (
  `id` bigint NOT NULL AUTO_INCREMENT COMMENT '角色ID',
  `name` varchar(30) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci NOT NULL COMMENT '角色名称',
  `code` varchar(100) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci NOT NULL COMMENT '角色权限字符串',
  `sort` int NOT NULL COMMENT '显示顺序',
  `data_scope` tinyint NOT NULL DEFAULT '1' COMMENT '数据范围（1：全部数据权限 2：自定数据权限 3：本部门数据权限 4：本部门及以下数据权限）',
  `data_scope_dept_ids` varchar(500) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci NOT NULL DEFAULT '' COMMENT '数据范围(指定部门数组)',
  `status` tinyint NOT NULL COMMENT '角色状态（0正常 1停用）',
  `type` tinyint NOT NULL COMMENT '角色类型',
  `remark` varchar(500) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci DEFAULT NULL COMMENT '备注',
  `creator` varchar(64) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci DEFAULT '' COMMENT '创建者',
  `create_time` datetime NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '创建时间',
  `updater` varchar(64) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci DEFAULT '' COMMENT '更新者',
  `update_time` datetime NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP COMMENT '更新时间',
  `deleted` bit(1) NOT NULL DEFAULT b'0' COMMENT '是否删除',
  PRIMARY KEY (`id`) USING BTREE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci ROW_FORMAT=DYNAMIC COMMENT='角色信息表';
/*!40101 SET character_set_client = @saved_cs_client */;
DROP TABLE IF EXISTS `platform_role_menu`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!50503 SET character_set_client = utf8mb4 */;
CREATE TABLE `platform_role_menu` (
  `id` bigint NOT NULL AUTO_INCREMENT COMMENT '自增编号',
  `role_id` bigint NOT NULL COMMENT '角色ID',
  `menu_id` bigint NOT NULL COMMENT '菜单ID',
  `creator` varchar(64) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci DEFAULT '' COMMENT '创建者',
  `create_time` datetime NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '创建时间',
  `updater` varchar(64) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci DEFAULT '' COMMENT '更新者',
  `update_time` datetime NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP COMMENT '更新时间',
  `deleted` bit(1) NOT NULL DEFAULT b'0' COMMENT '是否删除',
  PRIMARY KEY (`id`) USING BTREE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci ROW_FORMAT=DYNAMIC COMMENT='角色和菜单关联表';
/*!40101 SET character_set_client = @saved_cs_client */;
DROP TABLE IF EXISTS `platform_user_post`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!50503 SET character_set_client = utf8mb4 */;
CREATE TABLE `platform_user_post` (
  `id` bigint NOT NULL AUTO_INCREMENT COMMENT 'id',
  `user_id` bigint NOT NULL DEFAULT '0' COMMENT '用户ID',
  `post_id` bigint NOT NULL DEFAULT '0' COMMENT '岗位ID',
  `creator` varchar(64) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci DEFAULT '' COMMENT '创建者',
  `create_time` datetime NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '创建时间',
  `updater` varchar(64) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci DEFAULT '' COMMENT '更新者',
  `update_time` datetime NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP COMMENT '更新时间',
  `deleted` bit(1) NOT NULL DEFAULT b'0' COMMENT '是否删除',
  PRIMARY KEY (`id`) USING BTREE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci ROW_FORMAT=DYNAMIC COMMENT='用户岗位表';
/*!40101 SET character_set_client = @saved_cs_client */;
DROP TABLE IF EXISTS `platform_user_role`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!50503 SET character_set_client = utf8mb4 */;
CREATE TABLE `platform_user_role` (
  `id` bigint NOT NULL AUTO_INCREMENT COMMENT '自增编号',
  `user_id` bigint NOT NULL COMMENT '用户ID',
  `role_id` bigint NOT NULL COMMENT '角色ID',
  `creator` varchar(64) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci DEFAULT '' COMMENT '创建者',
  `create_time` datetime DEFAULT CURRENT_TIMESTAMP COMMENT '创建时间',
  `updater` varchar(64) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci DEFAULT '' COMMENT '更新者',
  `update_time` datetime DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP COMMENT '更新时间',
  `deleted` bit(1) DEFAULT b'0' COMMENT '是否删除',
  PRIMARY KEY (`id`) USING BTREE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci ROW_FORMAT=DYNAMIC COMMENT='用户和角色关联表';
/*!40101 SET character_set_client = @saved_cs_client */;
DROP TABLE IF EXISTS `platform_users`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!50503 SET character_set_client = utf8mb4 */;
CREATE TABLE `platform_users` (
  `id` bigint NOT NULL AUTO_INCREMENT COMMENT '用户ID',
  `username` varchar(30) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci NOT NULL COMMENT '用户账号',
  `password` varchar(100) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci NOT NULL DEFAULT '' COMMENT '密码',
  `nickname` varchar(30) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci NOT NULL COMMENT '用户昵称',
  `remark` varchar(500) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci DEFAULT NULL COMMENT '备注',
  `dept_id` bigint DEFAULT NULL COMMENT '部门ID',
  `email` varchar(50) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci DEFAULT '' COMMENT '用户邮箱',
  `mobile` varchar(11) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci DEFAULT '' COMMENT '手机号码',
  `sex` tinyint DEFAULT '0' COMMENT '用户性别',
  `avatar` varchar(512) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci DEFAULT '' COMMENT '头像地址',
  `status` tinyint NOT NULL DEFAULT '0' COMMENT '帐号状态（0正常 1停用）',
  `login_ip` varchar(50) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci DEFAULT '' COMMENT '最后登录IP',
  `login_date` datetime DEFAULT NULL COMMENT '最后登录时间',
  `creator` varchar(64) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci DEFAULT '' COMMENT '创建者',
  `create_time` datetime NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '创建时间',
  `updater` varchar(64) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci DEFAULT '' COMMENT '更新者',
  `update_time` datetime NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP COMMENT '更新时间',
  `deleted` bit(1) NOT NULL DEFAULT b'0' COMMENT '是否删除',
  PRIMARY KEY (`id`) USING BTREE,
  UNIQUE KEY `idx_username` (`username`,`update_time`) USING BTREE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci ROW_FORMAT=DYNAMIC COMMENT='用户信息表';
/*!40101 SET character_set_client = @saved_cs_client */;
DROP TABLE IF EXISTS `plug_order`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!50503 SET character_set_client = utf8mb4 */;
CREATE TABLE `plug_order` (
  `id` bigint NOT NULL AUTO_INCREMENT COMMENT 'id',
  `order_no` varchar(64) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci NOT NULL COMMENT '订单编号',
  `order_status` tinyint NOT NULL COMMENT '订单状态 0：待审核,1：审核通过,2：审核不通过',
  `user_ip` varchar(50) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci NOT NULL COMMENT '用户 IP',
  `user_id` bigint NOT NULL COMMENT '申请者编号',
  `success_time` datetime DEFAULT CURRENT_TIMESTAMP COMMENT '订单申请成功时间',
  `note` varchar(500) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci DEFAULT NULL COMMENT '订单备注',
  `audit_note` varchar(255) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci DEFAULT NULL COMMENT '审核结果描述',
  `creator` varchar(64) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci DEFAULT '' COMMENT '创建者',
  `create_time` datetime NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '创建时间',
  `updater` varchar(64) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci DEFAULT '' COMMENT '更新者',
  `update_time` datetime NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP COMMENT '更新时间',
  `deleted` bit(1) NOT NULL DEFAULT b'0' COMMENT '是否删除',
  `tenant_id` bigint NOT NULL DEFAULT '0' COMMENT '租户编号',
  PRIMARY KEY (`id`) USING BTREE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci ROW_FORMAT=DYNAMIC COMMENT='插件订单';
/*!40101 SET character_set_client = @saved_cs_client */;
DROP TABLE IF EXISTS `plug_order_item`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!50503 SET character_set_client = utf8mb4 */;
CREATE TABLE `plug_order_item` (
  `id` bigint NOT NULL AUTO_INCREMENT COMMENT '订单项id',
  `plug_app_id` bigint NOT NULL COMMENT '插件应用id',
  `order_no` varchar(64) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci NOT NULL COMMENT '订单编号',
  `creator` varchar(64) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci DEFAULT '' COMMENT '创建者',
  `create_time` datetime NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '创建时间',
  `updater` varchar(64) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci DEFAULT '' COMMENT '更新者',
  `update_time` datetime NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP COMMENT '更新时间',
  `deleted` bit(1) NOT NULL DEFAULT b'0' COMMENT '是否删除',
  `tenant_id` bigint NOT NULL DEFAULT '0' COMMENT '租户编号',
  PRIMARY KEY (`id`) USING BTREE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci ROW_FORMAT=DYNAMIC COMMENT='订单项';
/*!40101 SET character_set_client = @saved_cs_client */;
DROP TABLE IF EXISTS `plug_tenant`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!50503 SET character_set_client = utf8mb4 */;
CREATE TABLE `plug_tenant` (
  `id` bigint NOT NULL AUTO_INCREMENT COMMENT 'id',
  `plug_app_id` bigint NOT NULL COMMENT '插件应用id',
  `status` tinyint NOT NULL DEFAULT '1' COMMENT '状态（0上架 1下架）',
  `enable` tinyint NOT NULL DEFAULT '0' COMMENT '状态（0启用 1停用）平台端操作，停用后租户不能使用该插件',
  `creator` varchar(64) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci DEFAULT '' COMMENT '创建者',
  `create_time` datetime NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '创建时间',
  `updater` varchar(64) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci DEFAULT '' COMMENT '更新者',
  `update_time` datetime NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP COMMENT '更新时间',
  `deleted` bit(1) NOT NULL DEFAULT b'0' COMMENT '是否删除',
  `tenant_id` bigint NOT NULL DEFAULT '0' COMMENT '租户编号',
  PRIMARY KEY (`id`) USING BTREE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci ROW_FORMAT=DYNAMIC COMMENT='租户应用';
/*!40101 SET character_set_client = @saved_cs_client */;
DROP TABLE IF EXISTS `QRTZ_BLOB_TRIGGERS`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!50503 SET character_set_client = utf8mb4 */;
CREATE TABLE `QRTZ_BLOB_TRIGGERS` (
  `SCHED_NAME` varchar(120) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci NOT NULL,
  `TRIGGER_NAME` varchar(190) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci NOT NULL,
  `TRIGGER_GROUP` varchar(190) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci NOT NULL,
  `BLOB_DATA` blob,
  PRIMARY KEY (`SCHED_NAME`,`TRIGGER_NAME`,`TRIGGER_GROUP`) USING BTREE,
  KEY `SCHED_NAME` (`SCHED_NAME`,`TRIGGER_NAME`,`TRIGGER_GROUP`) USING BTREE,
  CONSTRAINT `qrtz_blob_triggers_ibfk_1` FOREIGN KEY (`SCHED_NAME`, `TRIGGER_NAME`, `TRIGGER_GROUP`) REFERENCES `QRTZ_TRIGGERS` (`SCHED_NAME`, `TRIGGER_NAME`, `TRIGGER_GROUP`) ON DELETE RESTRICT ON UPDATE RESTRICT
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
/*!40101 SET character_set_client = @saved_cs_client */;
DROP TABLE IF EXISTS `QRTZ_CALENDARS`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!50503 SET character_set_client = utf8mb4 */;
CREATE TABLE `QRTZ_CALENDARS` (
  `SCHED_NAME` varchar(120) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci NOT NULL,
  `CALENDAR_NAME` varchar(190) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci NOT NULL,
  `CALENDAR` blob NOT NULL,
  PRIMARY KEY (`SCHED_NAME`,`CALENDAR_NAME`) USING BTREE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
/*!40101 SET character_set_client = @saved_cs_client */;
DROP TABLE IF EXISTS `QRTZ_CRON_TRIGGERS`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!50503 SET character_set_client = utf8mb4 */;
CREATE TABLE `QRTZ_CRON_TRIGGERS` (
  `SCHED_NAME` varchar(120) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci NOT NULL,
  `TRIGGER_NAME` varchar(190) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci NOT NULL,
  `TRIGGER_GROUP` varchar(190) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci NOT NULL,
  `CRON_EXPRESSION` varchar(120) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci NOT NULL,
  `TIME_ZONE_ID` varchar(80) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci DEFAULT NULL,
  PRIMARY KEY (`SCHED_NAME`,`TRIGGER_NAME`,`TRIGGER_GROUP`) USING BTREE,
  CONSTRAINT `qrtz_cron_triggers_ibfk_1` FOREIGN KEY (`SCHED_NAME`, `TRIGGER_NAME`, `TRIGGER_GROUP`) REFERENCES `QRTZ_TRIGGERS` (`SCHED_NAME`, `TRIGGER_NAME`, `TRIGGER_GROUP`) ON DELETE RESTRICT ON UPDATE RESTRICT
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
/*!40101 SET character_set_client = @saved_cs_client */;
DROP TABLE IF EXISTS `QRTZ_FIRED_TRIGGERS`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!50503 SET character_set_client = utf8mb4 */;
CREATE TABLE `QRTZ_FIRED_TRIGGERS` (
  `SCHED_NAME` varchar(120) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci NOT NULL,
  `ENTRY_ID` varchar(95) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci NOT NULL,
  `TRIGGER_NAME` varchar(190) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci NOT NULL,
  `TRIGGER_GROUP` varchar(190) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci NOT NULL,
  `INSTANCE_NAME` varchar(190) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci NOT NULL,
  `FIRED_TIME` bigint NOT NULL,
  `SCHED_TIME` bigint NOT NULL,
  `PRIORITY` int NOT NULL,
  `STATE` varchar(16) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci NOT NULL,
  `JOB_NAME` varchar(190) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci DEFAULT NULL,
  `JOB_GROUP` varchar(190) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci DEFAULT NULL,
  `IS_NONCONCURRENT` varchar(1) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci DEFAULT NULL,
  `REQUESTS_RECOVERY` varchar(1) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci DEFAULT NULL,
  PRIMARY KEY (`SCHED_NAME`,`ENTRY_ID`) USING BTREE,
  KEY `IDX_QRTZ_FT_TRIG_INST_NAME` (`SCHED_NAME`,`INSTANCE_NAME`) USING BTREE,
  KEY `IDX_QRTZ_FT_INST_JOB_REQ_RCVRY` (`SCHED_NAME`,`INSTANCE_NAME`,`REQUESTS_RECOVERY`) USING BTREE,
  KEY `IDX_QRTZ_FT_J_G` (`SCHED_NAME`,`JOB_NAME`,`JOB_GROUP`) USING BTREE,
  KEY `IDX_QRTZ_FT_JG` (`SCHED_NAME`,`JOB_GROUP`) USING BTREE,
  KEY `IDX_QRTZ_FT_T_G` (`SCHED_NAME`,`TRIGGER_NAME`,`TRIGGER_GROUP`) USING BTREE,
  KEY `IDX_QRTZ_FT_TG` (`SCHED_NAME`,`TRIGGER_GROUP`) USING BTREE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
/*!40101 SET character_set_client = @saved_cs_client */;
DROP TABLE IF EXISTS `QRTZ_JOB_DETAILS`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!50503 SET character_set_client = utf8mb4 */;
CREATE TABLE `QRTZ_JOB_DETAILS` (
  `SCHED_NAME` varchar(120) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci NOT NULL,
  `JOB_NAME` varchar(190) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci NOT NULL,
  `JOB_GROUP` varchar(190) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci NOT NULL,
  `DESCRIPTION` varchar(250) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci DEFAULT NULL,
  `JOB_CLASS_NAME` varchar(250) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci NOT NULL,
  `IS_DURABLE` varchar(1) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci NOT NULL,
  `IS_NONCONCURRENT` varchar(1) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci NOT NULL,
  `IS_UPDATE_DATA` varchar(1) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci NOT NULL,
  `REQUESTS_RECOVERY` varchar(1) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci NOT NULL,
  `JOB_DATA` blob,
  PRIMARY KEY (`SCHED_NAME`,`JOB_NAME`,`JOB_GROUP`) USING BTREE,
  KEY `IDX_QRTZ_J_REQ_RECOVERY` (`SCHED_NAME`,`REQUESTS_RECOVERY`) USING BTREE,
  KEY `IDX_QRTZ_J_GRP` (`SCHED_NAME`,`JOB_GROUP`) USING BTREE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
/*!40101 SET character_set_client = @saved_cs_client */;
DROP TABLE IF EXISTS `QRTZ_LOCKS`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!50503 SET character_set_client = utf8mb4 */;
CREATE TABLE `QRTZ_LOCKS` (
  `SCHED_NAME` varchar(120) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci NOT NULL,
  `LOCK_NAME` varchar(40) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci NOT NULL,
  PRIMARY KEY (`SCHED_NAME`,`LOCK_NAME`) USING BTREE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
/*!40101 SET character_set_client = @saved_cs_client */;
DROP TABLE IF EXISTS `QRTZ_PAUSED_TRIGGER_GRPS`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!50503 SET character_set_client = utf8mb4 */;
CREATE TABLE `QRTZ_PAUSED_TRIGGER_GRPS` (
  `SCHED_NAME` varchar(120) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci NOT NULL,
  `TRIGGER_GROUP` varchar(190) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci NOT NULL,
  PRIMARY KEY (`SCHED_NAME`,`TRIGGER_GROUP`) USING BTREE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
/*!40101 SET character_set_client = @saved_cs_client */;
DROP TABLE IF EXISTS `QRTZ_SCHEDULER_STATE`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!50503 SET character_set_client = utf8mb4 */;
CREATE TABLE `QRTZ_SCHEDULER_STATE` (
  `SCHED_NAME` varchar(120) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci NOT NULL,
  `INSTANCE_NAME` varchar(190) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci NOT NULL,
  `LAST_CHECKIN_TIME` bigint NOT NULL,
  `CHECKIN_INTERVAL` bigint NOT NULL,
  PRIMARY KEY (`SCHED_NAME`,`INSTANCE_NAME`) USING BTREE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
/*!40101 SET character_set_client = @saved_cs_client */;
DROP TABLE IF EXISTS `QRTZ_SIMPLE_TRIGGERS`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!50503 SET character_set_client = utf8mb4 */;
CREATE TABLE `QRTZ_SIMPLE_TRIGGERS` (
  `SCHED_NAME` varchar(120) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci NOT NULL,
  `TRIGGER_NAME` varchar(190) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci NOT NULL,
  `TRIGGER_GROUP` varchar(190) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci NOT NULL,
  `REPEAT_COUNT` bigint NOT NULL,
  `REPEAT_INTERVAL` bigint NOT NULL,
  `TIMES_TRIGGERED` bigint NOT NULL,
  PRIMARY KEY (`SCHED_NAME`,`TRIGGER_NAME`,`TRIGGER_GROUP`) USING BTREE,
  CONSTRAINT `qrtz_simple_triggers_ibfk_1` FOREIGN KEY (`SCHED_NAME`, `TRIGGER_NAME`, `TRIGGER_GROUP`) REFERENCES `QRTZ_TRIGGERS` (`SCHED_NAME`, `TRIGGER_NAME`, `TRIGGER_GROUP`) ON DELETE RESTRICT ON UPDATE RESTRICT
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
/*!40101 SET character_set_client = @saved_cs_client */;
DROP TABLE IF EXISTS `QRTZ_SIMPROP_TRIGGERS`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!50503 SET character_set_client = utf8mb4 */;
CREATE TABLE `QRTZ_SIMPROP_TRIGGERS` (
  `SCHED_NAME` varchar(120) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci NOT NULL,
  `TRIGGER_NAME` varchar(190) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci NOT NULL,
  `TRIGGER_GROUP` varchar(190) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci NOT NULL,
  `STR_PROP_1` varchar(512) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci DEFAULT NULL,
  `STR_PROP_2` varchar(512) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci DEFAULT NULL,
  `STR_PROP_3` varchar(512) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci DEFAULT NULL,
  `INT_PROP_1` int DEFAULT NULL,
  `INT_PROP_2` int DEFAULT NULL,
  `LONG_PROP_1` bigint DEFAULT NULL,
  `LONG_PROP_2` bigint DEFAULT NULL,
  `DEC_PROP_1` decimal(13,4) DEFAULT NULL,
  `DEC_PROP_2` decimal(13,4) DEFAULT NULL,
  `BOOL_PROP_1` varchar(1) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci DEFAULT NULL,
  `BOOL_PROP_2` varchar(1) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci DEFAULT NULL,
  PRIMARY KEY (`SCHED_NAME`,`TRIGGER_NAME`,`TRIGGER_GROUP`) USING BTREE,
  CONSTRAINT `qrtz_simprop_triggers_ibfk_1` FOREIGN KEY (`SCHED_NAME`, `TRIGGER_NAME`, `TRIGGER_GROUP`) REFERENCES `QRTZ_TRIGGERS` (`SCHED_NAME`, `TRIGGER_NAME`, `TRIGGER_GROUP`) ON DELETE RESTRICT ON UPDATE RESTRICT
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
/*!40101 SET character_set_client = @saved_cs_client */;
DROP TABLE IF EXISTS `QRTZ_TRIGGERS`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!50503 SET character_set_client = utf8mb4 */;
CREATE TABLE `QRTZ_TRIGGERS` (
  `SCHED_NAME` varchar(120) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci NOT NULL,
  `TRIGGER_NAME` varchar(190) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci NOT NULL,
  `TRIGGER_GROUP` varchar(190) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci NOT NULL,
  `JOB_NAME` varchar(190) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci NOT NULL,
  `JOB_GROUP` varchar(190) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci NOT NULL,
  `DESCRIPTION` varchar(250) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci DEFAULT NULL,
  `NEXT_FIRE_TIME` bigint DEFAULT NULL,
  `PREV_FIRE_TIME` bigint DEFAULT NULL,
  `PRIORITY` int DEFAULT NULL,
  `TRIGGER_STATE` varchar(16) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci NOT NULL,
  `TRIGGER_TYPE` varchar(8) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci NOT NULL,
  `START_TIME` bigint NOT NULL,
  `END_TIME` bigint DEFAULT NULL,
  `CALENDAR_NAME` varchar(190) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci DEFAULT NULL,
  `MISFIRE_INSTR` smallint DEFAULT NULL,
  `JOB_DATA` blob,
  PRIMARY KEY (`SCHED_NAME`,`TRIGGER_NAME`,`TRIGGER_GROUP`) USING BTREE,
  KEY `IDX_QRTZ_T_J` (`SCHED_NAME`,`JOB_NAME`,`JOB_GROUP`) USING BTREE,
  KEY `IDX_QRTZ_T_JG` (`SCHED_NAME`,`JOB_GROUP`) USING BTREE,
  KEY `IDX_QRTZ_T_C` (`SCHED_NAME`,`CALENDAR_NAME`) USING BTREE,
  KEY `IDX_QRTZ_T_G` (`SCHED_NAME`,`TRIGGER_GROUP`) USING BTREE,
  KEY `IDX_QRTZ_T_STATE` (`SCHED_NAME`,`TRIGGER_STATE`) USING BTREE,
  KEY `IDX_QRTZ_T_N_STATE` (`SCHED_NAME`,`TRIGGER_NAME`,`TRIGGER_GROUP`,`TRIGGER_STATE`) USING BTREE,
  KEY `IDX_QRTZ_T_N_G_STATE` (`SCHED_NAME`,`TRIGGER_GROUP`,`TRIGGER_STATE`) USING BTREE,
  KEY `IDX_QRTZ_T_NEXT_FIRE_TIME` (`SCHED_NAME`,`NEXT_FIRE_TIME`) USING BTREE,
  KEY `IDX_QRTZ_T_NFT_ST` (`SCHED_NAME`,`TRIGGER_STATE`,`NEXT_FIRE_TIME`) USING BTREE,
  KEY `IDX_QRTZ_T_NFT_MISFIRE` (`SCHED_NAME`,`MISFIRE_INSTR`,`NEXT_FIRE_TIME`) USING BTREE,
  KEY `IDX_QRTZ_T_NFT_ST_MISFIRE` (`SCHED_NAME`,`MISFIRE_INSTR`,`NEXT_FIRE_TIME`,`TRIGGER_STATE`) USING BTREE,
  KEY `IDX_QRTZ_T_NFT_ST_MISFIRE_GRP` (`SCHED_NAME`,`MISFIRE_INSTR`,`NEXT_FIRE_TIME`,`TRIGGER_GROUP`,`TRIGGER_STATE`) USING BTREE,
  CONSTRAINT `qrtz_triggers_ibfk_1` FOREIGN KEY (`SCHED_NAME`, `JOB_NAME`, `JOB_GROUP`) REFERENCES `QRTZ_JOB_DETAILS` (`SCHED_NAME`, `JOB_NAME`, `JOB_GROUP`) ON DELETE RESTRICT ON UPDATE RESTRICT
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
/*!40101 SET character_set_client = @saved_cs_client */;
DROP TABLE IF EXISTS `system_dept`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!50503 SET character_set_client = utf8mb4 */;
CREATE TABLE `system_dept` (
  `id` bigint NOT NULL AUTO_INCREMENT COMMENT '部门id',
  `name` varchar(30) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci NOT NULL DEFAULT '' COMMENT '部门名称',
  `parent_id` bigint NOT NULL DEFAULT '0' COMMENT '父部门id',
  `sort` int NOT NULL DEFAULT '0' COMMENT '显示顺序',
  `leader_user_id` bigint DEFAULT NULL COMMENT '负责人',
  `phone` varchar(11) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci DEFAULT NULL COMMENT '联系电话',
  `email` varchar(50) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci DEFAULT NULL COMMENT '邮箱',
  `status` tinyint NOT NULL COMMENT '部门状态（0正常 1停用）',
  `creator` varchar(64) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci DEFAULT '' COMMENT '创建者',
  `create_time` datetime NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '创建时间',
  `updater` varchar(64) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci DEFAULT '' COMMENT '更新者',
  `update_time` datetime NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP COMMENT '更新时间',
  `deleted` bit(1) NOT NULL DEFAULT b'0' COMMENT '是否删除',
  `tenant_id` bigint NOT NULL DEFAULT '0' COMMENT '租户编号',
  PRIMARY KEY (`id`) USING BTREE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci ROW_FORMAT=DYNAMIC COMMENT='部门表';
/*!40101 SET character_set_client = @saved_cs_client */;
DROP TABLE IF EXISTS `system_login_log`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!50503 SET character_set_client = utf8mb4 */;
CREATE TABLE `system_login_log` (
  `id` bigint NOT NULL AUTO_INCREMENT COMMENT '访问ID',
  `log_type` bigint NOT NULL COMMENT '日志类型',
  `trace_id` varchar(64) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci NOT NULL DEFAULT '' COMMENT '链路追踪编号',
  `user_id` bigint NOT NULL DEFAULT '0' COMMENT '用户编号',
  `user_type` tinyint NOT NULL DEFAULT '0' COMMENT '用户类型',
  `username` varchar(50) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci NOT NULL DEFAULT '' COMMENT '用户账号',
  `result` tinyint NOT NULL COMMENT '登陆结果',
  `user_ip` varchar(50) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci NOT NULL COMMENT '用户 IP',
  `user_agent` varchar(512) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci NOT NULL COMMENT '浏览器 UA',
  `creator` varchar(64) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci DEFAULT '' COMMENT '创建者',
  `create_time` datetime NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '创建时间',
  `updater` varchar(64) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci DEFAULT '' COMMENT '更新者',
  `update_time` datetime NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP COMMENT '更新时间',
  `deleted` bit(1) NOT NULL DEFAULT b'0' COMMENT '是否删除',
  `tenant_id` bigint NOT NULL DEFAULT '0' COMMENT '租户编号',
  PRIMARY KEY (`id`) USING BTREE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci ROW_FORMAT=DYNAMIC COMMENT='系统访问记录';
/*!40101 SET character_set_client = @saved_cs_client */;
DROP TABLE IF EXISTS `system_notice`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!50503 SET character_set_client = utf8mb4 */;
CREATE TABLE `system_notice` (
  `id` bigint NOT NULL AUTO_INCREMENT COMMENT '公告ID',
  `title` varchar(50) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci NOT NULL COMMENT '公告标题',
  `content` text CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci NOT NULL COMMENT '公告内容',
  `type` tinyint NOT NULL COMMENT '公告类型（1通知 2公告）',
  `status` tinyint NOT NULL DEFAULT '0' COMMENT '公告状态（0正常 1关闭）',
  `creator` varchar(64) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci DEFAULT '' COMMENT '创建者',
  `create_time` datetime NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '创建时间',
  `updater` varchar(64) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci DEFAULT '' COMMENT '更新者',
  `update_time` datetime NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP COMMENT '更新时间',
  `deleted` bit(1) NOT NULL DEFAULT b'0' COMMENT '是否删除',
  `tenant_id` bigint NOT NULL DEFAULT '0' COMMENT '租户编号',
  PRIMARY KEY (`id`) USING BTREE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci ROW_FORMAT=DYNAMIC COMMENT='通知公告表';
/*!40101 SET character_set_client = @saved_cs_client */;
DROP TABLE IF EXISTS `system_notify_message`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!50503 SET character_set_client = utf8mb4 */;
CREATE TABLE `system_notify_message` (
  `id` bigint NOT NULL AUTO_INCREMENT COMMENT '用户ID',
  `user_id` bigint NOT NULL COMMENT '用户id',
  `user_type` tinyint NOT NULL COMMENT '用户类型',
  `template_id` bigint NOT NULL COMMENT '模版编号',
  `template_code` varchar(64) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci NOT NULL COMMENT '模板编码',
  `template_nickname` varchar(63) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci NOT NULL COMMENT '模版发送人名称',
  `template_content` varchar(1024) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci NOT NULL COMMENT '模版内容',
  `template_type` int NOT NULL COMMENT '模版类型',
  `template_params` varchar(255) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci NOT NULL COMMENT '模版参数',
  `read_status` bit(1) NOT NULL COMMENT '是否已读',
  `read_time` datetime DEFAULT NULL COMMENT '阅读时间',
  `creator` varchar(64) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci DEFAULT '' COMMENT '创建者',
  `create_time` datetime NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '创建时间',
  `updater` varchar(64) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci DEFAULT '' COMMENT '更新者',
  `update_time` datetime NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP COMMENT '更新时间',
  `deleted` bit(1) NOT NULL DEFAULT b'0' COMMENT '是否删除',
  `tenant_id` bigint NOT NULL DEFAULT '0' COMMENT '租户编号',
  PRIMARY KEY (`id`) USING BTREE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci ROW_FORMAT=DYNAMIC COMMENT='站内信消息表';
/*!40101 SET character_set_client = @saved_cs_client */;
DROP TABLE IF EXISTS `system_notify_template`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!50503 SET character_set_client = utf8mb4 */;
CREATE TABLE `system_notify_template` (
  `id` bigint NOT NULL AUTO_INCREMENT COMMENT '主键',
  `name` varchar(63) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci NOT NULL COMMENT '模板名称',
  `code` varchar(64) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci NOT NULL COMMENT '模版编码',
  `nickname` varchar(255) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci NOT NULL COMMENT '发送人名称',
  `content` varchar(1024) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci NOT NULL COMMENT '模版内容',
  `type` tinyint NOT NULL COMMENT '类型',
  `params` varchar(255) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci DEFAULT NULL COMMENT '参数数组',
  `status` tinyint NOT NULL COMMENT '状态',
  `remark` varchar(255) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci DEFAULT NULL COMMENT '备注',
  `creator` varchar(64) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci DEFAULT '' COMMENT '创建者',
  `create_time` datetime NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '创建时间',
  `updater` varchar(64) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci DEFAULT '' COMMENT '更新者',
  `update_time` datetime NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP COMMENT '更新时间',
  `deleted` bit(1) NOT NULL DEFAULT b'0' COMMENT '是否删除',
  `tenant_id` bigint NOT NULL DEFAULT '0' COMMENT '租户编号',
  PRIMARY KEY (`id`) USING BTREE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci ROW_FORMAT=DYNAMIC COMMENT='站内信模板表';
/*!40101 SET character_set_client = @saved_cs_client */;
DROP TABLE IF EXISTS `system_oauth2_access_token`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!50503 SET character_set_client = utf8mb4 */;
CREATE TABLE `system_oauth2_access_token` (
  `id` bigint NOT NULL AUTO_INCREMENT COMMENT '编号',
  `user_id` bigint NOT NULL COMMENT '用户编号',
  `user_type` tinyint NOT NULL COMMENT '用户类型',
  `access_token` varchar(255) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci NOT NULL COMMENT '访问令牌',
  `refresh_token` varchar(32) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci NOT NULL COMMENT '刷新令牌',
  `client_id` varchar(255) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci NOT NULL COMMENT '客户端编号',
  `scopes` varchar(255) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci DEFAULT NULL COMMENT '授权范围',
  `expires_time` datetime NOT NULL COMMENT '过期时间',
  `creator` varchar(64) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci DEFAULT '' COMMENT '创建者',
  `create_time` datetime NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '创建时间',
  `updater` varchar(64) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci DEFAULT '' COMMENT '更新者',
  `update_time` datetime NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP COMMENT '更新时间',
  `deleted` bit(1) NOT NULL DEFAULT b'0' COMMENT '是否删除',
  `tenant_id` bigint NOT NULL DEFAULT '0' COMMENT '租户编号',
  PRIMARY KEY (`id`) USING BTREE,
  KEY `idx_access_token` (`access_token`) USING BTREE,
  KEY `idx_refresh_token` (`refresh_token`) USING BTREE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci ROW_FORMAT=DYNAMIC COMMENT='OAuth2 访问令牌';
/*!40101 SET character_set_client = @saved_cs_client */;
DROP TABLE IF EXISTS `system_oauth2_approve`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!50503 SET character_set_client = utf8mb4 */;
CREATE TABLE `system_oauth2_approve` (
  `id` bigint NOT NULL AUTO_INCREMENT COMMENT '编号',
  `user_id` bigint NOT NULL COMMENT '用户编号',
  `user_type` tinyint NOT NULL COMMENT '用户类型',
  `client_id` varchar(255) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci NOT NULL COMMENT '客户端编号',
  `scope` varchar(255) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci NOT NULL DEFAULT '' COMMENT '授权范围',
  `approved` bit(1) NOT NULL DEFAULT b'0' COMMENT '是否接受',
  `expires_time` datetime NOT NULL COMMENT '过期时间',
  `creator` varchar(64) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci DEFAULT '' COMMENT '创建者',
  `create_time` datetime NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '创建时间',
  `updater` varchar(64) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci DEFAULT '' COMMENT '更新者',
  `update_time` datetime NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP COMMENT '更新时间',
  `deleted` bit(1) NOT NULL DEFAULT b'0' COMMENT '是否删除',
  `tenant_id` bigint NOT NULL DEFAULT '0' COMMENT '租户编号',
  PRIMARY KEY (`id`) USING BTREE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci ROW_FORMAT=DYNAMIC COMMENT='OAuth2 批准表';
/*!40101 SET character_set_client = @saved_cs_client */;
DROP TABLE IF EXISTS `system_oauth2_code`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!50503 SET character_set_client = utf8mb4 */;
CREATE TABLE `system_oauth2_code` (
  `id` bigint NOT NULL AUTO_INCREMENT COMMENT '编号',
  `user_id` bigint NOT NULL COMMENT '用户编号',
  `user_type` tinyint NOT NULL COMMENT '用户类型',
  `code` varchar(32) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci NOT NULL COMMENT '授权码',
  `client_id` varchar(255) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci NOT NULL COMMENT '客户端编号',
  `scopes` varchar(255) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci DEFAULT '' COMMENT '授权范围',
  `expires_time` datetime NOT NULL COMMENT '过期时间',
  `redirect_uri` varchar(255) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci DEFAULT NULL COMMENT '可重定向的 URI 地址',
  `state` varchar(255) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci NOT NULL DEFAULT '' COMMENT '状态',
  `creator` varchar(64) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci DEFAULT '' COMMENT '创建者',
  `create_time` datetime NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '创建时间',
  `updater` varchar(64) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci DEFAULT '' COMMENT '更新者',
  `update_time` datetime NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP COMMENT '更新时间',
  `deleted` bit(1) NOT NULL DEFAULT b'0' COMMENT '是否删除',
  `tenant_id` bigint NOT NULL DEFAULT '0' COMMENT '租户编号',
  PRIMARY KEY (`id`) USING BTREE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci ROW_FORMAT=DYNAMIC COMMENT='OAuth2 授权码表';
/*!40101 SET character_set_client = @saved_cs_client */;
DROP TABLE IF EXISTS `system_oauth2_refresh_token`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!50503 SET character_set_client = utf8mb4 */;
CREATE TABLE `system_oauth2_refresh_token` (
  `id` bigint NOT NULL AUTO_INCREMENT COMMENT '编号',
  `user_id` bigint NOT NULL COMMENT '用户编号',
  `refresh_token` varchar(32) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci NOT NULL COMMENT '刷新令牌',
  `user_type` tinyint NOT NULL COMMENT '用户类型',
  `client_id` varchar(255) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci NOT NULL COMMENT '客户端编号',
  `scopes` varchar(255) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci DEFAULT NULL COMMENT '授权范围',
  `expires_time` datetime NOT NULL COMMENT '过期时间',
  `creator` varchar(64) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci DEFAULT '' COMMENT '创建者',
  `create_time` datetime NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '创建时间',
  `updater` varchar(64) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci DEFAULT '' COMMENT '更新者',
  `update_time` datetime NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP COMMENT '更新时间',
  `deleted` bit(1) NOT NULL DEFAULT b'0' COMMENT '是否删除',
  `tenant_id` bigint NOT NULL DEFAULT '0' COMMENT '租户编号',
  PRIMARY KEY (`id`) USING BTREE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci ROW_FORMAT=DYNAMIC COMMENT='OAuth2 刷新令牌';
/*!40101 SET character_set_client = @saved_cs_client */;
DROP TABLE IF EXISTS `system_operate_log`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!50503 SET character_set_client = utf8mb4 */;
CREATE TABLE `system_operate_log` (
  `id` bigint NOT NULL AUTO_INCREMENT COMMENT '日志主键',
  `trace_id` varchar(64) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci NOT NULL DEFAULT '' COMMENT '链路追踪编号',
  `user_id` bigint NOT NULL COMMENT '用户编号',
  `user_type` tinyint NOT NULL DEFAULT '0' COMMENT '用户类型',
  `module` varchar(50) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci NOT NULL COMMENT '模块标题',
  `name` varchar(50) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci NOT NULL COMMENT '操作名',
  `type` bigint NOT NULL DEFAULT '0' COMMENT '操作分类',
  `content` varchar(2000) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci NOT NULL DEFAULT '' COMMENT '操作内容',
  `exts` varchar(512) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci NOT NULL DEFAULT '' COMMENT '拓展字段',
  `request_method` varchar(16) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci DEFAULT '' COMMENT '请求方法名',
  `request_url` varchar(255) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci DEFAULT '' COMMENT '请求地址',
  `user_ip` varchar(50) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci DEFAULT NULL COMMENT '用户 IP',
  `user_agent` varchar(200) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci DEFAULT NULL COMMENT '浏览器 UA',
  `java_method` varchar(512) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci NOT NULL DEFAULT '' COMMENT 'Java 方法名',
  `java_method_args` varchar(8000) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci DEFAULT '' COMMENT 'Java 方法的参数',
  `start_time` datetime NOT NULL COMMENT '操作时间',
  `duration` int NOT NULL COMMENT '执行时长',
  `result_code` int NOT NULL DEFAULT '0' COMMENT '结果码',
  `result_msg` varchar(512) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci DEFAULT '' COMMENT '结果提示',
  `result_data` varchar(4000) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci DEFAULT '' COMMENT '结果数据',
  `creator` varchar(64) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci DEFAULT '' COMMENT '创建者',
  `create_time` datetime NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '创建时间',
  `updater` varchar(64) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci DEFAULT '' COMMENT '更新者',
  `update_time` datetime NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP COMMENT '更新时间',
  `deleted` bit(1) NOT NULL DEFAULT b'0' COMMENT '是否删除',
  `tenant_id` bigint NOT NULL DEFAULT '0' COMMENT '租户编号',
  PRIMARY KEY (`id`) USING BTREE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci ROW_FORMAT=DYNAMIC COMMENT='操作日志记录';
/*!40101 SET character_set_client = @saved_cs_client */;
DROP TABLE IF EXISTS `system_post`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!50503 SET character_set_client = utf8mb4 */;
CREATE TABLE `system_post` (
  `id` bigint NOT NULL AUTO_INCREMENT COMMENT '岗位ID',
  `code` varchar(64) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci NOT NULL COMMENT '岗位编码',
  `name` varchar(50) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci NOT NULL COMMENT '岗位名称',
  `sort` int NOT NULL COMMENT '显示顺序',
  `status` tinyint NOT NULL COMMENT '状态（0正常 1停用）',
  `remark` varchar(500) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci DEFAULT NULL COMMENT '备注',
  `creator` varchar(64) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci DEFAULT '' COMMENT '创建者',
  `create_time` datetime NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '创建时间',
  `updater` varchar(64) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci DEFAULT '' COMMENT '更新者',
  `update_time` datetime NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP COMMENT '更新时间',
  `deleted` bit(1) NOT NULL DEFAULT b'0' COMMENT '是否删除',
  `tenant_id` bigint NOT NULL DEFAULT '0' COMMENT '租户编号',
  PRIMARY KEY (`id`) USING BTREE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci ROW_FORMAT=DYNAMIC COMMENT='岗位信息表';
/*!40101 SET character_set_client = @saved_cs_client */;
DROP TABLE IF EXISTS `system_role`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!50503 SET character_set_client = utf8mb4 */;
CREATE TABLE `system_role` (
  `id` bigint NOT NULL AUTO_INCREMENT COMMENT '角色ID',
  `name` varchar(30) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci NOT NULL COMMENT '角色名称',
  `code` varchar(100) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci NOT NULL COMMENT '角色权限字符串',
  `sort` int NOT NULL COMMENT '显示顺序',
  `data_scope` tinyint NOT NULL DEFAULT '1' COMMENT '数据范围（1：全部数据权限 2：自定数据权限 3：本部门数据权限 4：本部门及以下数据权限）',
  `data_scope_dept_ids` varchar(500) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci NOT NULL DEFAULT '' COMMENT '数据范围(指定部门数组)',
  `status` tinyint NOT NULL COMMENT '角色状态（0正常 1停用）',
  `type` tinyint NOT NULL COMMENT '角色类型',
  `remark` varchar(500) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci DEFAULT NULL COMMENT '备注',
  `creator` varchar(64) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci DEFAULT '' COMMENT '创建者',
  `create_time` datetime NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '创建时间',
  `updater` varchar(64) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci DEFAULT '' COMMENT '更新者',
  `update_time` datetime NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP COMMENT '更新时间',
  `deleted` bit(1) NOT NULL DEFAULT b'0' COMMENT '是否删除',
  `tenant_id` bigint NOT NULL DEFAULT '0' COMMENT '租户编号',
  PRIMARY KEY (`id`) USING BTREE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci ROW_FORMAT=DYNAMIC COMMENT='角色信息表';
/*!40101 SET character_set_client = @saved_cs_client */;
DROP TABLE IF EXISTS `system_role_menu`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!50503 SET character_set_client = utf8mb4 */;
CREATE TABLE `system_role_menu` (
  `id` bigint NOT NULL AUTO_INCREMENT COMMENT '自增编号',
  `role_id` bigint NOT NULL COMMENT '角色ID',
  `menu_id` bigint NOT NULL COMMENT '菜单ID',
  `creator` varchar(64) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci DEFAULT '' COMMENT '创建者',
  `create_time` datetime NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '创建时间',
  `updater` varchar(64) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci DEFAULT '' COMMENT '更新者',
  `update_time` datetime NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP COMMENT '更新时间',
  `deleted` bit(1) NOT NULL DEFAULT b'0' COMMENT '是否删除',
  `tenant_id` bigint NOT NULL DEFAULT '0' COMMENT '租户编号',
  PRIMARY KEY (`id`) USING BTREE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci ROW_FORMAT=DYNAMIC COMMENT='角色和菜单关联表';
/*!40101 SET character_set_client = @saved_cs_client */;
DROP TABLE IF EXISTS `system_saas_user`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!50503 SET character_set_client = utf8mb4 */;
CREATE TABLE `system_saas_user` (
  `id` bigint NOT NULL AUTO_INCREMENT COMMENT '编号',
  `username` varchar(50) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci NOT NULL COMMENT 'é‚®ç®±ï¼Œç¬¬ä¸€ç™»å½•æ–¹å¼è´¦å·æ²¡æœ‰ç”¨æ‰‹æœºå·æ˜¯å› ä¸ºé‚®ç®±éªŒè¯å…è´¹',
  `password` varchar(100) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci NOT NULL DEFAULT '' COMMENT '密码',
  `open_id` varchar(500) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci DEFAULT '' COMMENT '用户唯一标识值',
  `default_tenant` bigint DEFAULT NULL COMMENT '默认所属租户，这个租户是指每次选定的租户，即记录上次登录的租户',
  `mobile` varchar(11) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci DEFAULT '' COMMENT '手机号码',
  `sex` tinyint DEFAULT '0' COMMENT '用户性别',
  `creator` varchar(64) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci NOT NULL DEFAULT '' COMMENT '创建者',
  `create_time` datetime NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '创建时间',
  `updater` varchar(64) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci DEFAULT '' COMMENT '更新者',
  `update_time` datetime NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP COMMENT '更新时间',
  `deleted` bit(1) NOT NULL DEFAULT b'0' COMMENT '是否删除',
  PRIMARY KEY (`id`) USING BTREE,
  UNIQUE KEY `uk_username_deleted` (`username`,`deleted`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci ROW_FORMAT=DYNAMIC COMMENT='租户saas单一用户表';
/*!40101 SET character_set_client = @saved_cs_client */;
DROP TABLE IF EXISTS `system_sensitive_word`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!50503 SET character_set_client = utf8mb4 */;
CREATE TABLE `system_sensitive_word` (
  `id` bigint NOT NULL AUTO_INCREMENT COMMENT '编号',
  `name` varchar(255) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci NOT NULL COMMENT '敏感词',
  `description` varchar(512) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci DEFAULT NULL COMMENT '描述',
  `tags` varchar(255) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci DEFAULT NULL COMMENT '标签数组',
  `status` tinyint NOT NULL COMMENT '状态',
  `creator` varchar(64) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci DEFAULT '' COMMENT '创建者',
  `create_time` datetime NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '创建时间',
  `updater` varchar(64) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci DEFAULT '' COMMENT '更新者',
  `update_time` datetime NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP COMMENT '更新时间',
  `deleted` bit(1) NOT NULL DEFAULT b'0' COMMENT '是否删除',
  `tenant_id` bigint NOT NULL DEFAULT '0' COMMENT '租户编号',
  PRIMARY KEY (`id`) USING BTREE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci ROW_FORMAT=DYNAMIC COMMENT='敏感词';
/*!40101 SET character_set_client = @saved_cs_client */;
DROP TABLE IF EXISTS `system_tenant_invite`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!50503 SET character_set_client = utf8mb4 */;
CREATE TABLE `system_tenant_invite` (
  `id` bigint NOT NULL AUTO_INCREMENT COMMENT 'ç¼–å·',
  `tenant_id` bigint NOT NULL COMMENT 'ç§Ÿæˆ·ç¼–å·',
  `invite_code` varchar(32) NOT NULL COMMENT 'é‚€è¯·ç ',
  `name` varchar(64) NOT NULL DEFAULT '' COMMENT 'é‚€è¯·åç§°',
  `status` tinyint NOT NULL DEFAULT '0' COMMENT 'çŠ¶æ€ï¼ˆ0å¯ç”¨ 1åœç”¨ï¼‰',
  `expire_time` datetime DEFAULT NULL COMMENT 'è¿‡æœŸæ—¶é—´',
  `max_use_count` int NOT NULL DEFAULT '0' COMMENT 'æœ€å¤šä½¿ç”¨æ¬¡æ•°ï¼Œ0ä¸é™',
  `used_count` int NOT NULL DEFAULT '0' COMMENT 'å·²ä½¿ç”¨æ¬¡æ•°',
  `default_dept_id` bigint DEFAULT NULL COMMENT 'é»˜è®¤éƒ¨é—¨',
  `default_role_id` bigint DEFAULT NULL COMMENT 'é»˜è®¤è§’è‰²',
  `auto_approve` bit(1) NOT NULL DEFAULT b'1' COMMENT 'æ˜¯å¦è‡ªåŠ¨é€šè¿‡',
  `creator` varchar(64) NOT NULL DEFAULT '',
  `create_time` datetime NOT NULL DEFAULT CURRENT_TIMESTAMP,
  `updater` varchar(64) NOT NULL DEFAULT '',
  `update_time` datetime NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
  `deleted` bit(1) NOT NULL DEFAULT b'0',
  PRIMARY KEY (`id`),
  UNIQUE KEY `uk_invite_code_deleted` (`invite_code`,`deleted`),
  KEY `idx_tenant_deleted` (`tenant_id`,`deleted`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci COMMENT='ä¼ä¸šé‚€è¯·ç ';
/*!40101 SET character_set_client = @saved_cs_client */;
DROP TABLE IF EXISTS `system_tenant_join_apply`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!50503 SET character_set_client = utf8mb4 */;
CREATE TABLE `system_tenant_join_apply` (
  `id` bigint NOT NULL AUTO_INCREMENT COMMENT 'ç¼–å·',
  `tenant_id` bigint NOT NULL COMMENT 'ç›®æ ‡ç§Ÿæˆ·ç¼–å·',
  `saas_user_id` bigint NOT NULL COMMENT 'ç”³è¯· SaaS ç”¨æˆ·ç¼–å·',
  `invite_id` bigint DEFAULT NULL COMMENT 'é‚€è¯·ç ç¼–å·',
  `source` varchar(16) NOT NULL DEFAULT 'invite' COMMENT 'æ¥æº',
  `status` tinyint NOT NULL DEFAULT '0' COMMENT 'çŠ¶æ€ï¼ˆ0å¾…å®¡æ‰¹ 1å·²é€šè¿‡ 2å·²æ‹’ç»ï¼‰',
  `remark` varchar(255) NOT NULL DEFAULT '' COMMENT 'ç”³è¯·è¯´æ˜Ž',
  `auditor_id` bigint DEFAULT NULL COMMENT 'å®¡æ‰¹äºº',
  `audit_time` datetime DEFAULT NULL COMMENT 'å®¡æ‰¹æ—¶é—´',
  `creator` varchar(64) NOT NULL DEFAULT '',
  `create_time` datetime NOT NULL DEFAULT CURRENT_TIMESTAMP,
  `updater` varchar(64) NOT NULL DEFAULT '',
  `update_time` datetime NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
  `deleted` bit(1) NOT NULL DEFAULT b'0',
  PRIMARY KEY (`id`),
  UNIQUE KEY `uk_tenant_saas_deleted` (`tenant_id`,`saas_user_id`,`deleted`),
  KEY `idx_tenant_status_deleted` (`tenant_id`,`status`,`deleted`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci COMMENT='ä¼ä¸šåŠ å…¥ç”³è¯·';
/*!40101 SET character_set_client = @saved_cs_client */;
DROP TABLE IF EXISTS `system_user_dept`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!50503 SET character_set_client = utf8mb4 */;
CREATE TABLE `system_user_dept` (
  `id` bigint NOT NULL AUTO_INCREMENT COMMENT '自增编号',
  `user_id` bigint NOT NULL COMMENT '用户ID',
  `dept_id` bigint NOT NULL COMMENT '部门ID',
  `creator` varchar(64) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci DEFAULT '' COMMENT '创建者',
  `create_time` datetime DEFAULT CURRENT_TIMESTAMP COMMENT '创建时间',
  `updater` varchar(64) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci DEFAULT '' COMMENT '更新者',
  `update_time` datetime DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP COMMENT '更新时间',
  `deleted` bit(1) DEFAULT b'0' COMMENT '是否删除',
  `tenant_id` bigint NOT NULL DEFAULT '0' COMMENT '租户编号',
  PRIMARY KEY (`id`) USING BTREE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci ROW_FORMAT=DYNAMIC COMMENT='用户和部门关联表';
/*!40101 SET character_set_client = @saved_cs_client */;
DROP TABLE IF EXISTS `system_user_post`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!50503 SET character_set_client = utf8mb4 */;
CREATE TABLE `system_user_post` (
  `id` bigint NOT NULL AUTO_INCREMENT COMMENT 'id',
  `user_id` bigint NOT NULL DEFAULT '0' COMMENT '用户ID',
  `post_id` bigint NOT NULL DEFAULT '0' COMMENT '岗位ID',
  `creator` varchar(64) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci DEFAULT '' COMMENT '创建者',
  `create_time` datetime NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '创建时间',
  `updater` varchar(64) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci DEFAULT '' COMMENT '更新者',
  `update_time` datetime NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP COMMENT '更新时间',
  `deleted` bit(1) NOT NULL DEFAULT b'0' COMMENT '是否删除',
  `tenant_id` bigint NOT NULL DEFAULT '0' COMMENT '租户编号',
  PRIMARY KEY (`id`) USING BTREE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci ROW_FORMAT=DYNAMIC COMMENT='用户岗位表';
/*!40101 SET character_set_client = @saved_cs_client */;
DROP TABLE IF EXISTS `system_user_role`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!50503 SET character_set_client = utf8mb4 */;
CREATE TABLE `system_user_role` (
  `id` bigint NOT NULL AUTO_INCREMENT COMMENT '自增编号',
  `user_id` bigint NOT NULL COMMENT '用户ID',
  `role_id` bigint NOT NULL COMMENT '角色ID',
  `creator` varchar(64) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci DEFAULT '' COMMENT '创建者',
  `create_time` datetime DEFAULT CURRENT_TIMESTAMP COMMENT '创建时间',
  `updater` varchar(64) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci DEFAULT '' COMMENT '更新者',
  `update_time` datetime DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP COMMENT '更新时间',
  `deleted` bit(1) DEFAULT b'0' COMMENT '是否删除',
  `tenant_id` bigint NOT NULL DEFAULT '0' COMMENT '租户编号',
  PRIMARY KEY (`id`) USING BTREE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci ROW_FORMAT=DYNAMIC COMMENT='用户和角色关联表';
/*!40101 SET character_set_client = @saved_cs_client */;
DROP TABLE IF EXISTS `system_users`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!50503 SET character_set_client = utf8mb4 */;
CREATE TABLE `system_users` (
  `id` bigint NOT NULL AUTO_INCREMENT COMMENT '用户ID',
  `saas_user_id` bigint NOT NULL DEFAULT '0' COMMENT '所属SaaS用户表id',
  `nickname` varchar(30) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci NOT NULL COMMENT '用户昵称',
  `remark` varchar(500) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci DEFAULT NULL COMMENT '备注',
  `dept_id` bigint DEFAULT NULL COMMENT '部门ID',
  `avatar` varchar(512) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci DEFAULT '' COMMENT '头像地址',
  `status` tinyint NOT NULL DEFAULT '0' COMMENT '帐号状态（0正常 1停用）',
  `login_ip` varchar(50) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci DEFAULT '' COMMENT '最后登录IP',
  `open_account` varchar(500) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci DEFAULT '' COMMENT '在当前租户下用户唯一标识值',
  `login_date` datetime DEFAULT NULL COMMENT '最后登录时间',
  `creator` varchar(64) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci DEFAULT '' COMMENT '创建者',
  `create_time` datetime NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '创建时间',
  `updater` varchar(64) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci DEFAULT '' COMMENT '更新者',
  `update_time` datetime NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP COMMENT '更新时间',
  `deleted` bit(1) NOT NULL DEFAULT b'0' COMMENT '是否删除',
  `tenant_id` bigint NOT NULL DEFAULT '0' COMMENT '租户编号',
  PRIMARY KEY (`id`) USING BTREE,
  UNIQUE KEY `uk_tenant_saas_user_deleted` (`tenant_id`,`saas_user_id`,`deleted`),
  KEY `idx_tenant_nickname_deleted` (`tenant_id`,`nickname`,`deleted`),
  KEY `idx_saas_user_tenant` (`saas_user_id`,`tenant_id`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci ROW_FORMAT=DYNAMIC COMMENT='用户信息表';
/*!40101 SET character_set_client = @saved_cs_client */;
DROP TABLE IF EXISTS `tenant`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!50503 SET character_set_client = utf8mb4 */;
CREATE TABLE `tenant` (
  `id` bigint NOT NULL AUTO_INCREMENT COMMENT '租户编号',
  `name` varchar(30) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci NOT NULL COMMENT '租户名',
  `contact_user_id` bigint DEFAULT NULL COMMENT '联系人的用户编号',
  `owner_saas_user_id` bigint DEFAULT NULL COMMENT 'ä¼ä¸šæ‰€æœ‰è€…SaaSç”¨æˆ·ç¼–å·',
  `contact_name` varchar(30) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci NOT NULL COMMENT '联系人',
  `contact_mobile` varchar(500) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci DEFAULT NULL COMMENT '联系手机',
  `contact_user_name` varchar(255) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci DEFAULT NULL COMMENT '租户管理员账号',
  `status` tinyint NOT NULL DEFAULT '0' COMMENT '租户状态（0正常 1停用）',
  `website` varchar(256) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci DEFAULT '' COMMENT '绑定域名',
  `package_id` bigint NOT NULL COMMENT '租户套餐编号',
  `expire_time` datetime NOT NULL COMMENT '过期时间',
  `account_count` int NOT NULL COMMENT '账号数量',
  `creator` varchar(64) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci NOT NULL DEFAULT '' COMMENT '创建者',
  `create_time` datetime NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '创建时间',
  `updater` varchar(64) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci DEFAULT '' COMMENT '更新者',
  `update_time` datetime NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP COMMENT '更新时间',
  `deleted` bit(1) NOT NULL DEFAULT b'0' COMMENT '是否删除',
  PRIMARY KEY (`id`) USING BTREE,
  KEY `idx_owner_saas_user_deleted` (`owner_saas_user_id`,`deleted`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci ROW_FORMAT=DYNAMIC COMMENT='租户表';
/*!40101 SET character_set_client = @saved_cs_client */;
DROP TABLE IF EXISTS `tenant_mail_account`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!50503 SET character_set_client = utf8mb4 */;
CREATE TABLE `tenant_mail_account` (
  `id` bigint NOT NULL AUTO_INCREMENT COMMENT '主键',
  `mail` varchar(255) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci NOT NULL COMMENT '邮箱',
  `username` varchar(255) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci NOT NULL COMMENT '用户名',
  `password` varchar(255) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci NOT NULL COMMENT '密码',
  `host` varchar(255) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci NOT NULL COMMENT 'SMTP 服务器域名',
  `port` int NOT NULL COMMENT 'SMTP 服务器端口',
  `ssl_enable` bit(1) NOT NULL DEFAULT b'0' COMMENT '是否开启 SSL',
  `creator` varchar(64) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci DEFAULT '' COMMENT '创建者',
  `create_time` datetime NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '创建时间',
  `updater` varchar(64) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci DEFAULT '' COMMENT '更新者',
  `update_time` datetime NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP COMMENT '更新时间',
  `deleted` bit(1) NOT NULL DEFAULT b'0' COMMENT '是否删除',
  `tenant_id` bigint NOT NULL DEFAULT '0' COMMENT '租户编号',
  PRIMARY KEY (`id`) USING BTREE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci ROW_FORMAT=DYNAMIC COMMENT='邮箱账号表';
/*!40101 SET character_set_client = @saved_cs_client */;
DROP TABLE IF EXISTS `tenant_mail_log`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!50503 SET character_set_client = utf8mb4 */;
CREATE TABLE `tenant_mail_log` (
  `id` bigint NOT NULL AUTO_INCREMENT COMMENT '编号',
  `user_id` bigint DEFAULT NULL COMMENT '用户编号',
  `user_type` tinyint DEFAULT NULL COMMENT '用户类型',
  `to_mail` varchar(255) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci NOT NULL COMMENT '接收邮箱地址',
  `account_id` bigint NOT NULL COMMENT '邮箱账号编号',
  `from_mail` varchar(255) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci NOT NULL COMMENT '发送邮箱地址',
  `template_id` bigint NOT NULL COMMENT '模板编号',
  `template_code` varchar(63) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci NOT NULL COMMENT '模板编码',
  `template_nickname` varchar(255) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci DEFAULT NULL COMMENT '模版发送人名称',
  `template_title` varchar(255) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci NOT NULL COMMENT '邮件标题',
  `template_content` varchar(10240) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci NOT NULL COMMENT '邮件内容',
  `template_params` varchar(255) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci NOT NULL COMMENT '邮件参数',
  `send_status` tinyint NOT NULL DEFAULT '0' COMMENT '发送状态',
  `send_time` datetime DEFAULT NULL COMMENT '发送时间',
  `send_message_id` varchar(255) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci DEFAULT NULL COMMENT '发送返回的消息 ID',
  `send_exception` varchar(4096) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci DEFAULT NULL COMMENT '发送异常',
  `creator` varchar(64) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci DEFAULT '' COMMENT '创建者',
  `create_time` datetime NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '创建时间',
  `updater` varchar(64) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci DEFAULT '' COMMENT '更新者',
  `update_time` datetime NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP COMMENT '更新时间',
  `deleted` bit(1) NOT NULL DEFAULT b'0' COMMENT '是否删除',
  `tenant_id` bigint NOT NULL DEFAULT '0' COMMENT '租户编号',
  PRIMARY KEY (`id`) USING BTREE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci ROW_FORMAT=DYNAMIC COMMENT='邮件日志表';
/*!40101 SET character_set_client = @saved_cs_client */;
DROP TABLE IF EXISTS `tenant_mail_template`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!50503 SET character_set_client = utf8mb4 */;
CREATE TABLE `tenant_mail_template` (
  `id` bigint NOT NULL AUTO_INCREMENT COMMENT '编号',
  `name` varchar(63) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci NOT NULL COMMENT '模板名称',
  `code` varchar(63) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci NOT NULL COMMENT '模板编码',
  `account_id` bigint NOT NULL COMMENT '发送的邮箱账号编号',
  `nickname` varchar(255) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci DEFAULT NULL COMMENT '发送人名称',
  `title` varchar(255) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci NOT NULL COMMENT '模板标题',
  `content` varchar(10240) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci NOT NULL COMMENT '模板内容',
  `params` varchar(255) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci NOT NULL COMMENT '参数数组',
  `status` tinyint NOT NULL COMMENT '开启状态',
  `remark` varchar(255) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci DEFAULT NULL COMMENT '备注',
  `creator` varchar(64) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci DEFAULT '' COMMENT '创建者',
  `create_time` datetime NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '创建时间',
  `updater` varchar(64) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci DEFAULT '' COMMENT '更新者',
  `update_time` datetime NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP COMMENT '更新时间',
  `deleted` bit(1) NOT NULL DEFAULT b'0' COMMENT '是否删除',
  `tenant_id` bigint NOT NULL DEFAULT '0' COMMENT '租户编号',
  PRIMARY KEY (`id`) USING BTREE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci ROW_FORMAT=DYNAMIC COMMENT='邮件模版表';
/*!40101 SET character_set_client = @saved_cs_client */;
DROP TABLE IF EXISTS `tenant_menu`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!50503 SET character_set_client = utf8mb4 */;
CREATE TABLE `tenant_menu` (
  `id` bigint NOT NULL AUTO_INCREMENT COMMENT '菜单ID',
  `name` varchar(50) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci NOT NULL COMMENT '菜单名称',
  `permission` varchar(100) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci NOT NULL DEFAULT '' COMMENT '权限标识',
  `type` tinyint NOT NULL COMMENT '菜单类型',
  `sort` int NOT NULL DEFAULT '0' COMMENT '显示顺序',
  `parent_id` bigint NOT NULL DEFAULT '0' COMMENT '父菜单ID',
  `path` varchar(200) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci DEFAULT '' COMMENT '路由地址',
  `icon` varchar(100) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci DEFAULT '#' COMMENT '菜单图标',
  `component` varchar(255) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci DEFAULT NULL COMMENT '组件路径',
  `component_name` varchar(255) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci DEFAULT NULL COMMENT '组件名',
  `status` tinyint NOT NULL DEFAULT '0' COMMENT '菜单状态',
  `visible` bit(1) NOT NULL DEFAULT b'1' COMMENT '是否可见',
  `keep_alive` bit(1) NOT NULL DEFAULT b'1' COMMENT '是否缓存',
  `always_show` bit(1) NOT NULL DEFAULT b'1' COMMENT '是否总是显示',
  `dimension` tinyint NOT NULL DEFAULT '0' COMMENT '菜单维度 0：普通菜单  1：插件菜单 CommonConstants.MenuDimensionEnum',
  `plug_app_sn` varchar(100) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci DEFAULT NULL COMMENT '应用插件条码，当是插件菜单时，必须有值',
  `creator` varchar(64) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci DEFAULT '' COMMENT '创建者',
  `create_time` datetime NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '创建时间',
  `updater` varchar(64) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci DEFAULT '' COMMENT '更新者',
  `update_time` datetime NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP COMMENT '更新时间',
  `deleted` bit(1) NOT NULL DEFAULT b'0' COMMENT '是否删除',
  PRIMARY KEY (`id`) USING BTREE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci ROW_FORMAT=DYNAMIC COMMENT='菜单权限表';
/*!40101 SET character_set_client = @saved_cs_client */;
DROP TABLE IF EXISTS `tenant_package`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!50503 SET character_set_client = utf8mb4 */;
CREATE TABLE `tenant_package` (
  `id` bigint NOT NULL AUTO_INCREMENT COMMENT '套餐编号',
  `name` varchar(30) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci NOT NULL COMMENT '套餐名',
  `status` tinyint NOT NULL DEFAULT '0' COMMENT '租户状态（0正常 1停用）',
  `remark` varchar(256) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci DEFAULT '' COMMENT '备注',
  `menu_ids` text CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci NOT NULL COMMENT '关联的菜单编号',
  `creator` varchar(64) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci NOT NULL DEFAULT '' COMMENT '创建者',
  `create_time` datetime NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '创建时间',
  `updater` varchar(64) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci DEFAULT '' COMMENT '更新者',
  `update_time` datetime NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP COMMENT '更新时间',
  `deleted` bit(1) NOT NULL DEFAULT b'0' COMMENT '是否删除',
  PRIMARY KEY (`id`) USING BTREE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci ROW_FORMAT=DYNAMIC COMMENT='租户套餐表';
/*!40101 SET character_set_client = @saved_cs_client */;
DROP TABLE IF EXISTS `tenant_sms_channel`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!50503 SET character_set_client = utf8mb4 */;
CREATE TABLE `tenant_sms_channel` (
  `id` bigint NOT NULL AUTO_INCREMENT COMMENT '编号',
  `signature` varchar(12) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci NOT NULL COMMENT '短信签名',
  `code` varchar(63) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci NOT NULL COMMENT '渠道编码',
  `status` tinyint NOT NULL COMMENT '开启状态',
  `remark` varchar(255) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci DEFAULT NULL COMMENT '备注',
  `api_key` varchar(128) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci NOT NULL COMMENT '短信 API 的账号',
  `api_secret` varchar(128) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci DEFAULT NULL COMMENT '短信 API 的秘钥',
  `callback_url` varchar(255) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci DEFAULT NULL COMMENT '短信发送回调 URL',
  `creator` varchar(64) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci DEFAULT '' COMMENT '创建者',
  `create_time` datetime NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '创建时间',
  `updater` varchar(64) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci DEFAULT '' COMMENT '更新者',
  `update_time` datetime NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP COMMENT '更新时间',
  `deleted` bit(1) NOT NULL DEFAULT b'0' COMMENT '是否删除',
  `tenant_id` bigint NOT NULL DEFAULT '0' COMMENT '租户编号',
  PRIMARY KEY (`id`) USING BTREE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci ROW_FORMAT=DYNAMIC COMMENT='短信渠道';
/*!40101 SET character_set_client = @saved_cs_client */;
DROP TABLE IF EXISTS `tenant_sms_code`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!50503 SET character_set_client = utf8mb4 */;
CREATE TABLE `tenant_sms_code` (
  `id` bigint NOT NULL AUTO_INCREMENT COMMENT '编号',
  `mobile` varchar(11) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci NOT NULL COMMENT '手机号',
  `code` varchar(6) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci NOT NULL COMMENT '验证码',
  `create_ip` varchar(15) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci NOT NULL COMMENT '创建 IP',
  `scene` tinyint NOT NULL COMMENT '发送场景',
  `today_index` tinyint NOT NULL COMMENT '今日发送的第几条',
  `used` tinyint NOT NULL COMMENT '是否使用',
  `used_time` datetime DEFAULT NULL COMMENT '使用时间',
  `used_ip` varchar(255) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci DEFAULT NULL COMMENT '使用 IP',
  `creator` varchar(64) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci DEFAULT '' COMMENT '创建者',
  `create_time` datetime NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '创建时间',
  `updater` varchar(64) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci DEFAULT '' COMMENT '更新者',
  `update_time` datetime NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP COMMENT '更新时间',
  `deleted` bit(1) NOT NULL DEFAULT b'0' COMMENT '是否删除',
  `tenant_id` bigint NOT NULL DEFAULT '0' COMMENT '租户编号',
  PRIMARY KEY (`id`) USING BTREE,
  KEY `idx_mobile` (`mobile`) USING BTREE COMMENT '手机号'
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci ROW_FORMAT=DYNAMIC COMMENT='手机验证码';
/*!40101 SET character_set_client = @saved_cs_client */;
DROP TABLE IF EXISTS `tenant_sms_log`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!50503 SET character_set_client = utf8mb4 */;
CREATE TABLE `tenant_sms_log` (
  `id` bigint NOT NULL AUTO_INCREMENT COMMENT '编号',
  `channel_id` bigint NOT NULL COMMENT '短信渠道编号',
  `channel_code` varchar(63) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci NOT NULL COMMENT '短信渠道编码',
  `template_id` bigint NOT NULL COMMENT '模板编号',
  `template_code` varchar(63) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci NOT NULL COMMENT '模板编码',
  `template_type` tinyint NOT NULL COMMENT '短信类型',
  `template_content` varchar(255) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci NOT NULL COMMENT '短信内容',
  `template_params` varchar(255) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci NOT NULL COMMENT '短信参数',
  `api_template_id` varchar(63) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci NOT NULL COMMENT '短信 API 的模板编号',
  `mobile` varchar(11) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci NOT NULL COMMENT '手机号',
  `user_id` bigint DEFAULT NULL COMMENT '用户编号',
  `user_type` tinyint DEFAULT NULL COMMENT '用户类型',
  `send_status` tinyint NOT NULL DEFAULT '0' COMMENT '发送状态',
  `send_time` datetime DEFAULT NULL COMMENT '发送时间',
  `api_send_code` varchar(63) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci DEFAULT NULL COMMENT '短信 API 发送结果的编码',
  `api_send_msg` varchar(255) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci DEFAULT NULL COMMENT '短信 API 发送失败的提示',
  `api_request_id` varchar(255) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci DEFAULT NULL COMMENT '短信 API 发送返回的唯一请求 ID',
  `api_serial_no` varchar(255) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci DEFAULT NULL COMMENT '短信 API 发送返回的序号',
  `receive_status` tinyint NOT NULL DEFAULT '0' COMMENT '接收状态',
  `receive_time` datetime DEFAULT NULL COMMENT '接收时间',
  `api_receive_code` varchar(63) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci DEFAULT NULL COMMENT 'API 接收结果的编码',
  `api_receive_msg` varchar(255) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci DEFAULT NULL COMMENT 'API 接收结果的说明',
  `creator` varchar(64) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci DEFAULT '' COMMENT '创建者',
  `create_time` datetime NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '创建时间',
  `updater` varchar(64) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci DEFAULT '' COMMENT '更新者',
  `update_time` datetime NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP COMMENT '更新时间',
  `deleted` bit(1) NOT NULL DEFAULT b'0' COMMENT '是否删除',
  `tenant_id` bigint NOT NULL DEFAULT '0' COMMENT '租户编号',
  PRIMARY KEY (`id`) USING BTREE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci ROW_FORMAT=DYNAMIC COMMENT='短信日志';
/*!40101 SET character_set_client = @saved_cs_client */;
DROP TABLE IF EXISTS `tenant_sms_template`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!50503 SET character_set_client = utf8mb4 */;
CREATE TABLE `tenant_sms_template` (
  `id` bigint NOT NULL AUTO_INCREMENT COMMENT '编号',
  `type` tinyint NOT NULL COMMENT '短信签名',
  `status` tinyint NOT NULL COMMENT '开启状态',
  `code` varchar(63) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci NOT NULL COMMENT '模板编码',
  `name` varchar(63) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci NOT NULL COMMENT '模板名称',
  `content` varchar(255) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci NOT NULL COMMENT '模板内容',
  `params` varchar(255) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci NOT NULL COMMENT '参数数组',
  `remark` varchar(255) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci DEFAULT NULL COMMENT '备注',
  `api_template_id` varchar(63) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci NOT NULL COMMENT '短信 API 的模板编号',
  `channel_id` bigint NOT NULL COMMENT '短信渠道编号',
  `channel_code` varchar(63) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci NOT NULL COMMENT '短信渠道编码',
  `creator` varchar(64) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci DEFAULT '' COMMENT '创建者',
  `create_time` datetime NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '创建时间',
  `updater` varchar(64) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci DEFAULT '' COMMENT '更新者',
  `update_time` datetime NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP COMMENT '更新时间',
  `deleted` bit(1) NOT NULL DEFAULT b'0' COMMENT '是否删除',
  `tenant_id` bigint NOT NULL DEFAULT '0' COMMENT '租户编号',
  PRIMARY KEY (`id`) USING BTREE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci ROW_FORMAT=DYNAMIC COMMENT='短信模板';
/*!40101 SET character_set_client = @saved_cs_client */;
DROP TABLE IF EXISTS `tenant_social_client`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!50503 SET character_set_client = utf8mb4 */;
CREATE TABLE `tenant_social_client` (
  `id` bigint NOT NULL AUTO_INCREMENT COMMENT '编号',
  `name` varchar(255) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci NOT NULL COMMENT '应用名',
  `social_type` tinyint NOT NULL COMMENT '社交平台的类型',
  `user_type` tinyint NOT NULL COMMENT '用户类型',
  `client_id` varchar(255) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci NOT NULL COMMENT '客户端编号',
  `client_secret` varchar(255) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci NOT NULL COMMENT '客户端密钥',
  `agent_id` varchar(255) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci DEFAULT NULL COMMENT '代理编号',
  `status` tinyint NOT NULL COMMENT '状态',
  `creator` varchar(64) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci DEFAULT '' COMMENT '创建者',
  `create_time` datetime NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '创建时间',
  `updater` varchar(64) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci DEFAULT '' COMMENT '更新者',
  `update_time` datetime NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP COMMENT '更新时间',
  `deleted` bit(1) NOT NULL DEFAULT b'0' COMMENT '是否删除',
  `tenant_id` bigint NOT NULL DEFAULT '0' COMMENT '租户编号',
  PRIMARY KEY (`id`) USING BTREE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci ROW_FORMAT=DYNAMIC COMMENT='社交客户端表';
/*!40101 SET character_set_client = @saved_cs_client */;
DROP TABLE IF EXISTS `tenant_social_user`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!50503 SET character_set_client = utf8mb4 */;
CREATE TABLE `tenant_social_user` (
  `id` bigint unsigned NOT NULL AUTO_INCREMENT COMMENT '主键(自增策略)',
  `type` tinyint NOT NULL COMMENT '社交平台的类型',
  `openid` varchar(32) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci NOT NULL COMMENT '社交 openid',
  `token` varchar(256) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci DEFAULT NULL COMMENT '社交 token',
  `raw_token_info` varchar(1024) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci NOT NULL COMMENT '原始 Token 数据，一般是 JSON 格式',
  `nickname` varchar(32) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci NOT NULL COMMENT '用户昵称',
  `avatar` varchar(255) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci DEFAULT NULL COMMENT '用户头像',
  `raw_user_info` varchar(1024) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci NOT NULL COMMENT '原始用户数据，一般是 JSON 格式',
  `code` varchar(256) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci NOT NULL COMMENT '最后一次的认证 code',
  `state` varchar(256) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci DEFAULT NULL COMMENT '最后一次的认证 state',
  `creator` varchar(64) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci DEFAULT '' COMMENT '创建者',
  `create_time` datetime NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '创建时间',
  `updater` varchar(64) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci DEFAULT '' COMMENT '更新者',
  `update_time` datetime NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP COMMENT '更新时间',
  `deleted` bit(1) NOT NULL DEFAULT b'0' COMMENT '是否删除',
  `tenant_id` bigint NOT NULL DEFAULT '0' COMMENT '租户编号',
  PRIMARY KEY (`id`) USING BTREE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci ROW_FORMAT=DYNAMIC COMMENT='社交用户表';
/*!40101 SET character_set_client = @saved_cs_client */;
DROP TABLE IF EXISTS `tenant_social_user_bind`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!50503 SET character_set_client = utf8mb4 */;
CREATE TABLE `tenant_social_user_bind` (
  `id` bigint unsigned NOT NULL AUTO_INCREMENT COMMENT '主键(自增策略)',
  `saas_user_id` bigint NOT NULL COMMENT '所属SaaS用户表编号',
  `user_type` tinyint NOT NULL COMMENT '用户类型',
  `social_type` tinyint NOT NULL COMMENT '社交平台的类型',
  `social_user_id` bigint NOT NULL COMMENT '社交用户的编号',
  `creator` varchar(64) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci DEFAULT '' COMMENT '创建者',
  `create_time` datetime NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '创建时间',
  `updater` varchar(64) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci DEFAULT '' COMMENT '更新者',
  `update_time` datetime NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP COMMENT '更新时间',
  `deleted` bit(1) NOT NULL DEFAULT b'0' COMMENT '是否删除',
  `tenant_id` bigint NOT NULL DEFAULT '0' COMMENT '租户编号',
  PRIMARY KEY (`id`) USING BTREE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci ROW_FORMAT=DYNAMIC COMMENT='社交绑定表';
/*!40101 SET character_set_client = @saved_cs_client */;
/*!40103 SET TIME_ZONE=@OLD_TIME_ZONE */;

/*!40101 SET SQL_MODE=@OLD_SQL_MODE */;
/*!40014 SET FOREIGN_KEY_CHECKS=@OLD_FOREIGN_KEY_CHECKS */;
/*!40014 SET UNIQUE_CHECKS=@OLD_UNIQUE_CHECKS */;
/*!40101 SET CHARACTER_SET_CLIENT=@OLD_CHARACTER_SET_CLIENT */;
/*!40101 SET CHARACTER_SET_RESULTS=@OLD_CHARACTER_SET_RESULTS */;
/*!40101 SET COLLATION_CONNECTION=@OLD_COLLATION_CONNECTION */;
/*!40111 SET SQL_NOTES=@OLD_SQL_NOTES */;


-- =========================================================
-- Essential Seed Data (Platform, Tenant, Menus, Dicts, Templates, Jobs)
-- =========================================================

/*!40101 SET @OLD_CHARACTER_SET_CLIENT=@@CHARACTER_SET_CLIENT */;
/*!40101 SET @OLD_CHARACTER_SET_RESULTS=@@CHARACTER_SET_RESULTS */;
/*!40101 SET @OLD_COLLATION_CONNECTION=@@COLLATION_CONNECTION */;
/*!50503 SET NAMES utf8mb4 */;
/*!40103 SET @OLD_TIME_ZONE=@@TIME_ZONE */;
/*!40103 SET TIME_ZONE='+00:00' */;
/*!40014 SET @OLD_UNIQUE_CHECKS=@@UNIQUE_CHECKS, UNIQUE_CHECKS=0 */;
/*!40014 SET @OLD_FOREIGN_KEY_CHECKS=@@FOREIGN_KEY_CHECKS, FOREIGN_KEY_CHECKS=0 */;
/*!40101 SET @OLD_SQL_MODE=@@SQL_MODE, SQL_MODE='NO_AUTO_VALUE_ON_ZERO' */;
/*!40111 SET @OLD_SQL_NOTES=@@SQL_NOTES, SQL_NOTES=0 */;

LOCK TABLES `platform_dept` WRITE;
/*!40000 ALTER TABLE `platform_dept` DISABLE KEYS */;
/*!40000 ALTER TABLE `platform_dept` ENABLE KEYS */;
UNLOCK TABLES;

LOCK TABLES `platform_post` WRITE;
/*!40000 ALTER TABLE `platform_post` DISABLE KEYS */;
INSERT INTO `platform_post` (`id`, `code`, `name`, `sort`, `status`, `remark`, `creator`, `create_time`, `updater`, `update_time`, `deleted`) VALUES (1,'ceo','董事长',1,0,'','admin','2021-01-06 17:03:48','1','2023-02-11 15:19:04',0x00),(2,'se','项目经理',2,0,'','admin','2021-01-05 17:03:48','1','2023-11-15 09:18:20',0x00),(4,'user','普通员工',4,0,'111','admin','2021-01-05 17:03:48','1','2023-11-15 09:18:18',0x00);
/*!40000 ALTER TABLE `platform_post` ENABLE KEYS */;
UNLOCK TABLES;

LOCK TABLES `platform_role` WRITE;
/*!40000 ALTER TABLE `platform_role` DISABLE KEYS */;
INSERT INTO `platform_role` (`id`, `name`, `code`, `sort`, `data_scope`, `data_scope_dept_ids`, `status`, `type`, `remark`, `creator`, `create_time`, `updater`, `update_time`, `deleted`) VALUES (1,'超级管理员','super_admin',1,1,'',0,1,'超级管理员','admin','2021-01-05 17:03:48','','2022-02-22 05:08:21',0x00);
/*!40000 ALTER TABLE `platform_role` ENABLE KEYS */;
UNLOCK TABLES;

LOCK TABLES `platform_role_menu` WRITE;
/*!40000 ALTER TABLE `platform_role_menu` DISABLE KEYS */;
INSERT INTO `platform_role_menu` (`id`, `role_id`, `menu_id`, `creator`, `create_time`, `updater`, `update_time`, `deleted`) VALUES (1489,1,1,'1','2022-02-23 20:03:57','1','2022-02-23 20:03:57',0x00),(1490,1,2,'1','2022-02-23 20:03:57','1','2022-02-23 20:03:57',0x00),(1494,1,1077,'1','2022-02-23 20:03:57','1','2022-02-23 20:03:57',0x00),(1495,1,1078,'1','2022-02-23 20:03:57','1','2022-02-23 20:03:57',0x00),(1496,1,1083,'1','2022-02-23 20:03:57','1','2022-02-23 20:03:57',0x00),(1497,1,1084,'1','2022-02-23 20:03:57','1','2022-02-23 20:03:57',0x00),(1498,1,1090,'1','2022-02-23 20:03:57','1','2022-02-23 20:03:57',0x00),(1499,1,1093,'1','2022-02-23 20:03:57','1','2024-01-13 18:16:38',0x01),(1500,1,1094,'1','2022-02-23 20:03:57','1','2024-01-13 18:05:30',0x01),(1501,1,1100,'1','2022-02-23 20:03:57','1','2024-01-13 18:16:17',0x01),(1502,1,1107,'1','2022-02-23 20:03:57','1','2024-01-13 18:16:34',0x01),(1503,1,1110,'1','2022-02-23 20:03:57','1','2022-02-23 20:03:57',0x00),(1505,1,1117,'1','2022-02-23 20:03:57','1','2024-01-13 18:47:30',0x01),(1506,1,100,'1','2022-02-23 20:03:57','1','2022-02-23 20:03:57',0x00),(1507,1,101,'1','2022-02-23 20:03:57','1','2022-02-23 20:03:57',0x00),(1508,1,102,'1','2022-02-23 20:03:57','1','2022-02-23 20:03:57',0x00),(1509,1,1126,'1','2022-02-23 20:03:57','1','2024-01-13 18:47:24',0x01),(1510,1,103,'1','2022-02-23 20:03:57','1','2022-02-23 20:03:57',0x00),(1511,1,104,'1','2022-02-23 20:03:57','1','2022-02-23 20:03:57',0x00),(1512,1,105,'1','2022-02-23 20:03:57','1','2022-02-23 20:03:57',0x00),(1513,1,106,'1','2022-02-23 20:03:57','1','2022-02-23 20:03:57',0x00),(1514,1,107,'1','2022-02-23 20:03:57','1','2022-02-23 20:03:57',0x00),(1515,1,108,'1','2022-02-23 20:03:57','1','2022-02-23 20:03:57',0x00),(1516,1,109,'1','2022-02-23 20:03:57','1','2022-02-23 20:03:57',0x00),(1517,1,110,'1','2022-02-23 20:03:57','1','2022-02-23 20:03:57',0x00),(1518,1,111,'1','2022-02-23 20:03:57','1','2022-02-23 20:03:57',0x00),(1519,1,112,'1','2022-02-23 20:03:57','1','2022-02-23 20:03:57',0x00),(1520,1,113,'1','2022-02-23 20:03:57','1','2022-02-23 20:03:57',0x00),(1522,1,1138,'1','2022-02-23 20:03:57','1','2022-02-23 20:03:57',0x00),(1525,1,1224,'1','2022-02-23 20:03:57','1','2022-02-23 20:03:57',0x00),(1526,1,1225,'1','2022-02-23 20:03:57','1','2022-02-23 20:03:57',0x00),(1527,1,500,'1','2022-02-23 20:03:57','1','2022-02-23 20:03:57',0x00),(1528,1,501,'1','2022-02-23 20:03:57','1','2022-02-23 20:03:57',0x00);
/*!40000 ALTER TABLE `platform_role_menu` ENABLE KEYS */;
UNLOCK TABLES;

LOCK TABLES `platform_user_post` WRITE;
/*!40000 ALTER TABLE `platform_user_post` DISABLE KEYS */;
/*!40000 ALTER TABLE `platform_user_post` ENABLE KEYS */;
UNLOCK TABLES;

LOCK TABLES `platform_user_role` WRITE;
/*!40000 ALTER TABLE `platform_user_role` DISABLE KEYS */;
INSERT INTO `platform_user_role` (`id`, `user_id`, `role_id`, `creator`, `create_time`, `updater`, `update_time`, `deleted`) VALUES (1,1,1,'','2022-01-11 13:19:45','','2022-05-12 12:35:17',0x00);
/*!40000 ALTER TABLE `platform_user_role` ENABLE KEYS */;
UNLOCK TABLES;

LOCK TABLES `platform_menu` WRITE;
/*!40000 ALTER TABLE `platform_menu` DISABLE KEYS */;
INSERT INTO `platform_menu` (`id`, `name`, `permission`, `type`, `sort`, `parent_id`, `path`, `icon`, `component`, `component_name`, `status`, `visible`, `keep_alive`, `always_show`, `creator`, `create_time`, `updater`, `update_time`, `deleted`) VALUES (1,'系统管理','',1,10,0,'/system','system',NULL,NULL,0,0x01,0x01,0x01,'admin','2021-01-05 17:03:48','1','2022-04-20 17:03:10',0x00),(2,'基础设施','',1,20,0,'/infra','monitor',NULL,NULL,0,0x01,0x01,0x01,'admin','2021-01-05 17:03:48','1','2022-04-20 17:03:10',0x00),(5,'OA 示例','',1,40,1185,'oa','people',NULL,NULL,0,0x01,0x01,0x01,'admin','2021-09-20 16:26:19','1','2024-01-13 20:44:14',0x01),(100,'用户管理','system:user:list',2,1,1,'user','user','system/user/index','SystemUser',0,0x01,0x01,0x01,'admin','2021-01-05 17:03:48','1','2023-04-08 08:31:59',0x00),(101,'角色管理','',2,2,1,'role','peoples','system/role/index','SystemRole',0,0x01,0x01,0x01,'admin','2021-01-05 17:03:48','1','2023-04-08 08:33:59',0x00),(102,'菜单管理','',2,3,1,'menu','tree-table','system/menu/index','SystemMenu',0,0x01,0x01,0x01,'admin','2021-01-05 17:03:48','1','2023-04-08 08:34:32',0x00),(103,'部门管理','',2,4,1,'dept','tree','system/dept/index','SystemDept',0,0x01,0x01,0x01,'admin','2021-01-05 17:03:48','1','2023-04-08 08:35:32',0x00),(104,'岗位管理','',2,5,1,'post','post','system/post/index','SystemPost',0,0x01,0x01,0x01,'admin','2021-01-05 17:03:48','1','2023-04-08 08:36:21',0x00),(105,'字典管理','',2,6,1,'dict','dict','system/dict/index','SystemDictType',0,0x01,0x01,0x01,'admin','2021-01-05 17:03:48','1','2023-04-08 08:36:45',0x00),(106,'配置管理','',2,6,2,'config','edit','infra/config/index','InfraConfig',0,0x01,0x01,0x01,'admin','2021-01-05 17:03:48','1','2023-04-08 10:31:17',0x00),(107,'通知公告','',2,8,1,'notice','message','system/notice/index','SystemNotice',0,0x01,0x01,0x01,'admin','2021-01-05 17:03:48','1','2023-04-08 08:45:06',0x00),(108,'审计日志','',1,9,1,'log','log','',NULL,0,0x01,0x01,0x01,'admin','2021-01-05 17:03:48','1','2022-04-20 17:03:10',0x00),(109,'令牌管理','',2,2,1261,'token','online','system/oauth2/token/index','SystemTokenClient',0,0x01,0x01,0x01,'admin','2021-01-05 17:03:48','1','2023-04-08 08:47:41',0x00),(110,'定时任务','',2,12,2,'job','job','infra/job/index','InfraJob',0,0x01,0x01,0x01,'admin','2021-01-05 17:03:48','1','2023-04-08 10:36:49',0x00),(111,'MySQL 监控','',2,9,2,'druid','druid','infra/druid/index','InfraDruid',0,0x01,0x01,0x01,'admin','2021-01-05 17:03:48','1','2023-04-08 09:09:30',0x00),(112,'Java 监控','',2,11,2,'admin-server','server','infra/server/index','InfraAdminServer',0,0x01,0x01,0x01,'admin','2021-01-05 17:03:48','1','2023-04-08 10:34:08',0x00),(113,'Redis 监控','',2,10,2,'redis','redis','infra/redis/index','InfraRedis',0,0x01,0x01,0x01,'admin','2021-01-05 17:03:48','1','2023-04-08 10:33:30',0x00),(114,'表单构建','infra:build:list',2,2,2,'build','build','infra/build/index','InfraBuild',0,0x01,0x01,0x01,'admin','2021-01-05 17:03:48','1','2023-04-08 09:06:12',0x00),(115,'代码生成','infra:codegen:query',2,1,2,'codegen','code','infra/codegen/index','InfraCodegen',0,0x01,0x01,0x01,'admin','2021-01-05 17:03:48','1','2023-04-08 09:02:24',0x00),(116,'系统接口','infra:swagger:list',2,3,2,'swagger','swagger','infra/swagger/index','InfraSwagger',0,0x01,0x01,0x01,'admin','2021-01-05 17:03:48','1','2023-04-08 09:11:28',0x00),(500,'操作日志','',2,1,108,'operate-log','form','system/operatelog/index','SystemOperateLog',0,0x01,0x01,0x01,'admin','2021-01-05 17:03:48','1','2023-04-08 08:47:00',0x00),(501,'登录日志','',2,2,108,'login-log','logininfor','system/loginlog/index','SystemLoginLog',0,0x01,0x01,0x01,'admin','2021-01-05 17:03:48','1','2023-04-08 08:46:18',0x00),(1001,'用户查询','system:user:query',3,1,100,'','#','',NULL,0,0x01,0x01,0x01,'admin','2021-01-05 17:03:48','','2022-04-20 17:03:10',0x00),(1002,'用户新增','system:user:create',3,2,100,'','','',NULL,0,0x01,0x01,0x01,'admin','2021-01-05 17:03:48','1','2022-04-20 17:03:10',0x00),(1003,'用户修改','system:user:update',3,3,100,'','','',NULL,0,0x01,0x01,0x01,'admin','2021-01-05 17:03:48','1','2022-04-20 17:03:10',0x00),(1004,'用户删除','system:user:delete',3,4,100,'','','',NULL,0,0x01,0x01,0x01,'admin','2021-01-05 17:03:48','1','2022-04-20 17:03:10',0x00),(1005,'用户导出','system:user:export',3,5,100,'','#','',NULL,0,0x01,0x01,0x01,'admin','2021-01-05 17:03:48','','2022-04-20 17:03:10',0x00),(1006,'用户导入','system:user:import',3,6,100,'','#','',NULL,0,0x01,0x01,0x01,'admin','2021-01-05 17:03:48','','2022-04-20 17:03:10',0x00),(1007,'重置密码','system:user:update-password',3,7,100,'','','',NULL,0,0x01,0x01,0x01,'admin','2021-01-05 17:03:48','1','2022-04-20 17:03:10',0x00),(1008,'角色查询','system:role:query',3,1,101,'','#','',NULL,0,0x01,0x01,0x01,'admin','2021-01-05 17:03:48','','2022-04-20 17:03:10',0x00),(1009,'角色新增','system:role:create',3,2,101,'','','',NULL,0,0x01,0x01,0x01,'admin','2021-01-05 17:03:48','1','2022-04-20 17:03:10',0x00),(1010,'角色修改','system:role:update',3,3,101,'','','',NULL,0,0x01,0x01,0x01,'admin','2021-01-05 17:03:48','1','2022-04-20 17:03:10',0x00),(1011,'角色删除','system:role:delete',3,4,101,'','','',NULL,0,0x01,0x01,0x01,'admin','2021-01-05 17:03:48','1','2022-04-20 17:03:10',0x00),(1012,'角色导出','system:role:export',3,5,101,'','#','',NULL,0,0x01,0x01,0x01,'admin','2021-01-05 17:03:48','','2022-04-20 17:03:10',0x00),(1013,'菜单查询','system:menu:query',3,1,102,'','#','',NULL,0,0x01,0x01,0x01,'admin','2021-01-05 17:03:48','','2022-04-20 17:03:10',0x00),(1014,'菜单新增','system:menu:create',3,2,102,'','#','',NULL,0,0x01,0x01,0x01,'admin','2021-01-05 17:03:48','','2022-04-20 17:03:10',0x00),(1015,'菜单修改','system:menu:update',3,3,102,'','#','',NULL,0,0x01,0x01,0x01,'admin','2021-01-05 17:03:48','','2022-04-20 17:03:10',0x00),(1016,'菜单删除','system:menu:delete',3,4,102,'','#','',NULL,0,0x01,0x01,0x01,'admin','2021-01-05 17:03:48','','2022-04-20 17:03:10',0x00),(1017,'部门查询','system:dept:query',3,1,103,'','#','',NULL,0,0x01,0x01,0x01,'admin','2021-01-05 17:03:48','','2022-04-20 17:03:10',0x00),(1018,'部门新增','system:dept:create',3,2,103,'','','',NULL,0,0x01,0x01,0x01,'admin','2021-01-05 17:03:48','1','2022-04-20 17:03:10',0x00),(1019,'部门修改','system:dept:update',3,3,103,'','','',NULL,0,0x01,0x01,0x01,'admin','2021-01-05 17:03:48','1','2022-04-20 17:03:10',0x00),(1020,'部门删除','system:dept:delete',3,4,103,'','','',NULL,0,0x01,0x01,0x01,'admin','2021-01-05 17:03:48','1','2022-04-20 17:03:10',0x00),(1021,'岗位查询','system:post:query',3,1,104,'','#','',NULL,0,0x01,0x01,0x01,'admin','2021-01-05 17:03:48','','2022-04-20 17:03:10',0x00),(1022,'岗位新增','system:post:create',3,2,104,'','','',NULL,0,0x01,0x01,0x01,'admin','2021-01-05 17:03:48','1','2022-04-20 17:03:10',0x00),(1023,'岗位修改','system:post:update',3,3,104,'','','',NULL,0,0x01,0x01,0x01,'admin','2021-01-05 17:03:48','1','2022-04-20 17:03:10',0x00),(1024,'岗位删除','system:post:delete',3,4,104,'','','',NULL,0,0x01,0x01,0x01,'admin','2021-01-05 17:03:48','1','2022-04-20 17:03:10',0x00),(1025,'岗位导出','system:post:export',3,5,104,'','#','',NULL,0,0x01,0x01,0x01,'admin','2021-01-05 17:03:48','','2022-04-20 17:03:10',0x00),(1026,'字典查询','system:dict:query',3,1,105,'#','#','',NULL,0,0x01,0x01,0x01,'admin','2021-01-05 17:03:48','','2022-04-20 17:03:10',0x00),(1027,'字典新增','system:dict:create',3,2,105,'','','',NULL,0,0x01,0x01,0x01,'admin','2021-01-05 17:03:48','1','2022-04-20 17:03:10',0x00),(1028,'字典修改','system:dict:update',3,3,105,'','','',NULL,0,0x01,0x01,0x01,'admin','2021-01-05 17:03:48','1','2022-04-20 17:03:10',0x00),(1029,'字典删除','system:dict:delete',3,4,105,'','','',NULL,0,0x01,0x01,0x01,'admin','2021-01-05 17:03:48','1','2022-04-20 17:03:10',0x00),(1030,'字典导出','system:dict:export',3,5,105,'#','#','',NULL,0,0x01,0x01,0x01,'admin','2021-01-05 17:03:48','','2022-04-20 17:03:10',0x00),(1031,'配置查询','infra:config:query',3,1,106,'','','',NULL,0,0x01,0x01,0x01,'admin','2021-01-05 17:03:48','','2022-04-20 17:03:10',0x00),(1032,'配置新增','infra:config:create',3,2,106,'','','',NULL,0,0x01,0x01,0x01,'admin','2021-01-05 17:03:48','1','2022-04-20 17:03:10',0x00),(1033,'配置修改','infra:config:update',3,3,106,'','','',NULL,0,0x01,0x01,0x01,'admin','2021-01-05 17:03:48','1','2022-04-20 17:03:10',0x00),(1034,'配置删除','infra:config:delete',3,4,106,'','','',NULL,0,0x01,0x01,0x01,'admin','2021-01-05 17:03:48','1','2022-04-20 17:03:10',0x00),(1035,'配置导出','infra:config:export',3,5,106,'','','',NULL,0,0x01,0x01,0x01,'admin','2021-01-05 17:03:48','','2022-04-20 17:03:10',0x00),(1036,'公告查询','system:notice:query',3,1,107,'#','#','',NULL,0,0x01,0x01,0x01,'admin','2021-01-05 17:03:48','','2022-04-20 17:03:10',0x00),(1037,'公告新增','system:notice:create',3,2,107,'','','',NULL,0,0x01,0x01,0x01,'admin','2021-01-05 17:03:48','1','2022-04-20 17:03:10',0x00),(1038,'公告修改','system:notice:update',3,3,107,'','','',NULL,0,0x01,0x01,0x01,'admin','2021-01-05 17:03:48','1','2022-04-20 17:03:10',0x00),(1039,'公告删除','system:notice:delete',3,4,107,'','','',NULL,0,0x01,0x01,0x01,'admin','2021-01-05 17:03:48','1','2022-04-20 17:03:10',0x00),(1040,'操作查询','system:operate-log:query',3,1,500,'','','',NULL,0,0x01,0x01,0x01,'admin','2021-01-05 17:03:48','','2022-04-20 17:03:10',0x00),(1042,'日志导出','system:operate-log:export',3,2,500,'','','',NULL,0,0x01,0x01,0x01,'admin','2021-01-05 17:03:48','','2022-04-20 17:03:10',0x00),(1043,'登录查询','system:login-log:query',3,1,501,'#','#','',NULL,0,0x01,0x01,0x01,'admin','2021-01-05 17:03:48','','2022-04-20 17:03:10',0x00),(1045,'日志导出','system:login-log:export',3,3,501,'#','#','',NULL,0,0x01,0x01,0x01,'admin','2021-01-05 17:03:48','','2022-04-20 17:03:10',0x00),(1046,'令牌列表','system:oauth2-token:page',3,1,109,'','','',NULL,0,0x01,0x01,0x01,'admin','2021-01-05 17:03:48','1','2022-05-09 23:54:42',0x00),(1048,'令牌删除','system:oauth2-token:delete',3,2,109,'','','',NULL,0,0x01,0x01,0x01,'admin','2021-01-05 17:03:48','1','2022-05-09 23:54:53',0x00),(1050,'任务新增','infra:job:create',3,2,110,'','','',NULL,0,0x01,0x01,0x01,'admin','2021-01-05 17:03:48','','2022-04-20 17:03:10',0x00),(1051,'任务修改','infra:job:update',3,3,110,'','','',NULL,0,0x01,0x01,0x01,'admin','2021-01-05 17:03:48','','2022-04-20 17:03:10',0x00),(1052,'任务删除','infra:job:delete',3,4,110,'','','',NULL,0,0x01,0x01,0x01,'admin','2021-01-05 17:03:48','','2022-04-20 17:03:10',0x00),(1053,'状态修改','infra:job:update',3,5,110,'','','',NULL,0,0x01,0x01,0x01,'admin','2021-01-05 17:03:48','','2022-04-20 17:03:10',0x00),(1054,'任务导出','infra:job:export',3,7,110,'','','',NULL,0,0x01,0x01,0x01,'admin','2021-01-05 17:03:48','','2022-04-20 17:03:10',0x00),(1056,'生成修改','infra:codegen:update',3,2,115,'','','',NULL,0,0x01,0x01,0x01,'admin','2021-01-05 17:03:48','1','2022-04-20 17:03:10',0x00),(1057,'生成删除','infra:codegen:delete',3,3,115,'','','',NULL,0,0x01,0x01,0x01,'admin','2021-01-05 17:03:48','1','2022-04-20 17:03:10',0x00),(1058,'导入代码','infra:codegen:create',3,2,115,'','','',NULL,0,0x01,0x01,0x01,'admin','2021-01-05 17:03:48','1','2022-04-20 17:03:10',0x00),(1059,'预览代码','infra:codegen:preview',3,4,115,'','','',NULL,0,0x01,0x01,0x01,'admin','2021-01-05 17:03:48','1','2022-04-20 17:03:10',0x00),(1060,'生成代码','infra:codegen:download',3,5,115,'','','',NULL,0,0x01,0x01,0x01,'admin','2021-01-05 17:03:48','1','2022-04-20 17:03:10',0x00),(1063,'设置角色菜单权限','system:permission:assign-role-menu',3,6,101,'','','',NULL,0,0x01,0x01,0x01,'','2021-01-06 17:53:44','','2022-04-20 17:03:10',0x00),(1064,'设置角色数据权限','system:permission:assign-role-data-scope',3,7,101,'','','',NULL,0,0x01,0x01,0x01,'','2021-01-06 17:56:31','','2022-04-20 17:03:10',0x00),(1065,'设置用户角色','system:permission:assign-user-role',3,8,101,'','','',NULL,0,0x01,0x01,0x01,'','2021-01-07 10:23:28','','2022-04-20 17:03:10',0x00),(1066,'获得 Redis 监控信息','infra:redis:get-monitor-info',3,1,113,'','','',NULL,0,0x01,0x01,0x01,'','2021-01-26 01:02:31','','2022-04-20 17:03:10',0x00),(1067,'获得 Redis Key 列表','infra:redis:get-key-list',3,2,113,'','','',NULL,0,0x01,0x01,0x01,'','2021-01-26 01:02:52','','2022-04-20 17:03:10',0x00),(1070,'代码生成案例','',1,1,2,'demo','ep:aim','infra/testDemo/index',NULL,0,0x01,0x01,0x01,'','2021-02-06 12:42:49','1','2023-11-15 23:45:53',0x00),(1075,'任务触发','infra:job:trigger',3,8,110,'','','',NULL,0,0x01,0x01,0x01,'','2021-02-07 13:03:10','','2022-04-20 17:03:10',0x00),(1076,'数据库文档','',2,4,2,'db-doc','table','infra/dbDoc/index','InfraDBDoc',0,0x01,0x01,0x01,'','2021-02-08 01:41:47','1','2023-04-08 09:13:38',0x00),(1077,'监控平台','',2,13,2,'skywalking','eye-open','infra/skywalking/index','InfraSkyWalking',0,0x01,0x01,0x01,'','2021-02-08 20:41:31','1','2023-04-08 10:39:06',0x00),(1078,'访问日志','',2,1,1083,'api-access-log','log','infra/apiAccessLog/index','InfraApiAccessLog',0,0x01,0x01,0x01,'','2021-02-26 01:32:59','1','2023-04-08 10:31:34',0x00),(1082,'日志导出','infra:api-access-log:export',3,2,1078,'','','',NULL,0,0x01,0x01,0x01,'','2021-02-26 01:32:59','1','2022-04-20 17:03:10',0x00),(1083,'API 日志','',2,8,2,'log','log',NULL,NULL,0,0x01,0x01,0x01,'','2021-02-26 02:18:24','1','2022-04-20 17:03:10',0x00),(1084,'错误日志','infra:api-error-log:query',2,2,1083,'api-error-log','log','infra/apiErrorLog/index','InfraApiErrorLog',0,0x01,0x01,0x01,'','2021-02-26 07:53:20','1','2023-04-08 10:32:25',0x00),(1085,'日志处理','infra:api-error-log:update-status',3,2,1084,'','','',NULL,0,0x01,0x01,0x01,'','2021-02-26 07:53:20','1','2022-04-20 17:03:10',0x00),(1086,'日志导出','infra:api-error-log:export',3,3,1084,'','','',NULL,0,0x01,0x01,0x01,'','2021-02-26 07:53:20','1','2022-04-20 17:03:10',0x00),(1087,'任务查询','infra:job:query',3,1,110,'','','',NULL,0,0x01,0x01,0x01,'1','2021-03-10 01:26:19','1','2022-04-20 17:03:10',0x00),(1088,'日志查询','infra:api-access-log:query',3,1,1078,'','','',NULL,0,0x01,0x01,0x01,'1','2021-03-10 01:28:04','1','2022-04-20 17:03:10',0x00),(1089,'日志查询','infra:api-error-log:query',3,1,1084,'','','',NULL,0,0x01,0x01,0x01,'1','2021-03-10 01:29:09','1','2022-04-20 17:03:10',0x00),(1090,'文件列表','',2,5,1243,'file','upload','infra/file/index','InfraFile',0,0x01,0x01,0x01,'','2021-03-12 20:16:20','1','2023-04-08 09:21:31',0x00),(1091,'文件查询','infra:file:query',3,1,1090,'','','',NULL,0,0x01,0x01,0x01,'','2021-03-12 20:16:20','','2022-04-20 17:03:10',0x00),(1092,'文件删除','infra:file:delete',3,4,1090,'','','',NULL,0,0x01,0x01,0x01,'','2021-03-12 20:16:20','','2022-04-20 17:03:10',0x00),(1093,'短信管理','',1,11,1,'sms','validCode',NULL,NULL,0,0x01,0x01,0x01,'1','2021-04-05 01:10:16','1','2024-04-02 22:03:34',0x00),(1094,'短信渠道','',2,0,1093,'sms-channel','phone','system/sms/channel/index','SystemSmsChannel',0,0x01,0x01,0x01,'','2021-04-01 11:07:15','1','2024-04-02 22:03:34',0x00),(1095,'短信渠道查询','system:sms-channel:query',3,1,1094,'','','',NULL,0,0x01,0x01,0x01,'','2021-04-01 11:07:15','','2024-04-02 22:03:34',0x00),(1096,'短信渠道创建','system:sms-channel:create',3,2,1094,'','','',NULL,0,0x01,0x01,0x01,'','2021-04-01 11:07:15','','2024-04-02 22:03:34',0x00),(1097,'短信渠道更新','system:sms-channel:update',3,3,1094,'','','',NULL,0,0x01,0x01,0x01,'','2021-04-01 11:07:15','','2024-04-02 22:03:34',0x00),(1098,'短信渠道删除','system:sms-channel:delete',3,4,1094,'','','',NULL,0,0x01,0x01,0x01,'','2021-04-01 11:07:15','','2024-04-02 22:03:34',0x00),(1100,'短信模板','',2,1,1093,'sms-template','phone','system/sms/template/index','SystemSmsTemplate',0,0x01,0x01,0x01,'','2021-04-01 17:35:17','1','2024-04-02 22:03:34',0x00),(1101,'短信模板查询','system:sms-template:query',3,1,1100,'','','',NULL,0,0x01,0x01,0x01,'','2021-04-01 17:35:17','','2024-04-02 22:03:34',0x00),(1102,'短信模板创建','system:sms-template:create',3,2,1100,'','','',NULL,0,0x01,0x01,0x01,'','2021-04-01 17:35:17','','2024-04-02 22:03:34',0x00),(1103,'短信模板更新','system:sms-template:update',3,3,1100,'','','',NULL,0,0x01,0x01,0x01,'','2021-04-01 17:35:17','','2024-04-02 22:03:34',0x00),(1104,'短信模板删除','system:sms-template:delete',3,4,1100,'','','',NULL,0,0x01,0x01,0x01,'','2021-04-01 17:35:17','','2024-04-02 22:03:34',0x00),(1105,'短信模板导出','system:sms-template:export',3,5,1100,'','','',NULL,0,0x01,0x01,0x01,'','2021-04-01 17:35:17','','2024-04-02 22:03:34',0x00),(1106,'发送测试短信','system:sms-template:send-sms',3,6,1100,'','','',NULL,0,0x01,0x01,0x01,'1','2021-04-11 00:26:40','1','2024-04-02 22:03:34',0x00),(1107,'短信日志','',2,2,1093,'sms-log','phone','system/sms/log/index','SystemSmsLog',0,0x01,0x01,0x01,'','2021-04-11 08:37:05','1','2024-04-02 22:03:34',0x00),(1108,'短信日志查询','system:sms-log:query',3,1,1107,'','','',NULL,0,0x01,0x01,0x01,'','2021-04-11 08:37:05','','2024-04-02 22:03:34',0x00),(1109,'短信日志导出','system:sms-log:export',3,5,1107,'','','',NULL,0,0x01,0x01,0x01,'','2021-04-11 08:37:05','','2024-04-02 22:03:34',0x00),(1110,'错误码管理','',2,12,1,'error-code','code','system/errorCode/index','SystemErrorCode',0,0x01,0x01,0x01,'','2021-04-13 21:46:42','1','2023-04-08 09:01:15',0x00),(1111,'错误码查询','system:error-code:query',3,1,1110,'','','',NULL,0,0x01,0x01,0x01,'','2021-04-13 21:46:42','','2022-04-20 17:03:10',0x00),(1112,'错误码创建','system:error-code:create',3,2,1110,'','','',NULL,0,0x01,0x01,0x01,'','2021-04-13 21:46:42','','2022-04-20 17:03:10',0x00),(1113,'错误码更新','system:error-code:update',3,3,1110,'','','',NULL,0,0x01,0x01,0x01,'','2021-04-13 21:46:42','','2022-04-20 17:03:10',0x00),(1114,'错误码删除','system:error-code:delete',3,4,1110,'','','',NULL,0,0x01,0x01,0x01,'','2021-04-13 21:46:42','','2022-04-20 17:03:10',0x00),(1115,'错误码导出','system:error-code:export',3,5,1110,'','','',NULL,0,0x01,0x01,0x01,'','2021-04-13 21:46:42','','2022-04-20 17:03:10',0x00),(1117,'支付管理','',1,30,0,'/pay','money',NULL,NULL,0,0x01,0x01,0x01,'1','2021-12-25 16:43:41','1','2024-01-13 18:47:30',0x01),(1118,'请假查询','',2,0,5,'leave','user','bpm/oa/leave/index','BpmOALeave',0,0x01,0x01,0x01,'','2021-09-20 08:51:03','1','2024-01-13 20:44:10',0x01),(1119,'请假申请查询','bpm:oa-leave:query',3,1,1118,'','','',NULL,0,0x01,0x01,0x01,'','2021-09-20 08:51:03','1','2024-01-13 20:43:28',0x01),(1120,'请假申请创建','bpm:oa-leave:create',3,2,1118,'','','',NULL,0,0x01,0x01,0x01,'','2021-09-20 08:51:03','1','2024-01-13 20:43:14',0x01),(1126,'应用信息','',2,1,1117,'app','table','pay/app/index','PayApp',0,0x01,0x01,0x01,'','2021-11-10 01:13:30','1','2024-01-13 18:47:24',0x01),(1127,'支付应用信息查询','pay:app:query',3,1,1126,'','','',NULL,0,0x01,0x01,0x01,'','2021-11-10 01:13:31','','2024-01-13 18:47:19',0x01),(1128,'支付应用信息创建','pay:app:create',3,2,1126,'','','',NULL,0,0x01,0x01,0x01,'','2021-11-10 01:13:31','','2024-01-13 18:47:14',0x01),(1129,'支付应用信息更新','pay:app:update',3,3,1126,'','','',NULL,0,0x01,0x01,0x01,'','2021-11-10 01:13:31','','2024-01-13 18:47:09',0x01),(1130,'支付应用信息删除','pay:app:delete',3,4,1126,'','','',NULL,0,0x01,0x01,0x01,'','2021-11-10 01:13:31','','2024-01-13 18:39:11',0x01),(1132,'秘钥解析','pay:channel:parsing',3,6,1129,'','','',NULL,0,0x01,0x01,0x01,'1','2021-11-08 15:15:47','1','2024-01-13 18:47:03',0x01),(1133,'支付商户信息查询','pay:merchant:query',3,1,1132,'','','',NULL,0,0x01,0x01,0x01,'','2021-11-10 01:13:41','','2024-01-13 18:40:23',0x01),(1134,'支付商户信息创建','pay:merchant:create',3,2,1132,'','','',NULL,0,0x01,0x01,0x01,'','2021-11-10 01:13:41','','2024-01-13 18:39:26',0x01),(1135,'支付商户信息更新','pay:merchant:update',3,3,1132,'','','',NULL,0,0x01,0x01,0x01,'','2021-11-10 01:13:41','','2024-01-13 18:39:22',0x01),(1136,'支付商户信息删除','pay:merchant:delete',3,4,1132,'','','',NULL,0,0x01,0x01,0x01,'','2021-11-10 01:13:41','','2024-01-13 18:39:19',0x01),(1137,'支付商户信息导出','pay:merchant:export',3,5,1132,'','','',NULL,0,0x01,0x01,0x01,'','2021-11-10 01:13:41','','2024-01-13 18:39:15',0x01),(1138,'租户列表','',2,0,1224,'list','peoples','system/tenant/index','SystemTenant',0,0x01,0x01,0x01,'','2021-12-14 12:31:43','1','2023-04-08 08:29:08',0x00),(1139,'租户查询','system:tenant:query',3,1,1138,'','','',NULL,0,0x01,0x01,0x01,'','2021-12-14 12:31:44','','2022-04-20 17:03:10',0x00),(1140,'租户创建','system:tenant:create',3,2,1138,'','','',NULL,0,0x01,0x01,0x01,'','2021-12-14 12:31:44','','2022-04-20 17:03:10',0x00),(1141,'租户更新','system:tenant:update',3,3,1138,'','','',NULL,0,0x01,0x01,0x01,'','2021-12-14 12:31:44','','2022-04-20 17:03:10',0x00),(1142,'租户删除','system:tenant:delete',3,4,1138,'','','',NULL,0,0x01,0x01,0x01,'','2021-12-14 12:31:44','','2022-04-20 17:03:10',0x00),(1143,'租户导出','system:tenant:export',3,5,1138,'','','',NULL,0,0x01,0x01,0x01,'','2021-12-14 12:31:44','','2022-04-20 17:03:10',0x00),(1150,'秘钥解析','',3,6,1129,'','','',NULL,0,0x01,0x01,0x01,'1','2021-11-08 15:15:47','1','2024-01-13 18:38:44',0x01),(1161,'退款订单','',2,3,1117,'refund','order','pay/refund/index','PayRefund',0,0x01,0x01,0x01,'','2021-12-25 08:29:07','1','2024-01-13 18:37:58',0x01),(1162,'退款订单查询','pay:refund:query',3,1,1161,'','','',NULL,0,0x01,0x01,0x01,'','2021-12-25 08:29:07','','2024-01-13 18:37:53',0x01),(1163,'退款订单创建','pay:refund:create',3,2,1161,'','','',NULL,0,0x01,0x01,0x01,'','2021-12-25 08:29:07','','2024-01-13 18:37:48',0x01),(1164,'退款订单更新','pay:refund:update',3,3,1161,'','','',NULL,0,0x01,0x01,0x01,'','2021-12-25 08:29:07','','2024-01-13 18:37:44',0x01),(1165,'退款订单删除','pay:refund:delete',3,4,1161,'','','',NULL,0,0x01,0x01,0x01,'','2021-12-25 08:29:07','','2024-01-13 18:37:40',0x01),(1166,'退款订单导出','pay:refund:export',3,5,1161,'','','',NULL,0,0x01,0x01,0x01,'','2021-12-25 08:29:07','','2024-01-13 18:37:35',0x01),(1173,'支付订单','',2,2,1117,'order','pay','pay/order/index','PayOrder',0,0x01,0x01,0x01,'','2021-12-25 08:49:43','1','2024-01-13 18:38:33',0x01),(1174,'支付订单查询','pay:order:query',3,1,1173,'','','',NULL,0,0x01,0x01,0x01,'','2021-12-25 08:49:43','','2024-01-13 18:38:29',0x01),(1175,'支付订单创建','pay:order:create',3,2,1173,'','','',NULL,0,0x01,0x01,0x01,'','2021-12-25 08:49:43','','2024-01-13 18:38:18',0x01),(1176,'支付订单更新','pay:order:update',3,3,1173,'','','',NULL,0,0x01,0x01,0x01,'','2021-12-25 08:49:43','','2024-01-13 18:38:14',0x01),(1177,'支付订单删除','pay:order:delete',3,4,1173,'','','',NULL,0,0x01,0x01,0x01,'','2021-12-25 08:49:43','','2024-01-13 18:38:09',0x01),(1178,'支付订单导出','pay:order:export',3,5,1173,'','','',NULL,0,0x01,0x01,0x01,'','2021-12-25 08:49:43','','2024-01-13 18:38:06',0x01),(1185,'工作流程','',1,50,0,'/bpm','tool',NULL,NULL,0,0x01,0x01,0x01,'1','2021-12-30 20:26:36','103','2024-01-13 20:48:44',0x01),(1186,'流程管理','',1,10,1185,'manager','nested',NULL,NULL,0,0x01,0x01,0x01,'1','2021-12-30 20:28:30','1','2024-01-13 20:48:40',0x01),(1187,'流程表单','',2,0,1186,'form','form','bpm/form/index','BpmForm',0,0x01,0x01,0x01,'','2021-12-30 12:38:22','1','2024-01-13 20:48:37',0x01),(1188,'表单查询','bpm:form:query',3,1,1187,'','','',NULL,0,0x01,0x01,0x01,'','2021-12-30 12:38:22','1','2024-01-13 20:48:34',0x01),(1189,'表单创建','bpm:form:create',3,2,1187,'','','',NULL,0,0x01,0x01,0x01,'','2021-12-30 12:38:22','1','2024-01-13 20:48:17',0x01),(1190,'表单更新','bpm:form:update',3,3,1187,'','','',NULL,0,0x01,0x01,0x01,'','2021-12-30 12:38:22','1','2024-01-13 20:48:14',0x01),(1191,'表单删除','bpm:form:delete',3,4,1187,'','','',NULL,0,0x01,0x01,0x01,'','2021-12-30 12:38:22','1','2024-01-13 20:48:11',0x01),(1192,'表单导出','bpm:form:export',3,5,1187,'','','',NULL,0,0x01,0x01,0x01,'','2021-12-30 12:38:22','1','2024-01-13 20:48:09',0x01),(1193,'流程模型','',2,5,1186,'model','guide','bpm/model/index','BpmModel',0,0x01,0x01,0x01,'1','2021-12-31 23:24:58','1','2024-01-13 20:47:45',0x01),(1194,'模型查询','bpm:model:query',3,1,1193,'','','',NULL,0,0x01,0x01,0x01,'1','2022-01-03 19:01:10','1','2024-01-13 20:47:42',0x01),(1195,'模型创建','bpm:model:create',3,2,1193,'','','',NULL,0,0x01,0x01,0x01,'1','2022-01-03 19:01:24','1','2024-01-13 20:47:39',0x01),(1196,'模型导入','bpm:model:import',3,3,1193,'','','',NULL,0,0x01,0x01,0x01,'1','2022-01-03 19:01:35','1','2024-01-13 20:47:37',0x01),(1197,'模型更新','bpm:model:update',3,4,1193,'','','',NULL,0,0x01,0x01,0x01,'1','2022-01-03 19:02:28','1','2024-01-13 20:47:34',0x01),(1198,'模型删除','bpm:model:delete',3,5,1193,'','','',NULL,0,0x01,0x01,0x01,'1','2022-01-03 19:02:43','1','2024-01-13 20:47:31',0x01),(1199,'模型发布','bpm:model:deploy',3,6,1193,'','','',NULL,0,0x01,0x01,0x01,'1','2022-01-03 19:03:24','1','2024-01-13 20:47:29',0x01),(1200,'任务管理','',1,20,1185,'task','cascader',NULL,NULL,0,0x01,0x01,0x01,'1','2022-01-07 23:51:48','1','2024-01-13 20:45:11',0x01),(1201,'我的流程','',2,0,1200,'my','people','bpm/processInstance/index','BpmProcessInstance',0,0x01,0x01,0x01,'','2022-01-07 15:53:44','1','2024-01-13 20:45:08',0x01),(1202,'流程实例的查询','bpm:process-instance:query',3,1,1201,'','','',NULL,0,0x01,0x01,0x01,'','2022-01-07 15:53:44','1','2024-01-13 20:45:01',0x01),(1207,'待办任务','',2,10,1200,'todo','eye-open','bpm/task/todo/index','BpmTodoTask',0,0x01,0x01,0x01,'1','2022-01-08 10:33:37','1','2024-01-13 20:44:45',0x01),(1208,'已办任务','',2,20,1200,'done','eye','bpm/task/done/index','BpmDoneTask',0,0x01,0x01,0x01,'1','2022-01-08 10:34:13','1','2024-01-13 20:44:21',0x01),(1209,'用户分组','',2,2,1186,'user-group','people','bpm/group/index','BpmUserGroup',0,0x01,0x01,0x01,'','2022-01-14 02:14:20','1','2024-01-13 20:48:04',0x01),(1210,'用户组查询','bpm:user-group:query',3,1,1209,'','','',NULL,0,0x01,0x01,0x01,'','2022-01-14 02:14:20','','2024-01-13 20:48:01',0x01),(1211,'用户组创建','bpm:user-group:create',3,2,1209,'','','',NULL,0,0x01,0x01,0x01,'','2022-01-14 02:14:20','','2024-01-13 20:47:58',0x01),(1212,'用户组更新','bpm:user-group:update',3,3,1209,'','','',NULL,0,0x01,0x01,0x01,'','2022-01-14 02:14:20','','2024-01-13 20:47:55',0x01),(1213,'用户组删除','bpm:user-group:delete',3,4,1209,'','','',NULL,0,0x01,0x01,0x01,'','2022-01-14 02:14:20','','2024-01-13 20:47:51',0x01),(1215,'流程定义查询','bpm:process-definition:query',3,10,1193,'','','',NULL,0,0x01,0x01,0x01,'1','2022-01-23 00:21:43','1','2024-01-13 20:47:26',0x01),(1216,'流程任务分配规则查询','bpm:task-assign-rule:query',3,20,1193,'','','',NULL,0,0x01,0x01,0x01,'1','2022-01-23 00:26:53','1','2024-01-13 20:47:23',0x01),(1217,'流程任务分配规则创建','bpm:task-assign-rule:create',3,21,1193,'','','',NULL,0,0x01,0x01,0x01,'1','2022-01-23 00:28:15','1','2024-01-13 20:47:20',0x01),(1218,'流程任务分配规则更新','bpm:task-assign-rule:update',3,22,1193,'','','',NULL,0,0x01,0x01,0x01,'1','2022-01-23 00:28:41','1','2024-01-13 20:45:23',0x01),(1219,'流程实例的创建','bpm:process-instance:create',3,2,1201,'','','',NULL,0,0x01,0x01,0x01,'1','2022-01-23 00:36:15','1','2024-01-13 20:44:57',0x01),(1220,'流程实例的取消','bpm:process-instance:cancel',3,3,1201,'','','',NULL,0,0x01,0x01,0x01,'1','2022-01-23 00:36:33','1','2024-01-13 20:44:51',0x01),(1221,'流程任务的查询','bpm:task:query',3,1,1207,'','','',NULL,0,0x01,0x01,0x01,'1','2022-01-23 00:38:52','1','2024-01-13 20:44:42',0x01),(1222,'流程任务的更新','bpm:task:update',3,2,1207,'','','',NULL,0,0x01,0x01,0x01,'1','2022-01-23 00:39:24','1','2024-01-13 20:44:29',0x01),(1224,'租户管理','',2,0,1,'tenant','peoples',NULL,NULL,0,0x01,0x01,0x01,'1','2022-02-20 01:41:13','1','2022-04-20 17:03:10',0x00),(1225,'租户套餐','',2,0,1224,'package','eye','system/tenantPackage/index','SystemTenantPackage',0,0x01,0x01,0x01,'','2022-02-19 17:44:06','1','2023-04-08 08:17:08',0x00),(1226,'租户套餐查询','system:tenant-package:query',3,1,1225,'','','',NULL,0,0x01,0x01,0x01,'','2022-02-19 17:44:06','','2022-04-20 17:03:10',0x00),(1227,'租户套餐创建','system:tenant-package:create',3,2,1225,'','','',NULL,0,0x01,0x01,0x01,'','2022-02-19 17:44:06','','2022-04-20 17:03:10',0x00),(1228,'租户套餐更新','system:tenant-package:update',3,3,1225,'','','',NULL,0,0x01,0x01,0x01,'','2022-02-19 17:44:06','','2022-04-20 17:03:10',0x00),(1229,'租户套餐删除','system:tenant-package:delete',3,4,1225,'','','',NULL,0,0x01,0x01,0x01,'','2022-02-19 17:44:06','','2022-04-20 17:03:10',0x00),(1237,'文件配置','',2,0,1243,'file-config','config','infra/fileConfig/index','InfraFileConfig',0,0x01,0x01,0x01,'','2022-03-15 14:35:28','1','2023-04-08 09:16:05',0x00),(1238,'文件配置查询','infra:file-config:query',3,1,1237,'','','',NULL,0,0x01,0x01,0x01,'','2022-03-15 14:35:28','','2022-04-20 17:03:10',0x00),(1239,'文件配置创建','infra:file-config:create',3,2,1237,'','','',NULL,0,0x01,0x01,0x01,'','2022-03-15 14:35:28','','2022-04-20 17:03:10',0x00),(1240,'文件配置更新','infra:file-config:update',3,3,1237,'','','',NULL,0,0x01,0x01,0x01,'','2022-03-15 14:35:28','','2022-04-20 17:03:10',0x00),(1241,'文件配置删除','infra:file-config:delete',3,4,1237,'','','',NULL,0,0x01,0x01,0x01,'','2022-03-15 14:35:28','','2022-04-20 17:03:10',0x00),(1242,'文件配置导出','infra:file-config:export',3,5,1237,'','','',NULL,0,0x01,0x01,0x01,'','2022-03-15 14:35:28','','2022-04-20 17:03:10',0x00),(1243,'文件管理','',2,5,2,'file','download',NULL,'',0,0x01,0x01,0x01,'1','2022-03-16 23:47:40','1','2023-02-10 13:47:46',0x00),(1247,'敏感词管理','',2,13,1,'sensitive-word','education','system/sensitiveWord/index','SystemSensitiveWord',0,0x01,0x01,0x01,'','2022-04-07 16:55:03','1','2024-01-13 18:21:58',0x01),(1248,'敏感词查询','system:sensitive-word:query',3,1,1247,'','','',NULL,0,0x01,0x01,0x01,'','2022-04-07 16:55:03','','2024-01-13 18:21:54',0x01),(1249,'敏感词创建','system:sensitive-word:create',3,2,1247,'','','',NULL,0,0x01,0x01,0x01,'','2022-04-07 16:55:03','','2024-01-13 18:21:50',0x01),(1250,'敏感词更新','system:sensitive-word:update',3,3,1247,'','','',NULL,0,0x01,0x01,0x01,'','2022-04-07 16:55:03','','2024-01-13 18:21:46',0x01),(1251,'敏感词删除','system:sensitive-word:delete',3,4,1247,'','','',NULL,0,0x01,0x01,0x01,'','2022-04-07 16:55:03','','2024-01-13 18:21:42',0x01),(1252,'敏感词导出','system:sensitive-word:export',3,5,1247,'','','',NULL,0,0x01,0x01,0x01,'','2022-04-07 16:55:03','','2024-01-13 18:21:38',0x01),(1254,'作者动态','',1,0,0,'https://gitee.com/jinzheyi/yubb-saas-pro','people',NULL,NULL,0,0x01,0x01,0x01,'1','2022-04-23 01:03:15','1','2024-08-20 23:28:53',0x00),(1255,'数据源配置','',2,1,2,'data-source-config','rate','infra/dataSourceConfig/index','InfraDataSourceConfig',0,0x01,0x01,0x01,'','2022-04-27 14:37:32','1','2023-04-08 09:05:21',0x00),(1256,'数据源配置查询','infra:data-source-config:query',3,1,1255,'','','',NULL,0,0x01,0x01,0x01,'','2022-04-27 14:37:32','','2022-04-27 14:37:32',0x00),(1257,'数据源配置创建','infra:data-source-config:create',3,2,1255,'','','',NULL,0,0x01,0x01,0x01,'','2022-04-27 14:37:32','','2022-04-27 14:37:32',0x00),(1258,'数据源配置更新','infra:data-source-config:update',3,3,1255,'','','',NULL,0,0x01,0x01,0x01,'','2022-04-27 14:37:32','','2022-04-27 14:37:32',0x00),(1259,'数据源配置删除','infra:data-source-config:delete',3,4,1255,'','','',NULL,0,0x01,0x01,0x01,'','2022-04-27 14:37:32','','2022-04-27 14:37:32',0x00),(1260,'数据源配置导出','infra:data-source-config:export',3,5,1255,'','','',NULL,0,0x01,0x01,0x01,'','2022-04-27 14:37:32','','2022-04-27 14:37:32',0x00),(1261,'OAuth 2.0','',1,10,1,'oauth2','people',NULL,NULL,0,0x01,0x01,0x01,'1','2022-05-09 23:38:17','1','2022-05-11 23:51:46',0x00),(1263,'应用管理','',2,0,1261,'oauth2/application','tool','system/oauth2/client/index','SystemOAuth2Client',0,0x01,0x01,0x01,'','2022-05-10 16:26:33','1','2023-04-08 08:47:31',0x00),(1264,'客户端查询','system:oauth2-client:query',3,1,1263,'','','',NULL,0,0x01,0x01,0x01,'','2022-05-10 16:26:33','1','2022-05-11 00:31:06',0x00),(1265,'客户端创建','system:oauth2-client:create',3,2,1263,'','','',NULL,0,0x01,0x01,0x01,'','2022-05-10 16:26:33','1','2022-05-11 00:31:23',0x00),(1266,'客户端更新','system:oauth2-client:update',3,3,1263,'','','',NULL,0,0x01,0x01,0x01,'','2022-05-10 16:26:33','1','2022-05-11 00:31:28',0x00),(1267,'客户端删除','system:oauth2-client:delete',3,4,1263,'','','',NULL,0,0x01,0x01,0x01,'','2022-05-10 16:26:33','1','2022-05-11 00:31:33',0x00),(1281,'报表管理','',1,40,0,'/report','chart',NULL,NULL,0,0x01,0x01,0x01,'1','2022-07-10 20:22:15','1','2024-01-13 20:49:15',0x01),(1282,'报表设计器','',2,1,1281,'jimu-report','example','report/jmreport/index','GoView',0,0x01,0x01,0x01,'1','2022-07-10 20:26:36','1','2024-01-13 20:49:10',0x01),(2000,'商品中心','',1,60,2362,'product','fa:product-hunt',NULL,NULL,0,0x01,0x01,0x01,'','2022-07-29 15:53:53','1','2024-01-13 20:37:20',0x01),(2002,'商品分类','',2,2,2000,'category','ep:cellphone','mall/product/category/index','ProductCategory',0,0x01,0x01,0x01,'','2022-07-29 15:53:53','1','2024-01-13 20:27:49',0x01),(2003,'分类查询','product:category:query',3,1,2002,'','','',NULL,0,0x01,0x01,0x01,'','2022-07-29 15:53:53','','2024-01-13 20:27:40',0x01),(2004,'分类创建','product:category:create',3,2,2002,'','','',NULL,0,0x01,0x01,0x01,'','2022-07-29 15:53:53','','2024-01-13 20:27:37',0x01),(2005,'分类更新','product:category:update',3,3,2002,'','','',NULL,0,0x01,0x01,0x01,'','2022-07-29 15:53:53','','2024-01-13 20:27:34',0x01),(2006,'分类删除','product:category:delete',3,4,2002,'','','',NULL,0,0x01,0x01,0x01,'','2022-07-29 15:53:53','','2024-01-13 20:27:31',0x01),(2008,'商品品牌','',2,3,2000,'brand','ep:chicken','mall/product/brand/index','ProductBrand',0,0x01,0x01,0x01,'','2022-07-30 13:52:44','1','2024-01-13 20:27:26',0x01),(2009,'品牌查询','product:brand:query',3,1,2008,'','','',NULL,0,0x01,0x01,0x01,'','2022-07-30 13:52:44','','2024-01-13 20:27:23',0x01),(2010,'品牌创建','product:brand:create',3,2,2008,'','','',NULL,0,0x01,0x01,0x01,'','2022-07-30 13:52:44','','2024-01-13 20:27:20',0x01),(2011,'品牌更新','product:brand:update',3,3,2008,'','','',NULL,0,0x01,0x01,0x01,'','2022-07-30 13:52:44','','2024-01-13 20:27:17',0x01),(2012,'品牌删除','product:brand:delete',3,4,2008,'','','',NULL,0,0x01,0x01,0x01,'','2022-07-30 13:52:44','','2024-01-13 20:27:13',0x01),(2014,'商品列表','',2,1,2000,'spu','ep:apple','mall/product/spu/index','ProductSpu',0,0x01,0x01,0x01,'','2022-07-30 14:22:58','1','2024-01-13 20:37:17',0x01),(2015,'商品查询','product:spu:query',3,1,2014,'','','',NULL,0,0x01,0x01,0x01,'','2022-07-30 14:22:58','','2024-01-13 20:37:14',0x01),(2016,'商品创建','product:spu:create',3,2,2014,'','','',NULL,0,0x01,0x01,0x01,'','2022-07-30 14:22:58','','2024-01-13 20:37:12',0x01),(2017,'商品更新','product:spu:update',3,3,2014,'','','',NULL,0,0x01,0x01,0x01,'','2022-07-30 14:22:58','','2024-01-13 20:37:09',0x01),(2018,'商品删除','product:spu:delete',3,4,2014,'','','',NULL,0,0x01,0x01,0x01,'','2022-07-30 14:22:58','','2024-01-13 20:37:05',0x01),(2019,'商品属性','',2,4,2000,'property','ep:cold-drink','mall/product/property/index','ProductProperty',0,0x01,0x01,0x01,'','2022-08-01 14:55:35','1','2024-01-13 20:27:06',0x01),(2020,'规格查询','product:property:query',3,1,2019,'','','',NULL,0,0x01,0x01,0x01,'','2022-08-01 14:55:35','','2024-01-13 20:27:02',0x01),(2021,'规格创建','product:property:create',3,2,2019,'','','',NULL,0,0x01,0x01,0x01,'','2022-08-01 14:55:35','','2024-01-13 20:27:00',0x01),(2022,'规格更新','product:property:update',3,3,2019,'','','',NULL,0,0x01,0x01,0x01,'','2022-08-01 14:55:35','','2024-01-13 20:26:57',0x01),(2023,'规格删除','product:property:delete',3,4,2019,'','','',NULL,0,0x01,0x01,0x01,'','2022-08-01 14:55:35','','2024-01-13 20:26:54',0x01),(2025,'Banner','',2,100,2387,'banner','fa:bandcamp','mall/promotion/banner/index',NULL,0,0x01,0x01,0x01,'','2022-08-01 14:56:14','1','2024-01-13 20:21:34',0x01),(2026,'Banner查询','promotion:banner:query',3,1,2025,'','','','',0,0x01,0x01,0x01,'','2022-08-01 14:56:14','1','2024-01-13 20:21:30',0x01),(2027,'Banner创建','promotion:banner:create',3,2,2025,'','','','',0,0x01,0x01,0x01,'','2022-08-01 14:56:14','1','2024-01-13 20:21:26',0x01),(2028,'Banner更新','promotion:banner:update',3,3,2025,'','','','',0,0x01,0x01,0x01,'','2022-08-01 14:56:14','1','2024-01-13 20:21:23',0x01),(2029,'Banner删除','promotion:banner:delete',3,4,2025,'','','','',0,0x01,0x01,0x01,'','2022-08-01 14:56:14','1','2024-01-13 20:21:20',0x01),(2030,'营销中心','',1,70,2362,'promotion','ep:present',NULL,NULL,0,0x01,0x01,0x01,'1','2022-10-31 21:25:09','1','2024-01-13 20:22:23',0x01),(2032,'优惠劵列表','',2,1,2365,'template','ep:discount','mall/promotion/coupon/template/index','PromotionCouponTemplate',0,0x01,0x01,0x01,'','2022-10-31 22:27:14','1','2024-01-13 20:21:08',0x01),(2033,'优惠劵模板查询','promotion:coupon-template:query',3,1,2032,'','','',NULL,0,0x01,0x01,0x01,'','2022-10-31 22:27:14','','2024-01-13 20:21:05',0x01),(2034,'优惠劵模板创建','promotion:coupon-template:create',3,2,2032,'','','',NULL,0,0x01,0x01,0x01,'','2022-10-31 22:27:14','','2024-01-13 20:21:01',0x01),(2035,'优惠劵模板更新','promotion:coupon-template:update',3,3,2032,'','','',NULL,0,0x01,0x01,0x01,'','2022-10-31 22:27:14','','2024-01-13 20:20:58',0x01),(2036,'优惠劵模板删除','promotion:coupon-template:delete',3,4,2032,'','','',NULL,0,0x01,0x01,0x01,'','2022-10-31 22:27:14','','2024-01-13 20:20:54',0x01),(2038,'领取记录','',2,2,2365,'list','ep:collection-tag','mall/promotion/coupon/index','PromotionCoupon',0,0x01,0x01,0x01,'','2022-11-03 23:21:31','1','2024-01-13 20:20:43',0x01),(2039,'优惠劵查询','promotion:coupon:query',3,1,2038,'','','',NULL,0,0x01,0x01,0x01,'','2022-11-03 23:21:31','','2024-01-13 20:20:38',0x01),(2040,'优惠劵删除','promotion:coupon:delete',3,4,2038,'','','',NULL,0,0x01,0x01,0x01,'','2022-11-03 23:21:31','','2024-01-13 20:20:30',0x01),(2041,'满减送','',2,10,2390,'reward-activity','ep:goblet-square-full','mall/promotion/rewardActivity/index','PromotionRewardActivity',0,0x01,0x01,0x01,'','2022-11-04 23:47:49','1','2024-01-13 20:13:49',0x01),(2042,'满减送活动查询','promotion:reward-activity:query',3,1,2041,'','','',NULL,0,0x01,0x01,0x01,'','2022-11-04 23:47:49','','2024-01-13 20:13:44',0x01),(2043,'满减送活动创建','promotion:reward-activity:create',3,2,2041,'','','',NULL,0,0x01,0x01,0x01,'','2022-11-04 23:47:49','','2024-01-13 20:13:40',0x01),(2044,'满减送活动更新','promotion:reward-activity:update',3,3,2041,'','','',NULL,0,0x01,0x01,0x01,'','2022-11-04 23:47:50','','2024-01-13 20:13:21',0x01),(2045,'满减送活动删除','promotion:reward-activity:delete',3,4,2041,'','','',NULL,0,0x01,0x01,0x01,'','2022-11-04 23:47:50','','2024-01-13 20:13:17',0x01),(2046,'满减送活动关闭','promotion:reward-activity:close',3,5,2041,'','','',NULL,0,0x01,0x01,0x01,'1','2022-11-05 10:42:53','1','2024-01-13 20:13:14',0x01),(2047,'限时折扣','',2,7,2390,'discount-activity','ep:timer','mall/promotion/discountActivity/index','PromotionDiscountActivity',0,0x01,0x01,0x01,'','2022-11-05 17:12:15','1','2024-01-13 20:14:12',0x01),(2048,'限时折扣活动查询','promotion:discount-activity:query',3,1,2047,'','','',NULL,0,0x01,0x01,0x01,'','2022-11-05 17:12:15','','2024-01-13 20:14:07',0x01),(2049,'限时折扣活动创建','promotion:discount-activity:create',3,2,2047,'','','',NULL,0,0x01,0x01,0x01,'','2022-11-05 17:12:15','','2024-01-13 20:14:03',0x01),(2050,'限时折扣活动更新','promotion:discount-activity:update',3,3,2047,'','','',NULL,0,0x01,0x01,0x01,'','2022-11-05 17:12:16','','2024-01-13 20:14:00',0x01),(2051,'限时折扣活动删除','promotion:discount-activity:delete',3,4,2047,'','','',NULL,0,0x01,0x01,0x01,'','2022-11-05 17:12:16','','2024-01-13 20:13:56',0x01),(2052,'限时折扣活动关闭','promotion:discount-activity:close',3,5,2047,'','','',NULL,0,0x01,0x01,0x01,'','2022-11-05 17:12:16','','2024-01-13 20:13:52',0x01),(2059,'秒杀商品','',2,2,2209,'activity','ep:basketball','mall/promotion/seckill/activity/index','PromotionSeckillActivity',0,0x01,0x01,0x01,'','2022-11-06 22:24:49','1','2024-01-13 20:19:31',0x01),(2060,'秒杀活动查询','promotion:seckill-activity:query',3,1,2059,'','','',NULL,0,0x01,0x01,0x01,'','2022-11-06 22:24:49','','2024-01-13 20:19:22',0x01),(2061,'秒杀活动创建','promotion:seckill-activity:create',3,2,2059,'','','',NULL,0,0x01,0x01,0x01,'','2022-11-06 22:24:49','','2024-01-13 20:19:19',0x01),(2062,'秒杀活动更新','promotion:seckill-activity:update',3,3,2059,'','','',NULL,0,0x01,0x01,0x01,'','2022-11-06 22:24:49','','2024-01-13 20:19:16',0x01),(2063,'秒杀活动删除','promotion:seckill-activity:delete',3,4,2059,'','','',NULL,0,0x01,0x01,0x01,'','2022-11-06 22:24:49','','2024-01-13 20:19:13',0x01),(2066,'秒杀时段','',2,1,2209,'config','ep:baseball','mall/promotion/seckill/config/index','PromotionSeckillConfig',0,0x01,0x01,0x01,'','2022-11-15 19:46:50','1','2024-01-13 20:19:58',0x01),(2067,'秒杀时段查询','promotion:seckill-config:query',3,1,2066,'','','','',0,0x01,0x01,0x01,'','2022-11-15 19:46:51','1','2024-01-13 20:19:54',0x01),(2068,'秒杀时段创建','promotion:seckill-config:create',3,2,2066,'','','','',0,0x01,0x01,0x01,'','2022-11-15 19:46:51','1','2024-01-13 20:19:51',0x01),(2069,'秒杀时段更新','promotion:seckill-config:update',3,3,2066,'','','','',0,0x01,0x01,0x01,'','2022-11-15 19:46:51','1','2024-01-13 20:19:37',0x01),(2070,'秒杀时段删除','promotion:seckill-config:delete',3,4,2066,'','','','',0,0x01,0x01,0x01,'','2022-11-15 19:46:51','1','2024-01-13 20:19:34',0x01),(2072,'订单中心','',1,65,2362,'trade','ep:eleme',NULL,NULL,0,0x01,0x01,0x01,'1','2022-11-19 18:57:19','1','2024-01-13 20:26:23',0x01),(2073,'售后退款','',2,2,2072,'after-sale','ep:refrigerator','mall/trade/afterSale/index','TradeAfterSale',0,0x01,0x01,0x01,'','2022-11-19 20:15:32','1','2024-01-13 20:25:52',0x01),(2074,'售后查询','trade:after-sale:query',3,1,2073,'','','',NULL,0,0x01,0x01,0x01,'','2022-11-19 20:15:33','1','2024-01-13 20:25:49',0x01),(2075,'秒杀活动关闭','promotion:seckill-activity:close',3,5,2059,'','','','',0,0x01,0x01,0x01,'1','2022-11-28 20:20:15','1','2024-01-13 20:19:01',0x01),(2076,'订单列表','',2,1,2072,'order','ep:list','mall/trade/order/index','TradeOrder',0,0x01,0x01,0x01,'1','2022-12-10 21:05:44','1','2024-01-13 20:26:05',0x01),(2083,'地区管理','',2,14,1,'area','row','system/area/index','SystemArea',0,0x01,0x01,0x01,'1','2022-12-23 17:35:05','1','2024-01-13 18:22:06',0x01),(2084,'公众号管理','',1,100,0,'/mp','wechat',NULL,NULL,0,0x01,0x01,0x01,'1','2023-01-01 20:11:04','1','2024-01-13 20:12:25',0x01),(2085,'账号管理','',2,1,2084,'account','phone','mp/account/index','MpAccount',0,0x01,0x01,0x01,'1','2023-01-01 20:13:31','1','2024-01-13 20:12:21',0x01),(2086,'新增账号','mp:account:create',3,1,2085,'','','',NULL,0,0x01,0x01,0x01,'1','2023-01-01 20:21:40','1','2024-01-13 20:12:14',0x01),(2087,'修改账号','mp:account:update',3,2,2085,'','','',NULL,0,0x01,0x01,0x01,'1','2023-01-07 17:32:46','1','2024-01-13 20:12:11',0x01),(2088,'查询账号','mp:account:query',3,0,2085,'','','',NULL,0,0x01,0x01,0x01,'1','2023-01-07 17:33:07','1','2024-01-13 20:12:17',0x01),(2089,'删除账号','mp:account:delete',3,3,2085,'','','',NULL,0,0x01,0x01,0x01,'1','2023-01-07 17:33:21','1','2024-01-13 20:12:07',0x01),(2090,'生成二维码','mp:account:qr-code',3,4,2085,'','','',NULL,0,0x01,0x01,0x01,'1','2023-01-07 17:33:58','1','2024-01-13 20:12:04',0x01),(2091,'清空 API 配额','mp:account:clear-quota',3,5,2085,'','','',NULL,0,0x01,0x01,0x01,'1','2023-01-07 18:20:32','1','2024-01-13 20:12:00',0x01),(2092,'数据统计','mp:statistics:query',2,2,2084,'statistics','chart','mp/statistics/index','MpStatistics',0,0x01,0x01,0x01,'1','2023-01-07 20:17:36','1','2024-01-13 20:11:48',0x01),(2093,'标签管理','',2,3,2084,'tag','rate','mp/tag/index','MpTag',0,0x01,0x01,0x01,'1','2023-01-08 11:37:32','1','2024-01-13 20:11:45',0x01),(2094,'查询标签','mp:tag:query',3,0,2093,'','','',NULL,0,0x01,0x01,0x01,'1','2023-01-08 11:59:03','1','2024-01-13 20:11:42',0x01),(2095,'新增标签','mp:tag:create',3,1,2093,'','','',NULL,0,0x01,0x01,0x01,'1','2023-01-08 11:59:23','1','2024-01-13 20:11:38',0x01),(2096,'修改标签','mp:tag:update',3,2,2093,'','','',NULL,0,0x01,0x01,0x01,'1','2023-01-08 11:59:41','1','2024-01-13 20:11:34',0x01),(2097,'删除标签','mp:tag:delete',3,3,2093,'','','',NULL,0,0x01,0x01,0x01,'1','2023-01-08 12:00:04','1','2024-01-13 20:11:29',0x01),(2098,'同步标签','mp:tag:sync',3,4,2093,'','','',NULL,0,0x01,0x01,0x01,'1','2023-01-08 12:00:29','1','2024-01-13 20:11:26',0x01),(2099,'粉丝管理','',2,4,2084,'user','people','mp/user/index','MpUser',0,0x01,0x01,0x01,'1','2023-01-08 16:51:20','1','2024-01-13 20:11:19',0x01),(2100,'查询粉丝','mp:user:query',3,0,2099,'','','',NULL,0,0x01,0x01,0x01,'1','2023-01-08 17:16:59','1','2024-01-13 20:11:15',0x01),(2101,'修改粉丝','mp:user:update',3,1,2099,'','','',NULL,0,0x01,0x01,0x01,'1','2023-01-08 17:17:11','1','2024-01-13 20:11:12',0x01),(2102,'同步粉丝','mp:user:sync',3,2,2099,'','','',NULL,0,0x01,0x01,0x01,'1','2023-01-08 17:17:40','1','2024-01-13 18:59:09',0x01),(2103,'消息管理','',2,5,2084,'message','email','mp/message/index','MpMessage',0,0x01,0x01,0x01,'1','2023-01-08 18:44:19','1','2024-01-13 18:59:04',0x01),(2104,'图文发表记录','',2,10,2084,'free-publish','education','mp/freePublish/index','MpFreePublish',0,0x01,0x01,0x01,'1','2023-01-13 00:30:50','1','2024-01-13 18:57:27',0x01),(2105,'查询发布列表','mp:free-publish:query',3,1,2104,'','','',NULL,0,0x01,0x01,0x01,'1','2023-01-13 07:19:17','1','2024-01-13 18:57:24',0x01),(2106,'发布草稿','mp:free-publish:submit',3,2,2104,'','','',NULL,0,0x01,0x01,0x01,'1','2023-01-13 07:19:46','1','2024-01-13 18:57:21',0x01),(2107,'删除发布记录','mp:free-publish:delete',3,3,2104,'','','',NULL,0,0x01,0x01,0x01,'1','2023-01-13 07:20:01','1','2024-01-13 18:57:18',0x01),(2108,'图文草稿箱','',2,9,2084,'draft','edit','mp/draft/index','MpDraft',0,0x01,0x01,0x01,'1','2023-01-13 07:40:21','1','2024-01-13 18:57:48',0x01),(2109,'新建草稿','mp:draft:create',3,1,2108,'','','',NULL,0,0x01,0x01,0x01,'1','2023-01-13 23:15:30','1','2024-01-13 18:57:41',0x01),(2110,'修改草稿','mp:draft:update',3,2,2108,'','','',NULL,0,0x01,0x01,0x01,'1','2023-01-14 10:08:47','1','2024-01-13 18:57:38',0x01),(2111,'查询草稿','mp:draft:query',3,0,2108,'','','',NULL,0,0x01,0x01,0x01,'1','2023-01-14 10:09:01','1','2024-01-13 18:57:44',0x01),(2112,'删除草稿','mp:draft:delete',3,3,2108,'','','',NULL,0,0x01,0x01,0x01,'1','2023-01-14 10:09:19','1','2024-01-13 18:57:34',0x01),(2113,'素材管理','',2,8,2084,'material','skill','mp/material/index','MpMaterial',0,0x01,0x01,0x01,'1','2023-01-14 14:12:07','1','2024-01-13 18:58:10',0x01),(2114,'上传临时素材','mp:material:upload-temporary',3,1,2113,'','','',NULL,0,0x01,0x01,0x01,'1','2023-01-14 15:33:55','1','2024-01-13 18:58:06',0x01),(2115,'上传永久素材','mp:material:upload-permanent',3,2,2113,'','','',NULL,0,0x01,0x01,0x01,'1','2023-01-14 15:34:14','1','2024-01-13 18:58:03',0x01),(2116,'删除素材','mp:material:delete',3,3,2113,'','','',NULL,0,0x01,0x01,0x01,'1','2023-01-14 15:35:37','1','2024-01-13 18:58:00',0x01),(2117,'上传图文图片','mp:material:upload-news-image',3,4,2113,'','','',NULL,0,0x01,0x01,0x01,'1','2023-01-14 15:36:31','1','2024-01-13 18:57:57',0x01),(2118,'查询素材','mp:material:query',3,5,2113,'','','',NULL,0,0x01,0x01,0x01,'1','2023-01-14 15:39:22','1','2024-01-13 18:57:54',0x01),(2119,'菜单管理','',2,6,2084,'menu','button','mp/menu/index','MpMenu',0,0x01,0x01,0x01,'1','2023-01-14 17:43:54','1','2024-01-13 18:58:50',0x01),(2120,'自动回复','',2,7,2084,'auto-reply','eye','mp/autoReply/index','MpAutoReply',0,0x01,0x01,0x01,'1','2023-01-15 22:13:09','1','2024-01-13 18:58:27',0x01),(2121,'查询回复','mp:auto-reply:query',3,0,2120,'','','',NULL,0,0x01,0x01,0x01,'1','2023-01-16 22:28:41','1','2024-01-13 18:58:24',0x01),(2122,'新增回复','mp:auto-reply:create',3,1,2120,'','','',NULL,0,0x01,0x01,0x01,'1','2023-01-16 22:28:54','1','2024-01-13 18:58:21',0x01),(2123,'修改回复','mp:auto-reply:update',3,2,2120,'','','',NULL,0,0x01,0x01,0x01,'1','2023-01-16 22:29:05','1','2024-01-13 18:58:18',0x01),(2124,'删除回复','mp:auto-reply:delete',3,3,2120,'','','',NULL,0,0x01,0x01,0x01,'1','2023-01-16 22:29:34','1','2024-01-13 18:58:15',0x01),(2125,'查询菜单','mp:menu:query',3,0,2119,'','','',NULL,0,0x01,0x01,0x01,'1','2023-01-17 23:05:41','1','2024-01-13 18:58:41',0x01),(2126,'保存菜单','mp:menu:save',3,1,2119,'','','',NULL,0,0x01,0x01,0x01,'1','2023-01-17 23:06:01','1','2024-01-13 18:58:38',0x01),(2127,'删除菜单','mp:menu:delete',3,2,2119,'','','',NULL,0,0x01,0x01,0x01,'1','2023-01-17 23:06:16','1','2024-01-13 18:58:34',0x01),(2128,'查询消息','mp:message:query',3,0,2103,'','','',NULL,0,0x01,0x01,0x01,'1','2023-01-17 23:07:14','1','2024-01-13 18:59:00',0x01),(2129,'发送消息','mp:message:send',3,1,2103,'','','',NULL,0,0x01,0x01,0x01,'1','2023-01-17 23:07:26','1','2024-01-13 18:58:57',0x01),(2130,'邮箱管理','',2,11,1,'mail','email',NULL,NULL,0,0x01,0x01,0x01,'1','2023-01-25 17:27:44','1','2024-04-02 22:01:49',0x00),(2131,'邮箱账号','',2,0,2130,'mail-account','user','system/mail/account/index','SystemMailAccount',0,0x01,0x01,0x01,'','2023-01-25 09:33:48','1','2024-04-02 22:01:49',0x00),(2132,'账号查询','system:mail-account:query',3,1,2131,'','','',NULL,0,0x01,0x01,0x01,'','2023-01-25 09:33:48','','2024-04-02 22:01:49',0x00),(2133,'账号创建','system:mail-account:create',3,2,2131,'','','',NULL,0,0x01,0x01,0x01,'','2023-01-25 09:33:48','','2024-04-02 22:01:49',0x00),(2134,'账号更新','system:mail-account:update',3,3,2131,'','','',NULL,0,0x01,0x01,0x01,'','2023-01-25 09:33:48','','2024-04-02 22:01:49',0x00),(2135,'账号删除','system:mail-account:delete',3,4,2131,'','','',NULL,0,0x01,0x01,0x01,'','2023-01-25 09:33:48','','2024-04-02 22:01:49',0x00),(2136,'邮件模版','',2,0,2130,'mail-template','education','system/mail/template/index','SystemMailTemplate',0,0x01,0x01,0x01,'','2023-01-25 12:05:31','1','2024-04-02 22:01:49',0x00),(2137,'模版查询','system:mail-template:query',3,1,2136,'','','',NULL,0,0x01,0x01,0x01,'','2023-01-25 12:05:31','','2024-04-02 22:01:49',0x00),(2138,'模版创建','system:mail-template:create',3,2,2136,'','','',NULL,0,0x01,0x01,0x01,'','2023-01-25 12:05:31','','2024-04-02 22:01:49',0x00),(2139,'模版更新','system:mail-template:update',3,3,2136,'','','',NULL,0,0x01,0x01,0x01,'','2023-01-25 12:05:31','','2024-04-02 22:01:49',0x00),(2140,'模版删除','system:mail-template:delete',3,4,2136,'','','',NULL,0,0x01,0x01,0x01,'','2023-01-25 12:05:31','','2024-04-02 22:01:49',0x00),(2141,'邮件记录','',2,0,2130,'mail-log','log','system/mail/log/index','SystemMailLog',0,0x01,0x01,0x01,'','2023-01-26 02:16:50','1','2024-04-02 22:01:49',0x00),(2142,'日志查询','system:mail-log:query',3,1,2141,'','','',NULL,0,0x01,0x01,0x01,'','2023-01-26 02:16:50','','2024-04-02 22:01:49',0x00),(2143,'发送测试邮件','system:mail-template:send-mail',3,5,2136,'','','',NULL,0,0x01,0x01,0x01,'1','2023-01-26 23:29:15','1','2024-04-02 22:01:49',0x00),(2144,'站内信管理','',1,11,1,'notify','message',NULL,NULL,0,0x01,0x01,0x01,'1','2023-01-28 10:25:18','1','2024-01-13 18:21:18',0x01),(2145,'模板管理','',2,0,2144,'notify-template','education','system/notify/template/index','SystemNotifyTemplate',0,0x01,0x01,0x01,'','2023-01-28 02:26:42','1','2024-01-13 18:19:22',0x01),(2146,'站内信模板查询','system:notify-template:query',3,1,2145,'','','',NULL,0,0x01,0x01,0x01,'','2023-01-28 02:26:42','','2024-01-13 18:19:13',0x01),(2147,'站内信模板创建','system:notify-template:create',3,2,2145,'','','',NULL,0,0x01,0x01,0x01,'','2023-01-28 02:26:42','','2024-01-13 18:19:09',0x01),(2148,'站内信模板更新','system:notify-template:update',3,3,2145,'','','',NULL,0,0x01,0x01,0x01,'','2023-01-28 02:26:42','','2024-01-13 18:19:05',0x01),(2149,'站内信模板删除','system:notify-template:delete',3,4,2145,'','','',NULL,0,0x01,0x01,0x01,'','2023-01-28 02:26:42','','2024-01-13 18:19:01',0x01),(2150,'发送测试站内信','system:notify-template:send-notify',3,5,2145,'','','',NULL,0,0x01,0x01,0x01,'1','2023-01-28 10:54:43','1','2024-01-13 18:18:57',0x01),(2151,'消息记录','',2,0,2144,'notify-message','edit','system/notify/message/index','SystemNotifyMessage',0,0x01,0x01,0x01,'','2023-01-28 04:28:22','1','2024-01-13 18:19:18',0x01),(2152,'站内信消息查询','system:notify-message:query',3,1,2151,'','','',NULL,0,0x01,0x01,0x01,'','2023-01-28 04:28:22','','2024-01-13 18:18:31',0x01),(2153,'大屏设计器','',2,2,1281,'go-view','dashboard','report/goview/index','JimuReport',0,0x01,0x01,0x01,'1','2023-02-07 00:03:19','1','2024-01-13 20:49:07',0x01),(2154,'创建项目','report:go-view-project:create',3,1,2153,'','','',NULL,0,0x01,0x01,0x01,'1','2023-02-07 19:25:14','1','2024-01-13 20:49:01',0x01),(2155,'更新项目','report:go-view-project:delete',3,2,2153,'','','',NULL,0,0x01,0x01,0x01,'1','2023-02-07 19:25:34','1','2024-01-13 20:48:58',0x01),(2156,'查询项目','report:go-view-project:query',3,0,2153,'','','',NULL,0,0x01,0x01,0x01,'1','2023-02-07 19:25:53','1','2024-01-13 20:49:04',0x01),(2157,'使用 SQL 查询数据','report:go-view-data:get-by-sql',3,3,2153,'','','',NULL,0,0x01,0x01,0x01,'1','2023-02-07 19:26:15','1','2024-01-13 20:48:54',0x01),(2158,'使用 HTTP 查询数据','report:go-view-data:get-by-http',3,4,2153,'','','',NULL,0,0x01,0x01,0x01,'1','2023-02-07 19:26:35','1','2024-01-13 20:48:51',0x01),(2159,'开发文档','',1,1,0,'http://www.shengyukj.top','education',NULL,NULL,0,0x01,0x01,0x01,'1','2023-02-10 22:46:28','1','2024-08-20 23:29:40',0x00),(2160,'Cloud 开发文档','',1,2,0,'https://cloud.iocoder.cn','documentation',NULL,NULL,0,0x01,0x01,0x01,'1','2023-02-10 22:47:07','1','2024-08-20 23:29:44',0x01),(2161,'接入示例','',2,99,1117,'demo-order','drag','pay/demo/index',NULL,0,0x01,0x01,0x01,'','2023-02-11 14:21:42','1','2024-01-13 18:36:31',0x01),(2162,'商品导出','product:spu:export',3,5,2014,'','','',NULL,0,0x01,0x01,0x01,'','2022-07-30 14:22:58','','2024-01-13 20:37:02',0x01),(2164,'配送管理','',1,3,2072,'delivery','ep:shopping-cart','','',0,0x01,0x01,0x01,'1','2023-05-18 09:18:02','1','2024-01-13 20:25:42',0x01),(2165,'快递发货','',1,0,2164,'express','ep:bicycle','','',0,0x01,0x01,0x01,'1','2023-05-18 09:22:06','1','2024-01-13 20:25:37',0x01),(2166,'门店自提','',1,1,2164,'pick-up-store','ep:add-location','','',0,0x01,0x01,0x01,'1','2023-05-18 09:23:14','1','2024-01-13 20:24:41',0x01),(2167,'快递公司','',2,0,2165,'express','ep:compass','mall/trade/delivery/express/index','Express',0,0x01,0x01,0x01,'1','2023-05-18 09:27:21','1','2024-01-13 20:25:34',0x01),(2168,'快递公司查询','trade:delivery:express:query',3,1,2167,'','','',NULL,0,0x01,0x01,0x01,'','2023-05-18 09:37:53','','2024-01-13 20:25:29',0x01),(2169,'快递公司创建','trade:delivery:express:create',3,2,2167,'','','',NULL,0,0x01,0x01,0x01,'','2023-05-18 09:37:53','','2024-01-13 20:25:25',0x01),(2170,'快递公司更新','trade:delivery:express:update',3,3,2167,'','','',NULL,0,0x01,0x01,0x01,'','2023-05-18 09:37:53','','2024-01-13 20:25:22',0x01),(2171,'快递公司删除','trade:delivery:express:delete',3,4,2167,'','','',NULL,0,0x01,0x01,0x01,'','2023-05-18 09:37:53','','2024-01-13 20:25:18',0x01),(2172,'快递公司导出','trade:delivery:express:export',3,5,2167,'','','',NULL,0,0x01,0x01,0x01,'','2023-05-18 09:37:53','','2024-01-13 20:25:14',0x01),(2173,'运费模版','trade:delivery:express-template:query',2,1,2165,'express-template','ep:coordinate','mall/trade/delivery/expressTemplate/index','ExpressTemplate',0,0x01,0x01,0x01,'1','2023-05-20 06:48:10','1','2024-01-13 20:25:08',0x01),(2174,'快递运费模板查询','trade:delivery:express-template:query',3,1,2173,'','','',NULL,0,0x01,0x01,0x01,'','2023-05-20 06:49:53','','2024-01-13 20:25:05',0x01),(2175,'快递运费模板创建','trade:delivery:express-template:create',3,2,2173,'','','',NULL,0,0x01,0x01,0x01,'','2023-05-20 06:49:53','','2024-01-13 20:25:02',0x01),(2176,'快递运费模板更新','trade:delivery:express-template:update',3,3,2173,'','','',NULL,0,0x01,0x01,0x01,'','2023-05-20 06:49:53','','2024-01-13 20:24:59',0x01),(2177,'快递运费模板删除','trade:delivery:express-template:delete',3,4,2173,'','','',NULL,0,0x01,0x01,0x01,'','2023-05-20 06:49:53','','2024-01-13 20:24:56',0x01),(2178,'快递运费模板导出','trade:delivery:express-template:export',3,5,2173,'','','',NULL,0,0x01,0x01,0x01,'','2023-05-20 06:49:53','','2024-01-13 20:24:53',0x01),(2179,'门店管理','',2,1,2166,'pick-up-store','ep:basketball','mall/trade/delivery/pickUpStore/index','PickUpStore',0,0x01,0x01,0x01,'1','2023-05-25 10:50:00','1','2024-01-13 20:24:37',0x01),(2180,'自提门店查询','trade:delivery:pick-up-store:query',3,1,2179,'','','',NULL,0,0x01,0x01,0x01,'','2023-05-25 10:53:29','','2024-01-13 20:24:33',0x01),(2181,'自提门店创建','trade:delivery:pick-up-store:create',3,2,2179,'','','',NULL,0,0x01,0x01,0x01,'','2023-05-25 10:53:29','','2024-01-13 20:24:30',0x01),(2182,'自提门店更新','trade:delivery:pick-up-store:update',3,3,2179,'','','',NULL,0,0x01,0x01,0x01,'','2023-05-25 10:53:29','','2024-01-13 20:24:27',0x01),(2183,'自提门店删除','trade:delivery:pick-up-store:delete',3,4,2179,'','','',NULL,0,0x01,0x01,0x01,'','2023-05-25 10:53:29','','2024-01-13 20:23:58',0x01),(2184,'自提门店导出','trade:delivery:pick-up-store:export',3,5,2179,'','','',NULL,0,0x01,0x01,0x01,'','2023-05-25 10:53:29','','2024-01-13 20:23:55',0x01),(2209,'秒杀活动','',2,3,2030,'seckill','ep:place','','',0,0x01,0x01,0x01,'1','2023-06-24 17:39:13','1','2024-01-13 20:20:01',0x01),(2262,'会员中心','',1,55,0,'/member','ep:bicycle',NULL,NULL,0,0x01,0x01,0x01,'1','2023-06-10 00:42:03','1','2024-01-13 20:43:02',0x01),(2275,'会员配置','',2,0,2262,'config','fa:archive','member/config/index','MemberConfig',0,0x01,0x01,0x01,'','2023-06-10 02:07:44','1','2024-01-13 20:41:09',0x01),(2276,'积分设置查询','point:config:query',3,1,2275,'','','',NULL,0,0x01,0x01,0x01,'','2023-06-10 02:07:44','','2024-01-13 20:41:05',0x01),(2277,'积分设置创建','point:config:save',3,2,2275,'','','','',0,0x01,0x01,0x01,'','2023-06-10 02:07:44','1','2024-01-13 20:41:02',0x01),(2281,'签到配置','',2,2,2300,'config','ep:calendar','member/signin/config/index','SignInConfig',0,0x01,0x01,0x01,'','2023-06-10 03:26:12','1','2024-01-13 20:38:12',0x01),(2282,'积分签到规则查询','point:sign-in-config:query',3,1,2281,'','','',NULL,0,0x01,0x01,0x01,'','2023-06-10 03:26:12','','2024-01-13 20:38:09',0x01),(2283,'积分签到规则创建','point:sign-in-config:create',3,2,2281,'','','',NULL,0,0x01,0x01,0x01,'','2023-06-10 03:26:12','','2024-01-13 20:38:06',0x01),(2284,'积分签到规则更新','point:sign-in-config:update',3,3,2281,'','','',NULL,0,0x01,0x01,0x01,'','2023-06-10 03:26:12','','2024-01-13 20:38:02',0x01),(2285,'积分签到规则删除','point:sign-in-config:delete',3,4,2281,'','','',NULL,0,0x01,0x01,0x01,'','2023-06-10 03:26:12','','2024-01-13 20:37:59',0x01),(2287,'会员积分','',2,10,2262,'record','fa:asterisk','member/point/record/index','PointRecord',0,0x01,0x01,0x01,'','2023-06-10 04:18:50','1','2024-01-13 20:38:28',0x01),(2288,'用户积分记录查询','point:record:query',3,1,2287,'','','',NULL,0,0x01,0x01,0x01,'','2023-06-10 04:18:50','','2024-01-13 20:38:25',0x01),(2293,'签到记录','',2,3,2300,'record','ep:chicken','member/signin/record/index','SignInRecord',0,0x01,0x01,0x01,'','2023-06-10 04:48:22','1','2024-01-13 20:37:56',0x01),(2294,'用户签到积分查询','point:sign-in-record:query',3,1,2293,'','','',NULL,0,0x01,0x01,0x01,'','2023-06-10 04:48:22','','2024-01-13 20:37:52',0x01),(2297,'用户签到积分删除','point:sign-in-record:delete',3,4,2293,'','','',NULL,0,0x01,0x01,0x01,'','2023-06-10 04:48:22','','2024-01-13 20:37:41',0x01),(2300,'会员签到','',1,11,2262,'signin','ep:alarm-clock','','',0,0x01,0x01,0x01,'1','2023-06-27 22:49:53','1','2024-01-13 20:38:15',0x01),(2301,'回调通知','',2,4,1117,'notify','example','pay/notify/index','PayNotify',0,0x01,0x01,0x01,'','2023-07-20 04:41:32','1','2024-01-13 18:37:24',0x01),(2302,'支付通知查询','pay:notify:query',3,1,2301,'','','',NULL,0,0x01,0x01,0x01,'','2023-07-20 04:41:32','','2024-01-13 18:36:59',0x01),(2303,'拼团活动','',2,3,2030,'combination','fa:group','','',0,0x01,0x01,0x01,'1','2023-08-12 17:19:54','1','2024-01-13 20:18:50',0x01),(2304,'拼团商品','',2,1,2303,'acitivity','ep:apple','mall/promotion/combination/activity/index','PromotionCombinationActivity',0,0x01,0x01,0x01,'1','2023-08-12 17:22:03','1','2024-01-13 20:18:47',0x01),(2305,'拼团活动查询','promotion:combination-activity:query',3,1,2304,'','','','',0,0x01,0x01,0x01,'1','2023-08-12 17:54:32','1','2024-01-13 20:18:43',0x01),(2306,'拼团活动创建','promotion:combination-activity:create',3,2,2304,'','','','',0,0x01,0x01,0x01,'1','2023-08-12 17:54:49','1','2024-01-13 20:18:40',0x01),(2307,'拼团活动更新','promotion:combination-activity:update',3,3,2304,'','','','',0,0x01,0x01,0x01,'1','2023-08-12 17:55:04','1','2024-01-13 20:18:36',0x01),(2308,'拼团活动删除','promotion:combination-activity:delete',3,4,2304,'','','','',0,0x01,0x01,0x01,'1','2023-08-12 17:55:23','1','2024-01-13 20:18:12',0x01),(2309,'拼团活动关闭','promotion:combination-activity:close',3,5,2304,'','','','',0,0x01,0x01,0x01,'1','2023-08-12 17:55:37','1','2024-01-13 20:18:09',0x01),(2310,'砍价活动','',2,4,2030,'bargain','ep:box','','',0,0x01,0x01,0x01,'1','2023-08-13 00:27:25','1','2024-01-13 20:17:57',0x01),(2311,'砍价商品','',2,1,2310,'activity','ep:burger','mall/promotion/bargain/activity/index','PromotionBargainActivity',0,0x01,0x01,0x01,'1','2023-08-13 00:28:49','1','2024-01-13 20:17:52',0x01),(2312,'砍价活动查询','promotion:bargain-activity:query',3,1,2311,'','','','',0,0x01,0x01,0x01,'1','2023-08-13 00:32:30','1','2024-01-13 20:17:48',0x01),(2313,'砍价活动创建','promotion:bargain-activity:create',3,2,2311,'','','','',0,0x01,0x01,0x01,'1','2023-08-13 00:32:44','1','2024-01-13 20:17:45',0x01),(2314,'砍价活动更新','promotion:bargain-activity:update',3,3,2311,'','','','',0,0x01,0x01,0x01,'1','2023-08-13 00:32:55','1','2024-01-13 20:17:41',0x01),(2315,'砍价活动删除','promotion:bargain-activity:delete',3,4,2311,'','','','',0,0x01,0x01,0x01,'1','2023-08-13 00:34:50','1','2024-01-13 20:17:37',0x01),(2316,'砍价活动关闭','promotion:bargain-activity:close',3,5,2311,'','','','',0,0x01,0x01,0x01,'1','2023-08-13 00:35:02','1','2024-01-13 20:17:32',0x01),(2317,'会员管理','',2,0,2262,'user','ep:avatar','member/user/index','MemberUser',0,0x01,0x01,0x01,'','2023-08-19 04:12:15','1','2024-01-13 20:40:51',0x01),(2318,'会员用户查询','member:user:query',3,1,2317,'','','',NULL,0,0x01,0x01,0x01,'','2023-08-19 04:12:15','','2024-01-13 20:40:48',0x01),(2319,'会员用户更新','member:user:update',3,3,2317,'','','',NULL,0,0x01,0x01,0x01,'','2023-08-19 04:12:15','','2024-01-13 20:40:45',0x01),(2320,'会员标签','',2,1,2262,'tag','ep:collection-tag','member/tag/index','MemberTag',0,0x01,0x01,0x01,'','2023-08-20 01:03:08','1','2024-01-13 20:40:24',0x01),(2321,'会员标签查询','member:tag:query',3,1,2320,'','','',NULL,0,0x01,0x01,0x01,'','2023-08-20 01:03:08','','2024-01-13 20:40:20',0x01),(2322,'会员标签创建','member:tag:create',3,2,2320,'','','',NULL,0,0x01,0x01,0x01,'','2023-08-20 01:03:08','','2024-01-13 20:40:17',0x01),(2323,'会员标签更新','member:tag:update',3,3,2320,'','','',NULL,0,0x01,0x01,0x01,'','2023-08-20 01:03:08','','2024-01-13 20:40:13',0x01),(2324,'会员标签删除','member:tag:delete',3,4,2320,'','','',NULL,0,0x01,0x01,0x01,'','2023-08-20 01:03:08','','2024-01-13 20:40:02',0x01),(2325,'会员等级','',2,2,2262,'level','fa:level-up','member/level/index','MemberLevel',0,0x01,0x01,0x01,'','2023-08-22 12:41:01','1','2024-01-13 20:39:58',0x01),(2326,'会员等级查询','member:level:query',3,1,2325,'','','',NULL,0,0x01,0x01,0x01,'','2023-08-22 12:41:02','','2024-01-13 20:39:54',0x01),(2327,'会员等级创建','member:level:create',3,2,2325,'','','',NULL,0,0x01,0x01,0x01,'','2023-08-22 12:41:02','','2024-01-13 20:39:50',0x01),(2328,'会员等级更新','member:level:update',3,3,2325,'','','',NULL,0,0x01,0x01,0x01,'','2023-08-22 12:41:02','','2024-01-13 20:38:58',0x01),(2329,'会员等级删除','member:level:delete',3,4,2325,'','','',NULL,0,0x01,0x01,0x01,'','2023-08-22 12:41:02','','2024-01-13 20:38:55',0x01),(2330,'会员分组','',2,3,2262,'group','fa:group','member/group/index','MemberGroup',0,0x01,0x01,0x01,'','2023-08-22 13:50:06','1','2024-01-13 20:38:48',0x01),(2331,'用户分组查询','member:group:query',3,1,2330,'','','',NULL,0,0x01,0x01,0x01,'','2023-08-22 13:50:06','','2024-01-13 20:38:45',0x01),(2332,'用户分组创建','member:group:create',3,2,2330,'','','',NULL,0,0x01,0x01,0x01,'','2023-08-22 13:50:06','','2024-01-13 20:38:41',0x01),(2333,'用户分组更新','member:group:update',3,3,2330,'','','',NULL,0,0x01,0x01,0x01,'','2023-08-22 13:50:06','','2024-01-13 20:38:38',0x01),(2334,'用户分组删除','member:group:delete',3,4,2330,'','','',NULL,0,0x01,0x01,0x01,'','2023-08-22 13:50:06','','2024-01-13 20:38:34',0x01),(2335,'用户等级修改','member:user:update-level',3,5,2317,'','','',NULL,0,0x01,0x01,0x01,'','2023-08-23 16:49:05','','2024-01-13 20:40:42',0x01),(2336,'商品评论','',2,5,2000,'comment','ep:comment','mall/product/comment/index','ProductComment',0,0x01,0x01,0x01,'1','2023-08-26 11:03:00','1','2024-01-13 20:26:47',0x01),(2337,'评论查询','product:comment:query',3,1,2336,'','','','',0,0x01,0x01,0x01,'1','2023-08-26 11:04:01','1','2024-01-13 20:26:44',0x01),(2338,'添加自评','product:comment:create',3,2,2336,'','','','',0,0x01,0x01,0x01,'1','2023-08-26 11:04:23','1','2024-01-13 20:26:41',0x01),(2339,'商家回复','product:comment:update',3,3,2336,'','','','',0,0x01,0x01,0x01,'1','2023-08-26 11:04:37','1','2024-01-13 20:26:38',0x01),(2340,'显隐评论','product:comment:update',3,4,2336,'','','','',0,0x01,0x01,0x01,'1','2023-08-26 11:04:55','1','2024-01-13 20:26:34',0x01),(2341,'优惠劵发送','promotion:coupon:send',3,2,2038,'','','','',0,0x01,0x01,0x01,'1','2023-09-02 00:03:14','1','2024-01-13 20:20:34',0x01),(2342,'交易配置','',2,0,2072,'config','ep:setting','trade/config/index','TradeConfig',0,0x01,0x01,0x01,'','2023-09-28 02:46:22','1','2024-01-13 20:26:19',0x01),(2343,'交易中心配置查询','trade:config:query',3,1,2342,'','','',NULL,0,0x01,0x01,0x01,'','2023-09-28 02:46:22','','2024-01-13 20:26:16',0x01),(2344,'交易中心配置保存','trade:config:save',3,2,2342,'','','',NULL,0,0x01,0x01,0x01,'','2023-09-28 02:46:22','','2024-01-13 20:26:12',0x01),(2345,'分销管理','',1,4,2072,'brokerage','fa-solid:project-diagram','','',0,0x01,0x01,0x01,'','2023-09-28 02:46:22','1','2024-01-13 20:23:16',0x01),(2346,'分销用户','',2,0,2345,'brokerage-user','fa-solid:user-tie','trade/brokerage/user/index','TradeBrokerageUser',0,0x01,0x01,0x01,'','2023-09-28 02:46:22','','2024-01-13 20:23:12',0x01),(2347,'分销用户查询','trade:brokerage-user:query',3,1,2346,'','','',NULL,0,0x01,0x01,0x01,'','2023-09-28 02:46:22','','2024-01-13 20:23:09',0x01),(2348,'分销用户推广人查询','trade:brokerage-user:user-query',3,2,2346,'','','',NULL,0,0x01,0x01,0x01,'','2023-09-28 02:46:22','','2024-01-13 20:23:06',0x01),(2349,'分销用户推广订单查询','trade:brokerage-user:order-query',3,3,2346,'','','',NULL,0,0x01,0x01,0x01,'','2023-09-28 02:46:22','','2024-01-13 20:23:03',0x01),(2350,'分销用户修改推广资格','trade:brokerage-user:update-brokerage-enable',3,4,2346,'','','',NULL,0,0x01,0x01,0x01,'','2023-09-28 02:46:22','','2024-01-13 20:23:00',0x01),(2351,'分销用户修改推广员','trade:brokerage-user:update-bind-user',3,5,2346,'','','',NULL,0,0x01,0x01,0x01,'','2023-09-28 02:46:22','','2024-01-13 20:22:58',0x01),(2352,'分销用户清除推广员','trade:brokerage-user:clear-bind-user',3,6,2346,'','','',NULL,0,0x01,0x01,0x01,'','2023-09-28 02:46:22','','2024-01-13 20:22:55',0x01),(2353,'佣金记录','',2,1,2345,'brokerage-record','fa:money','trade/brokerage/record/index','TradeBrokerageRecord',0,0x01,0x01,0x01,'','2023-09-28 02:46:22','','2024-01-13 20:22:50',0x01),(2354,'佣金记录查询','trade:brokerage-record:query',3,1,2353,'','','',NULL,0,0x01,0x01,0x01,'','2023-09-28 02:46:22','','2024-01-13 20:22:47',0x01),(2355,'佣金提现','',2,2,2345,'brokerage-withdraw','fa:credit-card','trade/brokerage/withdraw/index','TradeBrokerageWithdraw',0,0x01,0x01,0x01,'','2023-09-28 02:46:22','','2024-01-13 20:22:41',0x01),(2356,'佣金提现查询','trade:brokerage-withdraw:query',3,1,2355,'','','',NULL,0,0x01,0x01,0x01,'','2023-09-28 02:46:22','','2024-01-13 20:22:38',0x01),(2357,'佣金提现审核','trade:brokerage-withdraw:audit',3,2,2355,'','','',NULL,0,0x01,0x01,0x01,'','2023-09-28 02:46:22','','2024-01-13 20:22:34',0x01),(2358,'统计中心','',1,75,2362,'statistics','ep:data-line','','',0,0x01,0x01,0x01,'','2023-09-30 03:22:40','1','2024-01-13 20:12:59',0x01),(2359,'交易统计','',2,4,2358,'trade','fa-solid:credit-card','statistics/trade/index','TradeStatistics',0,0x01,0x01,0x01,'','2023-09-30 03:22:40','','2024-01-13 20:12:48',0x01),(2360,'交易统计查询','statistics:trade:query',3,1,2359,'','','',NULL,0,0x01,0x01,0x01,'','2023-09-30 03:22:40','','2024-01-13 20:12:44',0x01),(2361,'交易统计导出','statistics:trade:export',3,2,2359,'','','',NULL,0,0x01,0x01,0x01,'','2023-09-30 03:22:40','','2024-01-13 20:12:40',0x01),(2362,'商城系统','',1,59,0,'/mall','ep:shop','','',0,0x01,0x01,0x01,'1','2023-09-30 11:52:02','1','2024-01-13 20:37:28',0x01),(2363,'用户积分修改','member:user:update-point',3,6,2317,'','','',NULL,0,0x01,0x01,0x01,'','2023-10-01 14:39:43','','2024-01-13 20:40:39',0x01),(2364,'用户余额修改','member:user:update-balance',3,7,2317,'','','','',0,0x01,0x01,0x01,'','2023-10-01 14:39:43','1','2024-01-13 20:40:32',0x01),(2365,'优惠劵','',1,2,2030,'coupon','fa-solid:disease','','',0,0x01,0x01,0x01,'1','2023-10-03 12:39:15','1','2024-01-13 20:21:12',0x01),(2366,'砍价记录','',2,2,2310,'record','ep:list','mall/promotion/bargain/record/index','PromotionBargainRecord',0,0x01,0x01,0x01,'','2023-10-05 02:49:06','1','2024-01-13 20:17:15',0x01),(2367,'砍价记录查询','promotion:bargain-record:query',3,1,2366,'','','',NULL,0,0x01,0x01,0x01,'','2023-10-05 02:49:06','','2024-01-13 20:17:11',0x01),(2368,'助力记录查询','promotion:bargain-help:query',3,2,2366,'','','','',0,0x01,0x01,0x01,'1','2023-10-05 12:27:49','1','2024-01-13 20:17:08',0x01),(2369,'拼团记录','promotion:combination-record:query',2,2,2303,'record','ep:avatar','mall/promotion/combination/record/index.vue','PromotionCombinationRecord',0,0x01,0x01,0x01,'1','2023-10-08 07:10:22','1','2024-01-13 20:18:05',0x01),(2374,'会员统计','',2,2,2358,'member','ep:avatar','statistics/member/index','MemberStatistics',0,0x01,0x01,0x01,'','2023-10-11 04:39:24','1','2024-01-13 20:12:56',0x01),(2375,'会员统计查询','statistics:member:query',3,1,2374,'','','',NULL,0,0x01,0x01,0x01,'','2023-10-11 04:39:24','','2024-01-13 20:12:52',0x01),(2376,'订单核销','trade:order:pick-up',3,10,2076,'','','','',0,0x01,0x01,0x01,'1','2023-10-14 17:11:58','1','2024-01-13 20:26:01',0x01),(2377,'文章分类','',2,0,2387,'article/category','fa:certificate','mall/promotion/article/category/index','ArticleCategory',0,0x01,0x01,0x01,'','2023-10-16 01:26:18','1','2024-01-13 20:22:11',0x01),(2378,'分类查询','promotion:article-category:query',3,1,2377,'','','',NULL,0,0x01,0x01,0x01,'','2023-10-16 01:26:18','','2024-01-13 20:22:07',0x01),(2379,'分类创建','promotion:article-category:create',3,2,2377,'','','',NULL,0,0x01,0x01,0x01,'','2023-10-16 01:26:18','','2024-01-13 20:22:04',0x01),(2380,'分类更新','promotion:article-category:update',3,3,2377,'','','',NULL,0,0x01,0x01,0x01,'','2023-10-16 01:26:18','','2024-01-13 20:22:01',0x01),(2381,'分类删除','promotion:article-category:delete',3,4,2377,'','','',NULL,0,0x01,0x01,0x01,'','2023-10-16 01:26:18','','2024-01-13 20:21:58',0x01),(2382,'文章列表','',2,2,2387,'article','ep:connection','mall/promotion/article/index','Article',0,0x01,0x01,0x01,'','2023-10-16 01:26:18','1','2024-01-13 20:21:52',0x01),(2383,'文章管理查询','promotion:article:query',3,1,2382,'','','',NULL,0,0x01,0x01,0x01,'','2023-10-16 01:26:18','','2024-01-13 20:21:48',0x01),(2384,'文章管理创建','promotion:article:create',3,2,2382,'','','',NULL,0,0x01,0x01,0x01,'','2023-10-16 01:26:18','','2024-01-13 20:21:45',0x01),(2385,'文章管理更新','promotion:article:update',3,3,2382,'','','',NULL,0,0x01,0x01,0x01,'','2023-10-16 01:26:18','','2024-01-13 20:21:42',0x01),(2386,'文章管理删除','promotion:article:delete',3,4,2382,'','','',NULL,0,0x01,0x01,0x01,'','2023-10-16 01:26:18','','2024-01-13 20:21:39',0x01),(2387,'内容管理','',1,1,2030,'content','ep:collection','','',0,0x01,0x01,0x01,'1','2023-10-16 09:37:31','1','2024-01-13 20:22:15',0x01),(2388,'商城首页','',2,1,2362,'home','ep:home-filled','mall/home/index','MallHome',0,0x01,0x01,0x01,'','2023-10-16 12:10:33','','2024-01-13 20:37:24',0x01),(2389,'核销订单','',2,2,2166,'pick-up-order','ep:list','mall/trade/delivery/pickUpOrder/index','PickUpOrder',0,0x01,0x01,0x01,'','2023-10-19 16:09:51','','2024-01-13 20:23:46',0x01),(2390,'优惠活动','',1,99,2030,'youhui','ep:aim','','',0,0x01,0x01,0x01,'1','2023-10-21 19:23:49','1','2024-01-13 20:14:16',0x01),(2391,'客户管理','',2,0,2397,'customer','fa:address-book-o','crm/customer/index','CrmCustomer',0,0x01,0x01,0x01,'','2023-10-29 09:04:21','1','2024-01-13 18:57:04',0x01),(2392,'客户查询','crm:customer:query',3,1,2391,'','','',NULL,0,0x01,0x01,0x01,'','2023-10-29 09:04:21','','2024-01-13 18:56:04',0x01),(2393,'客户创建','crm:customer:create',3,2,2391,'','','',NULL,0,0x01,0x01,0x01,'','2023-10-29 09:04:21','','2024-01-13 18:56:02',0x01),(2394,'客户更新','crm:customer:update',3,3,2391,'','','',NULL,0,0x01,0x01,0x01,'','2023-10-29 09:04:21','','2024-01-13 18:55:59',0x01),(2395,'客户删除','crm:customer:delete',3,4,2391,'','','',NULL,0,0x01,0x01,0x01,'','2023-10-29 09:04:21','','2024-01-13 18:55:55',0x01),(2396,'客户导出','crm:customer:export',3,5,2391,'','','',NULL,0,0x01,0x01,0x01,'','2023-10-29 09:04:21','','2024-01-13 18:55:52',0x01),(2397,'客户管理系统','',1,200,0,'/crm','ep:avatar','','',0,0x01,0x01,0x01,'1','2023-10-29 17:08:30','1','2024-01-13 18:57:08',0x01),(2398,'合同管理','',2,1,2397,'contract','ep:notebook','crm/contract/index','CrmContract',0,0x01,0x01,0x01,'','2023-10-29 10:50:41','1','2024-01-13 18:52:43',0x01),(2399,'合同查询','crm:contract:query',3,1,2398,'','','',NULL,0,0x01,0x01,0x01,'','2023-10-29 10:50:41','','2024-01-13 18:52:39',0x01),(2400,'合同创建','crm:contract:create',3,2,2398,'','','',NULL,0,0x01,0x01,0x01,'','2023-10-29 10:50:41','','2024-01-13 18:52:36',0x01),(2401,'合同更新','crm:contract:update',3,3,2398,'','','',NULL,0,0x01,0x01,0x01,'','2023-10-29 10:50:41','','2024-01-13 18:52:33',0x01),(2402,'合同删除','crm:contract:delete',3,4,2398,'','','',NULL,0,0x01,0x01,0x01,'','2023-10-29 10:50:41','','2024-01-13 18:52:30',0x01),(2403,'合同导出','crm:contract:export',3,5,2398,'','','',NULL,0,0x01,0x01,0x01,'','2023-10-29 10:50:41','','2024-01-13 18:52:27',0x01),(2404,'线索管理','',2,0,2397,'clue','fa:pagelines','crm/clue/index','CrmClue',0,0x01,0x01,0x01,'','2023-10-29 11:06:29','1','2024-01-13 18:55:41',0x01),(2405,'线索查询','crm:clue:query',3,1,2404,'','','',NULL,0,0x01,0x01,0x01,'','2023-10-29 11:06:29','','2024-01-13 18:55:36',0x01),(2406,'线索创建','crm:clue:create',3,2,2404,'','','',NULL,0,0x01,0x01,0x01,'','2023-10-29 11:06:29','','2024-01-13 18:55:33',0x01),(2407,'线索更新','crm:clue:update',3,3,2404,'','','',NULL,0,0x01,0x01,0x01,'','2023-10-29 11:06:29','','2024-01-13 18:55:30',0x01),(2408,'线索删除','crm:clue:delete',3,4,2404,'','','',NULL,0,0x01,0x01,0x01,'','2023-10-29 11:06:29','','2024-01-13 18:55:28',0x01),(2409,'线索导出','crm:clue:export',3,5,2404,'','','',NULL,0,0x01,0x01,0x01,'','2023-10-29 11:06:29','','2024-01-13 18:55:24',0x01),(2410,'商机管理','',2,0,2397,'business','fa:bus','crm/business/index','CrmBusiness',0,0x01,0x01,0x01,'','2023-10-29 11:12:35','1','2024-01-13 18:55:18',0x01),(2411,'商机查询','crm:business:query',3,1,2410,'','','',NULL,0,0x01,0x01,0x01,'','2023-10-29 11:12:35','','2024-01-13 18:55:15',0x01),(2412,'商机创建','crm:business:create',3,2,2410,'','','',NULL,0,0x01,0x01,0x01,'','2023-10-29 11:12:35','','2024-01-13 18:55:10',0x01),(2413,'商机更新','crm:business:update',3,3,2410,'','','',NULL,0,0x01,0x01,0x01,'','2023-10-29 11:12:35','','2024-01-13 18:55:07',0x01),(2414,'商机删除','crm:business:delete',3,4,2410,'','','',NULL,0,0x01,0x01,0x01,'','2023-10-29 11:12:35','','2024-01-13 18:55:04',0x01),(2415,'商机导出','crm:business:export',3,5,2410,'','','',NULL,0,0x01,0x01,0x01,'','2023-10-29 11:12:35','','2024-01-13 18:55:00',0x01),(2416,'联系人管理','',2,0,2397,'contact','fa:address-book-o','crm/contact/index','Contact',0,0x01,0x01,0x01,'','2023-10-29 11:14:56','1','2024-01-13 18:54:47',0x01),(2417,'联系人查询','crm:contact:query',3,1,2416,'','','',NULL,0,0x01,0x01,0x01,'','2023-10-29 11:14:56','','2024-01-13 18:54:44',0x01),(2418,'联系人创建','crm:contact:create',3,2,2416,'','','',NULL,0,0x01,0x01,0x01,'','2023-10-29 11:14:56','','2024-01-13 18:54:42',0x01),(2419,'联系人更新','crm:contact:update',3,3,2416,'','','',NULL,0,0x01,0x01,0x01,'','2023-10-29 11:14:56','','2024-01-13 18:54:39',0x01),(2420,'联系人删除','crm:contact:delete',3,4,2416,'','','',NULL,0,0x01,0x01,0x01,'','2023-10-29 11:14:56','','2024-01-13 18:54:36',0x01),(2421,'联系人导出','crm:contact:export',3,5,2416,'','','',NULL,0,0x01,0x01,0x01,'','2023-10-29 11:14:56','','2024-01-13 18:54:33',0x01),(2422,'回款管理','',2,0,2397,'receivable','ep:money','crm/receivable/index','CrmReceivable',0,0x01,0x01,0x01,'','2023-10-29 11:18:09','1','2024-01-13 18:53:35',0x01),(2423,'回款管理查询','crm:receivable:query',3,1,2422,'','','',NULL,0,0x01,0x01,0x01,'','2023-10-29 11:18:09','','2024-01-13 18:53:31',0x01),(2424,'回款管理创建','crm:receivable:create',3,2,2422,'','','',NULL,0,0x01,0x01,0x01,'','2023-10-29 11:18:09','','2024-01-13 18:53:28',0x01),(2425,'回款管理更新','crm:receivable:update',3,3,2422,'','','',NULL,0,0x01,0x01,0x01,'','2023-10-29 11:18:09','','2024-01-13 18:53:24',0x01),(2426,'回款管理删除','crm:receivable:delete',3,4,2422,'','','',NULL,0,0x01,0x01,0x01,'','2023-10-29 11:18:09','','2024-01-13 18:53:20',0x01),(2427,'回款管理导出','crm:receivable:export',3,5,2422,'','','',NULL,0,0x01,0x01,0x01,'','2023-10-29 11:18:09','','2024-01-13 18:53:17',0x01),(2428,'回款计划管理','',2,0,2397,'receivable-plan','fa:money','crm/receivablePlan/index','CrmReceivablePlan',0,0x01,0x01,0x01,'','2023-10-29 11:18:09','1','2024-01-13 18:53:07',0x01),(2429,'回款计划查询','crm:receivable-plan:query',3,1,2428,'','','',NULL,0,0x01,0x01,0x01,'','2023-10-29 11:18:09','','2024-01-13 18:53:03',0x01),(2430,'回款计划创建','crm:receivable-plan:create',3,2,2428,'','','',NULL,0,0x01,0x01,0x01,'','2023-10-29 11:18:09','','2024-01-13 18:53:00',0x01),(2431,'回款计划更新','crm:receivable-plan:update',3,3,2428,'','','',NULL,0,0x01,0x01,0x01,'','2023-10-29 11:18:09','','2024-01-13 18:52:58',0x01),(2432,'回款计划删除','crm:receivable-plan:delete',3,4,2428,'','','',NULL,0,0x01,0x01,0x01,'','2023-10-29 11:18:09','','2024-01-13 18:52:54',0x01),(2433,'回款计划导出','crm:receivable-plan:export',3,5,2428,'','','',NULL,0,0x01,0x01,0x01,'','2023-10-29 11:18:09','','2024-01-13 18:52:50',0x01),(2434,'核销订单','',2,2,2166,'pick-up-order','ep:list','mall/trade/delivery/pickUpOrder/index','PickUpOrder',0,0x01,0x01,0x01,'','2023-10-29 14:19:25','','2024-01-13 20:23:43',0x01),(2435,'商城装修','',2,20,2030,'diy-template','fa6-solid:brush','mall/promotion/diy/template/index','DiyTemplate',0,0x01,0x01,0x01,'','2023-10-29 14:19:25','','2024-01-13 20:16:58',0x01),(2436,'装修模板','',2,1,2435,'diy-template','fa6-solid:brush','mall/promotion/diy/template/index','DiyTemplate',0,0x01,0x01,0x01,'','2023-10-29 14:19:25','','2024-01-13 20:16:54',0x01),(2437,'装修模板查询','promotion:diy-template:query',3,1,2436,'','','',NULL,0,0x01,0x01,0x01,'','2023-10-29 14:19:25','','2024-01-13 20:16:50',0x01),(2438,'装修模板创建','promotion:diy-template:create',3,2,2436,'','','',NULL,0,0x01,0x01,0x01,'','2023-10-29 14:19:25','','2024-01-13 20:16:47',0x01),(2439,'装修模板更新','promotion:diy-template:update',3,3,2436,'','','',NULL,0,0x01,0x01,0x01,'','2023-10-29 14:19:25','','2024-01-13 20:16:43',0x01),(2440,'装修模板删除','promotion:diy-template:delete',3,4,2436,'','','',NULL,0,0x01,0x01,0x01,'','2023-10-29 14:19:25','','2024-01-13 20:16:40',0x01),(2441,'装修模板使用','promotion:diy-template:use',3,5,2436,'','','',NULL,0,0x01,0x01,0x01,'','2023-10-29 14:19:25','','2024-01-13 20:16:37',0x01),(2442,'装修页面','',2,2,2435,'diy-page','foundation:page-edit','mall/promotion/diy/page/index','DiyPage',0,0x01,0x01,0x01,'','2023-10-29 14:19:25','','2024-01-13 20:14:46',0x01),(2443,'装修页面查询','promotion:diy-page:query',3,1,2442,'','','',NULL,0,0x01,0x01,0x01,'','2023-10-29 14:19:25','','2024-01-13 20:14:40',0x01),(2444,'装修页面创建','promotion:diy-page:create',3,2,2442,'','','',NULL,0,0x01,0x01,0x01,'','2023-10-29 14:19:26','','2024-01-13 20:14:35',0x01),(2445,'装修页面更新','promotion:diy-page:update',3,3,2442,'','','',NULL,0,0x01,0x01,0x01,'','2023-10-29 14:19:26','','2024-01-13 20:14:32',0x01),(2446,'装修页面删除','promotion:diy-page:delete',3,4,2442,'','','',NULL,0,0x01,0x01,0x01,'','2023-10-29 14:19:26','','2024-01-13 20:14:28',0x01),(2447,'三方登录','',1,10,1,'social','fa:500px','','',0,0x01,0x01,0x01,'1','2023-11-04 12:12:01','1','2024-05-15 22:21:20',0x00),(2448,'三方应用','',2,1,2447,'client','ep:set-up','views/system/social/client/index.vue','SocialClient',0,0x01,0x01,0x01,'1','2023-11-04 12:17:19','1','2024-05-15 22:21:20',0x00),(2449,'三方应用查询','system:social-client:query',3,1,2448,'','','','',0,0x01,0x01,0x01,'1','2023-11-04 12:43:12','1','2024-05-15 22:21:20',0x00),(2450,'三方应用创建','system:social-client:create',3,2,2448,'','','','',0,0x01,0x01,0x01,'1','2023-11-04 12:43:58','1','2024-05-15 22:21:20',0x00),(2451,'三方应用更新','system:social-client:update',3,3,2448,'','','','',0,0x01,0x01,0x01,'1','2023-11-04 12:44:27','1','2024-05-15 22:21:20',0x00),(2452,'三方应用删除','system:social-client:delete',3,4,2448,'','','','',0,0x01,0x01,0x01,'1','2023-11-04 12:44:43','1','2024-05-15 22:21:20',0x00),(2453,'三方用户','system:social-user:query',2,2,2447,'user','ep:avatar','system/social/user/index.vue','SocialUser',0,0x01,0x01,0x01,'1','2023-11-04 14:01:05','1','2024-05-15 22:21:20',0x00),(2472,'主子表（内嵌）','',2,12,1070,'demo03-inner','fa:power-off','infra/demo/demo03/inner/index','Demo03StudentInner',0,0x01,0x01,0x01,'','2023-11-13 04:39:51','1','2023-11-16 23:53:46',0x00),(2478,'单表（增删改查）','',2,1,1070,'demo01-contact','ep:bicycle','infra/demo/demo01/index','Demo01Contact',0,0x01,0x01,0x01,'','2023-11-15 14:42:30','1','2023-11-16 20:34:40',0x00),(2479,'示例联系人查询','infra:demo01-contact:query',3,1,2478,'','','',NULL,0,0x01,0x01,0x01,'','2023-11-15 14:42:30','','2023-11-15 14:42:30',0x00),(2480,'示例联系人创建','infra:demo01-contact:create',3,2,2478,'','','',NULL,0,0x01,0x01,0x01,'','2023-11-15 14:42:30','','2023-11-15 14:42:30',0x00),(2481,'示例联系人更新','infra:demo01-contact:update',3,3,2478,'','','',NULL,0,0x01,0x01,0x01,'','2023-11-15 14:42:30','','2023-11-15 14:42:30',0x00),(2482,'示例联系人删除','infra:demo01-contact:delete',3,4,2478,'','','',NULL,0,0x01,0x01,0x01,'','2023-11-15 14:42:30','','2023-11-15 14:42:30',0x00),(2483,'示例联系人导出','infra:demo01-contact:export',3,5,2478,'','','',NULL,0,0x01,0x01,0x01,'','2023-11-15 14:42:30','','2023-11-15 14:42:30',0x00),(2484,'树表（增删改查）','',2,2,1070,'demo02-category','fa:tree','infra/demo/demo02/index','Demo02Category',0,0x01,0x01,0x01,'','2023-11-16 12:18:27','1','2023-11-16 20:35:01',0x00),(2485,'示例分类查询','infra:demo02-category:query',3,1,2484,'','','',NULL,0,0x01,0x01,0x01,'','2023-11-16 12:18:27','','2023-11-16 12:18:27',0x00),(2486,'示例分类创建','infra:demo02-category:create',3,2,2484,'','','',NULL,0,0x01,0x01,0x01,'','2023-11-16 12:18:27','','2023-11-16 12:18:27',0x00),(2487,'示例分类更新','infra:demo02-category:update',3,3,2484,'','','',NULL,0,0x01,0x01,0x01,'','2023-11-16 12:18:27','','2023-11-16 12:18:27',0x00),(2488,'示例分类删除','infra:demo02-category:delete',3,4,2484,'','','',NULL,0,0x01,0x01,0x01,'','2023-11-16 12:18:27','','2023-11-16 12:18:27',0x00),(2489,'示例分类导出','infra:demo02-category:export',3,5,2484,'','','',NULL,0,0x01,0x01,0x01,'','2023-11-16 12:18:27','','2023-11-16 12:18:27',0x00),(2490,'主子表（标准）','',2,10,1070,'demo03-normal','fa:battery-3','infra/demo/demo03/normal/index','Demo03StudentNormal',0,0x01,0x01,0x01,'','2023-11-16 12:53:37','1','2023-11-16 23:10:03',0x00),(2491,'学生查询','infra:demo03-student:query',3,1,2490,'','','',NULL,0,0x01,0x01,0x01,'','2023-11-16 12:53:37','','2023-11-16 12:53:37',0x00),(2492,'学生创建','infra:demo03-student:create',3,2,2490,'','','',NULL,0,0x01,0x01,0x01,'','2023-11-16 12:53:37','','2023-11-16 12:53:37',0x00),(2493,'学生更新','infra:demo03-student:update',3,3,2490,'','','',NULL,0,0x01,0x01,0x01,'','2023-11-16 12:53:37','','2023-11-16 12:53:37',0x00),(2494,'学生删除','infra:demo03-student:delete',3,4,2490,'','','',NULL,0,0x01,0x01,0x01,'','2023-11-16 12:53:37','','2023-11-16 12:53:37',0x00),(2495,'学生导出','infra:demo03-student:export',3,5,2490,'','','',NULL,0,0x01,0x01,0x01,'','2023-11-16 12:53:37','','2023-11-16 12:53:37',0x00),(2497,'主子表（ERP）','',2,11,1070,'demo03-erp','ep:calendar','infra/demo/demo03/erp/index','Demo03StudentERP',0,0x01,0x01,0x01,'','2023-11-16 15:50:59','1','2023-11-17 13:19:56',0x00),(2516,'客户公海配置','',2,0,2524,'customer-pool-config','ep:data-analysis','crm/config/customerPoolConfig/index','CrmCustomerPoolConfig',0,0x01,0x01,0x01,'','2023-11-18 13:33:31','1','2024-01-13 18:48:43',0x01),(2517,'客户公海配置保存','crm:customer-pool-config:update',3,1,2516,'','','',NULL,0,0x01,0x01,0x01,'','2023-11-18 13:33:31','','2024-01-13 18:48:38',0x01),(2518,'客户限制配置','',2,0,2524,'customer-limit-config','ep:avatar','crm/config/customerLimitConfig/index','CrmCustomerLimitConfig',0,0x01,0x01,0x01,'','2023-11-18 13:33:53','1','2024-01-13 18:48:28',0x01),(2519,'客户限制配置查询','crm:customer-limit-config:query',3,1,2518,'','','',NULL,0,0x01,0x01,0x01,'','2023-11-18 13:33:53','','2024-01-13 18:48:23',0x01),(2520,'客户限制配置创建','crm:customer-limit-config:create',3,2,2518,'','','',NULL,0,0x01,0x01,0x01,'','2023-11-18 13:33:53','','2024-01-13 18:48:20',0x01),(2521,'客户限制配置更新','crm:customer-limit-config:update',3,3,2518,'','','',NULL,0,0x01,0x01,0x01,'','2023-11-18 13:33:53','','2024-01-13 18:48:17',0x01),(2522,'客户限制配置删除','crm:customer-limit-config:delete',3,4,2518,'','','',NULL,0,0x01,0x01,0x01,'','2023-11-18 13:33:53','','2024-01-13 18:48:13',0x01),(2523,'客户限制配置导出','crm:customer-limit-config:export',3,5,2518,'','','',NULL,0,0x01,0x01,0x01,'','2023-11-18 13:33:53','','2024-01-13 18:48:09',0x01),(2524,'系统配置','',1,99,2397,'config','ep:connection','','',0,0x01,0x01,0x01,'1','2023-11-18 21:58:00','1','2024-01-13 18:48:46',0x01),(2525,'WebSocket 测试','',2,7,2,'websocket','ep:connection','infra/webSocket/index','InfraWebSocket',0,0x01,0x01,0x01,'1','2023-11-23 19:41:55','1','2023-11-24 19:22:30',0x00),(503880382472261,'租户菜单','',2,0,1224,'menu','ep:box','system/tenantMenu/index','SystemTenantMenu',0,0x01,0x01,0x01,'1','2024-01-13 21:54:34','1','2024-01-13 21:54:34',0x00),(503880696234053,'租户菜单查询','system:tenant-menu:query',3,0,503880382472261,'','','','',0,0x01,0x01,0x01,'1','2024-01-13 21:55:50','1','2024-01-13 21:55:50',0x00),(503881088811077,'租户菜单创建','system:tenant-menu:create',3,0,503880382472261,'','','','',0,0x01,0x01,0x01,'1','2024-01-13 21:57:26','1','2024-01-13 21:57:26',0x00),(503881169776709,'租户菜单更新','system:tenant-menu:update',3,0,503880382472261,'','','','',0,0x01,0x01,0x01,'1','2024-01-13 21:57:46','1','2024-01-13 21:57:46',0x00),(503881258569797,'租户菜单删除','system:tenant-menu:delete',3,0,503880382472261,'','','','',0,0x01,0x01,0x01,'1','2024-01-13 21:58:07','1','2024-01-13 21:58:07',0x00),(503881708249157,'应用市场','',1,11,0,'/plug','ep:apple','','',0,0x01,0x01,0x01,'1','2024-01-13 21:59:57','1','2024-01-13 21:59:57',0x00),(503882569039941,'应用管理','',2,0,503881708249157,'plugApp','ep:briefcase','plug/plugApp/index','PlugApp',0,0x01,0x01,0x01,'1','2024-01-13 22:03:27','1','2024-01-13 22:03:27',0x00),(503882748592197,'应用管理查询','plug:plug-app:query',3,0,503882569039941,'','','','',0,0x01,0x01,0x01,'1','2024-01-13 22:04:11','1','2024-01-13 22:04:11',0x00),(503882860208197,'应用管理创建','plug:plug-app:create',3,0,503882569039941,'','','','',0,0x01,0x01,0x01,'1','2024-01-13 22:04:38','1','2024-01-13 22:04:38',0x00),(503882981924933,'应用管理更新','plug:plug-app:update',3,0,503882569039941,'','','','',0,0x01,0x01,0x01,'1','2024-01-13 22:05:08','1','2024-01-13 22:05:08',0x00),(503883149041733,'应用管理导出','plug:plug-app:export',3,0,503882569039941,'','','','',0,0x01,0x01,0x01,'1','2024-01-13 22:05:49','1','2024-01-13 22:05:49',0x00),(503883679580229,'应用订单','',2,0,503881708249157,'plugOrder','ep:cellphone','plug/plugOrder/index','PlugOrder',0,0x01,0x01,0x01,'1','2024-01-13 22:07:58','1','2024-01-13 22:07:58',0x00),(503883828191301,'应用订单查询','plug:plug-order:query',3,0,503883679580229,'','','','',0,0x01,0x01,0x01,'1','2024-01-13 22:08:35','1','2024-01-13 22:08:35',0x00),(503883964813381,'应用订单审核','plug:plug-order:audit',3,0,503883679580229,'','','','',0,0x01,0x01,0x01,'1','2024-01-13 22:09:08','1','2024-01-13 22:09:08',0x00),(505303413260357,'应用管理菜单','plug:plug-app:menu',3,0,503882569039941,'','','','',0,0x01,0x01,0x01,'1','2024-01-17 22:24:53','1','2024-01-17 22:24:53',0x00),(506900000000001,'应用版本','',2,9,1,'app-release','ep:cellphone','system/appRelease/index','SystemAppRelease',0,0x01,0x01,0x01,'1','2026-09-18 13:41:50','1','2026-09-19 13:28:14',0x00),(506900000000002,'应用版本查询','system:app-release:query',3,1,506900000000001,'','','',NULL,0,0x01,0x01,0x01,'1','2026-09-18 13:41:50','1','2026-09-18 13:41:50',0x00),(506900000000003,'应用版本创建','system:app-release:create',3,2,506900000000001,'','','',NULL,0,0x01,0x01,0x01,'1','2026-09-18 13:41:50','1','2026-09-18 13:41:50',0x00),(506900000000004,'应用版本更新','system:app-release:update',3,3,506900000000001,'','','',NULL,0,0x01,0x01,0x01,'1','2026-09-18 13:41:50','1','2026-09-18 13:41:50',0x00),(506900000000005,'应用版本删除','system:app-release:delete',3,4,506900000000001,'','','',NULL,0,0x01,0x01,0x01,'1','2026-09-18 13:41:50','1','2026-09-18 13:41:50',0x00),(506900000000006,'应用版本发布','system:app-release:publish',3,5,506900000000001,'','','',NULL,0,0x01,0x01,0x01,'1','2026-09-18 13:41:50','1','2026-09-18 13:41:50',0x00),(506900000000007,'应用版本暂停','system:app-release:pause',3,6,506900000000001,'','','',NULL,0,0x01,0x01,0x01,'1','2026-09-18 13:41:50','1','2026-09-18 13:41:50',0x00),(506900000000010,'斗图表情','',2,10,1,'im-meme','ep:picture-filled','system/imMeme/index','SystemImMeme',0,0x01,0x01,0x01,'1','2026-12-01 22:35:58','1','2026-12-01 22:35:58',0x00),(506900000000011,'斗图表情查询','system:im-meme:query',3,1,506900000000010,'','','','',0,0x01,0x01,0x01,'1','2026-12-01 22:35:58','1','2026-12-01 22:35:58',0x00),(506900000000012,'斗图表情创建','system:im-meme:create',3,2,506900000000010,'','','','',0,0x01,0x01,0x01,'1','2026-12-01 22:35:58','1','2026-12-01 22:35:58',0x00),(506900000000013,'斗图表情更新','system:im-meme:update',3,3,506900000000010,'','','','',0,0x01,0x01,0x01,'1','2026-12-01 22:35:58','1','2026-12-01 22:35:58',0x00),(506900000000014,'斗图表情删除','system:im-meme:delete',3,4,506900000000010,'','','','',0,0x01,0x01,0x01,'1','2026-12-01 22:35:58','1','2026-12-01 22:35:58',0x00),(506900000000015,'斗图初始化导入','system:im-meme:import',3,5,506900000000010,'','','','',0,0x01,0x01,0x01,'1','2026-12-01 22:35:58','1','2026-12-01 22:35:58',0x00);
/*!40000 ALTER TABLE `platform_menu` ENABLE KEYS */;
UNLOCK TABLES;

LOCK TABLES `platform_dict_type` WRITE;
/*!40000 ALTER TABLE `platform_dict_type` DISABLE KEYS */;
INSERT INTO `platform_dict_type` (`id`, `name`, `type`, `status`, `remark`, `creator`, `create_time`, `updater`, `update_time`, `deleted`, `deleted_time`) VALUES (1,'用户性别','system_user_sex',0,NULL,'admin','2021-01-05 17:03:48','1','2022-05-16 20:29:32',0x00,NULL),(6,'参数类型','infra_config_type',0,NULL,'admin','2021-01-05 17:03:48','','2022-02-01 16:36:54',0x00,NULL),(7,'通知类型','system_notice_type',0,NULL,'admin','2021-01-05 17:03:48','','2022-02-01 16:35:26',0x00,NULL),(9,'操作类型','system_operate_type',0,NULL,'admin','2021-01-05 17:03:48','1','2022-02-16 09:32:21',0x00,NULL),(10,'系统状态','common_status',0,NULL,'admin','2021-01-05 17:03:48','','2022-02-01 16:21:28',0x00,NULL),(11,'Boolean 是否类型','infra_boolean_string',0,'boolean 转是否','','2021-01-19 03:20:08','','2022-02-01 16:37:10',0x00,NULL),(104,'登陆结果','system_login_result',0,'登陆结果','','2021-01-18 06:17:11','','2022-02-01 16:36:00',0x00,NULL),(106,'代码生成模板类型','infra_codegen_template_type',0,NULL,'','2021-02-05 07:08:06','1','2022-05-16 20:26:50',0x00,NULL),(107,'定时任务状态','infra_job_status',0,NULL,'','2021-02-07 07:44:16','','2022-02-01 16:51:11',0x00,NULL),(108,'定时任务日志状态','infra_job_log_status',0,NULL,'','2021-02-08 10:03:51','','2022-02-01 16:50:43',0x00,NULL),(109,'用户类型','user_type',0,NULL,'','2021-02-26 00:15:51','','2021-02-26 00:15:51',0x00,NULL),(110,'API 异常数据的处理状态','infra_api_error_log_process_status',0,NULL,'','2021-02-26 07:07:01','','2022-02-01 16:50:53',0x00,NULL),(111,'短信渠道编码','system_sms_channel_code',0,NULL,'1','2021-04-05 01:04:50','1','2022-02-16 02:09:08',0x00,NULL),(112,'短信模板的类型','system_sms_template_type',0,NULL,'1','2021-04-05 21:50:43','1','2022-02-01 16:35:06',0x00,NULL),(113,'短信发送状态','system_sms_send_status',0,NULL,'1','2021-04-11 20:18:03','1','2022-02-01 16:35:09',0x00,NULL),(114,'短信接收状态','system_sms_receive_status',0,NULL,'1','2021-04-11 20:27:14','1','2022-02-01 16:35:14',0x00,NULL),(115,'错误码的类型','system_error_code_type',0,NULL,'1','2021-04-21 00:06:30','1','2022-02-01 16:36:49',0x00,NULL),(116,'登陆日志的类型','system_login_type',0,'登陆日志的类型','1','2021-10-06 00:50:46','1','2022-02-01 16:35:56',0x00,NULL),(117,'OA 请假类型','bpm_oa_leave_type',0,NULL,'1','2021-09-21 22:34:33','1','2022-01-22 10:41:37',0x00,NULL),(130,'支付渠道编码类型','pay_channel_code',0,'支付渠道的编码','1','2021-12-03 10:35:08','1','2023-07-10 10:11:39',0x00,NULL),(131,'支付回调状态','pay_notify_status',0,'支付回调状态（包括退款回调）','1','2021-12-03 10:53:29','1','2023-07-19 18:09:43',0x00,NULL),(132,'支付订单状态','pay_order_status',0,'支付订单状态','1','2021-12-03 11:17:50','1','2021-12-03 11:17:50',0x00,NULL),(134,'退款订单状态','pay_refund_status',0,'退款订单状态','1','2021-12-10 16:42:50','1','2023-07-19 10:13:17',0x00,NULL),(138,'流程分类','bpm_model_category',0,'流程分类','1','2022-01-02 08:40:45','1','2022-01-02 08:40:45',0x00,NULL),(139,'流程实例的状态','bpm_process_instance_status',0,'流程实例的状态','1','2022-01-07 23:46:42','1','2022-01-07 23:46:42',0x00,NULL),(140,'流程实例的结果','bpm_process_instance_result',0,'流程实例的结果','1','2022-01-07 23:48:10','1','2022-01-07 23:48:10',0x00,NULL),(141,'流程的表单类型','bpm_model_form_type',0,'流程的表单类型','103','2022-01-11 23:50:45','103','2022-01-11 23:50:45',0x00,NULL),(142,'任务分配规则的类型','bpm_task_assign_rule_type',0,'任务分配规则的类型','103','2022-01-12 23:21:04','103','2022-01-12 15:46:10',0x00,NULL),(143,'任务分配自定义脚本','bpm_task_assign_script',0,'任务分配自定义脚本','103','2022-01-15 00:10:35','103','2022-01-15 00:10:35',0x00,NULL),(144,'代码生成的场景枚举','infra_codegen_scene',0,'代码生成的场景枚举','1','2022-02-02 13:14:45','1','2022-03-10 16:33:46',0x00,NULL),(145,'角色类型','system_role_type',0,'角色类型','1','2022-02-16 13:01:46','1','2022-02-16 13:01:46',0x00,NULL),(146,'文件存储器','infra_file_storage',0,'文件存储器','1','2022-03-15 00:24:38','1','2022-03-15 00:24:38',0x00,NULL),(147,'OAuth 2.0 授权类型','system_oauth2_grant_type',0,'OAuth 2.0 授权类型（模式）','1','2022-05-12 00:20:52','1','2022-05-11 16:25:49',0x00,NULL),(149,'商品 SPU 状态','product_spu_status',0,'商品 SPU 状态','1','2022-10-24 21:19:04','1','2022-10-24 21:19:08',0x00,NULL),(150,'优惠类型','promotion_discount_type',0,'优惠类型','1','2022-11-01 12:46:06','1','2022-11-01 12:46:06',0x00,NULL),(151,'优惠劵模板的有限期类型','promotion_coupon_template_validity_type',0,'优惠劵模板的有限期类型','1','2022-11-02 00:06:20','1','2022-11-04 00:08:26',0x00,NULL),(152,'营销的商品范围','promotion_product_scope',0,'营销的商品范围','1','2022-11-02 00:28:01','1','2022-11-02 00:28:01',0x00,NULL),(153,'优惠劵的状态','promotion_coupon_status',0,'优惠劵的状态','1','2022-11-04 00:14:49','1','2022-11-04 00:14:49',0x00,NULL),(154,'优惠劵的领取方式','promotion_coupon_take_type',0,'优惠劵的领取方式','1','2022-11-04 19:12:27','1','2022-11-04 19:12:27',0x00,NULL),(155,'促销活动的状态','promotion_activity_status',0,'促销活动的状态','1','2022-11-04 22:54:23','1','2022-11-04 22:54:23',0x00,NULL),(156,'营销的条件类型','promotion_condition_type',0,'营销的条件类型','1','2022-11-04 22:59:23','1','2022-11-04 22:59:23',0x00,NULL),(157,'交易售后状态','trade_after_sale_status',0,'交易售后状态','1','2022-11-19 20:52:56','1','2022-11-19 20:52:56',0x00,NULL),(158,'交易售后的类型','trade_after_sale_type',0,'交易售后的类型','1','2022-11-19 21:04:09','1','2022-11-19 21:04:09',0x00,NULL),(159,'交易售后的方式','trade_after_sale_way',0,'交易售后的方式','1','2022-11-19 21:39:04','1','2022-11-19 21:39:04',0x00,NULL),(160,'终端','terminal',0,'终端','1','2022-12-10 10:50:50','1','2022-12-10 10:53:11',0x00,NULL),(161,'交易订单的类型','trade_order_type',0,'交易订单的类型','1','2022-12-10 16:33:54','1','2022-12-10 16:33:54',0x00,NULL),(162,'交易订单的状态','trade_order_status',0,'交易订单的状态','1','2022-12-10 16:48:44','1','2022-12-10 16:48:44',0x00,NULL),(163,'交易订单项的售后状态','trade_order_item_after_sale_status',0,'交易订单项的售后状态','1','2022-12-10 20:58:08','1','2022-12-10 20:58:08',0x00,NULL),(164,'公众号自动回复的请求关键字匹配模式','mp_auto_reply_request_match',0,'公众号自动回复的请求关键字匹配模式','1','2023-01-16 23:29:56','1','2023-01-16 23:29:56',0x00,'1970-01-01 00:00:00'),(165,'公众号的消息类型','mp_message_type',0,'公众号的消息类型','1','2023-01-17 22:17:09','1','2023-01-17 22:17:09',0x00,'1970-01-01 00:00:00'),(166,'邮件发送状态','system_mail_send_status',0,'邮件发送状态','1','2023-01-26 09:53:13','1','2023-01-26 09:53:13',0x00,'1970-01-01 00:00:00'),(167,'站内信模版的类型','system_notify_template_type',0,'站内信模版的类型','1','2023-01-28 10:35:10','1','2023-01-28 10:35:10',0x00,'1970-01-01 00:00:00'),(168,'代码生成的前端类型','infra_codegen_front_type',0,'','1','2023-04-12 23:57:52','1','2023-04-12 23:57:52',0x00,'1970-01-01 00:00:00'),(169,'商品的单位','product_unit',0,'商品的单位','1','2023-05-24 21:23:59','1','2023-05-24 21:23:59',0x00,'1970-01-01 00:00:00'),(170,'快递计费方式','trade_delivery_express_charge_mode',0,'用于商城交易模块配送管理','1','2023-05-21 22:45:03','1','2023-05-21 22:45:03',0x00,'1970-01-01 00:00:00'),(171,'积分业务类型','member_point_biz_type',0,'','1','2023-06-10 12:15:00','1','2023-06-28 13:48:20',0x00,'1970-01-01 00:00:00'),(173,'支付通知类型','pay_notify_type',0,NULL,'1','2023-07-20 12:23:03','1','2023-07-20 12:23:03',0x00,'1970-01-01 00:00:00'),(174,'会员经验业务类型','member_experience_biz_type',0,NULL,'','2023-08-22 12:41:01','','2023-08-22 12:41:01',0x00,NULL),(175,'交易配送类型','trade_delivery_type',0,'','1','2023-08-23 00:03:14','1','2023-08-23 00:03:14',0x00,'1970-01-01 00:00:00'),(176,'分佣模式','brokerage_enabled_condition',0,NULL,'','2023-09-28 02:46:05','','2023-09-28 02:46:05',0x00,NULL),(177,'分销关系绑定模式','brokerage_bind_mode',0,NULL,'','2023-09-28 02:46:05','','2023-09-28 02:46:05',0x00,NULL),(178,'佣金提现类型','brokerage_withdraw_type',0,NULL,'','2023-09-28 02:46:05','','2023-09-28 02:46:05',0x00,NULL),(179,'佣金记录业务类型','brokerage_record_biz_type',0,NULL,'','2023-09-28 02:46:05','','2023-09-28 02:46:05',0x00,NULL),(180,'佣金记录状态','brokerage_record_status',0,NULL,'','2023-09-28 02:46:05','','2023-09-28 02:46:05',0x00,NULL),(181,'佣金提现状态','brokerage_withdraw_status',0,NULL,'','2023-09-28 02:46:05','','2023-09-28 02:46:05',0x00,NULL),(182,'佣金提现银行','brokerage_bank_name',0,NULL,'','2023-09-28 02:46:05','','2023-09-28 02:46:05',0x00,NULL),(183,'砍价记录的状态','promotion_bargain_record_status',0,'','1','2023-10-05 10:41:08','1','2023-10-05 10:41:08',0x00,'1970-01-01 00:00:00'),(184,'拼团记录的状态','promotion_combination_record_status',0,'','1','2023-10-08 07:24:25','1','2023-10-08 07:24:25',0x00,'1970-01-01 00:00:00'),(186,'客户所属行业','crm_customer_industry',0,'CRM 客户所属行业','1','2023-10-28 22:57:07','1','2023-10-28 15:11:16',0x00,NULL),(187,'客户等级','crm_customer_level',0,'CRM 客户等级','1','2023-10-28 22:59:12','1','2023-10-28 15:11:16',0x00,NULL),(188,'客户来源','crm_customer_source',0,'CRM 客户来源','1','2023-10-28 23:00:34','1','2023-10-28 15:11:16',0x00,NULL),(600,'Banner 位置','promotion_banner_position',0,'','1','2023-10-08 07:24:25','1','2023-11-04 13:04:02',0x00,'1970-01-01 00:00:00'),(601,'社交类型','system_social_type',0,'','1','2023-11-04 13:03:54','1','2023-11-04 13:03:54',0x00,'1970-01-01 00:00:00'),(604,'产品状态','crm_product_status',0,'','1','2023-10-30 21:47:59','1','2023-10-30 21:48:45',0x00,'1970-01-01 00:00:00'),(605,'CRM 数据权限的级别','crm_permission_level',0,'','1','2023-11-30 09:51:59','1','2023-11-30 09:51:59',0x00,'1970-01-01 00:00:00'),(606,'CRM 审批状态','crm_audit_status',0,'','1','2023-11-30 18:56:23','1','2023-11-30 18:56:23',0x00,'1970-01-01 00:00:00'),(609,'支付转账类型','pay_transfer_type',0,'','1','2023-10-28 16:27:18','1','2023-10-28 16:27:18',0x00,'1970-01-01 00:00:00'),(610,'转账订单状态','pay_transfer_status',0,'','1','2023-10-28 16:18:32','1','2023-10-28 16:18:32',0x00,'1970-01-01 00:00:00'),(504171413491781,'租户菜单维度','tenant_menu_dimension',0,'','1','2024-01-14 17:38:46','1','2024-01-14 17:38:46',0x00,'1970-01-01 00:00:00'),(504172157050949,'应用类型','plug_type',0,'','1','2024-01-14 17:41:48','1','2024-01-14 17:41:48',0x00,'1970-01-01 00:00:00'),(504172890992709,'应用订单状态','plug_order_status',0,'','1','2024-01-14 17:44:47','1','2024-01-14 17:44:47',0x00,'1970-01-01 00:00:00');
/*!40000 ALTER TABLE `platform_dict_type` ENABLE KEYS */;
UNLOCK TABLES;

LOCK TABLES `platform_dict_data` WRITE;
/*!40000 ALTER TABLE `platform_dict_data` DISABLE KEYS */;
INSERT INTO `platform_dict_data` (`id`, `sort`, `label`, `value`, `dict_type`, `status`, `color_type`, `css_class`, `remark`, `creator`, `create_time`, `updater`, `update_time`, `deleted`) VALUES (1,1,'男','1','system_user_sex',0,'default','A','性别男','admin','2021-01-05 17:03:48','1','2022-03-29 00:14:39',0x00),(2,2,'女','2','system_user_sex',0,'success','','性别女','admin','2021-01-05 17:03:48','1','2023-11-15 23:30:37',0x00),(8,1,'正常','1','infra_job_status',0,'success','','正常状态','admin','2021-01-05 17:03:48','1','2022-02-16 19:33:38',0x00),(9,2,'暂停','2','infra_job_status',0,'danger','','停用状态','admin','2021-01-05 17:03:48','1','2022-02-16 19:33:45',0x00),(12,1,'系统内置','1','infra_config_type',0,'danger','','参数类型 - 系统内置','admin','2021-01-05 17:03:48','1','2022-02-16 19:06:02',0x00),(13,2,'自定义','2','infra_config_type',0,'primary','','参数类型 - 自定义','admin','2021-01-05 17:03:48','1','2022-02-16 19:06:07',0x00),(14,1,'通知','1','system_notice_type',0,'success','','通知','admin','2021-01-05 17:03:48','1','2022-02-16 13:05:57',0x00),(15,2,'公告','2','system_notice_type',0,'info','','公告','admin','2021-01-05 17:03:48','1','2022-02-16 13:06:01',0x00),(16,0,'其它','0','system_operate_type',0,'default','','其它操作','admin','2021-01-05 17:03:48','1','2022-02-16 09:32:46',0x00),(17,1,'查询','1','system_operate_type',0,'info','','查询操作','admin','2021-01-05 17:03:48','1','2022-02-16 09:33:16',0x00),(18,2,'新增','2','system_operate_type',0,'primary','','新增操作','admin','2021-01-05 17:03:48','1','2022-02-16 09:33:13',0x00),(19,3,'修改','3','system_operate_type',0,'warning','','修改操作','admin','2021-01-05 17:03:48','1','2022-02-16 09:33:22',0x00),(20,4,'删除','4','system_operate_type',0,'danger','','删除操作','admin','2021-01-05 17:03:48','1','2022-02-16 09:33:27',0x00),(22,5,'导出','5','system_operate_type',0,'default','','导出操作','admin','2021-01-05 17:03:48','1','2022-02-16 09:33:32',0x00),(23,6,'导入','6','system_operate_type',0,'default','','导入操作','admin','2021-01-05 17:03:48','1','2022-02-16 09:33:35',0x00),(27,1,'开启','0','common_status',0,'primary','','开启状态','admin','2021-01-05 17:03:48','1','2022-02-16 08:00:39',0x00),(28,2,'关闭','1','common_status',0,'info','','关闭状态','admin','2021-01-05 17:03:48','1','2022-02-16 08:00:44',0x00),(29,1,'目录','1','system_menu_type',0,'','','目录','admin','2021-01-05 17:03:48','','2022-02-01 16:43:45',0x00),(30,2,'菜单','2','system_menu_type',0,'','','菜单','admin','2021-01-05 17:03:48','','2022-02-01 16:43:41',0x00),(31,3,'按钮','3','system_menu_type',0,'','','按钮','admin','2021-01-05 17:03:48','','2022-02-01 16:43:39',0x00),(32,1,'内置','1','system_role_type',0,'danger','','内置角色','admin','2021-01-05 17:03:48','1','2022-02-16 13:02:08',0x00),(33,2,'自定义','2','system_role_type',0,'primary','','自定义角色','admin','2021-01-05 17:03:48','1','2022-02-16 13:02:12',0x00),(34,1,'全部数据权限','1','system_data_scope',0,'','','全部数据权限','admin','2021-01-05 17:03:48','','2022-02-01 16:47:17',0x00),(35,2,'指定部门数据权限','2','system_data_scope',0,'','','指定部门数据权限','admin','2021-01-05 17:03:48','','2022-02-01 16:47:18',0x00),(36,3,'本部门数据权限','3','system_data_scope',0,'','','本部门数据权限','admin','2021-01-05 17:03:48','','2022-02-01 16:47:16',0x00),(37,4,'本部门及以下数据权限','4','system_data_scope',0,'','','本部门及以下数据权限','admin','2021-01-05 17:03:48','','2022-02-01 16:47:21',0x00),(38,5,'仅本人数据权限','5','system_data_scope',0,'','','仅本人数据权限','admin','2021-01-05 17:03:48','','2022-02-01 16:47:23',0x00),(39,0,'成功','0','system_login_result',0,'success','','登陆结果 - 成功','','2021-01-18 06:17:36','1','2022-02-16 13:23:49',0x00),(40,10,'账号或密码不正确','10','system_login_result',0,'primary','','登陆结果 - 账号或密码不正确','','2021-01-18 06:17:54','1','2022-02-16 13:24:27',0x00),(41,20,'用户被禁用','20','system_login_result',0,'warning','','登陆结果 - 用户被禁用','','2021-01-18 06:17:54','1','2022-02-16 13:23:57',0x00),(42,30,'验证码不存在','30','system_login_result',0,'info','','登陆结果 - 验证码不存在','','2021-01-18 06:17:54','1','2022-02-16 13:24:07',0x00),(43,31,'验证码不正确','31','system_login_result',0,'info','','登陆结果 - 验证码不正确','','2021-01-18 06:17:54','1','2022-02-16 13:24:11',0x00),(44,100,'未知异常','100','system_login_result',0,'danger','','登陆结果 - 未知异常','','2021-01-18 06:17:54','1','2022-02-16 13:24:23',0x00),(45,1,'是','true','infra_boolean_string',0,'danger','','Boolean 是否类型 - 是','','2021-01-19 03:20:55','1','2022-03-15 23:01:45',0x00),(46,1,'否','false','infra_boolean_string',0,'info','','Boolean 是否类型 - 否','','2021-01-19 03:20:55','1','2022-03-15 23:09:45',0x00),(50,1,'单表（增删改查）','1','infra_codegen_template_type',0,'','',NULL,'','2021-02-05 07:09:06','','2022-03-10 16:33:15',0x00),(51,2,'树表（增删改查）','2','infra_codegen_template_type',0,'','',NULL,'','2021-02-05 07:14:46','','2022-03-10 16:33:19',0x00),(53,0,'初始化中','0','infra_job_status',0,'primary','',NULL,'','2021-02-07 07:46:49','1','2022-02-16 19:33:29',0x00),(57,0,'运行中','0','infra_job_log_status',0,'primary','','RUNNING','','2021-02-08 10:04:24','1','2022-02-16 19:07:48',0x00),(58,1,'成功','1','infra_job_log_status',0,'success','',NULL,'','2021-02-08 10:06:57','1','2022-02-16 19:07:52',0x00),(59,2,'失败','2','infra_job_log_status',0,'warning','','失败','','2021-02-08 10:07:38','1','2022-02-16 19:07:56',0x00),(60,1,'会员','1','user_type',0,'primary','',NULL,'','2021-02-26 00:16:27','1','2022-02-16 10:22:19',0x00),(61,2,'管理员','2','user_type',0,'success','',NULL,'','2021-02-26 00:16:34','1','2022-02-16 10:22:22',0x00),(62,0,'未处理','0','infra_api_error_log_process_status',0,'primary','',NULL,'','2021-02-26 07:07:19','1','2022-02-16 20:14:17',0x00),(63,1,'已处理','1','infra_api_error_log_process_status',0,'success','',NULL,'','2021-02-26 07:07:26','1','2022-02-16 20:14:08',0x00),(64,2,'已忽略','2','infra_api_error_log_process_status',0,'danger','',NULL,'','2021-02-26 07:07:34','1','2022-02-16 20:14:14',0x00),(66,2,'阿里云','ALIYUN','system_sms_channel_code',0,'primary','',NULL,'1','2021-04-05 01:05:26','1','2022-02-16 10:09:52',0x00),(67,1,'验证码','1','system_sms_template_type',0,'warning','',NULL,'1','2021-04-05 21:50:57','1','2022-02-16 12:48:30',0x00),(68,2,'通知','2','system_sms_template_type',0,'primary','',NULL,'1','2021-04-05 21:51:08','1','2022-02-16 12:48:27',0x00),(69,0,'营销','3','system_sms_template_type',0,'danger','',NULL,'1','2021-04-05 21:51:15','1','2022-02-16 12:48:22',0x00),(70,0,'初始化','0','system_sms_send_status',0,'primary','',NULL,'1','2021-04-11 20:18:33','1','2022-02-16 10:26:07',0x00),(71,1,'发送成功','10','system_sms_send_status',0,'success','',NULL,'1','2021-04-11 20:18:43','1','2022-02-16 10:25:56',0x00),(72,2,'发送失败','20','system_sms_send_status',0,'danger','',NULL,'1','2021-04-11 20:18:49','1','2022-02-16 10:26:03',0x00),(73,3,'不发送','30','system_sms_send_status',0,'info','',NULL,'1','2021-04-11 20:19:44','1','2022-02-16 10:26:10',0x00),(74,0,'等待结果','0','system_sms_receive_status',0,'primary','',NULL,'1','2021-04-11 20:27:43','1','2022-02-16 10:28:24',0x00),(75,1,'接收成功','10','system_sms_receive_status',0,'success','',NULL,'1','2021-04-11 20:29:25','1','2022-02-16 10:28:28',0x00),(76,2,'接收失败','20','system_sms_receive_status',0,'danger','',NULL,'1','2021-04-11 20:29:31','1','2022-02-16 10:28:32',0x00),(77,0,'调试(钉钉)','DEBUG_DING_TALK','system_sms_channel_code',0,'info','',NULL,'1','2021-04-13 00:20:37','1','2022-02-16 10:10:00',0x00),(78,1,'自动生成','1','system_error_code_type',0,'warning','',NULL,'1','2021-04-21 00:06:48','1','2022-02-16 13:57:20',0x00),(79,2,'手动编辑','2','system_error_code_type',0,'primary','',NULL,'1','2021-04-21 00:07:14','1','2022-02-16 13:57:24',0x00),(80,100,'账号登录','100','system_login_type',0,'primary','','账号登录','1','2021-10-06 00:52:02','1','2022-02-16 13:11:34',0x00),(81,101,'社交登录','101','system_login_type',0,'info','','社交登录','1','2021-10-06 00:52:17','1','2022-02-16 13:11:40',0x00),(83,200,'主动登出','200','system_login_type',0,'primary','','主动登出','1','2021-10-06 00:52:58','1','2022-02-16 13:11:49',0x00),(85,202,'强制登出','202','system_login_type',0,'danger','','强制退出','1','2021-10-06 00:53:41','1','2022-02-16 13:11:57',0x00),(86,0,'病假','1','bpm_oa_leave_type',0,'primary','',NULL,'1','2021-09-21 22:35:28','1','2022-02-16 10:00:41',0x00),(87,1,'事假','2','bpm_oa_leave_type',0,'info','',NULL,'1','2021-09-21 22:36:11','1','2022-02-16 10:00:49',0x00),(88,2,'婚假','3','bpm_oa_leave_type',0,'warning','',NULL,'1','2021-09-21 22:36:38','1','2022-02-16 10:00:53',0x00),(113,1,'微信公众号支付','wx_pub','pay_channel_code',0,'success','','微信公众号支付','1','2021-12-03 10:40:24','1','2023-07-19 20:08:47',0x00),(114,2,'微信小程序支付','wx_lite','pay_channel_code',0,'success','','微信小程序支付','1','2021-12-03 10:41:06','1','2023-07-19 20:08:50',0x00),(115,3,'微信 App 支付','wx_app','pay_channel_code',0,'success','','微信 App 支付','1','2021-12-03 10:41:20','1','2023-07-19 20:08:56',0x00),(116,10,'支付宝 PC 网站支付','alipay_pc','pay_channel_code',0,'primary','','支付宝 PC 网站支付','1','2021-12-03 10:42:09','1','2023-07-19 20:09:12',0x00),(117,11,'支付宝 Wap 网站支付','alipay_wap','pay_channel_code',0,'primary','','支付宝 Wap 网站支付','1','2021-12-03 10:42:26','1','2023-07-19 20:09:16',0x00),(118,12,'支付宝 App 支付','alipay_app','pay_channel_code',0,'primary','','支付宝 App 支付','1','2021-12-03 10:42:55','1','2023-07-19 20:09:20',0x00),(119,14,'支付宝扫码支付','alipay_qr','pay_channel_code',0,'primary','','支付宝扫码支付','1','2021-12-03 10:43:10','1','2023-07-19 20:09:28',0x00),(120,10,'通知成功','10','pay_notify_status',0,'success','','通知成功','1','2021-12-03 11:02:41','1','2023-07-19 10:08:19',0x00),(121,20,'通知失败','20','pay_notify_status',0,'danger','','通知失败','1','2021-12-03 11:02:59','1','2023-07-19 10:08:21',0x00),(122,0,'等待通知','0','pay_notify_status',0,'info','','未通知','1','2021-12-03 11:03:10','1','2023-07-19 10:08:24',0x00),(123,10,'支付成功','10','pay_order_status',0,'success','','支付成功','1','2021-12-03 11:18:29','1','2023-07-19 18:04:28',0x00),(124,30,'支付关闭','30','pay_order_status',0,'info','','支付关闭','1','2021-12-03 11:18:42','1','2023-07-19 18:05:07',0x00),(125,0,'等待支付','0','pay_order_status',0,'info','','未支付','1','2021-12-03 11:18:18','1','2023-07-19 18:04:15',0x00),(600,5,'首页','1','promotion_banner_position',0,'warning','','','1','2023-10-11 07:45:24','1','2023-10-11 07:45:38',0x00),(601,4,'秒杀活动页','2','promotion_banner_position',0,'warning','','','1','2023-10-11 07:45:24','1','2023-10-11 07:45:38',0x00),(602,3,'砍价活动页','3','promotion_banner_position',0,'warning','','','1','2023-10-11 07:45:24','1','2023-10-11 07:45:38',0x00),(603,2,'限时折扣页','4','promotion_banner_position',0,'warning','','','1','2023-10-11 07:45:24','1','2023-10-11 07:45:38',0x00),(604,1,'满减送页','5','promotion_banner_position',0,'warning','','','1','2023-10-11 07:45:24','1','2023-10-11 07:45:38',0x00),(1118,0,'等待退款','0','pay_refund_status',0,'info','','等待退款','1','2021-12-10 16:44:59','1','2023-07-19 10:14:39',0x00),(1119,20,'退款失败','20','pay_refund_status',0,'danger','','退款失败','1','2021-12-10 16:45:10','1','2023-07-19 10:15:10',0x00),(1124,10,'退款成功','10','pay_refund_status',0,'success','','退款成功','1','2021-12-10 16:46:26','1','2023-07-19 10:15:00',0x00),(1125,0,'默认','1','bpm_model_category',0,'primary','','流程分类 - 默认','1','2022-01-02 08:41:11','1','2022-02-16 20:01:42',0x00),(1126,0,'OA','2','bpm_model_category',0,'success','','流程分类 - OA','1','2022-01-02 08:41:22','1','2022-02-16 20:01:50',0x00),(1127,0,'进行中','1','bpm_process_instance_status',0,'primary','','流程实例的状态 - 进行中','1','2022-01-07 23:47:22','1','2022-02-16 20:07:49',0x00),(1128,2,'已完成','2','bpm_process_instance_status',0,'success','','流程实例的状态 - 已完成','1','2022-01-07 23:47:49','1','2022-02-16 20:07:54',0x00),(1129,1,'处理中','1','bpm_process_instance_result',0,'primary','','流程实例的结果 - 处理中','1','2022-01-07 23:48:32','1','2022-02-16 09:53:26',0x00),(1130,2,'通过','2','bpm_process_instance_result',0,'success','','流程实例的结果 - 通过','1','2022-01-07 23:48:45','1','2022-02-16 09:53:31',0x00),(1131,3,'不通过','3','bpm_process_instance_result',0,'danger','','流程实例的结果 - 不通过','1','2022-01-07 23:48:55','1','2022-02-16 09:53:38',0x00),(1132,4,'已取消','4','bpm_process_instance_result',0,'info','','流程实例的结果 - 撤销','1','2022-01-07 23:49:06','1','2022-02-16 09:53:42',0x00),(1133,10,'流程表单','10','bpm_model_form_type',0,'','','流程的表单类型 - 流程表单','103','2022-01-11 23:51:30','103','2022-01-11 23:51:30',0x00),(1134,20,'业务表单','20','bpm_model_form_type',0,'','','流程的表单类型 - 业务表单','103','2022-01-11 23:51:47','103','2022-01-11 23:51:47',0x00),(1135,10,'角色','10','bpm_task_assign_rule_type',0,'info','','任务分配规则的类型 - 角色','103','2022-01-12 23:21:22','1','2022-02-16 20:06:14',0x00),(1136,20,'部门的成员','20','bpm_task_assign_rule_type',0,'primary','','任务分配规则的类型 - 部门的成员','103','2022-01-12 23:21:47','1','2022-02-16 20:05:28',0x00),(1137,21,'部门的负责人','21','bpm_task_assign_rule_type',0,'primary','','任务分配规则的类型 - 部门的负责人','103','2022-01-12 23:33:36','1','2022-02-16 20:05:31',0x00),(1138,30,'用户','30','bpm_task_assign_rule_type',0,'info','','任务分配规则的类型 - 用户','103','2022-01-12 23:34:02','1','2022-02-16 20:05:50',0x00),(1139,40,'用户组','40','bpm_task_assign_rule_type',0,'warning','','任务分配规则的类型 - 用户组','103','2022-01-12 23:34:21','1','2022-02-16 20:05:57',0x00),(1140,50,'自定义脚本','50','bpm_task_assign_rule_type',0,'danger','','任务分配规则的类型 - 自定义脚本','103','2022-01-12 23:34:43','1','2022-02-16 20:06:01',0x00),(1141,22,'岗位','22','bpm_task_assign_rule_type',0,'success','','任务分配规则的类型 - 岗位','103','2022-01-14 18:41:55','1','2022-02-16 20:05:39',0x00),(1142,10,'流程发起人','10','bpm_task_assign_script',0,'','','任务分配自定义脚本 - 流程发起人','103','2022-01-15 00:10:57','103','2022-01-15 21:24:10',0x00),(1143,20,'流程发起人的一级领导','20','bpm_task_assign_script',0,'','','任务分配自定义脚本 - 流程发起人的一级领导','103','2022-01-15 21:24:31','103','2022-01-15 21:24:31',0x00),(1144,21,'流程发起人的二级领导','21','bpm_task_assign_script',0,'','','任务分配自定义脚本 - 流程发起人的二级领导','103','2022-01-15 21:24:46','103','2022-01-15 21:24:57',0x00),(1145,1,'管理后台','1','infra_codegen_scene',0,'','','代码生成的场景枚举 - 管理后台','1','2022-02-02 13:15:06','1','2022-03-10 16:32:59',0x00),(1146,2,'用户 APP','2','infra_codegen_scene',0,'','','代码生成的场景枚举 - 用户 APP','1','2022-02-02 13:15:19','1','2022-03-10 16:33:03',0x00),(1150,1,'数据库','1','infra_file_storage',0,'default','',NULL,'1','2022-03-15 00:25:28','1','2022-03-15 00:25:28',0x00),(1151,10,'本地磁盘','10','infra_file_storage',0,'default','',NULL,'1','2022-03-15 00:25:41','1','2022-03-15 00:25:56',0x00),(1152,11,'FTP 服务器','11','infra_file_storage',0,'default','',NULL,'1','2022-03-15 00:26:06','1','2022-03-15 00:26:10',0x00),(1153,12,'SFTP 服务器','12','infra_file_storage',0,'default','',NULL,'1','2022-03-15 00:26:22','1','2022-03-15 00:26:22',0x00),(1154,20,'S3 对象存储','20','infra_file_storage',0,'default','',NULL,'1','2022-03-15 00:26:31','1','2022-03-15 00:26:45',0x00),(1155,103,'短信登录','103','system_login_type',0,'default','',NULL,'1','2022-05-09 23:57:58','1','2022-05-09 23:58:09',0x00),(1156,1,'password','password','system_oauth2_grant_type',0,'default','','密码模式','1','2022-05-12 00:22:05','1','2022-05-11 16:26:01',0x00),(1157,2,'authorization_code','authorization_code','system_oauth2_grant_type',0,'primary','','授权码模式','1','2022-05-12 00:22:59','1','2022-05-11 16:26:02',0x00),(1158,3,'implicit','implicit','system_oauth2_grant_type',0,'success','','简化模式','1','2022-05-12 00:23:40','1','2022-05-11 16:26:05',0x00),(1159,4,'client_credentials','client_credentials','system_oauth2_grant_type',0,'default','','客户端模式','1','2022-05-12 00:23:51','1','2022-05-11 16:26:08',0x00),(1160,5,'refresh_token','refresh_token','system_oauth2_grant_type',0,'info','','刷新模式','1','2022-05-12 00:24:02','1','2022-05-11 16:26:11',0x00),(1162,1,'销售中','1','product_spu_status',0,'success','','商品 SPU 状态 - 销售中','1','2022-10-24 21:19:47','1','2022-10-24 21:20:38',0x00),(1163,0,'仓库中','0','product_spu_status',0,'info','','商品 SPU 状态 - 仓库中','1','2022-10-24 21:20:54','1','2022-10-24 21:21:22',0x00),(1164,0,'回收站','-1','product_spu_status',0,'default','','商品 SPU 状态 - 回收站','1','2022-10-24 21:21:11','1','2022-10-24 21:21:11',0x00),(1165,1,'满减','1','promotion_discount_type',0,'success','','优惠类型 - 满减','1','2022-11-01 12:46:41','1','2022-11-01 12:50:11',0x00),(1166,2,'折扣','2','promotion_discount_type',0,'primary','','优惠类型 - 折扣','1','2022-11-01 12:46:51','1','2022-11-01 12:50:08',0x00),(1167,1,'固定日期','1','promotion_coupon_template_validity_type',0,'default','','优惠劵模板的有限期类型 - 固定日期','1','2022-11-02 00:07:34','1','2022-11-04 00:07:49',0x00),(1168,2,'领取之后','2','promotion_coupon_template_validity_type',0,'default','','优惠劵模板的有限期类型 - 领取之后','1','2022-11-02 00:07:54','1','2022-11-04 00:07:52',0x00),(1169,1,'通用劵','1','promotion_product_scope',0,'default','','营销的商品范围 - 全部商品参与','1','2022-11-02 00:28:22','1','2023-09-28 00:27:42',0x00),(1170,2,'商品劵','2','promotion_product_scope',0,'default','','营销的商品范围 - 指定商品参与','1','2022-11-02 00:28:34','1','2023-09-28 00:27:44',0x00),(1171,1,'未使用','1','promotion_coupon_status',0,'primary','','优惠劵的状态 - 已领取','1','2022-11-04 00:15:08','1','2023-10-03 12:54:38',0x00),(1172,2,'已使用','2','promotion_coupon_status',0,'success','','优惠劵的状态 - 已使用','1','2022-11-04 00:15:21','1','2022-11-04 19:16:08',0x00),(1173,3,'已过期','3','promotion_coupon_status',0,'info','','优惠劵的状态 - 已过期','1','2022-11-04 00:15:43','1','2022-11-04 19:16:12',0x00),(1174,1,'直接领取','1','promotion_coupon_take_type',0,'primary','','优惠劵的领取方式 - 直接领取','1','2022-11-04 19:13:00','1','2022-11-04 19:13:25',0x00),(1175,2,'指定发放','2','promotion_coupon_take_type',0,'success','','优惠劵的领取方式 - 指定发放','1','2022-11-04 19:13:13','1','2022-11-04 19:14:48',0x00),(1176,10,'未开始','10','promotion_activity_status',0,'primary','','促销活动的状态枚举 - 未开始','1','2022-11-04 22:54:49','1','2022-11-04 22:55:53',0x00),(1177,20,'进行中','20','promotion_activity_status',0,'success','','促销活动的状态枚举 - 进行中','1','2022-11-04 22:55:06','1','2022-11-04 22:55:20',0x00),(1178,30,'已结束','30','promotion_activity_status',0,'info','','促销活动的状态枚举 - 已结束','1','2022-11-04 22:55:41','1','2022-11-04 22:55:41',0x00),(1179,40,'已关闭','40','promotion_activity_status',0,'warning','','促销活动的状态枚举 - 已关闭','1','2022-11-04 22:56:10','1','2022-11-04 22:56:18',0x00),(1180,10,'满 N 元','10','promotion_condition_type',0,'primary','','营销的条件类型 - 满 N 元','1','2022-11-04 22:59:45','1','2022-11-04 22:59:45',0x00),(1181,20,'满 N 件','20','promotion_condition_type',0,'success','','营销的条件类型 - 满 N 件','1','2022-11-04 23:00:02','1','2022-11-04 23:00:02',0x00),(1182,10,'申请售后','10','trade_after_sale_status',0,'primary','','交易售后状态 - 申请售后','1','2022-11-19 20:53:33','1','2022-11-19 20:54:42',0x00),(1183,20,'商品待退货','20','trade_after_sale_status',0,'primary','','交易售后状态 - 商品待退货','1','2022-11-19 20:54:36','1','2022-11-19 20:58:58',0x00),(1184,30,'商家待收货','30','trade_after_sale_status',0,'primary','','交易售后状态 - 商家待收货','1','2022-11-19 20:56:56','1','2022-11-19 20:59:20',0x00),(1185,40,'等待退款','40','trade_after_sale_status',0,'primary','','交易售后状态 - 等待退款','1','2022-11-19 20:59:54','1','2022-11-19 21:00:01',0x00),(1186,50,'退款成功','50','trade_after_sale_status',0,'default','','交易售后状态 - 退款成功','1','2022-11-19 21:00:33','1','2022-11-19 21:00:33',0x00),(1187,61,'买家取消','61','trade_after_sale_status',0,'info','','交易售后状态 - 买家取消','1','2022-11-19 21:01:29','1','2022-11-19 21:01:29',0x00),(1188,62,'商家拒绝','62','trade_after_sale_status',0,'info','','交易售后状态 - 商家拒绝','1','2022-11-19 21:02:17','1','2022-11-19 21:02:17',0x00),(1189,63,'商家拒收货','63','trade_after_sale_status',0,'info','','交易售后状态 - 商家拒收货','1','2022-11-19 21:02:37','1','2022-11-19 21:03:07',0x00),(1190,10,'售中退款','10','trade_after_sale_type',0,'success','','交易售后的类型 - 售中退款','1','2022-11-19 21:05:05','1','2022-11-19 21:38:23',0x00),(1191,20,'售后退款','20','trade_after_sale_type',0,'primary','','交易售后的类型 - 售后退款','1','2022-11-19 21:05:32','1','2022-11-19 21:38:32',0x00),(1192,10,'仅退款','10','trade_after_sale_way',0,'primary','','交易售后的方式 - 仅退款','1','2022-11-19 21:39:19','1','2022-11-19 21:39:19',0x00),(1193,20,'退货退款','20','trade_after_sale_way',0,'success','','交易售后的方式 - 退货退款','1','2022-11-19 21:39:38','1','2022-11-19 21:39:49',0x00),(1194,10,'微信小程序','10','terminal',0,'default','','终端 - 微信小程序','1','2022-12-10 10:51:11','1','2022-12-10 10:51:57',0x00),(1195,20,'H5 网页','20','terminal',0,'default','','终端 - H5 网页','1','2022-12-10 10:51:30','1','2022-12-10 10:51:59',0x00),(1196,11,'微信公众号','11','terminal',0,'default','','终端 - 微信公众号','1','2022-12-10 10:54:16','1','2022-12-10 10:52:01',0x00),(1197,31,'苹果 App','31','terminal',0,'default','','终端 - 苹果 App','1','2022-12-10 10:54:42','1','2022-12-10 10:52:18',0x00),(1198,32,'安卓 App','32','terminal',0,'default','','终端 - 安卓 App','1','2022-12-10 10:55:02','1','2022-12-10 10:59:17',0x00),(1199,0,'普通订单','0','trade_order_type',0,'default','','交易订单的类型 - 普通订单','1','2022-12-10 16:34:14','1','2022-12-10 16:34:14',0x00),(1200,1,'秒杀订单','1','trade_order_type',0,'default','','交易订单的类型 - 秒杀订单','1','2022-12-10 16:34:26','1','2022-12-10 16:34:26',0x00),(1201,2,'拼团订单','2','trade_order_type',0,'default','','交易订单的类型 - 拼团订单','1','2022-12-10 16:34:36','1','2022-12-10 16:34:36',0x00),(1202,3,'砍价订单','3','trade_order_type',0,'default','','交易订单的类型 - 砍价订单','1','2022-12-10 16:34:48','1','2022-12-10 16:34:48',0x00),(1203,0,'待支付','0','trade_order_status',0,'default','','交易订单状态 - 待支付','1','2022-12-10 16:49:29','1','2022-12-10 16:49:29',0x00),(1204,10,'待发货','10','trade_order_status',0,'primary','','交易订单状态 - 待发货','1','2022-12-10 16:49:53','1','2022-12-10 16:51:17',0x00),(1205,20,'已发货','20','trade_order_status',0,'primary','','交易订单状态 - 已发货','1','2022-12-10 16:50:13','1','2022-12-10 16:51:31',0x00),(1206,30,'已完成','30','trade_order_status',0,'success','','交易订单状态 - 已完成','1','2022-12-10 16:50:30','1','2022-12-10 16:51:06',0x00),(1207,40,'已取消','40','trade_order_status',0,'danger','','交易订单状态 - 已取消','1','2022-12-10 16:50:50','1','2022-12-10 16:51:00',0x00),(1208,0,'未售后','0','trade_order_item_after_sale_status',0,'info','','交易订单项的售后状态 - 未售后','1','2022-12-10 20:58:42','1','2022-12-10 20:59:29',0x00),(1209,1,'售后中','1','trade_order_item_after_sale_status',0,'primary','','交易订单项的售后状态 - 售后中','1','2022-12-10 20:59:21','1','2022-12-10 20:59:21',0x00),(1210,2,'已退款','2','trade_order_item_after_sale_status',0,'success','','交易订单项的售后状态 - 已退款','1','2022-12-10 20:59:46','1','2022-12-10 20:59:46',0x00),(1211,1,'完全匹配','1','mp_auto_reply_request_match',0,'primary','','公众号自动回复的请求关键字匹配模式 - 完全匹配','1','2023-01-16 23:30:39','1','2023-01-16 23:31:00',0x00),(1212,2,'半匹配','2','mp_auto_reply_request_match',0,'success','','公众号自动回复的请求关键字匹配模式 - 半匹配','1','2023-01-16 23:30:55','1','2023-01-16 23:31:10',0x00),(1213,1,'文本','text','mp_message_type',0,'default','','公众号的消息类型 - 文本','1','2023-01-17 22:17:32','1','2023-01-17 22:17:39',0x00),(1214,2,'图片','image','mp_message_type',0,'default','','公众号的消息类型 - 图片','1','2023-01-17 22:17:32','1','2023-01-17 14:19:47',0x00),(1215,3,'语音','voice','mp_message_type',0,'default','','公众号的消息类型 - 语音','1','2023-01-17 22:17:32','1','2023-01-17 14:20:08',0x00),(1216,4,'视频','video','mp_message_type',0,'default','','公众号的消息类型 - 视频','1','2023-01-17 22:17:32','1','2023-01-17 14:21:08',0x00),(1217,5,'小视频','shortvideo','mp_message_type',0,'default','','公众号的消息类型 - 小视频','1','2023-01-17 22:17:32','1','2023-01-17 14:19:59',0x00),(1218,6,'图文','news','mp_message_type',0,'default','','公众号的消息类型 - 图文','1','2023-01-17 22:17:32','1','2023-01-17 14:22:54',0x00),(1219,7,'音乐','music','mp_message_type',0,'default','','公众号的消息类型 - 音乐','1','2023-01-17 22:17:32','1','2023-01-17 14:22:54',0x00),(1220,8,'地理位置','location','mp_message_type',0,'default','','公众号的消息类型 - 地理位置','1','2023-01-17 22:17:32','1','2023-01-17 14:23:51',0x00),(1221,9,'链接','link','mp_message_type',0,'default','','公众号的消息类型 - 链接','1','2023-01-17 22:17:32','1','2023-01-17 14:24:49',0x00),(1222,10,'事件','event','mp_message_type',0,'default','','公众号的消息类型 - 事件','1','2023-01-17 22:17:32','1','2023-01-17 14:24:49',0x00),(1223,0,'初始化','0','system_mail_send_status',0,'primary','','邮件发送状态 - 初始化\n','1','2023-01-26 09:53:49','1','2023-01-26 16:36:14',0x00),(1224,10,'发送成功','10','system_mail_send_status',0,'success','','邮件发送状态 - 发送成功','1','2023-01-26 09:54:28','1','2023-01-26 16:36:22',0x00),(1225,20,'发送失败','20','system_mail_send_status',0,'danger','','邮件发送状态 - 发送失败','1','2023-01-26 09:54:50','1','2023-01-26 16:36:26',0x00),(1226,30,'不发送','30','system_mail_send_status',0,'info','','邮件发送状态 -  不发送','1','2023-01-26 09:55:06','1','2023-01-26 16:36:36',0x00),(1227,1,'通知公告','1','system_notify_template_type',0,'primary','','站内信模版的类型 - 通知公告','1','2023-01-28 10:35:59','1','2023-01-28 10:35:59',0x00),(1228,2,'系统消息','2','system_notify_template_type',0,'success','','站内信模版的类型 - 系统消息','1','2023-01-28 10:36:20','1','2023-01-28 10:36:25',0x00),(1230,13,'支付宝条码支付','alipay_bar','pay_channel_code',0,'primary','','支付宝条码支付','1','2023-02-18 23:32:24','1','2023-07-19 20:09:23',0x00),(1231,10,'Vue2 Element UI 标准模版','10','infra_codegen_front_type',0,'','','','1','2023-04-13 00:03:55','1','2023-04-13 00:03:55',0x00),(1232,20,'Vue3 Element Plus 标准模版','20','infra_codegen_front_type',0,'','','','1','2023-04-13 00:04:08','1','2023-04-13 00:04:08',0x00),(1233,21,'Vue3 Element Plus Schema 模版','21','infra_codegen_front_type',0,'','','','1','2023-04-13 00:04:26','1','2023-04-13 00:04:26',0x00),(1234,30,'Vue3 vben 模版','30','infra_codegen_front_type',0,'','','','1','2023-04-13 00:04:26','1','2023-04-13 00:04:26',0x00),(1235,1,'个','1','product_unit',0,'','','','1','2023-05-23 14:38:38','1','2023-05-23 14:38:38',0x00),(1236,1,'件','2','product_unit',0,'','','','1','2023-05-23 14:38:38','1','2023-05-23 14:38:38',0x00),(1237,1,'盒','3','product_unit',0,'','','','1','2023-05-23 14:38:38','1','2023-05-23 14:38:38',0x00),(1238,1,'袋','4','product_unit',0,'','','','1','2023-05-23 14:38:38','1','2023-05-23 14:38:38',0x00),(1239,1,'箱','5','product_unit',0,'','','','1','2023-05-23 14:38:38','1','2023-05-23 14:38:38',0x00),(1240,1,'套','6','product_unit',0,'','','','1','2023-05-23 14:38:38','1','2023-05-23 14:38:38',0x00),(1241,1,'包','7','product_unit',0,'','','','1','2023-05-23 14:38:38','1','2023-05-23 14:38:38',0x00),(1242,1,'双','8','product_unit',0,'','','','1','2023-05-23 14:38:38','1','2023-05-23 14:38:38',0x00),(1243,1,'卷','9','product_unit',0,'','','','1','2023-05-23 14:38:38','1','2023-05-23 14:38:38',0x00),(1244,0,'按件','1','trade_delivery_express_charge_mode',0,'','','','1','2023-05-21 22:46:40','1','2023-05-21 22:46:40',0x00),(1245,1,'按重量','2','trade_delivery_express_charge_mode',0,'','','','1','2023-05-21 22:46:58','1','2023-05-21 22:46:58',0x00),(1246,2,'按体积','3','trade_delivery_express_charge_mode',0,'','','','1','2023-05-21 22:47:18','1','2023-05-21 22:47:18',0x00),(1335,11,'订单积分抵扣','11','member_point_biz_type',0,'','','','1','2023-06-10 12:15:27','1','2023-10-11 07:41:43',0x00),(1336,1,'签到','1','member_point_biz_type',0,'','','','1','2023-06-10 12:15:48','1','2023-08-20 11:59:53',0x00),(1341,20,'已退款','20','pay_order_status',0,'danger','','已退款','1','2023-07-19 18:05:37','1','2023-07-19 18:05:37',0x00),(1342,21,'请求成功，但是结果失败','21','pay_notify_status',0,'warning','','请求成功，但是结果失败','1','2023-07-19 18:10:47','1','2023-07-19 18:11:38',0x00),(1343,22,'请求失败','22','pay_notify_status',0,'warning','',NULL,'1','2023-07-19 18:11:05','1','2023-07-19 18:11:27',0x00),(1344,4,'微信扫码支付','wx_native','pay_channel_code',0,'success','','微信扫码支付','1','2023-07-19 20:07:47','1','2023-07-19 20:09:03',0x00),(1345,5,'微信条码支付','wx_bar','pay_channel_code',0,'success','','微信条码支付\n','1','2023-07-19 20:08:06','1','2023-07-19 20:09:08',0x00),(1346,1,'支付单','1','pay_notify_type',0,'primary','','支付单','1','2023-07-20 12:23:17','1','2023-07-20 12:23:17',0x00),(1347,2,'退款单','2','pay_notify_type',0,'danger','',NULL,'1','2023-07-20 12:23:26','1','2023-07-20 12:23:26',0x00),(1348,20,'模拟支付','mock','pay_channel_code',0,'default','','模拟支付','1','2023-07-29 11:10:51','1','2023-07-29 03:14:10',0x00),(1349,12,'订单积分抵扣（整单取消）','12','member_point_biz_type',0,'','','','1','2023-08-20 12:00:03','1','2023-10-11 07:42:01',0x00),(1350,0,'管理员调整','0','member_experience_biz_type',0,'','',NULL,'','2023-08-22 12:41:01','','2023-08-22 12:41:01',0x00),(1351,1,'邀新奖励','1','member_experience_biz_type',0,'','',NULL,'','2023-08-22 12:41:01','','2023-08-22 12:41:01',0x00),(1352,11,'下单奖励','11','member_experience_biz_type',0,'success','',NULL,'','2023-08-22 12:41:01','1','2023-10-11 07:45:09',0x00),(1353,12,'下单奖励（整单取消）','12','member_experience_biz_type',0,'warning','',NULL,'','2023-08-22 12:41:01','1','2023-10-11 07:45:01',0x00),(1354,4,'签到奖励','4','member_experience_biz_type',0,'','',NULL,'','2023-08-22 12:41:01','','2023-08-22 12:41:01',0x00),(1355,5,'抽奖奖励','5','member_experience_biz_type',0,'','',NULL,'','2023-08-22 12:41:01','','2023-08-22 12:41:01',0x00),(1356,1,'快递发货','1','trade_delivery_type',0,'','','','1','2023-08-23 00:04:55','1','2023-08-23 00:04:55',0x00),(1357,2,'用户自提','2','trade_delivery_type',0,'','','','1','2023-08-23 00:05:05','1','2023-08-23 00:05:05',0x00),(1358,3,'品类劵','3','promotion_product_scope',0,'default','','','1','2023-09-01 23:43:07','1','2023-09-28 00:27:47',0x00),(1359,1,'人人分销','1','brokerage_enabled_condition',0,'','','所有用户都可以分销','','2023-09-28 02:46:05','','2023-09-28 02:46:05',0x00),(1360,2,'指定分销','2','brokerage_enabled_condition',0,'','','仅可后台手动设置推广员','','2023-09-28 02:46:05','','2023-09-28 02:46:05',0x00),(1361,1,'首次绑定','1','brokerage_bind_mode',0,'','','只要用户没有推广人，随时都可以绑定推广关系','','2023-09-28 02:46:05','','2023-09-28 02:46:05',0x00),(1362,2,'注册绑定','2','brokerage_bind_mode',0,'','','仅新用户注册时才能绑定推广关系','','2023-09-28 02:46:05','','2023-09-28 02:46:05',0x00),(1363,3,'覆盖绑定','3','brokerage_bind_mode',0,'','','如果用户已经有推广人，推广人会被变更','','2023-09-28 02:46:05','','2023-09-28 02:46:05',0x00),(1364,1,'钱包','1','brokerage_withdraw_type',0,'','',NULL,'','2023-09-28 02:46:05','','2023-09-28 02:46:05',0x00),(1365,2,'银行卡','2','brokerage_withdraw_type',0,'','',NULL,'','2023-09-28 02:46:05','','2023-09-28 02:46:05',0x00),(1366,3,'微信','3','brokerage_withdraw_type',0,'','',NULL,'','2023-09-28 02:46:05','','2023-09-28 02:46:05',0x00),(1367,4,'支付宝','4','brokerage_withdraw_type',0,'','',NULL,'','2023-09-28 02:46:05','','2023-09-28 02:46:05',0x00),(1368,1,'订单返佣','1','brokerage_record_biz_type',0,'','',NULL,'','2023-09-28 02:46:05','','2023-09-28 02:46:05',0x00),(1369,2,'申请提现','2','brokerage_record_biz_type',0,'','',NULL,'','2023-09-28 02:46:05','','2023-09-28 02:46:05',0x00),(1370,3,'申请提现驳回','3','brokerage_record_biz_type',0,'','',NULL,'','2023-09-28 02:46:05','','2023-09-28 02:46:05',0x00),(1371,0,'待结算','0','brokerage_record_status',0,'','',NULL,'','2023-09-28 02:46:05','','2023-09-28 02:46:05',0x00),(1372,1,'已结算','1','brokerage_record_status',0,'','',NULL,'','2023-09-28 02:46:05','','2023-09-28 02:46:05',0x00),(1373,2,'已取消','2','brokerage_record_status',0,'','',NULL,'','2023-09-28 02:46:05','','2023-09-28 02:46:05',0x00),(1374,0,'审核中','0','brokerage_withdraw_status',0,'','',NULL,'','2023-09-28 02:46:05','','2023-09-28 02:46:05',0x00),(1375,10,'审核通过','10','brokerage_withdraw_status',0,'success','',NULL,'','2023-09-28 02:46:05','','2023-09-28 02:46:05',0x00),(1376,11,'提现成功','11','brokerage_withdraw_status',0,'success','',NULL,'','2023-09-28 02:46:05','','2023-09-28 02:46:05',0x00),(1377,20,'审核不通过','20','brokerage_withdraw_status',0,'danger','',NULL,'','2023-09-28 02:46:05','','2023-09-28 02:46:05',0x00),(1378,21,'提现失败','21','brokerage_withdraw_status',0,'danger','',NULL,'','2023-09-28 02:46:05','','2023-09-28 02:46:05',0x00),(1379,0,'工商银行','0','brokerage_bank_name',0,'','',NULL,'','2023-09-28 02:46:05','','2023-09-28 02:46:05',0x00),(1380,1,'建设银行','1','brokerage_bank_name',0,'','',NULL,'','2023-09-28 02:46:05','','2023-09-28 02:46:05',0x00),(1381,2,'农业银行','2','brokerage_bank_name',0,'','',NULL,'','2023-09-28 02:46:05','','2023-09-28 02:46:05',0x00),(1382,3,'中国银行','3','brokerage_bank_name',0,'','',NULL,'','2023-09-28 02:46:05','','2023-09-28 02:46:05',0x00),(1383,4,'交通银行','4','brokerage_bank_name',0,'','',NULL,'','2023-09-28 02:46:05','','2023-09-28 02:46:05',0x00),(1384,5,'招商银行','5','brokerage_bank_name',0,'','',NULL,'','2023-09-28 02:46:05','','2023-09-28 02:46:05',0x00),(1385,21,'钱包','wallet','pay_channel_code',0,'primary','','','1','2023-10-01 21:46:19','1','2023-10-01 21:48:01',0x00),(1386,1,'砍价中','1','promotion_bargain_record_status',0,'default','','','1','2023-10-05 10:41:26','1','2023-10-05 10:41:26',0x00),(1387,2,'砍价成功','2','promotion_bargain_record_status',0,'success','','','1','2023-10-05 10:41:39','1','2023-10-05 10:41:39',0x00),(1388,3,'砍价失败','3','promotion_bargain_record_status',0,'warning','','','1','2023-10-05 10:41:57','1','2023-10-05 10:41:57',0x00),(1389,1,'拼团中','1','promotion_combination_record_status',0,'','','','1','2023-10-08 07:24:44','1','2023-10-08 07:24:44',0x00),(1390,2,'拼团成功','2','promotion_combination_record_status',0,'success','','','1','2023-10-08 07:24:56','1','2023-10-08 07:24:56',0x00),(1391,3,'拼团失败','3','promotion_combination_record_status',0,'warning','','','1','2023-10-08 07:25:11','1','2023-10-08 07:25:11',0x00),(1392,2,'管理员修改','2','member_point_biz_type',0,'default','','','1','2023-10-11 07:41:34','1','2023-10-11 07:41:34',0x00),(1393,13,'订单积分抵扣（单个退款）','13','member_point_biz_type',0,'','','','1','2023-10-11 07:42:29','1','2023-10-11 07:42:29',0x00),(1394,21,'订单积分奖励','21','member_point_biz_type',0,'default','','','1','2023-10-11 07:42:44','1','2023-10-11 07:42:44',0x00),(1395,22,'订单积分奖励（整单取消）','22','member_point_biz_type',0,'default','','','1','2023-10-11 07:42:55','1','2023-10-11 07:43:01',0x00),(1396,23,'订单积分奖励（单个退款）','23','member_point_biz_type',0,'default','','','1','2023-10-11 07:43:16','1','2023-10-11 07:43:16',0x00),(1397,13,'下单奖励（单个退款）','13','member_experience_biz_type',0,'warning','','','1','2023-10-11 07:45:24','1','2023-10-11 07:45:38',0x00),(1402,1,'A 农、林、牧、渔业','1','crm_customer_industry',0,'default','','','1','2023-10-28 23:02:15','1','2023-10-28 23:02:15',0x00),(1403,2,'B 采矿业','2','crm_customer_industry',0,'default','','','1','2023-10-28 23:02:29','1','2023-10-28 23:02:29',0x00),(1404,3,'C 制造业','3','crm_customer_industry',0,'default','','','1','2023-10-28 23:02:41','1','2023-10-28 23:02:41',0x00),(1405,4,'D 电力、热力、燃气及水生产和供应业','4','crm_customer_industry',0,'default','','','1','2023-10-28 23:02:54','1','2023-10-28 23:02:54',0x00),(1406,5,'E 建筑业','5','crm_customer_industry',0,'default','','','1','2023-10-28 23:03:03','1','2023-10-28 23:03:03',0x00),(1407,6,'F 批发和零售业','6','crm_customer_industry',0,'default','','','1','2023-10-28 23:03:13','1','2023-10-28 23:03:13',0x00),(1408,7,'G 交通运输、仓储和邮政业','7','crm_customer_industry',0,'default','','','1','2023-10-28 23:03:27','1','2023-10-28 23:03:27',0x00),(1409,8,'H 住宿和餐饮业','8','crm_customer_industry',0,'default','','','1','2023-10-28 23:03:37','1','2023-10-28 23:03:37',0x00),(1410,9,'I 信息传输、软件和信息技术服务业','9','crm_customer_industry',0,'default','','','1','2023-10-28 23:03:47','1','2023-10-28 23:03:47',0x00),(1411,10,'J 金融业','10','crm_customer_industry',0,'default','','','1','2023-10-28 23:03:57','1','2023-10-28 23:03:57',0x00),(1412,11,'K 房地产业','11','crm_customer_industry',0,'default','','','1','2023-10-28 23:04:15','1','2023-10-28 23:04:22',0x00),(1413,12,'L 租赁和商务服务业','12','crm_customer_industry',0,'default','','','1','2023-10-28 23:04:33','1','2023-10-28 23:04:33',0x00),(1414,13,'M 科学研究和技术服务业','13','crm_customer_industry',0,'default','','','1','2023-10-28 23:04:43','1','2023-10-28 23:04:43',0x00),(1415,14,'N 水利、环境和公共设施管理业','14','crm_customer_industry',0,'default','','','1','2023-10-28 23:04:53','1','2023-10-28 23:04:53',0x00),(1416,15,'O 居民服务、修理和其他服务业','15','crm_customer_industry',0,'default','','','1','2023-10-28 23:05:05','1','2023-10-28 23:05:05',0x00),(1417,16,'P 教育','16','crm_customer_industry',0,'default','','','1','2023-10-28 23:05:15','1','2023-10-28 23:05:15',0x00),(1418,17,'Q 卫生和社会工作','17','crm_customer_industry',0,'default','','','1','2023-10-28 23:05:44','1','2023-10-28 23:05:44',0x00),(1419,18,'R 文化、体育和娱乐业','18','crm_customer_industry',0,'default','','','1','2023-10-28 23:05:55','1','2023-10-28 23:05:55',0x00),(1420,19,'S 公共管理、社会保障和社会组织','19','crm_customer_industry',0,'default','','','1','2023-10-28 23:06:05','1','2023-10-28 23:06:05',0x00),(1421,20,'T 国际组织','20','crm_customer_industry',0,'default','','','1','2023-10-28 23:06:15','1','2023-10-28 23:06:15',0x00),(1422,1,'A （重点客户）','1','crm_customer_level',0,'primary','','','1','2023-10-28 23:07:13','1','2023-10-28 23:07:13',0x00),(1423,2,'B （普通客户）','2','crm_customer_level',0,'info','','','1','2023-10-28 23:07:35','1','2023-10-28 23:07:35',0x00),(1424,3,'C （非优先客户）','3','crm_customer_level',0,'default','','','1','2023-10-28 23:07:53','1','2023-10-28 23:07:53',0x00),(1425,1,'促销','1','crm_customer_source',0,'default','','','1','2023-10-28 23:08:29','1','2023-10-28 23:08:29',0x00),(1426,2,'搜索引擎','2','crm_customer_source',0,'default','','','1','2023-10-28 23:08:39','1','2023-10-28 23:08:39',0x00),(1427,3,'广告','3','crm_customer_source',0,'default','','','1','2023-10-28 23:08:47','1','2023-10-28 23:08:47',0x00),(1428,4,'转介绍','4','crm_customer_source',0,'default','','','1','2023-10-28 23:08:58','1','2023-10-28 23:08:58',0x00),(1429,5,'线上注册','5','crm_customer_source',0,'default','','','1','2023-10-28 23:09:12','1','2023-10-28 23:09:12',0x00),(1430,6,'线上咨询','6','crm_customer_source',0,'default','','','1','2023-10-28 23:09:22','1','2023-10-28 23:09:22',0x00),(1431,7,'预约上门','7','crm_customer_source',0,'default','','','1','2023-10-28 23:09:39','1','2023-10-28 23:09:39',0x00),(1432,8,'陌拜','8','crm_customer_source',0,'default','','','1','2023-10-28 23:10:04','1','2023-10-28 23:10:04',0x00),(1433,9,'电话咨询','9','crm_customer_source',0,'default','','','1','2023-10-28 23:10:18','1','2023-10-28 23:10:18',0x00),(1434,10,'邮件咨询','10','crm_customer_source',0,'default','','','1','2023-10-28 23:10:33','1','2023-10-28 23:10:33',0x00),(1435,10,'Gitee','10','system_social_type',0,'','','','1','2023-11-04 13:04:42','1','2023-11-04 13:04:42',0x00),(1436,20,'钉钉','20','system_social_type',0,'','','','1','2023-11-04 13:04:54','1','2023-11-04 13:04:54',0x00),(1437,30,'企业微信','30','system_social_type',0,'','','','1','2023-11-04 13:05:09','1','2023-11-04 13:05:09',0x00),(1438,31,'微信公众平台','31','system_social_type',0,'','','','1','2023-11-04 13:05:18','1','2023-11-04 13:05:18',0x00),(1439,32,'微信开放平台','32','system_social_type',0,'','','','1','2023-11-04 13:05:30','1','2023-11-04 13:05:30',0x00),(1440,34,'微信小程序','34','system_social_type',0,'','','','1','2023-11-04 13:05:38','1','2023-11-04 13:07:16',0x00),(1441,1,'上架','1','crm_product_status',0,'success','','','1','2023-10-30 21:49:34','1','2023-10-30 21:49:34',0x00),(1442,0,'下架','0','crm_product_status',0,'success','','','1','2023-10-30 21:49:13','1','2023-10-30 21:49:13',0x00),(1443,15,'子表','15','infra_codegen_template_type',0,'default','','','1','2023-11-13 23:06:16','1','2023-11-13 23:06:16',0x00),(1444,10,'主表（标准模式）','10','infra_codegen_template_type',0,'default','','','1','2023-11-14 12:32:49','1','2023-11-14 12:32:49',0x00),(1445,11,'主表（ERP 模式）','11','infra_codegen_template_type',0,'default','','','1','2023-11-14 12:33:05','1','2023-11-14 12:33:05',0x00),(1446,12,'主表（内嵌模式）','12','infra_codegen_template_type',0,'','','','1','2023-11-14 12:33:31','1','2023-11-14 12:33:31',0x00),(1447,1,'负责人','1','crm_permission_level',0,'default','','','1','2023-11-30 09:53:12','1','2023-11-30 09:53:12',0x00),(1448,2,'只读','2','crm_permission_level',0,'','','','1','2023-11-30 09:53:29','1','2023-11-30 09:53:29',0x00),(1449,3,'读写','3','crm_permission_level',0,'','','','1','2023-11-30 09:53:36','1','2023-11-30 09:53:36',0x00),(1450,0,'未提交','0','crm_audit_status',0,'','','','1','2023-11-30 18:56:59','1','2023-11-30 18:56:59',0x00),(1451,10,'审批中','10','crm_audit_status',0,'','','','1','2023-11-30 18:57:10','1','2023-11-30 18:57:10',0x00),(1452,20,'审核通过','20','crm_audit_status',0,'','','','1','2023-11-30 18:57:24','1','2023-11-30 18:57:24',0x00),(1453,30,'审核不通过','30','crm_audit_status',0,'','','','1','2023-11-30 18:57:32','1','2023-11-30 18:57:32',0x00),(1454,40,'已取消','40','crm_audit_status',0,'','','','1','2023-11-30 18:57:42','1','2023-11-30 18:57:42',0x00),(1478,4,'钱包余额','4','pay_transfer_type',0,'info','','','1','2023-10-28 16:28:37','1','2023-10-28 16:28:37',0x00),(1479,3,'银行卡','3','pay_transfer_type',0,'default','','','1','2023-10-28 16:28:21','1','2023-10-28 16:28:21',0x00),(1480,2,'微信余额','2','pay_transfer_type',0,'info','','','1','2023-10-28 16:28:07','1','2023-10-28 16:28:07',0x00),(1481,1,'支付宝余额','1','pay_transfer_type',0,'default','','','1','2023-10-28 16:27:44','1','2023-10-28 16:27:44',0x00),(1482,4,'转账失败','30','pay_transfer_status',0,'warning','','','1','2023-10-28 16:24:16','1','2023-10-28 16:24:16',0x00),(1483,3,'转账成功','20','pay_transfer_status',0,'success','','','1','2023-10-28 16:23:50','1','2023-10-28 16:23:50',0x00),(1484,2,'转账进行中','10','pay_transfer_status',0,'info','','','1','2023-10-28 16:23:12','1','2023-10-28 16:23:12',0x00),(1485,1,'等待转账','0','pay_transfer_status',0,'default','','','1','2023-10-28 16:21:43','1','2023-10-28 16:23:22',0x00),(1586,2,'腾讯云','TENCENT','system_sms_channel_code',0,'','','','1','2024-07-22 22:23:16','1','2024-07-22 22:23:16',0x00),(1587,3,'华为云','HUAWEI','system_sms_channel_code',0,'','','','1','2024-07-22 22:23:46','1','2024-07-22 22:23:53',0x00),(1591,4,'七牛云','QINIU','system_sms_channel_code',0,'','','','1','2024-08-31 08:45:03','1','2024-08-31 08:45:24',0x00),(504171598528581,0,'普通菜单','0','tenant_menu_dimension',0,'primary','','','1','2024-01-14 17:39:31','1','2024-01-14 17:39:31',0x00),(504171769614405,0,'应用菜单','1','tenant_menu_dimension',0,'default','','','1','2024-01-14 17:40:13','1','2024-01-14 17:40:13',0x00),(504172405145669,0,'web端','0','plug_type',0,'','','','1','2024-01-14 17:42:48','1','2024-01-14 17:42:48',0x00),(504173096546373,0,'待审核','0','plug_order_status',0,'default','','','1','2024-01-14 17:45:37','1','2024-01-14 17:45:37',0x00),(504173210660933,0,'通过','1','plug_order_status',0,'success','','','1','2024-01-14 17:46:05','1','2024-01-14 17:46:05',0x00),(504173346943045,0,'不通过','2','plug_order_status',0,'warning','','','1','2024-01-14 17:46:38','1','2024-01-14 17:46:38',0x00),(504173471572037,0,'拒绝审核','3','plug_order_status',0,'danger','','','1','2024-01-14 17:47:08','1','2024-01-14 17:47:08',0x00),(1764304958750314498,0,'平台管理员','0','user_type',0,'','','','1','2024-03-03 23:00:56','1','2024-03-03 23:00:56',0x00);
/*!40000 ALTER TABLE `platform_dict_data` ENABLE KEYS */;
UNLOCK TABLES;

LOCK TABLES `platform_error_code` WRITE;
/*!40000 ALTER TABLE `platform_error_code` DISABLE KEYS */;
INSERT INTO `platform_error_code` (`id`, `type`, `application_name`, `code`, `message`, `memo`, `creator`, `create_time`, `updater`, `update_time`, `deleted`) VALUES (1825903224981622786,1,'shengyu-server',1001000001,'参数配置不存在','',NULL,'2024-08-20 22:30:27',NULL,'2024-08-20 22:30:27',0x00),(1825903225279418369,1,'shengyu-server',1001000002,'参数配置 key 重复','',NULL,'2024-08-20 22:30:27',NULL,'2024-08-20 22:30:27',0x00),(1825903225463967745,1,'shengyu-server',1001000003,'不能删除类型为系统内置的参数配置','',NULL,'2024-08-20 22:30:27',NULL,'2024-08-20 22:30:27',0x00),(1825903225627545601,1,'shengyu-server',1001000004,'获取参数配置失败，原因：不允许获取不可见配置','',NULL,'2024-08-20 22:30:27',NULL,'2024-08-20 22:30:27',0x00),(1825903225967284226,1,'shengyu-server',1001001000,'插件应用不存在','',NULL,'2024-08-20 22:30:27',NULL,'2026-12-07 11:12:08',0x00),(1825903226181193729,1,'shengyu-server',1001001001,'插件订单不存在','',NULL,'2024-08-20 22:30:27',NULL,'2026-12-07 11:12:08',0x00),(1825903226382520322,1,'shengyu-server',1001001002,'订单项不存在','',NULL,'2024-08-20 22:30:27',NULL,'2026-12-07 11:12:08',0x00),(1825903226562875394,1,'shengyu-server',1001001003,'租户应用不存在','',NULL,'2024-08-20 22:30:28',NULL,'2026-12-07 11:12:08',0x00),(1825903226843893761,1,'shengyu-server',1001001004,'插件应用已下架或已禁用，无法下单','',NULL,'2024-08-20 22:30:28',NULL,'2026-12-07 11:12:08',0x00),(1825903227049414657,1,'shengyu-server',1001001005,'租户应用中已存在该插件','',NULL,'2024-08-20 22:30:28',NULL,'2026-12-07 11:12:08',0x00),(1825903227246546946,1,'shengyu-server',1001002000,'API 错误日志不存在','',NULL,'2024-08-20 22:30:28',NULL,'2026-12-07 11:12:08',0x00),(1825903227422707713,1,'shengyu-server',1001002001,'API 错误日志已处理','',NULL,'2024-08-20 22:30:28',NULL,'2026-12-07 11:12:08',0x00),(1825903227603062785,1,'shengyu-server',1001003000,'文件路径已存在','',NULL,'2024-08-20 22:30:28',NULL,'2024-08-20 22:30:28',0x00),(1825903227779223553,1,'shengyu-server',1001003001,'文件不存在','',NULL,'2024-08-20 22:30:28',NULL,'2024-08-20 22:30:28',0x00),(1825903227959578626,1,'shengyu-server',1001003002,'文件为空','',NULL,'2024-08-20 22:30:28',NULL,'2024-08-20 22:30:28',0x00),(1825903228198653954,1,'shengyu-server',1003001000,'表定义已经存在','',NULL,'2024-08-20 22:30:28',NULL,'2024-08-20 22:30:28',0x00),(1825903228550975489,1,'shengyu-server',1003001001,'导入的表不存在','',NULL,'2024-08-20 22:30:28',NULL,'2024-08-20 22:30:28',0x00),(1825903229020737538,1,'shengyu-server',1003001002,'导入的字段不存在','',NULL,'2024-08-20 22:30:28',NULL,'2024-08-20 22:30:28',0x00),(1825903229473722370,1,'shengyu-server',1003001004,'表定义不存在','',NULL,'2024-08-20 22:30:28',NULL,'2024-08-20 22:30:28',0x00),(1825903229737963522,1,'shengyu-server',1003001005,'字段义不存在','',NULL,'2024-08-20 22:30:28',NULL,'2024-08-20 22:30:28',0x00),(1825903230119645185,1,'shengyu-server',1003001006,'同步的字段不存在','',NULL,'2024-08-20 22:30:28',NULL,'2024-08-20 22:30:28',0x00),(1825903230329360385,1,'shengyu-server',1003001007,'同步失败，不存在改变','',NULL,'2024-08-20 22:30:28',NULL,'2024-08-20 22:30:28',0x00),(1825903230572630017,1,'shengyu-server',1003001008,'数据库的表注释未填写','',NULL,'2024-08-20 22:30:28',NULL,'2024-08-20 22:30:28',0x00),(1825903230920757250,1,'shengyu-server',1003001009,'数据库的表字段({})注释未填写','',NULL,'2024-08-20 22:30:29',NULL,'2024-08-20 22:30:29',0x00),(1825903231126278146,1,'shengyu-server',1003001010,'主表(id={})定义不存在，请检查','',NULL,'2024-08-20 22:30:29',NULL,'2024-08-20 22:30:29',0x00),(1825903231319216130,1,'shengyu-server',1003001011,'子表的字段(id={})不存在，请检查','',NULL,'2024-08-20 22:30:29',NULL,'2024-08-20 22:30:29',0x00),(1825903231507959810,1,'shengyu-server',1003001012,'主表生成代码失败，原因：它没有子表','',NULL,'2024-08-20 22:30:29',NULL,'2024-08-20 22:30:29',0x00),(1825903231675731969,1,'shengyu-server',1003001013,'主表生成代码失败，原因：它的子表({})没有字段','',NULL,'2024-08-20 22:30:29',NULL,'2024-08-20 22:30:29',0x00),(1825903231835115521,1,'shengyu-server',1001006000,'文件配置不存在','',NULL,'2024-08-20 22:30:29',NULL,'2024-08-20 22:30:29',0x00),(1825903231998693377,1,'shengyu-server',1001006001,'该文件配置不允许删除，原因：它是主配置，删除会导致无法上传文件','',NULL,'2024-08-20 22:30:29',NULL,'2024-08-20 22:30:29',0x00),(1825903232174854146,1,'shengyu-server',1001007000,'数据源配置不存在','',NULL,'2024-08-20 22:30:29',NULL,'2024-08-20 22:30:29',0x00),(1825903232317460482,1,'shengyu-server',1001007001,'数据源配置不正确，无法进行连接','',NULL,'2024-08-20 22:30:29',NULL,'2024-08-20 22:30:29',0x00),(1825903232485232642,1,'shengyu-server',1001107000,'学生不存在','',NULL,'2024-08-20 22:30:29',NULL,'2024-08-20 22:30:29',0x00),(1825903232682364930,1,'shengyu-server',1001201000,'示例联系人不存在','',NULL,'2024-08-20 22:30:29',NULL,'2024-08-20 22:30:29',0x00),(1825903232837554177,1,'shengyu-server',1001201001,'示例分类不存在','',NULL,'2024-08-20 22:30:29',NULL,'2024-08-20 22:30:29',0x00),(1825903233030492161,1,'shengyu-server',1001201002,'存在存在子示例分类，无法删除','',NULL,'2024-08-20 22:30:29',NULL,'2024-08-20 22:30:29',0x00),(1825903233189875713,1,'shengyu-server',1001201003,'父级示例分类不存在','',NULL,'2024-08-20 22:30:29',NULL,'2024-08-20 22:30:29',0x00),(1825903233428951042,1,'shengyu-server',1001201004,'不能设置自己为父示例分类','',NULL,'2024-08-20 22:30:29',NULL,'2024-08-20 22:30:29',0x00),(1825903233584140290,1,'shengyu-server',1001201005,'已经存在该名字的示例分类','',NULL,'2024-08-20 22:30:29',NULL,'2024-08-20 22:30:29',0x00),(1825903233764495361,1,'shengyu-server',1001201006,'不能设置自己的子示例分类为父示例分类','',NULL,'2024-08-20 22:30:29',NULL,'2024-08-20 22:30:29',0x00),(1825903234011959298,1,'shengyu-server',1001201007,'学生不存在','',NULL,'2024-08-20 22:30:29',NULL,'2024-08-20 22:30:29',0x00),(1825903234599161857,1,'shengyu-server',1001201008,'学生班级不存在','',NULL,'2024-08-20 22:30:29',NULL,'2024-08-20 22:30:29',0x00),(1825903234754351106,1,'shengyu-server',1001201009,'学生班级已存在','',NULL,'2024-08-20 22:30:29',NULL,'2024-08-20 22:30:29',0x00),(1825903235052146690,1,'shengyu-server',1001000000,'租户正在使用该菜单，请给租户重新设置没有选择该菜单的套餐后再尝试删除','',NULL,'2024-08-20 22:30:30',NULL,'2024-08-20 22:30:30',0x00),(1825903235215724545,1,'shengyu-server',1001001000,'插件应用不存在','',NULL,'2024-08-20 22:30:30',NULL,'2024-08-20 22:30:30',0x00),(1825903235404468225,1,'shengyu-server',1001001001,'插件订单不存在','',NULL,'2024-08-20 22:30:30',NULL,'2024-08-20 22:30:30',0x00),(1825903235584823297,1,'shengyu-server',1001001002,'订单项不存在','',NULL,'2024-08-20 22:30:30',NULL,'2024-08-20 22:30:30',0x00),(1825903235752595458,1,'shengyu-server',1001001003,'租户应用不存在','',NULL,'2024-08-20 22:30:30',NULL,'2024-08-20 22:30:30',0x00),(1825903235907784705,1,'shengyu-server',1001001004,'插件应用已下架或已禁用，无法下单','',NULL,'2024-08-20 22:30:30',NULL,'2024-08-20 22:30:30',0x00),(1825903236071362561,1,'shengyu-server',1001001005,'租户应用中已存在该插件','',NULL,'2024-08-20 22:30:30',NULL,'2024-08-20 22:30:30',0x00),(1825903236247523330,1,'shengyu-server',1001001006,'当前租户没有任何应用插件授权','',NULL,'2024-08-20 22:30:30',NULL,'2024-08-20 22:30:30',0x00),(1825903236641787906,1,'shengyu-server',1001001007,'当前租户需要获取：{} 等应用插件授权才能使用该功能','',NULL,'2024-08-20 22:30:30',NULL,'2024-08-20 22:30:30',0x00),(1825903236876668930,1,'shengyu-server',1001001008,'当前系统管理员下架了该：{} 插件应用','',NULL,'2024-08-20 22:30:30',NULL,'2024-08-20 22:30:30',0x00),(1825903237044441090,1,'shengyu-server',1001001009,'该：{} 插件应用已被平台运营方停用','',NULL,'2024-08-20 22:30:30',NULL,'2024-08-20 22:30:30',0x00),(1825903237195436034,1,'shengyu-server',1001001010,'添加插件应用菜单时,所属应用插件条码必传','',NULL,'2024-08-20 22:30:30',NULL,'2024-08-20 22:30:30',0x00),(1825903237375791106,1,'shengyu-server',1001001011,'已存在该模块条码插件应用','',NULL,'2024-08-20 22:30:30',NULL,'2024-08-20 22:30:30',0x00),(1825903237681975297,1,'shengyu-server',1001001012,'该笔插件订单已完成审核，请勿重复操作','',NULL,'2024-08-20 22:30:30',NULL,'2024-08-20 22:30:30',0x00),(1825903237832970242,1,'shengyu-server',1001001013,'当前存在未审批通过或待审批的插件订单，不能下单','',NULL,'2024-08-20 22:30:30',NULL,'2024-08-20 22:30:30',0x00),(1825903237979770882,1,'shengyu-server',1001001014,'审核不通过的订单才能重新申请提交审核','',NULL,'2024-08-20 22:30:30',NULL,'2024-08-20 22:30:30',0x00),(1825903238202068994,1,'shengyu-server',1002000000,'登录失败，账号密码不正确','',NULL,'2024-08-20 22:30:30',NULL,'2024-08-20 22:30:30',0x00),(1825903238361452545,1,'shengyu-server',1002000001,'登录失败，账号被禁用','',NULL,'2024-08-20 22:30:30',NULL,'2024-08-20 22:30:30',0x00),(1825903238541807618,1,'shengyu-server',1002000004,'验证码不正确，原因：{}','',NULL,'2024-08-20 22:30:30',NULL,'2024-08-20 22:30:30',0x00),(1825903238692802561,1,'shengyu-server',1002000005,'未绑定账号，需要进行绑定','',NULL,'2024-08-20 22:30:30',NULL,'2024-08-20 22:30:30',0x00),(1825903238843797505,1,'shengyu-server',1002000006,'Token 已经过期','',NULL,'2024-08-20 22:30:30',NULL,'2024-08-20 22:30:30',0x00),(1825903239032541185,1,'shengyu-server',1002000007,'手机号不存在','',NULL,'2024-08-20 22:30:30',NULL,'2024-08-20 22:30:30',0x00),(1825903239447777282,1,'shengyu-server',1002000008,'当前用户登录的租户数据异常或切换的租户用户已被禁用','',NULL,'2024-08-20 22:30:31',NULL,'2024-08-20 22:30:31',0x00),(1825903239691046914,1,'shengyu-server',1002000009,'切换租户失败，对应用户已被禁用或已删除','',NULL,'2024-08-20 22:30:31',NULL,'2024-08-20 22:30:31',0x00),(1825903240429244418,1,'shengyu-server',1002001000,'已经存在该名字的菜单','',NULL,'2024-08-20 22:30:31',NULL,'2024-08-20 22:30:31',0x00),(1825903240756400129,1,'shengyu-server',1002001001,'父菜单不存在','',NULL,'2024-08-20 22:30:31',NULL,'2024-08-20 22:30:31',0x00),(1825903241553317890,1,'shengyu-server',1002001002,'不能设置自己为父菜单','',NULL,'2024-08-20 22:30:31',NULL,'2024-08-20 22:30:31',0x00),(1825903242010497026,1,'shengyu-server',1002001003,'菜单不存在','',NULL,'2024-08-20 22:30:31',NULL,'2024-08-20 22:30:31',0x00),(1825903242408955905,1,'shengyu-server',1002001004,'存在子菜单，无法删除','',NULL,'2024-08-20 22:30:31',NULL,'2024-08-20 22:30:31',0x00),(1825903242559950850,1,'shengyu-server',1002001005,'父菜单的类型必须是目录或者菜单','',NULL,'2024-08-20 22:30:31',NULL,'2024-08-20 22:30:31',0x00),(1825903242794831873,1,'shengyu-server',1002002000,'角色不存在','',NULL,'2024-08-20 22:30:31',NULL,'2024-08-20 22:30:31',0x00),(1825903242941632514,1,'shengyu-server',1002002001,'已经存在名为【{}】的角色','',NULL,'2024-08-20 22:30:31',NULL,'2024-08-20 22:30:31',0x00),(1825903243201679362,1,'shengyu-server',1002002002,'已经存在编码为【{}】的角色','',NULL,'2024-08-20 22:30:31',NULL,'2024-08-20 22:30:31',0x00),(1825903243382034433,1,'shengyu-server',1002002003,'不能操作类型为系统内置的角色','',NULL,'2024-08-20 22:30:32',NULL,'2024-08-20 22:30:32',0x00),(1825903243558195202,1,'shengyu-server',1002002004,'名字为【{}】的角色已被禁用','',NULL,'2024-08-20 22:30:32',NULL,'2024-08-20 22:30:32',0x00),(1825903243700801537,1,'shengyu-server',1002002005,'编码【{}】不能使用','',NULL,'2024-08-20 22:30:32',NULL,'2024-08-20 22:30:32',0x00),(1825903243847602178,1,'shengyu-server',1002003000,'用户账号已经存在','',NULL,'2024-08-20 22:30:32',NULL,'2024-08-20 22:30:32',0x00),(1825903243994402817,1,'shengyu-server',1002003001,'手机号已经存在','',NULL,'2024-08-20 22:30:32',NULL,'2024-08-20 22:30:32',0x00),(1825903244141203458,1,'shengyu-server',1002003002,'邮箱已经存在','',NULL,'2024-08-20 22:30:32',NULL,'2024-08-20 22:30:32',0x00),(1825903244292198402,1,'shengyu-server',1002003003,'用户不存在','',NULL,'2024-08-20 22:30:32',NULL,'2024-08-20 22:30:32',0x00),(1825903244438999041,1,'shengyu-server',1002003004,'导入用户数据不能为空！','',NULL,'2024-08-20 22:30:32',NULL,'2024-08-20 22:30:32',0x00),(1825903244669685761,1,'shengyu-server',1002003005,'用户密码校验失败','',NULL,'2024-08-20 22:30:32',NULL,'2024-08-20 22:30:32',0x00),(1825903244812292098,1,'shengyu-server',1002003006,'名字为【{}】的用户已被禁用','',NULL,'2024-08-20 22:30:32',NULL,'2024-08-20 22:30:32',0x00),(1825903245030395905,1,'shengyu-server',1002003008,'创建用户失败，原因：超过租户最大租户配额({})！','',NULL,'2024-08-20 22:30:32',NULL,'2024-08-20 22:30:32',0x00),(1825903245223333890,1,'shengyu-server',1002003009,'不能操作超管用户！','',NULL,'2024-08-20 22:30:32',NULL,'2024-08-20 22:30:32',0x00),(1825903245663735810,1,'shengyu-server',1002003010,'添加用户时，邮箱账号和手机号不能都为空','',NULL,'2024-08-20 22:30:32',NULL,'2024-08-20 22:30:32',0x00),(1825903245898616833,1,'shengyu-server',1002003011,'邮箱账号对应体系用户不存在','',NULL,'2024-08-20 22:30:32',NULL,'2024-08-20 22:30:32',0x00),(1825903246062194689,1,'shengyu-server',1002003012,'手机号对应体系用户不存在','',NULL,'2024-08-20 22:30:32',NULL,'2024-08-20 22:30:32',0x00),(1825903246221578241,1,'shengyu-server',1002003013,'输入的邮箱账号或手机号已被昵称为【{}】员工绑定','',NULL,'2024-08-20 22:30:32',NULL,'2024-08-20 22:30:32',0x00),(1825903246422904834,1,'shengyu-server',1002004000,'已经存在该名字的部门','',NULL,'2024-08-20 22:30:32',NULL,'2024-08-20 22:30:32',0x00),(1825903246569705473,1,'shengyu-server',1002004001,'父级部门不存在','',NULL,'2024-08-20 22:30:32',NULL,'2024-08-20 22:30:32',0x00),(1825903246779420673,1,'shengyu-server',1002004002,'当前部门不存在','',NULL,'2024-08-20 22:30:32',NULL,'2024-08-20 22:30:32',0x00),(1825903247278542849,1,'shengyu-server',1002004003,'存在子部门，无法删除','',NULL,'2024-08-20 22:30:32',NULL,'2024-08-20 22:30:32',0x00),(1825903247601504258,1,'shengyu-server',1002004004,'不能设置自己为父部门','',NULL,'2024-08-20 22:30:33',NULL,'2024-08-20 22:30:33',0x00),(1825903247756693506,1,'shengyu-server',1002004005,'部门中存在员工，无法删除','',NULL,'2024-08-20 22:30:33',NULL,'2024-08-20 22:30:33',0x00),(1825903248947875842,1,'shengyu-server',1002004006,'部门({})不处于开启状态，不允许选择','',NULL,'2024-08-20 22:30:33',NULL,'2024-08-20 22:30:33',0x00),(1825903249107259394,1,'shengyu-server',1002004007,'不能设置自己的子部门为父部门','',NULL,'2024-08-20 22:30:33',NULL,'2024-08-20 22:30:33',0x00),(1825903249312780290,1,'shengyu-server',1002005000,'当前岗位不存在','',NULL,'2024-08-20 22:30:33',NULL,'2024-08-20 22:30:33',0x00),(1825903249459580930,1,'shengyu-server',1002005001,'岗位({}) 不处于开启状态，不允许选择','',NULL,'2024-08-20 22:30:33',NULL,'2024-08-20 22:30:33',0x00),(1825903249958703106,1,'shengyu-server',1002005002,'已经存在该名字的岗位','',NULL,'2024-08-20 22:30:33',NULL,'2024-08-20 22:30:33',0x00),(1825903250449436673,1,'shengyu-server',1002005003,'已经存在该标识的岗位','',NULL,'2024-08-20 22:30:33',NULL,'2024-08-20 22:30:33',0x00),(1825903250604625922,1,'shengyu-server',1002006001,'当前字典类型不存在','',NULL,'2024-08-20 22:30:33',NULL,'2024-08-20 22:30:33',0x00),(1825903250885644290,1,'shengyu-server',1002006002,'字典类型不处于开启状态，不允许选择','',NULL,'2024-08-20 22:30:33',NULL,'2024-08-20 22:30:33',0x00),(1825903251028250626,1,'shengyu-server',1002006003,'已经存在该名字的字典类型','',NULL,'2024-08-20 22:30:33',NULL,'2024-08-20 22:30:33',0x00),(1825903251170856962,1,'shengyu-server',1002006004,'已经存在该类型的字典类型','',NULL,'2024-08-20 22:30:33',NULL,'2024-08-20 22:30:33',0x00),(1825903251326046209,1,'shengyu-server',1002006005,'无法删除，该字典类型还有字典数据','',NULL,'2024-08-20 22:30:33',NULL,'2024-08-20 22:30:33',0x00),(1825903251493818369,1,'shengyu-server',1002007001,'当前字典数据不存在','',NULL,'2024-08-20 22:30:33',NULL,'2024-08-20 22:30:33',0x00),(1825903251653201922,1,'shengyu-server',1002007002,'字典数据({})不处于开启状态，不允许选择','',NULL,'2024-08-20 22:30:33',NULL,'2024-08-20 22:30:33',0x00),(1825903251808391169,1,'shengyu-server',1002007003,'已经存在该值的字典数据','',NULL,'2024-08-20 22:30:34',NULL,'2024-08-20 22:30:34',0x00),(1825903251950997506,1,'shengyu-server',1002008001,'当前通知公告不存在','',NULL,'2024-08-20 22:30:34',NULL,'2024-08-20 22:30:34',0x00),(1825903252093603841,1,'shengyu-server',1002011000,'短信渠道不存在','',NULL,'2024-08-20 22:30:34',NULL,'2024-08-20 22:30:34',0x00),(1825903252240404482,1,'shengyu-server',1002011001,'短信渠道不处于开启状态，不允许选择','',NULL,'2024-08-20 22:30:34',NULL,'2024-08-20 22:30:34',0x00),(1825903252403982337,1,'shengyu-server',1002011002,'无法删除，该短信渠道还有短信模板','',NULL,'2024-08-20 22:30:34',NULL,'2024-08-20 22:30:34',0x00),(1825903252584337409,1,'shengyu-server',1002012000,'短信模板不存在','',NULL,'2024-08-20 22:30:34',NULL,'2024-08-20 22:30:34',0x00),(1825903252743720962,1,'shengyu-server',1002012001,'已经存在编码为【{}】的短信模板','',NULL,'2024-08-20 22:30:34',NULL,'2024-08-20 22:30:34',0x00),(1825903252907298817,1,'shengyu-server',1002012002,'短信 API 模板调用失败，原因是：{}','',NULL,'2024-08-20 22:30:34',NULL,'2024-08-20 22:30:34',0x00),(1825903253083459585,1,'shengyu-server',1002012003,'短信 API 模版无法使用，原因：审批中','',NULL,'2024-08-20 22:30:34',NULL,'2024-08-20 22:30:34',0x00),(1825903253221871618,1,'shengyu-server',1002012004,'短信 API 模版无法使用，原因：审批不通过，{}','',NULL,'2024-08-20 22:30:34',NULL,'2024-08-20 22:30:34',0x00),(1825903253423198210,1,'shengyu-server',1002012005,'短信 API 模版无法使用，原因：模版不存在','',NULL,'2024-08-20 22:30:34',NULL,'2024-08-20 22:30:34',0x00),(1825903253863600130,1,'shengyu-server',1002013000,'手机号不存在','',NULL,'2024-08-20 22:30:34',NULL,'2024-08-20 22:30:34',0x00),(1825903254018789378,1,'shengyu-server',1002013001,'模板参数({})缺失','',NULL,'2024-08-20 22:30:34',NULL,'2024-08-20 22:30:34',0x00),(1825903254161395713,1,'shengyu-server',1002013002,'短信模板不存在','',NULL,'2024-08-20 22:30:34',NULL,'2024-08-20 22:30:34',0x00),(1825903254304002049,1,'shengyu-server',1002014000,'验证码不存在','',NULL,'2024-08-20 22:30:34',NULL,'2024-08-20 22:30:34',0x00),(1825903254459191298,1,'shengyu-server',1002014001,'验证码已过期','',NULL,'2024-08-20 22:30:34',NULL,'2024-08-20 22:30:34',0x00),(1825903254622769153,1,'shengyu-server',1002014002,'验证码已使用','',NULL,'2024-08-20 22:30:34',NULL,'2024-08-20 22:30:34',0x00),(1825903254786347010,1,'shengyu-server',1002014003,'验证码不正确','',NULL,'2024-08-20 22:30:34',NULL,'2024-08-20 22:30:34',0x00),(1825903254945730562,1,'shengyu-server',1002014004,'超过每日短信发送数量','',NULL,'2024-08-20 22:30:34',NULL,'2024-08-20 22:30:34',0x00),(1825903255100919810,1,'shengyu-server',1002014005,'短信发送过于频率','',NULL,'2024-08-20 22:30:34',NULL,'2024-08-20 22:30:34',0x00),(1825903255298052098,1,'shengyu-server',1002014006,'手机号已被使用','',NULL,'2024-08-20 22:30:34',NULL,'2024-08-20 22:30:34',0x00),(1825903255440658434,1,'shengyu-server',1002014007,'验证码未被使用','',NULL,'2024-08-20 22:30:34',NULL,'2024-08-20 22:30:34',0x00),(1825903255641985025,1,'shengyu-server',1002015000,'租户不存在','',NULL,'2024-08-20 22:30:34',NULL,'2024-08-20 22:30:34',0x00),(1825903255872671746,1,'shengyu-server',1002015001,'名字为【{}】的租户已被禁用','',NULL,'2024-08-20 22:30:35',NULL,'2024-08-20 22:30:35',0x00),(1825903256032055298,1,'shengyu-server',1002015002,'名字为【{}】的租户已过期','',NULL,'2024-08-20 22:30:35',NULL,'2024-08-20 22:30:35',0x00),(1825903256178855938,1,'shengyu-server',1002015003,'系统租户不能进行修改、删除等操作！','',NULL,'2024-08-20 22:30:35',NULL,'2024-08-20 22:30:35',0x00),(1825903256321462273,1,'shengyu-server',1002015004,'名字为【{}】的租户已存在','',NULL,'2024-08-20 22:30:35',NULL,'2024-08-20 22:30:35',0x00),(1825903256480845825,1,'shengyu-server',1002015005,'域名为【{}】的租户已存在','',NULL,'2024-08-20 22:30:35',NULL,'2024-08-20 22:30:35',0x00),(1825903256883499010,1,'shengyu-server',1002016000,'租户套餐不存在','',NULL,'2024-08-20 22:30:35',NULL,'2024-08-20 22:30:35',0x00),(1825903257068048385,1,'shengyu-server',1002016001,'租户正在使用该套餐，请给租户重新设置套餐后再尝试删除','',NULL,'2024-08-20 22:30:35',NULL,'2024-08-20 22:30:35',0x00),(1825903257223237634,1,'shengyu-server',1002016002,'名字为【{}】的租户套餐已被禁用','',NULL,'2024-08-20 22:30:35',NULL,'2024-08-20 22:30:35',0x00),(1825903258116624386,1,'shengyu-server',1002017000,'错误码不存在','',NULL,'2024-08-20 22:30:35',NULL,'2024-08-20 22:30:35',0x00),(1825903258305368065,1,'shengyu-server',1002017001,'已经存在编码为【{}】的错误码','',NULL,'2024-08-20 22:30:35',NULL,'2024-08-20 22:30:35',0x00),(1825903258443780098,1,'shengyu-server',1002018000,'社交授权失败，原因是：{}','',NULL,'2024-08-20 22:30:35',NULL,'2024-08-20 22:30:35',0x00),(1825903258980651009,1,'shengyu-server',1002018001,'社交授权失败，找不到对应的用户','',NULL,'2024-08-20 22:30:35',NULL,'2024-08-20 22:30:35',0x00),(1825903259572047873,1,'shengyu-server',1002018200,'获得手机号失败','',NULL,'2024-08-20 22:30:35',NULL,'2024-08-20 22:30:35',0x00),(1825903259735625730,1,'shengyu-server',1002018201,'获得小程序码失败','',NULL,'2024-08-20 22:30:35',NULL,'2026-03-31 09:28:42',0x00),(1825903259882426370,1,'shengyu-server',1002018201,'社交客户端已存在配置','',NULL,'2024-08-20 22:30:35',NULL,'2024-08-20 22:30:35',0x00),(1825903260025032706,1,'shengyu-server',1002019000,'系统敏感词在所有标签中都不存在','',NULL,'2024-08-20 22:30:35',NULL,'2024-08-20 22:30:35',0x00),(1825903260234747906,1,'shengyu-server',1002019001,'系统敏感词已在标签中存在','',NULL,'2024-08-20 22:30:36',NULL,'2024-08-20 22:30:36',0x00),(1825903260385742849,1,'shengyu-server',1002020000,'OAuth2 客户端不存在','',NULL,'2024-08-20 22:30:36',NULL,'2024-08-20 22:30:36',0x00),(1825903260603846658,1,'shengyu-server',1002020001,'OAuth2 客户端编号已存在','',NULL,'2024-08-20 22:30:36',NULL,'2024-08-20 22:30:36',0x00),(1825903260750647298,1,'shengyu-server',1002020002,'OAuth2 客户端已禁用','',NULL,'2024-08-20 22:30:36',NULL,'2024-08-20 22:30:36',0x00),(1825903260918419457,1,'shengyu-server',1002020003,'不支持该授权类型','',NULL,'2024-08-20 22:30:36',NULL,'2024-08-20 22:30:36',0x00),(1825903261098774529,1,'shengyu-server',1002020004,'授权范围过大','',NULL,'2024-08-20 22:30:36',NULL,'2024-08-20 22:30:36',0x00),(1825903261237186561,1,'shengyu-server',1002020005,'无效 redirect_uri: {}','',NULL,'2024-08-20 22:30:36',NULL,'2024-08-20 22:30:36',0x00),(1825903261383987201,1,'shengyu-server',1002020006,'无效 client_secret: {}','',NULL,'2024-08-20 22:30:36',NULL,'2024-08-20 22:30:36',0x00),(1825903261526593538,1,'shengyu-server',1002021000,'client_id 不匹配','',NULL,'2024-08-20 22:30:36',NULL,'2024-08-20 22:30:36',0x00),(1825903261673394177,1,'shengyu-server',1002021001,'redirect_uri 不匹配','',NULL,'2024-08-20 22:30:36',NULL,'2024-08-20 22:30:36',0x00),(1825903261845360642,1,'shengyu-server',1002021002,'state 不匹配','',NULL,'2024-08-20 22:30:36',NULL,'2024-08-20 22:30:36',0x00),(1825903262000549889,1,'shengyu-server',1002021003,'code 不存在','',NULL,'2024-08-20 22:30:36',NULL,'2024-08-20 22:30:36',0x00),(1825903262214459393,1,'shengyu-server',1002022000,'code 不存在','',NULL,'2024-08-20 22:30:36',NULL,'2024-08-20 22:30:36',0x00),(1825903262382231554,1,'shengyu-server',1002022001,'code 已过期','',NULL,'2024-08-20 22:30:36',NULL,'2024-08-20 22:30:36',0x00),(1825903262537420802,1,'shengyu-server',1002023000,'邮箱账号不存在','',NULL,'2024-08-20 22:30:36',NULL,'2024-08-20 22:30:36',0x00),(1825903262810050561,1,'shengyu-server',1002023001,'无法删除，该邮箱账号还有邮件模板','',NULL,'2024-08-20 22:30:36',NULL,'2024-08-20 22:30:36',0x00),(1825903263023960066,1,'shengyu-server',1002024000,'邮件模版不存在','',NULL,'2024-08-20 22:30:36',NULL,'2024-08-20 22:30:36',0x00),(1825903263334338561,1,'shengyu-server',1002024001,'邮件模版 code({}) 已存在','',NULL,'2024-08-20 22:30:36',NULL,'2024-08-20 22:30:36',0x00),(1825903263716020226,1,'shengyu-server',1002025000,'模板参数({})缺失','',NULL,'2024-08-20 22:30:36',NULL,'2024-08-20 22:30:36',0x00),(1825903264131256322,1,'shengyu-server',1002025001,'邮箱不存在','',NULL,'2024-08-20 22:30:36',NULL,'2024-08-20 22:30:36',0x00),(1825903265037225985,1,'shengyu-server',1002026000,'站内信模版不存在','',NULL,'2024-08-20 22:30:37',NULL,'2024-08-20 22:30:37',0x00),(1825903265246941186,1,'shengyu-server',1002026001,'已经存在编码为【{}】的站内信模板','',NULL,'2024-08-20 22:30:37',NULL,'2024-08-20 22:30:37',0x00),(1825903265452462082,1,'shengyu-server',1002028000,'模板参数({})缺失','',NULL,'2024-08-20 22:30:37',NULL,'2024-08-20 22:30:37',0x00),(2038790553476648961,1,'shengyu-server',1001003003,'文件上传失败','',NULL,'2026-03-31 09:28:42',NULL,'2026-03-31 09:28:42',0x00),(2038790553501814786,1,'shengyu-server',1001003004,'文件上传记录不存在','',NULL,'2026-03-31 09:28:42',NULL,'2026-03-31 09:28:42',0x00),(2038790553506009089,1,'shengyu-server',1002000010,'当前登录账号所属租户信息已被【删除/禁用】或所属用户已被【删除/禁用】','',NULL,'2026-03-31 09:28:42',NULL,'2026-03-31 09:28:42',0x00),(2038790553514397697,1,'shengyu-server',1002001006,'已经存在该组件名的菜单','',NULL,'2026-03-31 09:28:42',NULL,'2026-03-31 09:28:42',0x00),(2038790553535369217,1,'shengyu-server',1002018202,'获得小程序订阅消息模版失败','',NULL,'2026-03-31 09:28:42',NULL,'2026-03-31 09:28:42',0x00),(2038790553543757826,1,'shengyu-server',1002018203,'发送小程序订阅消息失败','',NULL,'2026-03-31 09:28:42',NULL,'2026-03-31 09:28:42',0x00),(2038790553547952130,1,'shengyu-server',1002018204,'上传微信小程序发货信息失败','',NULL,'2026-03-31 09:28:42',NULL,'2026-03-31 09:28:42',0x00),(2038790553556340738,1,'shengyu-server',1002018205,'上传微信小程序订单收货信息失败','',NULL,'2026-03-31 09:28:42',NULL,'2026-03-31 09:28:42',0x00),(2038790553560535041,1,'shengyu-server',1002018210,'社交客户端不存在','',NULL,'2026-03-31 09:28:42',NULL,'2026-03-31 09:28:42',0x00),(2038790553564729345,1,'shengyu-server',1002018211,'社交客户端已存在配置','',NULL,'2026-03-31 09:28:42',NULL,'2026-03-31 09:28:42',0x00),(2038790553573117953,1,'shengyu-server',1002030000,'会话不存在','',NULL,'2026-03-31 09:28:42',NULL,'2026-03-31 09:28:42',0x00),(2038790553581506562,1,'shengyu-server',1002030001,'创建会话失败','',NULL,'2026-03-31 09:28:42',NULL,'2026-03-31 09:28:42',0x00),(2038790553585700866,1,'shengyu-server',1002030100,'消息不存在','',NULL,'2026-03-31 09:28:42',NULL,'2026-03-31 09:28:42',0x00),(2038790553594089473,1,'shengyu-server',1002030101,'消息发送失败','',NULL,'2026-03-31 09:28:42',NULL,'2026-03-31 09:28:42',0x00),(2038790553598283778,1,'shengyu-server',1002030102,'消息撤回超时','',NULL,'2026-03-31 09:28:42',NULL,'2026-03-31 09:28:42',0x00),(2038790553606672385,1,'shengyu-server',1002030103,'无权撤回该消息','',NULL,'2026-03-31 09:28:42',NULL,'2026-03-31 09:28:42',0x00),(2038790553615060994,1,'shengyu-server',1002030104,'消息状态转换无效','',NULL,'2026-03-31 09:28:42',NULL,'2026-03-31 09:28:42',0x00),(2038790553615060995,1,'shengyu-server',1002030105,'暂不支持的消息类型','',NULL,'2026-03-31 09:28:42',NULL,'2026-03-31 09:28:42',0x00),(2038790553619255297,1,'shengyu-server',1002030106,'自定义表情不存在','',NULL,'2026-03-31 09:28:42',NULL,'2026-03-31 09:28:42',0x00),(2038790553627643905,1,'shengyu-server',1002030107,'该消息暂不支持添加到表情','',NULL,'2026-03-31 09:28:42',NULL,'2026-03-31 09:28:42',0x00),(2038790553631838210,1,'shengyu-server',1002030200,'群组不存在','',NULL,'2026-03-31 09:28:42',NULL,'2026-03-31 09:28:42',0x00),(2038790553631838211,1,'shengyu-server',1002030201,'群成员不存在','',NULL,'2026-03-31 09:28:42',NULL,'2026-03-31 09:28:42',0x00),(2038790553640226817,1,'shengyu-server',1002030202,'无权操作该群组','',NULL,'2026-03-31 09:28:42',NULL,'2026-03-31 09:28:42',0x00),(2038790553644421121,1,'shengyu-server',1002030203,'群成员数量已达上限','',NULL,'2026-03-31 09:28:42',NULL,'2026-03-31 09:28:42',0x00),(2038790553652809729,1,'shengyu-server',1002030204,'群组已解散','',NULL,'2026-03-31 09:28:42',NULL,'2026-03-31 09:28:42',0x00),(2038790553652809730,1,'shengyu-server',1002030205,'群主不能退出群组，请先转让群主','',NULL,'2026-03-31 09:28:42',NULL,'2026-03-31 09:28:42',0x00),(2038790553657004034,1,'shengyu-server',1002030206,'邀请码无效','',NULL,'2026-03-31 09:28:42',NULL,'2026-03-31 09:28:42',0x00),(2038790553665392642,1,'shengyu-server',1002030207,'您已经是群成员','',NULL,'2026-03-31 09:28:42',NULL,'2026-03-31 09:28:42',0x00),(2038790553665392643,1,'shengyu-server',1002030208,'群人数已达上限','',NULL,'2026-03-31 09:28:42',NULL,'2026-03-31 09:28:42',0x00),(2038790553673781249,1,'shengyu-server',1002030209,'加入该群需要审批','',NULL,'2026-03-31 09:28:42',NULL,'2026-03-31 09:28:42',0x00),(2038790553677975554,1,'shengyu-server',1002030210,'邀请码不存在','',NULL,'2026-03-31 09:28:42',NULL,'2026-03-31 09:28:42',0x00),(2038790553677975555,1,'shengyu-server',1002030250,'群文件不存在','',NULL,'2026-03-31 09:28:42',NULL,'2026-03-31 09:28:42',0x00),(2038790553686364161,1,'shengyu-server',1002030251,'您不是该群成员','',NULL,'2026-03-31 09:28:42',NULL,'2026-03-31 09:28:42',0x00),(2038790553690558466,1,'shengyu-server',1002030300,'联系人不存在','',NULL,'2026-03-31 09:28:42',NULL,'2026-03-31 09:28:42',0x00),(2038790553694752770,1,'shengyu-server',1002030301,'联系人设置更新失败','',NULL,'2026-03-31 09:28:42',NULL,'2026-03-31 09:28:42',0x00),(2038790553715724289,1,'shengyu-server',1002030400,'通知不存在','',NULL,'2026-03-31 09:28:42',NULL,'2026-03-31 09:28:42',0x00),(2038790553719918593,1,'shengyu-server',1002030401,'无权操作该通知','',NULL,'2026-03-31 09:28:42',NULL,'2026-03-31 09:28:42',0x00),(2038790553724112897,1,'shengyu-server',1002030500,'通话记录不存在','',NULL,'2026-03-31 09:28:42',NULL,'2026-03-31 09:28:42',0x00),(2038790553732501506,1,'shengyu-server',1002030501,'无权操作该通话','',NULL,'2026-03-31 09:28:42',NULL,'2026-03-31 09:28:42',0x00),(2038790553732501507,1,'shengyu-server',1002029000,'父分类不能为子分类，请重新选择父分类','',NULL,'2026-03-31 09:28:42',NULL,'2026-03-31 09:28:42',0x00),(2038790553736695809,1,'shengyu-server',1002029001,'主键不存在无法更新','',NULL,'2026-03-31 09:28:42',NULL,'2026-03-31 09:28:42',0x00),(2038790553745084417,1,'shengyu-server',1002029002,'不允许删除所有','',NULL,'2026-03-31 09:28:42',NULL,'2026-03-31 09:28:42',0x00),(2038790553745084418,1,'shengyu-server',1002029003,'存在子类不允许删除','',NULL,'2026-03-31 09:28:42',NULL,'2026-03-31 09:28:42',0x00),(2038790553753473026,1,'shengyu-server',1002029004,'存在关联表单模板不允许删除','',NULL,'2026-03-31 09:28:42',NULL,'2026-03-31 09:28:42',0x00),(2038790553757667330,1,'shengyu-server',1002029005,'请选择设置流程处理人信息','',NULL,'2026-03-31 09:28:42',NULL,'2026-03-31 09:28:42',0x00),(2038790553757667331,1,'shengyu-server',1002029006,'当前用户无操作权限','',NULL,'2026-03-31 09:28:42',NULL,'2026-03-31 09:28:42',0x00),(2038790553766055938,1,'shengyu-server',1002029007,'创建流程者没有选择部门信息','',NULL,'2026-03-31 09:28:42',NULL,'2026-03-31 09:28:42',0x00),(2038790553766055939,1,'shengyu-server',1002029008,'请设置发起人部门层级主管信息','',NULL,'2026-03-31 09:28:42',NULL,'2026-03-31 09:28:42',0x00),(2038790553770250242,1,'shengyu-server',1002029009,'未找到任何主管信息','',NULL,'2026-03-31 09:28:42',NULL,'2026-03-31 09:28:42',0x00),(2038790553774444545,1,'shengyu-server',1002029010,'主键不存在无法更新','',NULL,'2026-03-31 09:28:42',NULL,'2026-03-31 09:28:42',0x00),(2038790553774444546,1,'shengyu-server',1002029011,'业务表单配置内容有误','',NULL,'2026-03-31 09:28:42',NULL,'2026-03-31 09:28:42',0x00),(2038790553774444547,1,'shengyu-server',1002029012,'当前ID执行任务不存在','',NULL,'2026-03-31 09:28:42',NULL,'2026-03-31 09:28:42',0x00),(2038790553782833153,1,'shengyu-server',1002029013,'指定用户不存在','',NULL,'2026-03-31 09:28:42',NULL,'2026-03-31 09:28:42',0x00),(2038790553791221762,1,'shengyu-server',1002029014,'用户【{}】已抄送，请勿重复操作','',NULL,'2026-03-31 09:28:42',NULL,'2026-03-31 09:28:42',0x00),(2038790553791221763,1,'shengyu-server',1002029015,'流程实例已结束','',NULL,'2026-03-31 09:28:42',NULL,'2026-03-31 09:28:42',0x00),(2038790553795416066,1,'shengyu-server',1002029016,'该审批流程不允许撤回','',NULL,'2026-03-31 09:28:42',NULL,'2026-03-31 09:28:42',0x00),(2038790553795416067,1,'shengyu-server',1002029017,'发起人节点不允许继续撤回','',NULL,'2026-03-31 09:28:42',NULL,'2026-03-31 09:28:42',0x00),(2038790553921245186,1,'shengyu-server',1002029018,'未发现指定审批流程','',NULL,'2026-03-31 09:28:42',NULL,'2026-03-31 09:28:42',0x00),(2038790553925439490,1,'shengyu-server',1002029019,'未发现指定业务流程表单模板','',NULL,'2026-03-31 09:28:42',NULL,'2026-03-31 09:28:42',0x00),(2038790553933828097,1,'shengyu-server',1002029020,'当前流程实例不存在','',NULL,'2026-03-31 09:28:42',NULL,'2026-03-31 09:28:42',0x00),(2038790553946411009,1,'shengyu-server',1002029021,'指定ID任务已执行完成','',NULL,'2026-03-31 09:28:42',NULL,'2026-03-31 09:28:42',0x00),(2038790553954799618,1,'shengyu-server',1002029022,'保存保单内容失败','',NULL,'2026-03-31 09:28:42',NULL,'2026-03-31 09:28:42',0x00),(2038790553958993921,1,'shengyu-server',1002029023,'指定流程模型不存在','',NULL,'2026-03-31 09:28:42',NULL,'2026-03-31 09:28:42',0x00),(2038790553967382529,1,'shengyu-server',1002029024,'节点【{}】发起人自选未设置处理人员','',NULL,'2026-03-31 09:28:42',NULL,'2026-03-31 09:28:42',0x00),(2038790553971576834,1,'shengyu-server',1002029025,'节点【{}】未设置处理人员','',NULL,'2026-03-31 09:28:42',NULL,'2026-03-31 09:28:42',0x00),(2038790553971576835,1,'shengyu-server',1002029026,'流程启动失败','',NULL,'2026-03-31 09:28:42',NULL,'2026-03-31 09:28:42',0x00),(2038790553979965442,1,'shengyu-server',1002029027,'保存保单失败','',NULL,'2026-03-31 09:28:42',NULL,'2026-03-31 09:28:42',0x00),(2038790553984159746,1,'shengyu-server',1002029028,'流程已执行结束不允许删除','',NULL,'2026-03-31 09:28:42',NULL,'2026-03-31 09:28:42',0x00),(2038790553992548354,1,'shengyu-server',1002029029,'未发现指定流程模型','',NULL,'2026-03-31 09:28:42',NULL,'2026-03-31 09:28:42',0x00),(2038790553992548355,1,'shengyu-server',1002029030,'流程定义分类ID不存在','',NULL,'2026-03-31 09:28:42',NULL,'2026-03-31 09:28:42',0x00),(2038790553996742658,1,'shengyu-server',1002029031,'模型节点名称不允许重复','',NULL,'2026-03-31 09:28:42',NULL,'2026-03-31 09:28:42',0x00),(2038790554000936962,1,'shengyu-server',1002029032,'自动通过节点配置错误，请确保包含在条件分支节点中','',NULL,'2026-03-31 09:28:42',NULL,'2026-03-31 09:28:42',0x00),(2038790554000936963,1,'shengyu-server',1002029033,'自动拒绝节点配置错误，请确保包含在条件分支节点中','',NULL,'2026-03-31 09:28:42',NULL,'2026-03-31 09:28:42',0x00),(2038790554009325569,1,'shengyu-server',1002029034,'路由节点必须配置错误，请确保配置路由分支','',NULL,'2026-03-31 09:28:42',NULL,'2026-03-31 09:28:42',0x00),(2038790554017714178,1,'shengyu-server',1002029035,'子流程节点配置错误，请确保已选择子流程','',NULL,'2026-03-31 09:28:42',NULL,'2026-03-31 09:28:42',0x00),(2038790554017714179,1,'shengyu-server',1002029036,'必须存在两个以上节点','',NULL,'2026-03-31 09:28:42',NULL,'2026-03-31 09:28:42',0x00),(2038790554021908482,1,'shengyu-server',1002029037,'存在多个条件表达式为空','',NULL,'2026-03-31 09:28:42',NULL,'2026-03-31 09:28:42',0x00),(2038790554026102785,1,'shengyu-server',1002029038,'存在多个条件子节点为空','',NULL,'2026-03-31 09:28:42',NULL,'2026-03-31 09:28:42',0x00),(2038790554026102786,1,'shengyu-server',1002029039,'存在条件节点KEY重复','',NULL,'2026-03-31 09:28:42',NULL,'2026-03-31 09:28:42',0x00),(2038790554034491393,1,'shengyu-server',1002029040,'必须存在审批节点','',NULL,'2026-03-31 09:28:42',NULL,'2026-03-31 09:28:42',0x00),(2038790554034491394,1,'shengyu-server',1002029041,'流程定义管理权限保存失败','',NULL,'2026-03-31 09:28:42',NULL,'2026-03-31 09:28:42',0x00),(2038790554089017345,1,'shengyu-server',1002029042,'流程发起人参与者信息保持失败','',NULL,'2026-03-31 09:28:42',NULL,'2026-03-31 09:28:42',0x00),(2038790554089017346,1,'shengyu-server',1002029043,'流程定义配置保存失败','',NULL,'2026-03-31 09:28:42',NULL,'2026-03-31 09:28:42',0x00),(2038790554093211650,1,'shengyu-server',1002029044,'流程唯一标识key不允许重复','',NULL,'2026-03-31 09:28:42',NULL,'2026-03-31 09:28:42',0x00),(2038790554101600257,1,'shengyu-server',1002029045,'无权限编辑操作审批流程','',NULL,'2026-03-31 09:28:42',NULL,'2026-03-31 09:28:42',0x00),(2038790554105794561,1,'shengyu-server',1002029046,'流程顺序保存失败','',NULL,'2026-03-31 09:28:42',NULL,'2026-03-31 09:28:42',0x00),(2038790554114183170,1,'shengyu-server',1002029047,'流程分类顺序保存失败','',NULL,'2026-03-31 09:28:42',NULL,'2026-03-31 09:28:42',0x00),(2038790554114183171,1,'shengyu-server',1002029048,'流程模型节点查询异常','',NULL,'2026-03-31 09:28:42',NULL,'2026-03-31 09:28:42',0x00),(2038790554118377474,1,'shengyu-server',1002029049,'分类名称已存在，请更换其它名称','',NULL,'2026-03-31 09:28:42',NULL,'2026-03-31 09:28:42',0x00),(2038790554126766081,1,'shengyu-server',1002029050,'主键不存在无法更新','',NULL,'2026-03-31 09:28:42',NULL,'2026-03-31 09:28:42',0x00),(2038790554130960385,1,'shengyu-server',1002029051,'存在流程定义关联不允许删除','',NULL,'2026-03-31 09:28:42',NULL,'2026-03-31 09:28:42',0x00),(2038790554130960386,1,'shengyu-server',1002029052,'抄送节点配置错误，请配置处理人或允许抄送自选','',NULL,'2026-03-31 09:28:42',NULL,'2026-03-31 09:28:42',0x00),(2038790554139348994,1,'shengyu-server',1002029053,'无该任务的操作权限','',NULL,'2026-03-31 09:28:42',NULL,'2026-03-31 09:28:42',0x00),(2038790554139348995,1,'shengyu-server',1002029054,'请登录后再操作审批流程','',NULL,'2026-03-31 09:28:42',NULL,'2026-03-31 09:28:42',0x00),(2038790554143543297,1,'shengyu-server',1002029055,'无权限编辑操作审批流程','',NULL,'2026-03-31 09:28:42',NULL,'2026-03-31 09:28:42',0x00),(2038790554151931906,1,'shengyu-server',1002029056,'指定成员审批配置错误，请确保配置处理人员','',NULL,'2026-03-31 09:28:42',NULL,'2026-03-31 09:28:42',0x00),(2038790554151931907,1,'shengyu-server',1002029057,'指定用户ID不能为空','',NULL,'2026-03-31 09:28:42',NULL,'2026-03-31 09:28:42',0x00),(2038790554160320513,1,'shengyu-server',1002029058,'转办人员不能设置为自己','',NULL,'2026-03-31 09:28:42',NULL,'2026-03-31 09:28:42',0x00),(2038790554160320514,1,'shengyu-server',1002029059,'转办时间待办人不能为空','',NULL,'2026-03-31 09:28:42',NULL,'2026-03-31 09:28:42',0x00),(2038790554164514817,1,'shengyu-server',1002029060,'转交人员不能设置为自己','',NULL,'2026-03-31 09:28:42',NULL,'2026-03-31 09:28:42',0x00),(2038790554172903425,1,'shengyu-server',1002029061,'流程任务ID和流程历史任务不能都为空','',NULL,'2026-03-31 09:28:42',NULL,'2026-03-31 09:28:42',0x00),(2038790554177097729,1,'shengyu-server',1002029062,'当前ID执行任务不存在','',NULL,'2026-03-31 09:28:42',NULL,'2026-03-31 09:28:42',0x00),(2038790554177097730,1,'shengyu-server',1002029063,'当前ID执行历史任务不存在','',NULL,'2026-03-31 09:28:42',NULL,'2026-03-31 09:28:42',0x00),(2038790554181292033,1,'shengyu-server',1002029064,'用户【{}】已传阅，请勿重复操作','',NULL,'2026-03-31 09:28:42',NULL,'2026-03-31 09:28:42',0x00),(2038790554181292034,1,'shengyu-server',1002029065,'历史任务参与者信息不存在','',NULL,'2026-03-31 09:28:42',NULL,'2026-03-31 09:28:42',0x00),(2038790554189680641,1,'shengyu-server',1002029066,'没有走过发起人节点的流程不允许继续撤回','',NULL,'2026-03-31 09:28:42',NULL,'2026-03-31 09:28:42',0x00),(2038790554193874946,1,'shengyu-server',1002029067,'撤回失败,请联系管理员','',NULL,'2026-03-31 09:28:42',NULL,'2026-03-31 09:28:42',0x00),(2038790554193874947,1,'shengyu-server',1002029068,'非发起人不允许撤回','',NULL,'2026-03-31 09:28:42',NULL,'2026-03-31 09:28:42',0x00),(2044060602864328706,1,'shengyu-server',1002030211,'加群申请不存在','',NULL,'2026-04-14 22:29:59',NULL,'2026-04-14 22:29:59',0x00),(2044060602893688833,1,'shengyu-server',1002030212,'加群申请状态已变更','',NULL,'2026-04-14 22:29:59',NULL,'2026-04-14 22:29:59',0x00),(2044060602910466050,1,'shengyu-server',1002030213,'您已提交过加群申请，请等待管理员处理','',NULL,'2026-04-14 22:29:59',NULL,'2026-04-14 22:29:59',0x00),(2045810595564359682,1,'shengyu-server',1002030214,'当前群已开启全员禁言','',NULL,'2026-04-19 18:23:50',NULL,'2026-04-19 18:23:50',0x00),(2045810595581136897,1,'shengyu-server',1002030215,'您已被禁言，暂时无法发送消息','',NULL,'2026-04-19 18:23:50',NULL,'2026-04-19 18:23:50',0x00),(2046416834535145473,1,'shengyu-server',1002030216,'邀请码已失效','',NULL,'2026-04-21 10:32:49',NULL,'2026-04-21 10:32:49',0x00),(2046416834564505601,1,'shengyu-server',1002030217,'邀请码已过期','',NULL,'2026-04-21 10:32:49',NULL,'2026-04-21 10:32:49',0x00),(2046416834577088513,1,'shengyu-server',1002030218,'邀请码使用次数已达上限','',NULL,'2026-04-21 10:32:49',NULL,'2026-04-21 10:32:49',0x00),(2046416834593865730,1,'shengyu-server',1002030219,'当前邀请码不属于本租户','',NULL,'2026-04-21 10:32:49',NULL,'2026-04-21 10:32:49',0x00),(2060558630030778369,1,'shengyu-server',1002030220,'操作过于频繁，请稍后再试','',NULL,'2026-05-30 11:07:15',NULL,'2026-05-30 11:07:15',0x00),(2060558630051749889,1,'shengyu-server',1002030221,'入群申请提交过于频繁，请稍后再试','',NULL,'2026-05-30 11:07:15',NULL,'2026-05-30 11:07:15',0x00),(2060922899092058113,1,'shengyu-server',1002030222,'你已被移出群聊，无法执行此操作','',NULL,'2026-05-31 11:14:44',NULL,'2026-05-31 14:35:28',0x00),(2060973414618345474,1,'shengyu-server',1002030223,'你已退出该群聊，无法执行此操作','',NULL,'2026-05-31 14:35:28',NULL,'2026-05-31 14:35:28',0x00),(2060973414639316993,1,'shengyu-server',1002030224,'你已不在群聊中，无法执行此操作','',NULL,'2026-05-31 14:35:28',NULL,'2026-05-31 14:35:28',0x00),(2065427284404797442,1,'shengyu-server',1001003005,'分片上传任务不存在','',NULL,'2026-06-12 21:33:33',NULL,'2026-06-12 21:33:33',0x00),(2065427284450934786,1,'shengyu-server',1001003006,'分片上传任务已过期','',NULL,'2026-06-12 21:33:33',NULL,'2026-06-12 21:33:33',0x00),(2065427284467712001,1,'shengyu-server',1001003007,'分片上传任务已取消','',NULL,'2026-06-12 21:33:33',NULL,'2026-06-12 21:33:33',0x00),(2065427284492877826,1,'shengyu-server',1001003008,'分片上传任务已完成','',NULL,'2026-06-12 21:33:33',NULL,'2026-06-12 21:33:33',0x00),(2065427284522237953,1,'shengyu-server',1001003009,'分片序号超出范围','',NULL,'2026-06-12 21:33:33',NULL,'2026-06-12 21:33:33',0x00),(2065427284539015169,1,'shengyu-server',1001003010,'分片上传失败','',NULL,'2026-06-12 21:33:33',NULL,'2026-06-12 21:33:33',0x00),(2065427284559986690,1,'shengyu-server',1001003011,'并非所有分片都已上传，无法合并','',NULL,'2026-06-12 21:33:33',NULL,'2026-06-12 21:33:33',0x00),(2065427284593541122,1,'shengyu-server',1001003012,'分片合并失败','',NULL,'2026-06-12 21:33:33',NULL,'2026-06-12 21:33:33',0x00),(2079923575524466689,1,'shengyu-server',1002050000,'通话记录不存在','',NULL,'2026-07-22 21:36:38',NULL,'2026-07-22 21:36:38',0x00),(2079923575549632514,1,'shengyu-server',1002050001,'被叫方ID不能为空','',NULL,'2026-07-22 21:36:38',NULL,'2026-07-22 21:36:38',0x00),(2079923575558021121,1,'shengyu-server',1002050002,'无权操作该通话','',NULL,'2026-07-22 21:36:38',NULL,'2026-07-22 21:36:38',0x00),(2079923575570604033,1,'shengyu-server',1002050003,'用户正在通话中','',NULL,'2026-07-22 21:36:38',NULL,'2026-07-22 21:36:38',0x00),(2079923575583186946,1,'shengyu-server',1002050004,'通话状态异常','',NULL,'2026-07-22 21:36:38',NULL,'2026-07-22 21:36:38',0x00),(2100781793670643713,1,'shengyu-server',1002003014,'当前邮箱账号已创建过企业，不能重复创建','',NULL,'2026-09-18 10:59:45',NULL,'2026-09-18 10:59:45',0x00),(2100781793725169665,1,'shengyu-server',1002003015,'当前邮箱账号已在该企业中，无需重复加入','',NULL,'2026-09-18 10:59:45',NULL,'2026-09-18 10:59:45',0x00),(2100781793754529793,1,'shengyu-server',1002003016,'当前暂未开放 App 自助注册，请联系管理员','',NULL,'2026-09-18 10:59:45',NULL,'2026-09-18 10:59:45',0x00),(2100781793813250049,1,'shengyu-server',1002003017,'邀请码无效、已过期或已用完','',NULL,'2026-09-18 10:59:45',NULL,'2026-09-18 10:59:45',0x00),(2100781793838415874,1,'shengyu-server',1002003018,'加入申请不存在或状态已变更','',NULL,'2026-09-18 10:59:45',NULL,'2026-09-18 10:59:45',0x00),(2100781793884553218,1,'shengyu-server',1002003019,'邮箱验证码无效或已过期','',NULL,'2026-09-18 10:59:45',NULL,'2026-09-18 10:59:45',0x00),(2100781793905524738,1,'shengyu-server',1002003020,'验证码发送过于频繁，请稍后再试','',NULL,'2026-09-18 10:59:45',NULL,'2026-09-18 10:59:45',0x00),(2100781793943273474,1,'shengyu-server',1002003021,'已提交加入申请，请等待企业管理员审核','',NULL,'2026-09-18 10:59:45',NULL,'2026-09-18 10:59:45',0x00),(2100781794081685506,1,'shengyu-server',1001002002,'已发布应用版本不能删除，请先暂停','',NULL,'2026-09-18 10:59:45',NULL,'2026-09-18 10:59:45',0x00),(2100781794111045633,1,'shengyu-server',1001002003,'整包更新必须填写下载或跳转地址','',NULL,'2026-09-18 10:59:45',NULL,'2026-09-18 10:59:45',0x00),(2100781794136211458,1,'shengyu-server',1001002004,'安装包类型与所选平台不匹配','',NULL,'2026-09-18 10:59:45',NULL,'2026-09-18 10:59:45',0x00),(2100781794178154498,1,'shengyu-server',1002030225,'群聊至少需要 3 名成员','',NULL,'2026-09-18 10:59:45',NULL,'2026-09-18 10:59:45',0x00);
/*!40000 ALTER TABLE `platform_error_code` ENABLE KEYS */;
UNLOCK TABLES;

LOCK TABLES `platform_oauth2_client` WRITE;
/*!40000 ALTER TABLE `platform_oauth2_client` DISABLE KEYS */;
INSERT INTO `platform_oauth2_client` (`id`, `client_id`, `secret`, `name`, `logo`, `description`, `status`, `access_token_validity_seconds`, `refresh_token_validity_seconds`, `redirect_uris`, `authorized_grant_types`, `scopes`, `auto_approve_scopes`, `authorities`, `resource_ids`, `additional_information`, `creator`, `create_time`, `updater`, `update_time`, `deleted`) VALUES (1,'default','admin123','平台使用','http://test.shengyu.iocoder.cn/a5e2e244368878a366b516805a4aabf1.png','我是描述',0,1800,43200,'[\"http://shengyukj.top/\",\"http://shengyukj.top/\"]','[\"password\",\"authorization_code\",\"implicit\",\"refresh_token\"]','[\"user.read\",\"user.write\"]','[]','[\"user.read\",\"user.write\"]','[]','{}','1','2022-05-11 21:47:12','1','2024-01-21 18:16:13',0x00),(506659178795077,'tenant','admin123','租户使用','http://127.0.0.1:48080/platform-api/infra/file/4/get/c8ba40f1caf77009434aae5130fa3ad54b25d3a649f67fbe63326933f9b6e40b.png',NULL,0,1800,43200,'[\"http://121.43.32.181\"]','[\"password\",\"authorization_code\",\"implicit\",\"refresh_token\"]','[\"user.read\",\"user.write\"]','[]','[\"user.read\",\"user.write\"]','[]',NULL,'1','2024-01-21 18:21:31','1','2024-01-21 18:22:26',0x00),(506659178795078,'tenant_im_uniappx','admin123','租户im使用','http://127.0.0.1:48080/platform-api/infra/file/4/get/c8ba40f1caf77009434aae5130fa3ad54b25d3a649f67fbe63326933f9b6e40b.png',NULL,0,1800,43200,'[\"http://121.43.32.181\"]','[\"password\",\"authorization_code\",\"implicit\",\"refresh_token\"]','[\"user.read\",\"user.write\"]','[]','[\"user.read\",\"user.write\"]','[]',NULL,'1','2024-01-21 18:21:31','1','2024-01-21 18:22:26',0x00);
/*!40000 ALTER TABLE `platform_oauth2_client` ENABLE KEYS */;
UNLOCK TABLES;

LOCK TABLES `tenant_package` WRITE;
/*!40000 ALTER TABLE `tenant_package` DISABLE KEYS */;
INSERT INTO `tenant_package` (`id`, `name`, `status`, `remark`, `menu_ids`, `creator`, `create_time`, `updater`, `update_time`, `deleted`) VALUES (1790399764110786000,'普通套餐',0,'通用套餐','[1024, 1, 1025, 1026, 1027, 1028, 1029, 1030, 1036, 1037, 1038, 1039, 1040, 1042, 1043, 1045, 1046, 1048, 2083, 1063, 1064, 1065, 1093, 1094, 1095, 1096, 1097, 1098, 1100, 1101, 1102, 1103, 1104, 1105, 1106, 2130, 1107, 2131, 1108, 2132, 509115459203141, 1109, 2133, 2134, 1110, 2135, 1111, 2136, 1112, 2137, 1113, 2138, 1114, 2139, 1115, 2140, 2141, 2142, 2143, 2144, 2145, 2146, 2147, 100, 2148, 101, 2149, 102, 2150, 103, 2151, 104, 2152, 105, 107, 108, 109, 509114757075013, 509113910849605, 509114900414533, 509115017441349, 2447, 2448, 2449, 2450, 2451, 2452, 2453, 509115790061637, 1247, 1248, 1249, 1250, 1251, 1252, 1001, 1002, 1003, 1004, 1005, 1261, 1006, 1007, 1263, 1008, 1264, 1009, 1265, 1010, 1266, 1011, 1267, 1012, 500, 1013, 501, 1014, 1015, 1016, 1017, 1018, 1019, 509115637026885, 1020, 1021, 1022, 1023, 1900000000000000001]','1','2022-02-22 00:54:00','1','2026-09-18 13:41:50',0x00);
/*!40000 ALTER TABLE `tenant_package` ENABLE KEYS */;
UNLOCK TABLES;

LOCK TABLES `tenant_menu` WRITE;
/*!40000 ALTER TABLE `tenant_menu` DISABLE KEYS */;
INSERT INTO `tenant_menu` (`id`, `name`, `permission`, `type`, `sort`, `parent_id`, `path`, `icon`, `component`, `component_name`, `status`, `visible`, `keep_alive`, `always_show`, `dimension`, `plug_app_sn`, `creator`, `create_time`, `updater`, `update_time`, `deleted`) VALUES (1,'系统管理','',1,10,0,'/system','system',NULL,NULL,0,0x01,0x01,0x01,0,NULL,'admin','2021-01-05 17:03:48','1','2022-04-20 17:03:10',0x00),(100,'用户管理','system:user:list',2,1,1,'user','user','system/user/index','SystemUser',0,0x01,0x01,0x01,0,NULL,'admin','2021-01-05 17:03:48','1','2023-04-08 08:31:59',0x00),(101,'角色管理','',2,2,1,'role','peoples','system/role/index','SystemRole',0,0x01,0x01,0x01,0,NULL,'admin','2021-01-05 17:03:48','1','2023-04-08 08:33:59',0x00),(103,'部门管理','',2,4,1,'dept','tree','system/dept/index','SystemDept',0,0x01,0x01,0x01,0,NULL,'admin','2021-01-05 17:03:48','1','2023-04-08 08:35:32',0x00),(104,'岗位管理','',2,5,1,'post','post','system/post/index','SystemPost',0,0x01,0x01,0x01,0,NULL,'admin','2021-01-05 17:03:48','1','2023-04-08 08:36:21',0x00),(107,'通知公告','',2,8,1,'notice','message','system/notice/index','SystemNotice',0,0x01,0x01,0x01,0,NULL,'admin','2021-01-05 17:03:48','1','2023-04-08 08:45:06',0x00),(108,'审计日志','',1,9,1,'log','log','',NULL,0,0x01,0x01,0x01,0,NULL,'admin','2021-01-05 17:03:48','1','2022-04-20 17:03:10',0x00),(109,'令牌管理','',2,2,1261,'token','online','system/oauth2/token/index','SystemTokenClient',0,0x01,0x01,0x01,0,NULL,'admin','2021-01-05 17:03:48','1','2023-04-08 08:47:41',0x00),(500,'操作日志','',2,1,108,'operate-log','form','system/operatelog/index','SystemOperateLog',0,0x01,0x01,0x01,0,NULL,'admin','2021-01-05 17:03:48','1','2023-04-08 08:47:00',0x00),(501,'登录日志','',2,2,108,'login-log','logininfor','system/loginlog/index','SystemLoginLog',0,0x01,0x01,0x01,0,NULL,'admin','2021-01-05 17:03:48','1','2023-04-08 08:46:18',0x00),(1001,'用户查询','system:user:query',3,1,100,'','#','',NULL,0,0x01,0x01,0x01,0,NULL,'admin','2021-01-05 17:03:48','','2022-04-20 17:03:10',0x00),(1002,'用户新增','system:user:create',3,2,100,'','','',NULL,0,0x01,0x01,0x01,0,NULL,'admin','2021-01-05 17:03:48','1','2022-04-20 17:03:10',0x00),(1003,'用户修改','system:user:update',3,3,100,'','','',NULL,0,0x01,0x01,0x01,0,NULL,'admin','2021-01-05 17:03:48','1','2022-04-20 17:03:10',0x00),(1004,'用户删除','system:user:delete',3,4,100,'','','',NULL,0,0x01,0x01,0x01,0,NULL,'admin','2021-01-05 17:03:48','1','2022-04-20 17:03:10',0x00),(1005,'用户导出','system:user:export',3,5,100,'','#','',NULL,0,0x01,0x01,0x01,0,NULL,'admin','2021-01-05 17:03:48','','2022-04-20 17:03:10',0x00),(1006,'用户导入','system:user:import',3,6,100,'','#','',NULL,0,0x01,0x01,0x01,0,NULL,'admin','2021-01-05 17:03:48','','2022-04-20 17:03:10',0x00),(1007,'重置密码','system:user:update-password',3,7,100,'','','',NULL,0,0x01,0x01,0x01,0,NULL,'admin','2021-01-05 17:03:48','1','2022-04-20 17:03:10',0x00),(1008,'角色查询','system:role:query',3,1,101,'','#','',NULL,0,0x01,0x01,0x01,0,NULL,'admin','2021-01-05 17:03:48','','2022-04-20 17:03:10',0x00),(1009,'角色新增','system:role:create',3,2,101,'','','',NULL,0,0x01,0x01,0x01,0,NULL,'admin','2021-01-05 17:03:48','1','2022-04-20 17:03:10',0x00),(1010,'角色修改','system:role:update',3,3,101,'','','',NULL,0,0x01,0x01,0x01,0,NULL,'admin','2021-01-05 17:03:48','1','2022-04-20 17:03:10',0x00),(1011,'角色删除','system:role:delete',3,4,101,'','','',NULL,0,0x01,0x01,0x01,0,NULL,'admin','2021-01-05 17:03:48','1','2022-04-20 17:03:10',0x00),(1012,'角色导出','system:role:export',3,5,101,'','#','',NULL,0,0x01,0x01,0x01,0,NULL,'admin','2021-01-05 17:03:48','','2022-04-20 17:03:10',0x00),(1017,'部门查询','system:dept:query',3,1,103,'','#','',NULL,0,0x01,0x01,0x01,0,NULL,'admin','2021-01-05 17:03:48','','2022-04-20 17:03:10',0x00),(1018,'部门新增','system:dept:create',3,2,103,'','','',NULL,0,0x01,0x01,0x01,0,NULL,'admin','2021-01-05 17:03:48','1','2022-04-20 17:03:10',0x00),(1019,'部门修改','system:dept:update',3,3,103,'','','',NULL,0,0x01,0x01,0x01,0,NULL,'admin','2021-01-05 17:03:48','1','2022-04-20 17:03:10',0x00),(1020,'部门删除','system:dept:delete',3,4,103,'','','',NULL,0,0x01,0x01,0x01,0,NULL,'admin','2021-01-05 17:03:48','1','2022-04-20 17:03:10',0x00),(1021,'岗位查询','system:post:query',3,1,104,'','#','',NULL,0,0x01,0x01,0x01,0,NULL,'admin','2021-01-05 17:03:48','','2022-04-20 17:03:10',0x00),(1022,'岗位新增','system:post:create',3,2,104,'','','',NULL,0,0x01,0x01,0x01,0,NULL,'admin','2021-01-05 17:03:48','1','2022-04-20 17:03:10',0x00),(1023,'岗位修改','system:post:update',3,3,104,'','','',NULL,0,0x01,0x01,0x01,0,NULL,'admin','2021-01-05 17:03:48','1','2022-04-20 17:03:10',0x00),(1024,'岗位删除','system:post:delete',3,4,104,'','','',NULL,0,0x01,0x01,0x01,0,NULL,'admin','2021-01-05 17:03:48','1','2022-04-20 17:03:10',0x00),(1025,'岗位导出','system:post:export',3,5,104,'','#','',NULL,0,0x01,0x01,0x01,0,NULL,'admin','2021-01-05 17:03:48','','2022-04-20 17:03:10',0x00),(1036,'公告查询','system:notice:query',3,1,107,'#','#','',NULL,0,0x01,0x01,0x01,0,NULL,'admin','2021-01-05 17:03:48','','2022-04-20 17:03:10',0x00),(1037,'公告新增','system:notice:create',3,2,107,'','','',NULL,0,0x01,0x01,0x01,0,NULL,'admin','2021-01-05 17:03:48','1','2022-04-20 17:03:10',0x00),(1038,'公告修改','system:notice:update',3,3,107,'','','',NULL,0,0x01,0x01,0x01,0,NULL,'admin','2021-01-05 17:03:48','1','2022-04-20 17:03:10',0x00),(1039,'公告删除','system:notice:delete',3,4,107,'','','',NULL,0,0x01,0x01,0x01,0,NULL,'admin','2021-01-05 17:03:48','1','2022-04-20 17:03:10',0x00),(1040,'操作查询','system:operate-log:query',3,1,500,'','','',NULL,0,0x01,0x01,0x01,0,NULL,'admin','2021-01-05 17:03:48','','2022-04-20 17:03:10',0x00),(1042,'日志导出','system:operate-log:export',3,2,500,'','','',NULL,0,0x01,0x01,0x01,0,NULL,'admin','2021-01-05 17:03:48','','2022-04-20 17:03:10',0x00),(1043,'登录查询','system:login-log:query',3,1,501,'#','#','',NULL,0,0x01,0x01,0x01,0,NULL,'admin','2021-01-05 17:03:48','','2022-04-20 17:03:10',0x00),(1045,'日志导出','system:login-log:export',3,3,501,'#','#','',NULL,0,0x01,0x01,0x01,0,NULL,'admin','2021-01-05 17:03:48','','2022-04-20 17:03:10',0x00),(1046,'令牌列表','system:oauth2-token:page',3,1,109,'','','',NULL,0,0x01,0x01,0x01,0,NULL,'admin','2021-01-05 17:03:48','1','2022-05-09 23:54:42',0x00),(1048,'令牌删除','system:oauth2-token:delete',3,2,109,'','','',NULL,0,0x01,0x01,0x01,0,NULL,'admin','2021-01-05 17:03:48','1','2022-05-09 23:54:53',0x00),(1063,'设置角色菜单权限','system:permission:assign-role-menu',3,6,101,'','','',NULL,0,0x01,0x01,0x01,0,NULL,'','2021-01-06 17:53:44','','2022-04-20 17:03:10',0x00),(1064,'设置角色数据权限','system:permission:assign-role-data-scope',3,7,101,'','','',NULL,0,0x01,0x01,0x01,0,NULL,'','2021-01-06 17:56:31','','2022-04-20 17:03:10',0x00),(1065,'设置用户角色','system:permission:assign-user-role',3,8,101,'','','',NULL,0,0x01,0x01,0x01,0,NULL,'','2021-01-07 10:23:28','','2022-04-20 17:03:10',0x00),(1093,'短信管理','',1,11,1,'sms','validCode',NULL,NULL,0,0x01,0x01,0x01,0,NULL,'1','2021-04-05 01:10:16','1','2024-04-02 22:04:15',0x01),(1094,'短信渠道','',2,0,1093,'sms-channel','phone','system/sms/channel/index','SystemSmsChannel',0,0x01,0x01,0x01,0,NULL,'','2021-04-01 11:07:15','1','2024-04-02 22:04:15',0x01),(1095,'短信渠道查询','system:sms-channel:query',3,1,1094,'','','',NULL,0,0x01,0x01,0x01,0,NULL,'','2021-04-01 11:07:15','','2024-04-02 22:04:15',0x01),(1096,'短信渠道创建','system:sms-channel:create',3,2,1094,'','','',NULL,0,0x01,0x01,0x01,0,NULL,'','2021-04-01 11:07:15','','2024-04-02 22:04:15',0x01),(1097,'短信渠道更新','system:sms-channel:update',3,3,1094,'','','',NULL,0,0x01,0x01,0x01,0,NULL,'','2021-04-01 11:07:15','','2024-04-02 22:04:15',0x01),(1098,'短信渠道删除','system:sms-channel:delete',3,4,1094,'','','',NULL,0,0x01,0x01,0x01,0,NULL,'','2021-04-01 11:07:15','','2024-04-02 22:04:15',0x01),(1100,'短信模板','',2,1,1093,'sms-template','phone','system/sms/template/index','SystemSmsTemplate',0,0x01,0x01,0x01,0,NULL,'','2021-04-01 17:35:17','1','2024-04-02 22:04:15',0x01),(1101,'短信模板查询','system:sms-template:query',3,1,1100,'','','',NULL,0,0x01,0x01,0x01,0,NULL,'','2021-04-01 17:35:17','','2024-04-02 22:04:15',0x01),(1102,'短信模板创建','system:sms-template:create',3,2,1100,'','','',NULL,0,0x01,0x01,0x01,0,NULL,'','2021-04-01 17:35:17','','2024-04-02 22:04:15',0x01),(1103,'短信模板更新','system:sms-template:update',3,3,1100,'','','',NULL,0,0x01,0x01,0x01,0,NULL,'','2021-04-01 17:35:17','','2024-04-02 22:04:15',0x01),(1104,'短信模板删除','system:sms-template:delete',3,4,1100,'','','',NULL,0,0x01,0x01,0x01,0,NULL,'','2021-04-01 17:35:17','','2024-04-02 22:04:15',0x01),(1105,'短信模板导出','system:sms-template:export',3,5,1100,'','','',NULL,0,0x01,0x01,0x01,0,NULL,'','2021-04-01 17:35:17','','2024-04-02 22:04:15',0x01),(1106,'发送测试短信','system:sms-template:send-sms',3,6,1100,'','','',NULL,0,0x01,0x01,0x01,0,NULL,'1','2021-04-11 00:26:40','1','2024-04-02 22:04:15',0x01),(1107,'短信日志','',2,2,1093,'sms-log','phone','system/sms/log/index','SystemSmsLog',0,0x01,0x01,0x01,0,NULL,'','2021-04-11 08:37:05','1','2024-04-02 22:04:15',0x01),(1108,'短信日志查询','system:sms-log:query',3,1,1107,'','','',NULL,0,0x01,0x01,0x01,0,NULL,'','2021-04-11 08:37:05','','2024-04-02 22:04:15',0x01),(1109,'短信日志导出','system:sms-log:export',3,5,1107,'','','',NULL,0,0x01,0x01,0x01,0,NULL,'','2021-04-11 08:37:05','','2024-04-02 22:04:15',0x01),(1110,'错误码管理','',2,12,1,'error-code','code','system/errorCode/index','SystemErrorCode',0,0x01,0x01,0x01,0,NULL,'','2021-04-13 21:46:42','1','2024-03-05 22:05:53',0x01),(1111,'错误码查询','system:error-code:query',3,1,1110,'','','',NULL,0,0x01,0x01,0x01,0,NULL,'','2021-04-13 21:46:42','','2024-03-05 22:05:49',0x01),(1112,'错误码创建','system:error-code:create',3,2,1110,'','','',NULL,0,0x01,0x01,0x01,0,NULL,'','2021-04-13 21:46:42','','2024-03-05 22:05:46',0x01),(1113,'错误码更新','system:error-code:update',3,3,1110,'','','',NULL,0,0x01,0x01,0x01,0,NULL,'','2021-04-13 21:46:42','','2024-03-05 22:05:43',0x01),(1114,'错误码删除','system:error-code:delete',3,4,1110,'','','',NULL,0,0x01,0x01,0x01,0,NULL,'','2021-04-13 21:46:42','','2024-03-05 22:05:40',0x01),(1115,'错误码导出','system:error-code:export',3,5,1110,'','','',NULL,0,0x01,0x01,0x01,0,NULL,'','2021-04-13 21:46:42','','2024-03-05 22:05:37',0x01),(1247,'敏感词管理','',2,13,1,'sensitive-word','education','system/sensitiveWord/index','SystemSensitiveWord',0,0x01,0x01,0x01,0,NULL,'','2022-04-07 16:55:03','1','2023-04-08 09:00:40',0x00),(1248,'敏感词查询','system:sensitive-word:query',3,1,1247,'','','',NULL,0,0x01,0x01,0x01,0,NULL,'','2022-04-07 16:55:03','','2022-04-20 17:03:10',0x00),(1249,'敏感词创建','system:sensitive-word:create',3,2,1247,'','','',NULL,0,0x01,0x01,0x01,0,NULL,'','2022-04-07 16:55:03','','2022-04-20 17:03:10',0x00),(1250,'敏感词更新','system:sensitive-word:update',3,3,1247,'','','',NULL,0,0x01,0x01,0x01,0,NULL,'','2022-04-07 16:55:03','','2022-04-20 17:03:10',0x00),(1251,'敏感词删除','system:sensitive-word:delete',3,4,1247,'','','',NULL,0,0x01,0x01,0x01,0,NULL,'','2022-04-07 16:55:03','','2022-04-20 17:03:10',0x00),(1252,'敏感词导出','system:sensitive-word:export',3,5,1247,'','','',NULL,0,0x01,0x01,0x01,0,NULL,'','2022-04-07 16:55:03','','2022-04-20 17:03:10',0x00),(1254,'作者动态','',1,0,0,'https://gitee.com/jinzheyi/yubb-saas-pro','people',NULL,NULL,0,0x01,0x01,0x01,0,NULL,'1','2022-04-23 01:03:15','1','2024-08-20 23:35:47',0x00),(1261,'OAuth 2.0','',1,10,1,'oauth2','people',NULL,NULL,0,0x01,0x01,0x01,0,NULL,'1','2022-05-09 23:38:17','1','2022-05-11 23:51:46',0x00),(1263,'应用管理','',2,0,1261,'oauth2/application','tool','system/oauth2/client/index','SystemOAuth2Client',0,0x01,0x01,0x01,0,NULL,'','2022-05-10 16:26:33','1','2024-03-05 21:52:25',0x01),(1264,'客户端查询','system:oauth2-client:query',3,1,1263,'','','',NULL,0,0x01,0x01,0x01,0,NULL,'','2022-05-10 16:26:33','1','2024-03-05 21:52:20',0x01),(1265,'客户端创建','system:oauth2-client:create',3,2,1263,'','','',NULL,0,0x01,0x01,0x01,0,NULL,'','2022-05-10 16:26:33','1','2024-03-05 21:52:16',0x01),(1266,'客户端更新','system:oauth2-client:update',3,3,1263,'','','',NULL,0,0x01,0x01,0x01,0,NULL,'','2022-05-10 16:26:33','1','2024-03-05 21:52:13',0x01),(1267,'客户端删除','system:oauth2-client:delete',3,4,1263,'','','',NULL,0,0x01,0x01,0x01,0,NULL,'','2022-05-10 16:26:33','1','2024-03-05 21:52:09',0x01),(2083,'地区管理','',2,14,1,'area','row','system/area/index','SystemArea',0,0x01,0x01,0x01,0,NULL,'1','2022-12-23 17:35:05','1','2023-04-08 09:01:37',0x00),(2130,'邮箱管理','',2,11,1,'mail','email',NULL,NULL,0,0x01,0x01,0x01,0,NULL,'1','2023-01-25 17:27:44','1','2024-04-02 22:04:58',0x01),(2131,'邮箱账号','',2,0,2130,'mail-account','user','system/mail/account/index','SystemMailAccount',0,0x01,0x01,0x01,0,NULL,'','2023-01-25 09:33:48','1','2024-04-02 22:04:58',0x01),(2132,'账号查询','system:mail-account:query',3,1,2131,'','','',NULL,0,0x01,0x01,0x01,0,NULL,'','2023-01-25 09:33:48','','2024-04-02 22:04:58',0x01),(2133,'账号创建','system:mail-account:create',3,2,2131,'','','',NULL,0,0x01,0x01,0x01,0,NULL,'','2023-01-25 09:33:48','','2024-04-02 22:04:58',0x01),(2134,'账号更新','system:mail-account:update',3,3,2131,'','','',NULL,0,0x01,0x01,0x01,0,NULL,'','2023-01-25 09:33:48','','2024-04-02 22:04:58',0x01),(2135,'账号删除','system:mail-account:delete',3,4,2131,'','','',NULL,0,0x01,0x01,0x01,0,NULL,'','2023-01-25 09:33:48','','2024-04-02 22:04:58',0x01),(2136,'邮件模版','',2,0,2130,'mail-template','education','system/mail/template/index','SystemMailTemplate',0,0x01,0x01,0x01,0,NULL,'','2023-01-25 12:05:31','1','2024-04-02 22:04:58',0x01),(2137,'模版查询','system:mail-template:query',3,1,2136,'','','',NULL,0,0x01,0x01,0x01,0,NULL,'','2023-01-25 12:05:31','','2024-04-02 22:04:58',0x01),(2138,'模版创建','system:mail-template:create',3,2,2136,'','','',NULL,0,0x01,0x01,0x01,0,NULL,'','2023-01-25 12:05:31','','2024-04-02 22:04:58',0x01),(2139,'模版更新','system:mail-template:update',3,3,2136,'','','',NULL,0,0x01,0x01,0x01,0,NULL,'','2023-01-25 12:05:31','','2024-04-02 22:04:58',0x01),(2140,'模版删除','system:mail-template:delete',3,4,2136,'','','',NULL,0,0x01,0x01,0x01,0,NULL,'','2023-01-25 12:05:31','','2024-04-02 22:04:58',0x01),(2141,'邮件记录','',2,0,2130,'mail-log','log','system/mail/log/index','SystemMailLog',0,0x01,0x01,0x01,0,NULL,'','2023-01-26 02:16:50','1','2024-04-02 22:04:58',0x01),(2142,'日志查询','system:mail-log:query',3,1,2141,'','','',NULL,0,0x01,0x01,0x01,0,NULL,'','2023-01-26 02:16:50','','2024-04-02 22:04:58',0x01),(2143,'发送测试邮件','system:mail-template:send-mail',3,5,2136,'','','',NULL,0,0x01,0x01,0x01,0,NULL,'1','2023-01-26 23:29:15','1','2024-04-02 22:04:58',0x01),(2144,'站内信管理','',1,11,1,'notify','message',NULL,NULL,0,0x01,0x01,0x01,0,NULL,'1','2023-01-28 10:25:18','1','2023-01-28 10:25:46',0x00),(2145,'模板管理','',2,0,2144,'notify-template','education','system/notify/template/index','SystemNotifyTemplate',0,0x01,0x01,0x01,0,NULL,'','2023-01-28 02:26:42','1','2023-04-08 08:54:39',0x00),(2146,'站内信模板查询','system:notify-template:query',3,1,2145,'','','',NULL,0,0x01,0x01,0x01,0,NULL,'','2023-01-28 02:26:42','','2023-01-28 02:26:42',0x00),(2147,'站内信模板创建','system:notify-template:create',3,2,2145,'','','',NULL,0,0x01,0x01,0x01,0,NULL,'','2023-01-28 02:26:42','','2023-01-28 02:26:42',0x00),(2148,'站内信模板更新','system:notify-template:update',3,3,2145,'','','',NULL,0,0x01,0x01,0x01,0,NULL,'','2023-01-28 02:26:42','','2023-01-28 02:26:42',0x00),(2149,'站内信模板删除','system:notify-template:delete',3,4,2145,'','','',NULL,0,0x01,0x01,0x01,0,NULL,'','2023-01-28 02:26:42','','2023-01-28 02:26:42',0x00),(2150,'发送测试站内信','system:notify-template:send-notify',3,5,2145,'','','',NULL,0,0x01,0x01,0x01,0,NULL,'1','2023-01-28 10:54:43','1','2023-01-28 10:54:43',0x00),(2151,'消息记录','',2,0,2144,'notify-message','edit','system/notify/message/index','SystemNotifyMessage',0,0x01,0x01,0x01,0,NULL,'','2023-01-28 04:28:22','1','2023-04-08 08:54:11',0x00),(2152,'站内信消息查询','system:notify-message:query',3,1,2151,'','','',NULL,0,0x01,0x01,0x01,0,NULL,'','2023-01-28 04:28:22','','2023-01-28 04:28:22',0x00),(2159,'开发文档','',1,1,0,'http://www.shengyukj.top','education',NULL,NULL,0,0x01,0x01,0x01,0,NULL,'1','2023-02-10 22:46:28','1','2024-08-20 23:37:23',0x00),(2160,'Cloud 开发文档','',1,2,0,'https://cloud.iocoder.cn','documentation',NULL,NULL,0,0x01,0x01,0x01,0,NULL,'1','2023-02-10 22:47:07','1','2024-08-20 23:37:26',0x01),(2447,'三方登录','',1,10,1,'social','fa:500px','','',0,0x01,0x01,0x01,0,NULL,'1','2023-11-04 12:12:01','1','2024-05-15 22:16:14',0x01),(2448,'三方应用','',2,1,2447,'client','ep:set-up','views/system/social/client/index.vue','SocialClient',0,0x01,0x01,0x01,0,NULL,'1','2023-11-04 12:17:19','1','2024-05-15 22:16:14',0x01),(2449,'三方应用查询','system:social-client:query',3,1,2448,'','','','',0,0x01,0x01,0x01,0,NULL,'1','2023-11-04 12:43:12','1','2024-05-15 22:16:14',0x01),(2450,'三方应用创建','system:social-client:create',3,2,2448,'','','','',0,0x01,0x01,0x01,0,NULL,'1','2023-11-04 12:43:58','1','2024-05-15 22:16:14',0x01),(2451,'三方应用更新','system:social-client:update',3,3,2448,'','','','',0,0x01,0x01,0x01,0,NULL,'1','2023-11-04 12:44:27','1','2024-05-15 22:16:14',0x01),(2452,'三方应用删除','system:social-client:delete',3,4,2448,'','','','',0,0x01,0x01,0x01,0,NULL,'1','2023-11-04 12:44:43','1','2024-05-15 22:16:14',0x01),(2453,'三方用户','system:social-user:query',2,2,2447,'user','ep:avatar','system/social/user/index.vue','SocialUser',0,0x01,0x01,0x01,0,NULL,'1','2023-11-04 14:01:05','1','2024-05-15 22:16:14',0x01),(1900000000000000001,'企业邀请','system:user:create',2,99,1,'tenant-invite','connection','system/tenant-invite/index','TenantInvite',0,0x01,0x01,0x01,0,NULL,'admin','2026-09-18 13:41:50','admin','2026-09-18 13:41:50',0x00);
/*!40000 ALTER TABLE `tenant_menu` ENABLE KEYS */;
UNLOCK TABLES;

LOCK TABLES `system_dept` WRITE;
/*!40000 ALTER TABLE `system_dept` DISABLE KEYS */;
INSERT INTO `system_dept` (`id`, `name`, `parent_id`, `sort`, `leader_user_id`, `phone`, `email`, `status`, `creator`, `create_time`, `updater`, `update_time`, `deleted`, `tenant_id`) VALUES (2038803971566743553,'软件研发事业部',0,1,NULL,NULL,NULL,0,'2038793697430458369','2026-03-31 10:22:01','2038793697430458369','2026-03-31 10:27:08',0x00,2038793695253614593),(2038805224153690113,'管理层',0,0,NULL,NULL,NULL,0,'2038793697430458369','2026-03-31 10:26:59','2038793697430458369','2026-03-31 10:26:59',0x00,2038793695253614593),(2038805373827428353,'人力资源部',0,1,NULL,NULL,NULL,0,'2038793697430458369','2026-03-31 10:27:35','2038793697430458369','2026-03-31 10:27:35',0x00,2038793695253614593),(2038805454941073409,'综合管理部',0,1,NULL,NULL,NULL,0,'2038793697430458369','2026-03-31 10:27:54','2038793697430458369','2026-03-31 10:27:54',0x00,2038793695253614593),(2038805512260431874,'财务管理部',0,1,NULL,NULL,NULL,0,'2038793697430458369','2026-03-31 10:28:08','2038793697430458369','2026-03-31 10:28:08',0x00,2038793695253614593),(2038805599824916482,'风控法务部',0,1,NULL,NULL,NULL,0,'2038793697430458369','2026-03-31 10:28:29','2038793697430458369','2026-03-31 10:28:29',0x00,2038793695253614593),(2038805714635599874,'资产运营事业部',0,1,NULL,NULL,NULL,0,'2038793697430458369','2026-03-31 10:28:56','2038793697430458369','2026-03-31 10:28:56',0x00,2038793695253614593);
/*!40000 ALTER TABLE `system_dept` ENABLE KEYS */;
UNLOCK TABLES;

LOCK TABLES `system_role` WRITE;
/*!40000 ALTER TABLE `system_role` DISABLE KEYS */;
/*!40000 ALTER TABLE `system_role` ENABLE KEYS */;
UNLOCK TABLES;

LOCK TABLES `system_role_menu` WRITE;
/*!40000 ALTER TABLE `system_role_menu` DISABLE KEYS */;
/*!40000 ALTER TABLE `system_role_menu` ENABLE KEYS */;
UNLOCK TABLES;

LOCK TABLES `system_user_role` WRITE;
/*!40000 ALTER TABLE `system_user_role` DISABLE KEYS */;
/*!40000 ALTER TABLE `system_user_role` ENABLE KEYS */;
UNLOCK TABLES;

LOCK TABLES `system_post` WRITE;
/*!40000 ALTER TABLE `system_post` DISABLE KEYS */;
/*!40000 ALTER TABLE `system_post` ENABLE KEYS */;
UNLOCK TABLES;

LOCK TABLES `system_user_post` WRITE;
/*!40000 ALTER TABLE `system_user_post` DISABLE KEYS */;
/*!40000 ALTER TABLE `system_user_post` ENABLE KEYS */;
UNLOCK TABLES;

LOCK TABLES `system_notify_template` WRITE;
/*!40000 ALTER TABLE `system_notify_template` DISABLE KEYS */;
INSERT INTO `system_notify_template` (`id`, `name`, `code`, `nickname`, `content`, `type`, `params`, `status`, `remark`, `creator`, `create_time`, `updater`, `update_time`, `deleted`, `tenant_id`) VALUES (2038793695383638017,'邀请新用户消息','tenant-new-admin-user','系统','您已被邀请加入租户【{tenantName}】。账号【{mail}】，密码【{password}】，注册时间【{registerTime}】请登录系统进行确认',2,'[\"tenantName\",\"mail\",\"password\",\"registerTime\"]',0,NULL,'1','2026-03-31 09:41:11','1','2026-03-31 09:41:11',0x00,2038793695253614593),(2038793695383638018,'邀请用户消息','tenant-admin-user','系统','您已被邀请加入租户【{tenantName}】，请登录系统进行确认',2,'[\"tenantName\"]',0,NULL,'1','2026-03-31 09:41:11','1','2026-03-31 09:41:11',0x00,2038793695253614593),(2038793695446552577,'创建租户超管消息','tenant-super-admin-user','系统','您已成为租户【{tenantName}】超管,拥有当前租户所有权限。账号【{mail}】，密码【{password}】，注册时间【{registerTime}】请登录系统进行确认',2,'[\"tenantName\",\"mail\",\"password\",\"registerTime\"]',0,NULL,'1','2026-03-31 09:41:11','1','2026-03-31 09:41:11',0x00,2038793695253614593);
/*!40000 ALTER TABLE `system_notify_template` ENABLE KEYS */;
UNLOCK TABLES;

LOCK TABLES `tenant_mail_template` WRITE;
/*!40000 ALTER TABLE `tenant_mail_template` DISABLE KEYS */;
INSERT INTO `tenant_mail_template` (`id`, `name`, `code`, `account_id`, `nickname`, `title`, `content`, `params`, `status`, `remark`, `creator`, `create_time`, `updater`, `update_time`, `deleted`, `tenant_id`) VALUES (13,'添加用户发送用户密码','tenant-add-user',2,'圣钰科技','欢迎使用 圣钰SaaS管理系统','<p><span style=\"font-size: 19px;\"><strong>亲爱的用户您好，欢迎使用 圣钰SaaS管理系统</strong></span></p><p><br></p><p>您的登录邮箱账号：<strong>{mail}</strong></p><p>您的默认密码：<strong>{password}</strong> &nbsp;请勿泄露</p><p>您注册的日期：<strong>{registerTime}</strong></p><p>当您在使用本网站时，遵守当地法律法规</p><p>如果您有什么疑问可以联系管理员，Email: admin@shengyukj.top</p>','[\"mail\",\"password\",\"registerTime\"]',0,'','1','2021-10-11 08:10:00','1','2024-05-16 23:47:04',0x00,0),(16,'App 注册邮箱验证码','app-register-code',2,'钰信','钰信邮箱验证码','<p>æ‚¨çš„钰信é‚®ç®±éªŒè¯ç ï¼š<strong>{code}</strong></p><p>éªŒè¯ç  {expireMinutes} åˆ†é’Ÿå†…æœ‰æ•ˆï¼Œè¯·å‹¿å‘ä»»ä½•äººæ³„éœ²ã€‚</p>','[\"code\",\"expireMinutes\"]',0,'ç”¨äºŽåˆ›å»ºä¼ä¸šæˆ–é€šè¿‡é‚€è¯·ç åŠ å…¥ä¼ä¸š','admin','2026-09-18 13:41:50','admin','2026-09-18 13:41:50',0x00,0),(17,'租户超管密码重置通知','tenant-reset-admin-password',2,'圣钰SaaS平台','您的圣钰SaaS租户超管密码已重置','<p>您好，{username}：</p><p>租户 <strong>{tenantName}</strong> 的超管密码已由平台管理员重置。</p><p>最新密码：<strong>{password}</strong></p><p>为保障账号安全，请登录后尽快修改密码，且勿将本邮件转发给他人。</p><p>此为系统邮件，请勿直接回复。</p>','[\"tenantName\",\"username\",\"password\"]',0,'平台管理员重置租户超管密码后自动发送','system','2026-09-20 10:18:04','system','2026-09-20 10:18:04',0x00,0);
/*!40000 ALTER TABLE `tenant_mail_template` ENABLE KEYS */;
UNLOCK TABLES;

LOCK TABLES `tenant_sms_template` WRITE;
/*!40000 ALTER TABLE `tenant_sms_template` DISABLE KEYS */;
INSERT INTO `tenant_sms_template` (`id`, `type`, `status`, `code`, `name`, `content`, `params`, `remark`, `api_template_id`, `channel_id`, `channel_code`, `creator`, `create_time`, `updater`, `update_time`, `deleted`, `tenant_id`) VALUES (14,1,0,'user-update-mobile','会员用户 - 修改手机','您的验证码{code}，该验证码 5 分钟内有效，请勿泄漏于他人！','[\"code\"]','','null',4,'DEBUG_DING_TALK','1','2023-08-19 18:58:01','1','2023-08-19 11:34:04',0x00,0),(15,1,0,'user-update-password','会员用户 - 修改密码','您的验证码{code}，该验证码 5 分钟内有效，请勿泄漏于他人！','[\"code\"]','','null',4,'DEBUG_DING_TALK','1','2023-08-19 18:58:01','1','2023-08-19 11:34:18',0x00,0),(16,1,0,'user-reset-password','会员用户 - 重置密码','您的验证码{code}，该验证码 5 分钟内有效，请勿泄漏于他人！','[\"code\"]','','null',4,'DEBUG_DING_TALK','1','2023-08-19 18:58:01','1','2023-08-19 11:34:18',0x00,0);
/*!40000 ALTER TABLE `tenant_sms_template` ENABLE KEYS */;
UNLOCK TABLES;

LOCK TABLES `infra_config` WRITE;
/*!40000 ALTER TABLE `infra_config` DISABLE KEYS */;
INSERT INTO `infra_config` (`id`, `category`, `type`, `name`, `config_key`, `value`, `visible`, `remark`, `creator`, `create_time`, `updater`, `update_time`, `deleted`) VALUES (2,'biz',1,'用户管理-账号初始密码','sys.user.init-password','123456',0x00,'初始化密码 123456','admin','2021-01-05 17:03:48','1','2022-03-20 02:25:51',0x00),(7,'url',2,'MySQL 监控的地址','url.druid','',0x01,'','1','2023-04-07 13:41:16','1','2023-04-07 14:33:38',0x00),(8,'url',2,'SkyWalking 监控的地址','url.skywalking','',0x01,'','1','2023-04-07 13:41:16','1','2023-04-07 14:57:03',0x00),(9,'url',2,'Spring Boot Admin 监控的地址','url.spring-boot-admin','',0x01,'','1','2023-04-07 13:41:16','1','2023-04-07 14:52:07',0x00),(10,'url',2,'Swagger 接口文档的地址','url.swagger','',0x01,'','1','2023-04-07 13:41:16','1','2023-04-07 14:59:00',0x00),(11,'ui',2,'腾讯地图 key','tencent.lbs.key','TVDBZ-TDILD-4ON4B-PFDZA-RNLKH-VVF6E',0x01,'腾讯地图 key','1','2023-06-03 19:16:27','1','2023-06-03 19:16:27',0x00);
/*!40000 ALTER TABLE `infra_config` ENABLE KEYS */;
UNLOCK TABLES;

LOCK TABLES `infra_job` WRITE;
/*!40000 ALTER TABLE `infra_job` DISABLE KEYS */;
INSERT INTO `infra_job` (`id`, `name`, `status`, `handler_name`, `handler_param`, `cron_expression`, `retry_count`, `retry_interval`, `monitor_timeout`, `creator`, `create_time`, `updater`, `update_time`, `deleted`) VALUES (25,'访问日志清理 Job',2,'accessLogCleanJob','','0 0 0 * * ?',3,0,0,'1','2023-10-03 10:59:41','1','2023-10-03 11:01:10',0x00),(26,'错误日志清理 Job',2,'errorLogCleanJob','','0 0 0 * * ?',3,0,0,'1','2023-10-03 11:00:43','1','2023-10-03 11:01:12',0x00),(27,'任务日志清理 Job',2,'jobLogCleanJob','','0 0 0 * * ?',3,0,0,'1','2023-10-03 11:01:33','1','2023-10-03 11:01:42',0x00);
/*!40000 ALTER TABLE `infra_job` ENABLE KEYS */;
UNLOCK TABLES;

LOCK TABLES `QRTZ_JOB_DETAILS` WRITE;
/*!40000 ALTER TABLE `QRTZ_JOB_DETAILS` DISABLE KEYS */;
INSERT INTO `QRTZ_JOB_DETAILS` (`SCHED_NAME`, `JOB_NAME`, `JOB_GROUP`, `DESCRIPTION`, `JOB_CLASS_NAME`, `IS_DURABLE`, `IS_NONCONCURRENT`, `IS_UPDATE_DATA`, `REQUESTS_RECOVERY`, `JOB_DATA`) VALUES ('schedulerName','accessLogCleanJob','DEFAULT',NULL,'com.shengyu.framework.quartz.core.handler.JobHandlerInvoker','0','1','1','0',0xACED0005737200156F72672E71756172747A2E4A6F62446174614D61709FB083E8BFA9B0CB020000787200266F72672E71756172747A2E7574696C732E537472696E674B65794469727479466C61674D61708208E8C3FBC55D280200015A0013616C6C6F77735472616E7369656E74446174617872001D6F72672E71756172747A2E7574696C732E4469727479466C61674D617013E62EAD28760ACE0200025A000564697274794C00036D617074000F4C6A6176612F7574696C2F4D61703B787001737200116A6176612E7574696C2E486173684D61700507DAC1C31660D103000246000A6C6F6164466163746F724900097468726573686F6C6478703F4000000000000C770800000010000000027400064A4F425F49447372000E6A6176612E6C616E672E4C6F6E673B8BE490CC8F23DF0200014A000576616C7565787200106A6176612E6C616E672E4E756D62657286AC951D0B94E08B020000787000000000000000197400104A4F425F48414E444C45525F4E414D457400116163636573734C6F67436C65616E4A6F627800),('schedulerName','errorLogCleanJob','DEFAULT',NULL,'com.shengyu.framework.quartz.core.handler.JobHandlerInvoker','0','1','1','0',0xACED0005737200156F72672E71756172747A2E4A6F62446174614D61709FB083E8BFA9B0CB020000787200266F72672E71756172747A2E7574696C732E537472696E674B65794469727479466C61674D61708208E8C3FBC55D280200015A0013616C6C6F77735472616E7369656E74446174617872001D6F72672E71756172747A2E7574696C732E4469727479466C61674D617013E62EAD28760ACE0200025A000564697274794C00036D617074000F4C6A6176612F7574696C2F4D61703B787001737200116A6176612E7574696C2E486173684D61700507DAC1C31660D103000246000A6C6F6164466163746F724900097468726573686F6C6478703F4000000000000C770800000010000000027400064A4F425F49447372000E6A6176612E6C616E672E4C6F6E673B8BE490CC8F23DF0200014A000576616C7565787200106A6176612E6C616E672E4E756D62657286AC951D0B94E08B0200007870000000000000001A7400104A4F425F48414E444C45525F4E414D457400106572726F724C6F67436C65616E4A6F627800),('schedulerName','jobLogCleanJob','DEFAULT',NULL,'com.shengyu.framework.quartz.core.handler.JobHandlerInvoker','0','1','1','0',0xACED0005737200156F72672E71756172747A2E4A6F62446174614D61709FB083E8BFA9B0CB020000787200266F72672E71756172747A2E7574696C732E537472696E674B65794469727479466C61674D61708208E8C3FBC55D280200015A0013616C6C6F77735472616E7369656E74446174617872001D6F72672E71756172747A2E7574696C732E4469727479466C61674D617013E62EAD28760ACE0200025A000564697274794C00036D617074000F4C6A6176612F7574696C2F4D61703B787001737200116A6176612E7574696C2E486173684D61700507DAC1C31660D103000246000A6C6F6164466163746F724900097468726573686F6C6478703F4000000000000C770800000010000000027400064A4F425F49447372000E6A6176612E6C616E672E4C6F6E673B8BE490CC8F23DF0200014A000576616C7565787200106A6176612E6C616E672E4E756D62657286AC951D0B94E08B0200007870000000000000001B7400104A4F425F48414E444C45525F4E414D4574000E6A6F624C6F67436C65616E4A6F627800);
/*!40000 ALTER TABLE `QRTZ_JOB_DETAILS` ENABLE KEYS */;
UNLOCK TABLES;

LOCK TABLES `QRTZ_CRON_TRIGGERS` WRITE;
/*!40000 ALTER TABLE `QRTZ_CRON_TRIGGERS` DISABLE KEYS */;
INSERT INTO `QRTZ_CRON_TRIGGERS` (`SCHED_NAME`, `TRIGGER_NAME`, `TRIGGER_GROUP`, `CRON_EXPRESSION`, `TIME_ZONE_ID`) VALUES ('schedulerName','accessLogCleanJob','DEFAULT','0 0 0 * * ?','Asia/Shanghai'),('schedulerName','errorLogCleanJob','DEFAULT','0 0 0 * * ?','Asia/Shanghai'),('schedulerName','jobLogCleanJob','DEFAULT','0 0 0 * * ?','Asia/Shanghai');
/*!40000 ALTER TABLE `QRTZ_CRON_TRIGGERS` ENABLE KEYS */;
UNLOCK TABLES;

LOCK TABLES `QRTZ_TRIGGERS` WRITE;
/*!40000 ALTER TABLE `QRTZ_TRIGGERS` DISABLE KEYS */;
INSERT INTO `QRTZ_TRIGGERS` (`SCHED_NAME`, `TRIGGER_NAME`, `TRIGGER_GROUP`, `JOB_NAME`, `JOB_GROUP`, `DESCRIPTION`, `NEXT_FIRE_TIME`, `PREV_FIRE_TIME`, `PRIORITY`, `TRIGGER_STATE`, `TRIGGER_TYPE`, `START_TIME`, `END_TIME`, `CALENDAR_NAME`, `MISFIRE_INSTR`, `JOB_DATA`) VALUES ('schedulerName','accessLogCleanJob','DEFAULT','accessLogCleanJob','DEFAULT',NULL,1696348800000,-1,5,'PAUSED','CRON',1696301981000,0,NULL,0,0xACED0005737200156F72672E71756172747A2E4A6F62446174614D61709FB083E8BFA9B0CB020000787200266F72672E71756172747A2E7574696C732E537472696E674B65794469727479466C61674D61708208E8C3FBC55D280200015A0013616C6C6F77735472616E7369656E74446174617872001D6F72672E71756172747A2E7574696C732E4469727479466C61674D617013E62EAD28760ACE0200025A000564697274794C00036D617074000F4C6A6176612F7574696C2F4D61703B787001737200116A6176612E7574696C2E486173684D61700507DAC1C31660D103000246000A6C6F6164466163746F724900097468726573686F6C6478703F4000000000000C770800000010000000037400114A4F425F48414E444C45525F504152414D7400007400124A4F425F52455452595F494E54455256414C737200116A6176612E6C616E672E496E746567657212E2A0A4F781873802000149000576616C7565787200106A6176612E6C616E672E4E756D62657286AC951D0B94E08B02000078700000000074000F4A4F425F52455452595F434F554E547371007E000A000000037800),('schedulerName','errorLogCleanJob','DEFAULT','errorLogCleanJob','DEFAULT',NULL,1696348800000,-1,5,'PAUSED','CRON',1696302043000,0,NULL,0,0xACED0005737200156F72672E71756172747A2E4A6F62446174614D61709FB083E8BFA9B0CB020000787200266F72672E71756172747A2E7574696C732E537472696E674B65794469727479466C61674D61708208E8C3FBC55D280200015A0013616C6C6F77735472616E7369656E74446174617872001D6F72672E71756172747A2E7574696C732E4469727479466C61674D617013E62EAD28760ACE0200025A000564697274794C00036D617074000F4C6A6176612F7574696C2F4D61703B787001737200116A6176612E7574696C2E486173684D61700507DAC1C31660D103000246000A6C6F6164466163746F724900097468726573686F6C6478703F4000000000000C770800000010000000037400114A4F425F48414E444C45525F504152414D7400007400124A4F425F52455452595F494E54455256414C737200116A6176612E6C616E672E496E746567657212E2A0A4F781873802000149000576616C7565787200106A6176612E6C616E672E4E756D62657286AC951D0B94E08B02000078700000000074000F4A4F425F52455452595F434F554E547371007E000A000000037800),('schedulerName','jobLogCleanJob','DEFAULT','jobLogCleanJob','DEFAULT',NULL,1696348800000,-1,5,'PAUSED','CRON',1696302092000,0,NULL,0,0xACED0005737200156F72672E71756172747A2E4A6F62446174614D61709FB083E8BFA9B0CB020000787200266F72672E71756172747A2E7574696C732E537472696E674B65794469727479466C61674D61708208E8C3FBC55D280200015A0013616C6C6F77735472616E7369656E74446174617872001D6F72672E71756172747A2E7574696C732E4469727479466C61674D617013E62EAD28760ACE0200025A000564697274794C00036D617074000F4C6A6176612F7574696C2F4D61703B787001737200116A6176612E7574696C2E486173684D61700507DAC1C31660D103000246000A6C6F6164466163746F724900097468726573686F6C6478703F4000000000000C770800000010000000037400114A4F425F48414E444C45525F504152414D7400007400124A4F425F52455452595F494E54455256414C737200116A6176612E6C616E672E496E746567657212E2A0A4F781873802000149000576616C7565787200106A6176612E6C616E672E4E756D62657286AC951D0B94E08B02000078700000000074000F4A4F425F52455452595F434F554E547371007E000A000000037800);
/*!40000 ALTER TABLE `QRTZ_TRIGGERS` ENABLE KEYS */;
UNLOCK TABLES;
/*!40103 SET TIME_ZONE=@OLD_TIME_ZONE */;

/*!40101 SET SQL_MODE=@OLD_SQL_MODE */;
/*!40014 SET FOREIGN_KEY_CHECKS=@OLD_FOREIGN_KEY_CHECKS */;
/*!40014 SET UNIQUE_CHECKS=@OLD_UNIQUE_CHECKS */;
/*!40101 SET CHARACTER_SET_CLIENT=@OLD_CHARACTER_SET_CLIENT */;
/*!40101 SET CHARACTER_SET_RESULTS=@OLD_CHARACTER_SET_RESULTS */;
/*!40101 SET COLLATION_CONNECTION=@OLD_COLLATION_CONNECTION */;
/*!40111 SET SQL_NOTES=@OLD_SQL_NOTES */;


/*!40101 SET @OLD_CHARACTER_SET_CLIENT=@@CHARACTER_SET_CLIENT */;
/*!40101 SET @OLD_CHARACTER_SET_RESULTS=@@CHARACTER_SET_RESULTS */;
/*!40101 SET @OLD_COLLATION_CONNECTION=@@COLLATION_CONNECTION */;
/*!50503 SET NAMES utf8mb4 */;
/*!40103 SET @OLD_TIME_ZONE=@@TIME_ZONE */;
/*!40103 SET TIME_ZONE='+00:00' */;
/*!40014 SET @OLD_UNIQUE_CHECKS=@@UNIQUE_CHECKS, UNIQUE_CHECKS=0 */;
/*!40014 SET @OLD_FOREIGN_KEY_CHECKS=@@FOREIGN_KEY_CHECKS, FOREIGN_KEY_CHECKS=0 */;
/*!40101 SET @OLD_SQL_MODE=@@SQL_MODE, SQL_MODE='NO_AUTO_VALUE_ON_ZERO' */;
/*!40111 SET @OLD_SQL_NOTES=@@SQL_NOTES, SQL_NOTES=0 */;

LOCK TABLES `infra_file_config` WRITE;
/*!40000 ALTER TABLE `infra_file_config` DISABLE KEYS */;
INSERT INTO `infra_file_config` (`id`, `name`, `storage`, `remark`, `master`, `config`, `creator`, `create_time`, `updater`, `update_time`, `deleted`) VALUES (4,'数据库（示例）',1,'我是数据库',0x00,'{\"@class\":\"com.shengyu.framework.file.core.client.db.DBFileClientConfig\",\"domain\":\"http://127.0.0.1:48080\"}','1','2022-03-15 23:56:24','1','2026-07-15 20:58:56',0x00),(29,'本地存储（示例）',10,'mac/linux 使用 /，windows 使用 \\',0x01,'{\"@class\":\"com.shengyu.framework.file.core.client.local.LocalFileClientConfig\",\"basePath\":\"/tmp/shengyu-upload\",\"domain\":\"http://127.0.0.1:48080\"}','1','2025-05-02 11:25:45','1','2026-07-15 21:00:53',0x00);
/*!40000 ALTER TABLE `infra_file_config` ENABLE KEYS */;
UNLOCK TABLES;
/*!40103 SET TIME_ZONE=@OLD_TIME_ZONE */;

/*!40101 SET SQL_MODE=@OLD_SQL_MODE */;
/*!40014 SET FOREIGN_KEY_CHECKS=@OLD_FOREIGN_KEY_CHECKS */;
/*!40014 SET UNIQUE_CHECKS=@OLD_UNIQUE_CHECKS */;
/*!40101 SET CHARACTER_SET_CLIENT=@OLD_CHARACTER_SET_CLIENT */;
/*!40101 SET CHARACTER_SET_RESULTS=@OLD_CHARACTER_SET_RESULTS */;
/*!40101 SET COLLATION_CONNECTION=@OLD_COLLATION_CONNECTION */;
/*!40111 SET SQL_NOTES=@OLD_SQL_NOTES */;


-- Sanitized Default Platform Admin (admin / admin123)
INSERT INTO `platform_users` (`id`, `username`, `password`, `nickname`, `remark`, `dept_id`, `email`, `mobile`, `sex`, `avatar`, `status`, `login_ip`, `login_date`, `creator`, `create_time`, `updater`, `update_time`, `deleted`) VALUES (1,'admin','$2a$04$I5kdx6bY2hbej1q.PRvbmOcgNMbBhXiQb7bCP07yOvsb/hgVKQY.K','圣钰科技','平台超级管理员',103,'admin@shengyukj.top','15800000000',1,'',0,'127.0.0.1','2026-01-01 00:00:00','admin','2026-01-01 00:00:00',NULL,'2026-01-01 00:00:00',b'0');

-- Sanitized Default Tenant & Two Demo Accounts (demo@shengyukj.top / 123456, user1@shengyukj.top / 123456)
INSERT INTO `tenant` (`id`, `name`, `contact_user_id`, `owner_saas_user_id`, `contact_name`, `contact_mobile`, `contact_user_name`, `status`, `website`, `package_id`, `expire_time`, `account_count`, `creator`, `create_time`, `updater`, `update_time`, `deleted`) VALUES (2038793695253614593,'圣钰科技演示企业',2038793697430458369,NULL,'管理员','15800000001','demo@shengyukj.top',0,'http://shengyukj.top',1790399764110786000,'2029-01-01 00:00:00',100,'1','2026-01-01 00:00:00','1','2026-01-01 00:00:00',b'0');
INSERT INTO `system_saas_user` (`id`, `username`, `password`, `open_id`, `default_tenant`, `mobile`, `sex`, `creator`, `create_time`, `updater`, `update_time`, `deleted`) VALUES (2038793695647879169,'demo@shengyukj.top','$2a$04$LjMy/ZQjcFeGocK0aiemL.9OemQhLsmGURLrN.vAjigrRCcYDfeda','20260101000000sy2038793695647879169sy0001',2038793695253614593,'15800000001',0,'1','2026-01-01 00:00:00',NULL,'2026-01-01 00:00:00',b'0'),(2038794790835179521,'user1@shengyukj.top','$2a$04$LjMy/ZQjcFeGocK0aiemL.9OemQhLsmGURLrN.vAjigrRCcYDfeda','20260101000000sy2038794790835179521sy0002',2038793695253614593,'15800000002',0,'2038793697430458369','2026-01-01 00:00:00',NULL,'2026-01-01 00:00:00',b'0');
INSERT INTO `system_users` (`id`, `saas_user_id`, `nickname`, `remark`, `dept_id`, `avatar`, `status`, `login_ip`, `open_account`, `login_date`, `creator`, `create_time`, `updater`, `update_time`, `deleted`, `tenant_id`) VALUES (2038793697430458369,2038793695647879169,'演示管理员',NULL,NULL,'',0,'127.0.0.1','20260101000000sy2038793697430458369sy0001','2026-01-01 00:00:00','1','2026-01-01 00:00:00',NULL,'2026-01-01 00:00:00',b'0',2038793695253614593),(2038794790898094082,2038794790835179521,'测试成员A','',NULL,'',0,'127.0.0.1','20260101000000sy2038794790898094082sy0002','2026-01-01 00:00:00','2038793697430458369','2026-01-01 00:00:00',NULL,'2026-01-01 00:00:00',b'0',2038793695253614593);
INSERT INTO `system_user_dept` (`id`, `user_id`, `dept_id`, `creator`, `create_time`, `updater`, `update_time`, `deleted`, `tenant_id`) VALUES (1,2038793697430458369,100,'1','2026-01-01 00:00:00','1','2026-01-01 00:00:00',b'0',2038793695253614593),(2,2038794790898094082,100,'1','2026-01-01 00:00:00','1','2026-01-01 00:00:00',b'0',2038793695253614593);
-- BPM 动态数据源注册表
CREATE TABLE IF NOT EXISTS `sy_bpm_datasource` (
  `id` bigint NOT NULL COMMENT '主键',
  `tenant_id` bigint NOT NULL DEFAULT 0 COMMENT '租户编号',
  `ds_code` varchar(128) NOT NULL COMMENT '数据源唯一编码',
  `ds_name` varchar(128) NOT NULL COMMENT '数据源名称',
  `ds_type` varchar(32) NOT NULL COMMENT '类型: SPRING_BEAN / HTTP_API / SQL_QUERY / DICT',
  `config_json` text COMMENT '连接与执行配置JSON',
  `param_schema` text COMMENT '入参定义JSON',
  `result_schema` text COMMENT '出参结构JSON',
  `status` tinyint NOT NULL DEFAULT 0 COMMENT '状态: 0-启用 1-停用',
  `remark` varchar(512) DEFAULT NULL COMMENT '备注',
  `creator` varchar(64) DEFAULT '' COMMENT '创建者',
  `creator_name` varchar(64) DEFAULT NULL COMMENT '创建人名称',
  `create_time` datetime NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '创建时间',
  `updater` varchar(64) DEFAULT '' COMMENT '更新者',
  `updater_name` varchar(64) DEFAULT NULL COMMENT '更新人名称',
  `update_time` datetime NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP COMMENT '更新时间',
  `deleted` bit(1) NOT NULL DEFAULT b'0' COMMENT '是否删除',
  PRIMARY KEY (`id`),
  UNIQUE KEY `uk_bpm_ds_tenant_code` (`tenant_id`, `ds_code`, `deleted`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci COMMENT='BPM 动态数据源注册表';

-- BPM 触发器执行审计日志表
CREATE TABLE IF NOT EXISTS `sy_bpm_trigger_log` (
  `id` bigint NOT NULL COMMENT '主键',
  `tenant_id` bigint NOT NULL DEFAULT 0 COMMENT '租户编号',
  `instance_id` bigint DEFAULT NULL COMMENT '流程实例ID',
  `task_id` bigint DEFAULT NULL COMMENT '触发器任务ID',
  `node_key` varchar(128) DEFAULT NULL COMMENT '节点Key',
  `node_name` varchar(255) DEFAULT NULL COMMENT '节点名称',
  `action_code` varchar(128) DEFAULT NULL COMMENT '动作编码',
  `request_url` varchar(1024) DEFAULT NULL COMMENT '请求地址',
  `request_body` text COMMENT '请求参数JSON',
  `response_status` varchar(64) DEFAULT NULL COMMENT '响应状态',
  `response_body` text COMMENT '响应内容',
  `exec_status` tinyint NOT NULL DEFAULT 0 COMMENT '执行状态: 0-执行中 1-成功 2-失败待重试 3-彻底失败',
  `retry_count` int NOT NULL DEFAULT 0 COMMENT '已重试次数',
  `next_retry_time` datetime DEFAULT NULL COMMENT '下次自动重试时间',
  `error_msg` text COMMENT '异常信息摘要',
  `duration_ms` int DEFAULT NULL COMMENT '执行耗时(毫秒)',
  `trigger_config_json` text COMMENT '触发器节点配置快照(用于重试)',
  `resolved_params_json` text COMMENT '解析后的入参快照(用于重试)',
  `idempotent_key` varchar(128) DEFAULT NULL COMMENT '幂等键: instanceId:nodeKey:taskId',
  `trace_id` varchar(128) DEFAULT NULL COMMENT '链路追踪ID（串联实例/任务/触发器/审计）',
  `creator` varchar(64) DEFAULT '' COMMENT '创建者',
  `creator_name` varchar(64) DEFAULT NULL COMMENT '创建人名称',
  `create_time` datetime NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '创建时间',
  `updater` varchar(64) DEFAULT '' COMMENT '更新者',
  `updater_name` varchar(64) DEFAULT NULL COMMENT '更新人名称',
  `update_time` datetime NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP COMMENT '更新时间',
  `deleted` bit(1) NOT NULL DEFAULT b'0' COMMENT '是否删除',
  PRIMARY KEY (`id`),
  UNIQUE KEY `uk_bpm_trigger_log_idem` (`tenant_id`, `idempotent_key`),
  KEY `idx_bpm_trigger_log_instance` (`instance_id`),
  KEY `idx_bpm_trigger_log_retry` (`exec_status`, `next_retry_time`),
  KEY `idx_bpm_trigger_log_trace` (`trace_id`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci COMMENT='BPM 触发器执行审计日志表';

CREATE TABLE IF NOT EXISTS `sy_bpm_audit_log` (
  `id` bigint NOT NULL COMMENT '主键',
  `tenant_id` bigint NOT NULL DEFAULT 0 COMMENT '租户编号',
  `instance_id` bigint DEFAULT NULL COMMENT '流程实例ID',
  `task_id` bigint DEFAULT NULL COMMENT '关联任务ID',
  `action_type` varchar(64) NOT NULL COMMENT '干预动作类型',
  `operator_id` varchar(64) DEFAULT NULL COMMENT '操作人ID',
  `operator_name` varchar(128) DEFAULT NULL COMMENT '操作人名称',
  `reason` varchar(500) DEFAULT NULL COMMENT '操作原因',
  `before_json` longtext COMMENT '变更前数据快照JSON',
  `after_json` longtext COMMENT '变更后数据快照JSON',
  `hook_type` varchar(32) DEFAULT 'OPERATION' COMMENT '触发来源: OPERATION-运维干预 TIMEOUT_AUTO-超时自动处理 HOOK-钩子/处理器 ALERT-监控告警',
  `trace_id` varchar(128) DEFAULT NULL COMMENT '链路追踪ID（串联实例/任务/触发器/审计）',
  `creator` varchar(64) DEFAULT '' COMMENT '创建者',
  `creator_name` varchar(64) DEFAULT NULL COMMENT '创建人名称',
  `create_time` datetime NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '创建时间',
  `updater` varchar(64) DEFAULT '' COMMENT '更新者',
  `updater_name` varchar(64) DEFAULT NULL COMMENT '更新人名称',
  `update_time` datetime NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP COMMENT '更新时间',
  `deleted` bit(1) NOT NULL DEFAULT b'0' COMMENT '是否删除',
  PRIMARY KEY (`id`),
  KEY `idx_bpm_audit_log_instance` (`instance_id`),
  KEY `idx_bpm_audit_log_action` (`action_type`, `create_time`),
  KEY `idx_bpm_audit_log_trace` (`trace_id`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci COMMENT='BPM 运维干预审计日志表';

CREATE TABLE IF NOT EXISTS `sy_bpm_matrix` (
  `id` bigint NOT NULL COMMENT '主键',
  `tenant_id` bigint NOT NULL DEFAULT 0 COMMENT '租户编号',
  `matrix_code` varchar(128) NOT NULL COMMENT '矩阵唯一编码',
  `matrix_name` varchar(255) NOT NULL COMMENT '矩阵名称',
  `dimensions_json` text COMMENT '输入维度定义JSON(如 startDeptId, amount)',
  `outputs_json` text COMMENT '输出结果列定义JSON(如 [{"key":"deptManager","label":"部门经理","type":"user"}])',
  `status` tinyint NOT NULL DEFAULT 0 COMMENT '状态: 0启用 1停用',
  `remark` varchar(500) DEFAULT NULL COMMENT '备注',
  `creator` varchar(64) DEFAULT '' COMMENT '创建者',
  `creator_name` varchar(64) DEFAULT NULL COMMENT '创建人名称',
  `create_time` datetime NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '创建时间',
  `updater` varchar(64) DEFAULT '' COMMENT '更新者',
  `updater_name` varchar(64) DEFAULT NULL COMMENT '更新人名称',
  `update_time` datetime NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP COMMENT '更新时间',
  `deleted` bit(1) NOT NULL DEFAULT b'0' COMMENT '是否删除',
  PRIMARY KEY (`id`),
  UNIQUE KEY `uk_bpm_matrix_code` (`tenant_id`, `matrix_code`, `deleted`),
  KEY `idx_bpm_matrix_code` (`matrix_code`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci COMMENT='BPM 多维审批矩阵表';

CREATE TABLE IF NOT EXISTS `sy_bpm_matrix_row` (
  `id` bigint NOT NULL COMMENT '主键',
  `tenant_id` bigint NOT NULL DEFAULT 0 COMMENT '租户编号',
  `matrix_id` bigint NOT NULL COMMENT '所属矩阵ID',
  `condition_json` text COMMENT '维度匹配条件JSON',
  `actors_json` text COMMENT '命中后审批人ID列表JSON(兼容单结果列)',
  `outputs_json` text COMMENT '多结果列审批人JSON(如 {"deptManager":["1001"]})',
  `priority` int NOT NULL DEFAULT 100 COMMENT '匹配优先级(越小越优先)',
  `creator` varchar(64) DEFAULT '' COMMENT '创建者',
  `creator_name` varchar(64) DEFAULT NULL COMMENT '创建人名称',
  `create_time` datetime NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '创建时间',
  `updater` varchar(64) DEFAULT '' COMMENT '更新者',
  `updater_name` varchar(64) DEFAULT NULL COMMENT '更新人名称',
  `update_time` datetime NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP COMMENT '更新时间',
  `deleted` bit(1) NOT NULL DEFAULT b'0' COMMENT '是否删除',
  PRIMARY KEY (`id`),
  KEY `idx_bpm_matrix_row_mid` (`matrix_id`, `priority`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci COMMENT='BPM 多维审批矩阵规则行表';

CREATE TABLE IF NOT EXISTS `sy_bpm_matrix_version` (
  `id` bigint NOT NULL COMMENT '主键',
  `tenant_id` bigint NOT NULL DEFAULT 0 COMMENT '租户编号',
  `matrix_id` bigint NOT NULL COMMENT '矩阵ID',
  `matrix_code` varchar(128) NOT NULL COMMENT '矩阵编码',
  `version_no` int NOT NULL DEFAULT 1 COMMENT '版本号',
  `snapshot_json` longtext COMMENT '矩阵完整快照JSON(维度/结果列/规则行)',
  `change_summary` varchar(500) DEFAULT NULL COMMENT '变更说明',
  `creator` varchar(64) DEFAULT '' COMMENT '创建者',
  `creator_name` varchar(64) DEFAULT NULL COMMENT '创建人名称',
  `create_time` datetime NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '创建时间',
  `updater` varchar(64) DEFAULT '' COMMENT '更新者',
  `updater_name` varchar(64) DEFAULT NULL COMMENT '更新人名称',
  `update_time` datetime NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP COMMENT '更新时间',
  `deleted` bit(1) NOT NULL DEFAULT b'0' COMMENT '是否删除',
  PRIMARY KEY (`id`),
  KEY `idx_bpm_matrix_version_mid` (`matrix_id`, `version_no`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci COMMENT='BPM 审批矩阵版本快照表';

CREATE TABLE IF NOT EXISTS `sy_bpm_matrix_hit_log` (
  `id` bigint NOT NULL COMMENT '主键',
  `tenant_id` bigint NOT NULL DEFAULT 0 COMMENT '租户编号',
  `matrix_code` varchar(128) DEFAULT NULL COMMENT '矩阵编码',
  `target_output_key` varchar(128) DEFAULT NULL COMMENT '目标结果列Key',
  `matched` tinyint NOT NULL DEFAULT 0 COMMENT '是否命中: 1命中 0未命中',
  `row_id` bigint DEFAULT NULL COMMENT '命中规则行ID',
  `row_priority` int DEFAULT NULL COMMENT '命中规则行优先级',
  `actor_ids` varchar(1024) DEFAULT NULL COMMENT '解析出的审批人ID列表(逗号分隔)',
  `input_json` text COMMENT '输入变量摘要JSON',
  `duration_ms` int DEFAULT NULL COMMENT '解析耗时(毫秒)',
  `error_msg` varchar(1000) DEFAULT NULL COMMENT '异常信息',
  `creator` varchar(64) DEFAULT '' COMMENT '创建者',
  `creator_name` varchar(64) DEFAULT NULL COMMENT '创建人名称',
  `create_time` datetime NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '创建时间',
  `updater` varchar(64) DEFAULT '' COMMENT '更新者',
  `updater_name` varchar(64) DEFAULT NULL COMMENT '更新人名称',
  `update_time` datetime NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP COMMENT '更新时间',
  `deleted` bit(1) NOT NULL DEFAULT b'0' COMMENT '是否删除',
  PRIMARY KEY (`id`),
  KEY `idx_bpm_matrix_hit_code_time` (`matrix_code`, `create_time`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci COMMENT='BPM 审批矩阵命中日志表';

ALTER TABLE `sy_bpm_transfer_configure`
  ADD COLUMN `process_scope` varchar(1024) DEFAULT NULL COMMENT '生效流程范围(processKey列表JSON,为空表示全部流程)',
  ADD COLUMN `transfer_existing` tinyint(1) NOT NULL DEFAULT 0 COMMENT '是否同步转交当前名下在途待办(1=是 0=否)';

INSERT INTO `system_notify_template` (`name`, `code`, `nickname`, `content`, `type`, `params`, `status`, `remark`, `creator`, `updater`, `deleted`, `tenant_id`)
SELECT '流程催办提醒', 'bpm-task-urge', '工作流中心', '您有一条待办审批「{processName}」被 {urgerName} 催办，当前节点：{nodeName}，请尽快处理。', 2, '["processName","urgerName","nodeName"]', 0, 'BPM任务催办站内信模板', '1', '1', b'0', 0
FROM DUAL WHERE NOT EXISTS (SELECT 1 FROM `system_notify_template` WHERE `code` = 'bpm-task-urge' AND `deleted` = b'0');

INSERT INTO `system_notify_template` (`name`, `code`, `nickname`, `content`, `type`, `params`, `status`, `remark`, `creator`, `updater`, `deleted`, `tenant_id`)
SELECT '新待办任务提醒', 'bpm-task-created', '工作流中心', '{startUserName} 发起的审批「{processName}」已到达节点「{nodeName}」，请您及时处理。', 2, '["processName","nodeName","startUserName"]', 0, 'BPM新待办任务站内信模板', '1', '1', b'0', 0
FROM DUAL WHERE NOT EXISTS (SELECT 1 FROM `system_notify_template` WHERE `code` = 'bpm-task-created' AND `deleted` = b'0');

INSERT INTO `system_notify_template` (`name`, `code`, `nickname`, `content`, `type`, `params`, `status`, `remark`, `creator`, `updater`, `deleted`, `tenant_id`)
SELECT '流程超时预警提醒', 'bpm-task-timeout-remind', '工作流中心', '您有一条待办审批「{processName}」（节点：{nodeName}）即将超时或已触发超时处理，请及时关注。', 2, '["processName","nodeName"]', 0, 'BPM任务超时预警站内信模板', '1', '1', b'0', 0
FROM DUAL WHERE NOT EXISTS (SELECT 1 FROM `system_notify_template` WHERE `code` = 'bpm-task-timeout-remind' AND `deleted` = b'0');

-- 同步 BPM 菜单（统一「流程办理」，清理分散子菜单）
DELETE FROM `tenant_menu` WHERE `id` IN (506910000000005, 506910000000006, 506910000000007, 506910000000008, 506910000000009);
INSERT INTO `tenant_menu` (`id`, `name`, `permission`, `type`, `sort`, `parent_id`, `path`, `icon`, `component`, `component_name`, `status`, `visible`, `keep_alive`, `always_show`, `creator`, `create_time`, `updater`, `update_time`, `deleted`) VALUES
(506910000000001, '工作流中心', '', 1, 50, 0, '/bpm', 'ep:connection', NULL, 'Bpm', 0, b'1', b'1', b'1', '1', NOW(), '1', NOW(), b'0'),
(506910000000002, '表单管理', 'bpm:form:query', 2, 1, 506910000000001, 'form', 'ep:document', 'bpm/flow/form/index', 'BpmForm', 0, b'1', b'1', b'0', '1', NOW(), '1', NOW(), b'0'),
(506910000000003, '流程模型', 'bpm:model:query', 2, 2, 506910000000001, 'group', 'ep:share', 'bpm/flow/group/index', 'BpmGroup', 0, b'1', b'1', b'0', '1', NOW(), '1', NOW(), b'0'),
(506910000000004, '流程设计', 'bpm:model:update', 2, 3, 506910000000001, 'create', 'ep:edit', 'bpm/flow/create/index', 'BpmCreate', 0, b'0', b'0', b'0', '1', NOW(), '1', NOW(), b'0'),
(506910000000012, '流程办理', '', 2, 4, 506910000000001, 'center', 'ep:tickets', 'bpm/approve/center/index', 'BpmCenter', 0, b'1', b'1', b'1', '1', NOW(), '1', NOW(), b'0'),
(506910000000010, '流程监控', 'bpm:monitor:query', 2, 9, 506910000000001, 'monitor', 'ep:monitor', 'bpm/flow/processMonitor/index', 'BpmMonitor', 0, b'1', b'1', b'0', '1', NOW(), '1', NOW(), b'0'),
(506910000000011, '转办配置', 'bpm:transfer:config', 2, 10, 506910000000001, 'transfer-configure', 'ep:switch', 'bpm/flow/transferConfigure/index', 'BpmTransferConfigure', 0, b'1', b'1', b'0', '1', NOW(), '1', NOW(), b'0')
ON DUPLICATE KEY UPDATE
  `name` = VALUES(`name`),
  `sort` = VALUES(`sort`),
  `path` = VALUES(`path`),
  `component` = VALUES(`component`),
  `component_name` = VALUES(`component_name`),
  `visible` = VALUES(`visible`),
  `status` = 0,
  `deleted` = b'0';

UPDATE `tenant_package`
SET `menu_ids` = JSON_ARRAY_APPEND(`menu_ids`, '$', 506910000000012)
WHERE `deleted` = 0
  AND JSON_CONTAINS(`menu_ids`, '506910000000001')
  AND NOT JSON_CONTAINS(`menu_ids`, '506910000000012');

CREATE TABLE IF NOT EXISTS `system_user_leave_balance` (
  `id` bigint NOT NULL AUTO_INCREMENT COMMENT '主键',
  `tenant_id` bigint NOT NULL DEFAULT '0' COMMENT '租户编号',
  `user_id` bigint NOT NULL COMMENT '用户ID',
  `leave_year` int NOT NULL DEFAULT '2026' COMMENT '年度',
  `leave_type` varchar(32) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci NOT NULL COMMENT '假期类型(annual/compensatory/sick/personal)',
  `total_days` decimal(8,2) NOT NULL DEFAULT '0.00' COMMENT '总额度(天)',
  `used_days` decimal(8,2) NOT NULL DEFAULT '0.00' COMMENT '已使用(天)',
  `frozen_days` decimal(8,2) NOT NULL DEFAULT '0.00' COMMENT '审批冻结中(天)',
  `creator` varchar(64) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci DEFAULT '' COMMENT '创建者',
  `create_time` datetime NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '创建时间',
  `updater` varchar(64) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci DEFAULT '' COMMENT '更新者',
  `update_time` datetime NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP COMMENT '更新时间',
  `deleted` bit(1) NOT NULL DEFAULT b'0' COMMENT '是否删除',
  PRIMARY KEY (`id`),
  KEY `idx_leave_user_year` (`tenant_id`,`user_id`,`leave_year`,`leave_type`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci COMMENT='用户假期余额表';

SET FOREIGN_KEY_CHECKS = 1;

-- ----------------------------
-- BPM 工作日历（法定节假日 / 调休补班），供 WorkCalendarService 业务扩展读取
-- ----------------------------
CREATE TABLE IF NOT EXISTS `sy_bpm_work_calendar` (
  `id` bigint NOT NULL COMMENT '主键',
  `tenant_id` bigint NOT NULL DEFAULT 0 COMMENT '租户编号',
  `calendar_date` date NOT NULL COMMENT '日历日期',
  `day_type` tinyint NOT NULL DEFAULT 1 COMMENT '日期类型: 0-工作日 1-法定节假日 2-调休补班',
  `name` varchar(64) DEFAULT NULL COMMENT '名称（如国庆节、春节调休补班）',
  `remark` varchar(255) DEFAULT NULL COMMENT '备注',
  `creator` varchar(64) DEFAULT '' COMMENT '创建者',
  `creator_name` varchar(64) DEFAULT NULL COMMENT '创建人名称',
  `create_time` datetime NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '创建时间',
  `updater` varchar(64) DEFAULT '' COMMENT '更新者',
  `updater_name` varchar(64) DEFAULT NULL COMMENT '更新人名称',
  `update_time` datetime NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP COMMENT '更新时间',
  `deleted` bit(1) NOT NULL DEFAULT b'0' COMMENT '是否删除',
  PRIMARY KEY (`id`),
  KEY `idx_bpm_work_calendar_tenant_date` (`tenant_id`, `calendar_date`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci COMMENT='BPM 工作日历配置表';
-- ----------------------------
-- AI 模型配置（外接大模型，OpenAI 兼容接口）
-- 入口：系统管理 - AI 模型配置（独立于流程引擎）
-- 供流程 AI 审单等能力通过 AiModelApi 调用
-- ----------------------------
CREATE TABLE IF NOT EXISTS `sy_ai_model_config` (
  `id` bigint NOT NULL AUTO_INCREMENT COMMENT '主键',
  `tenant_id` bigint NOT NULL DEFAULT 0 COMMENT '租户编号',
  `name` varchar(100) NOT NULL COMMENT '配置名称',
  `provider` varchar(50) NOT NULL DEFAULT 'openai_compatible' COMMENT '提供方标识',
  `base_url` varchar(500) NOT NULL COMMENT '接口地址（如 https://api.deepseek.com/v1）',
  `api_key` varchar(500) DEFAULT '' COMMENT 'API Key（敏感，响应脱敏）',
  `model` varchar(100) NOT NULL COMMENT '模型名称',
  `temperature` decimal(4,2) DEFAULT 0.20 COMMENT '采样温度 0~2',
  `max_tokens` int DEFAULT 1024 COMMENT '最大输出 token',
  `timeout_seconds` int DEFAULT 30 COMMENT '超时时间（秒）',
  `enabled` bit(1) NOT NULL DEFAULT b'1' COMMENT '是否启用',
  `system_prompt` varchar(4000) DEFAULT NULL COMMENT '自定义系统提示词',
  `remark` varchar(500) DEFAULT NULL COMMENT '备注',
  `creator` varchar(64) DEFAULT '' COMMENT '创建者',
  `create_time` datetime NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '创建时间',
  `updater` varchar(64) DEFAULT '' COMMENT '更新者',
  `update_time` datetime NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP COMMENT '更新时间',
  `deleted` bit(1) NOT NULL DEFAULT b'0' COMMENT '是否删除',
  PRIMARY KEY (`id`),
  KEY `idx_ai_model_config_tenant_enabled` (`tenant_id`, `enabled`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci COMMENT='AI 模型配置表（外接大模型）';

-- 系统管理 - AI 模型配置菜单（如租户不可见，请在角色管理/租户套餐中授权）
INSERT INTO `platform_menu` (`id`, `name`, `permission`, `type`, `sort`, `parent_id`, `path`, `icon`, `component`, `component_name`, `status`, `visible`, `keep_alive`, `always_show`, `creator`, `create_time`, `updater`, `update_time`, `deleted`) VALUES
(2600, 'AI 模型配置', 'system:ai-model-config:query', 2, 20, 1, 'ai-model-config', 'setting', 'system/aiModelConfig/index', 'SystemAiModelConfig', 0, 0x01, 0x01, 0x01, 'admin', '2026-12-18 18:00:00', '1', '2026-12-18 18:00:00', 0x00),
(2601, 'AI 模型配置更新', 'system:ai-model-config:update', 3, 1, 2600, '', '', '', '', 0, 0x01, 0x01, 0x01, 'admin', '2026-12-18 18:00:00', '1', '2026-12-18 18:00:00', 0x00)
ON DUPLICATE KEY UPDATE `name` = VALUES(`name`), `permission` = VALUES(`permission`), `component` = VALUES(`component`);
-- ----------------------------
-- BPM 流程实例扩展信息（流程标题 / 紧急程度）
-- ----------------------------
CREATE TABLE IF NOT EXISTS `sy_bpm_instance_ext_info` (
  `id` bigint NOT NULL COMMENT '主键',
  `tenant_id` bigint NOT NULL DEFAULT 0 COMMENT '租户编号',
  `instance_id` bigint NOT NULL COMMENT '流程实例ID',
  `title` varchar(200) DEFAULT NULL COMMENT '流程标题',
  `urgent` tinyint(1) NOT NULL DEFAULT 0 COMMENT '是否加急：0-否 1-是',
  `creator` varchar(64) DEFAULT '' COMMENT '创建者',
  `creator_name` varchar(64) DEFAULT NULL COMMENT '创建人名称',
  `create_time` datetime NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '创建时间',
  `updater` varchar(64) DEFAULT '' COMMENT '更新者',
  `updater_name` varchar(64) DEFAULT NULL COMMENT '更新人名称',
  `update_time` datetime NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP COMMENT '更新时间',
  `deleted` bit(1) NOT NULL DEFAULT b'0' COMMENT '是否删除',
  PRIMARY KEY (`id`),
  UNIQUE KEY `uk_bpm_instance_ext_info_instance` (`instance_id`),
  KEY `idx_bpm_instance_ext_info_tenant` (`tenant_id`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci COMMENT='BPM 流程实例扩展信息表';
-- ----------------------------
-- BPM 发起快捷入口：收藏 / 最近发起
-- ----------------------------
CREATE TABLE IF NOT EXISTS `sy_bpm_launch_favorite` (
  `id` bigint NOT NULL COMMENT '主键',
  `tenant_id` bigint NOT NULL DEFAULT 0 COMMENT '租户编号',
  `user_id` bigint NOT NULL COMMENT '用户编号',
  `process_id` bigint NOT NULL COMMENT '流程模型编号',
  `creator` varchar(64) DEFAULT '' COMMENT '创建者',
  `creator_name` varchar(64) DEFAULT NULL COMMENT '创建人名称',
  `create_time` datetime NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '创建时间',
  `updater` varchar(64) DEFAULT '' COMMENT '更新者',
  `updater_name` varchar(64) DEFAULT NULL COMMENT '更新人名称',
  `update_time` datetime NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP COMMENT '更新时间',
  `deleted` bit(1) NOT NULL DEFAULT b'0' COMMENT '是否删除',
  PRIMARY KEY (`id`),
  UNIQUE KEY `uk_bpm_launch_favorite_user_process` (`tenant_id`, `user_id`, `process_id`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci COMMENT='BPM 流程发起收藏表';

CREATE TABLE IF NOT EXISTS `sy_bpm_launch_recent` (
  `id` bigint NOT NULL COMMENT '主键',
  `tenant_id` bigint NOT NULL DEFAULT 0 COMMENT '租户编号',
  `user_id` bigint NOT NULL COMMENT '用户编号',
  `process_id` bigint NOT NULL COMMENT '流程模型编号',
  `last_launch_time` datetime NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '最近一次发起时间',
  `creator` varchar(64) DEFAULT '' COMMENT '创建者',
  `creator_name` varchar(64) DEFAULT NULL COMMENT '创建人名称',
  `create_time` datetime NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '创建时间',
  `updater` varchar(64) DEFAULT '' COMMENT '更新者',
  `updater_name` varchar(64) DEFAULT NULL COMMENT '更新人名称',
  `update_time` datetime NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP COMMENT '更新时间',
  `deleted` bit(1) NOT NULL DEFAULT b'0' COMMENT '是否删除',
  PRIMARY KEY (`id`),
  UNIQUE KEY `uk_bpm_launch_recent_user_process` (`tenant_id`, `user_id`, `process_id`),
  KEY `idx_bpm_launch_recent_user_time` (`tenant_id`, `user_id`, `last_launch_time`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci COMMENT='BPM 流程最近发起记录表';
-- W12：套打模板表（表单数据套打到固定版式，浏览器打印/另存 PDF）
CREATE TABLE IF NOT EXISTS `sy_bpm_print_template` (
  `id`               BIGINT       NOT NULL AUTO_INCREMENT COMMENT '编号',
  `tenant_id`        BIGINT       NOT NULL DEFAULT 0 COMMENT '租户编号',
  `form_template_id` BIGINT       DEFAULT NULL COMMENT '关联表单模板ID（NULL 表示通用模板）',
  `name`             VARCHAR(100) NOT NULL COMMENT '模板名称',
  `content`          MEDIUMTEXT   NOT NULL COMMENT '套打 HTML 模板（支持 ${fieldKey} 占位符与 ${processName}/${createBy}/${createTime} 系统变量）',
  `paper`            VARCHAR(20)  DEFAULT 'A4' COMMENT '纸张：A4/A5/letter',
  `is_default`       BIT(1)       NOT NULL DEFAULT b'0' COMMENT '是否该表单默认套打模板',
  `status`           TINYINT      NOT NULL DEFAULT 0 COMMENT '状态：0 开启 1 禁用',
  `remark`           VARCHAR(500) DEFAULT NULL COMMENT '备注',
  `creator`          VARCHAR(64)  DEFAULT '' COMMENT '创建者',
  `creator_name`     VARCHAR(64)  DEFAULT '' COMMENT '创建者名称',
  `create_time`      DATETIME     NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '创建时间',
  `updater`          VARCHAR(64)  DEFAULT '' COMMENT '更新者',
  `updater_name`     VARCHAR(64)  DEFAULT '' COMMENT '更新者名称',
  `update_time`      DATETIME     NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP COMMENT '更新时间',
  `deleted`          BIT(1)       NOT NULL DEFAULT b'0' COMMENT '是否删除',
  PRIMARY KEY (`id`),
  KEY `idx_form_template` (`form_template_id`)
) ENGINE = InnoDB COMMENT = '流程套打模板';

-- W12：OpenAPI 第三方应用表（HMAC-SHA256 签名鉴权）
CREATE TABLE IF NOT EXISTS `sy_bpm_open_app` (
  `id`          BIGINT       NOT NULL AUTO_INCREMENT COMMENT '编号',
  `tenant_id`   BIGINT       NOT NULL DEFAULT 0 COMMENT '租户编号',
  `app_key`     VARCHAR(64)  NOT NULL COMMENT '应用 AppKey',
  `app_secret`  VARCHAR(128) NOT NULL COMMENT '应用 AppSecret（HMAC-SHA256 签名密钥）',
  `name`        VARCHAR(100) NOT NULL COMMENT '应用名称',
  `status`      TINYINT      NOT NULL DEFAULT 0 COMMENT '状态：0 开启 1 禁用',
  `scopes`      VARCHAR(255) DEFAULT '*' COMMENT '授权范围：process:start,process:query,task:approve 等，逗号分隔，* 为全部',
  `allowed_ips` VARCHAR(500) DEFAULT NULL COMMENT 'IP 白名单，逗号分隔，空表示不限制',
  `expire_time` DATETIME     DEFAULT NULL COMMENT '密钥过期时间，NULL 表示长期有效',
  `remark`      VARCHAR(500) DEFAULT NULL COMMENT '备注',
  `creator`     VARCHAR(64)  DEFAULT '' COMMENT '创建者',
  `creator_name`     VARCHAR(64)  DEFAULT '' COMMENT '创建者名称',
  `create_time` DATETIME     NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '创建时间',
  `updater`     VARCHAR(64)  DEFAULT '' COMMENT '更新者',
  `updater_name`     VARCHAR(64)  DEFAULT '' COMMENT '更新者名称',
  `update_time` DATETIME     NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP COMMENT '更新时间',
  `deleted`     BIT(1)       NOT NULL DEFAULT b'0' COMMENT '是否删除',
  PRIMARY KEY (`id`),
  UNIQUE KEY `uk_app_key` (`app_key`)
) ENGINE = InnoDB COMMENT = '流程 OpenAPI 第三方应用';

-- 菜单：套打模板 / OpenAPI 应用（工作流中心下；如租户不可见，请在角色管理/租户套餐中授权）
INSERT INTO `platform_menu` (`id`, `name`, `permission`, `type`, `sort`, `parent_id`, `path`, `icon`, `component`, `component_name`, `status`, `visible`, `keep_alive`, `always_show`, `creator`, `create_time`, `updater`, `update_time`, `deleted`) VALUES
(506910000000013, '套打模板', 'bpm:print-template:query', 2, 11, 506910000000001, 'print-template', 'ep:printer', 'bpm/flow/printTemplate/index', 'BpmPrintTemplate', 0, b'1', b'1', b'0', '1', NOW(), '1', NOW(), b'0'),
(506910000000014, 'OpenAPI 应用', 'bpm:open-app:query', 2, 12, 506910000000001, 'open-app', 'ep:link', 'bpm/flow/openApp/index', 'BpmOpenApp', 0, b'1', b'1', b'0', '1', NOW(), '1', NOW(), b'0')
ON DUPLICATE KEY UPDATE
  `name` = VALUES(`name`),
  `sort` = VALUES(`sort`),
  `path` = VALUES(`path`),
  `component` = VALUES(`component`),
  `component_name` = VALUES(`component_name`),
  `visible` = VALUES(`visible`),
  `status` = 0,
  `deleted` = b'0';

UPDATE `tenant_package`
SET `menu_ids` = JSON_ARRAY_APPEND(`menu_ids`, '$', 506910000000013)
WHERE `deleted` = 0
  AND JSON_CONTAINS(`menu_ids`, '506910000000001')
  AND NOT JSON_CONTAINS(`menu_ids`, '506910000000013');

UPDATE `tenant_package`
SET `menu_ids` = JSON_ARRAY_APPEND(`menu_ids`, '$', 506910000000014)
WHERE `deleted` = 0
  AND JSON_CONTAINS(`menu_ids`, '506910000000001')
  AND NOT JSON_CONTAINS(`menu_ids`, '506910000000014');
-- W11/W12 新菜单完整授权（角色管理 + 租户套餐 + 租户菜单目录）
-- 覆盖：2600/2601（系统管理-AI 模型配置）、506910000000013/014（工作流中心-套打模板/OpenAPI 应用）

-- ============ 1. 租户菜单目录（tenant_menu）补录 ============
INSERT INTO `tenant_menu` (`id`, `name`, `permission`, `type`, `sort`, `parent_id`, `path`, `icon`, `component`, `component_name`, `status`, `visible`, `keep_alive`, `always_show`, `creator`, `create_time`, `updater`, `update_time`, `deleted`) VALUES
(2600, 'AI 模型配置', 'system:ai-model-config:query', 2, 20, 1, 'ai-model-config', 'setting', 'system/aiModelConfig/index', 'SystemAiModelConfig', 0, b'1', b'1', b'0', '1', NOW(), '1', NOW(), b'0'),
(2601, 'AI 模型配置更新', 'system:ai-model-config:update', 3, 1, 2600, '', '', '', '', 0, b'1', b'1', b'0', '1', NOW(), '1', NOW(), b'0'),
(506910000000013, '套打模板', 'bpm:print-template:query', 2, 11, 506910000000001, 'print-template', 'ep:printer', 'bpm/flow/printTemplate/index', 'BpmPrintTemplate', 0, b'1', b'1', b'0', '1', NOW(), '1', NOW(), b'0'),
(506910000000014, 'OpenAPI 应用', 'bpm:open-app:query', 2, 12, 506910000000001, 'open-app', 'ep:link', 'bpm/flow/openApp/index', 'BpmOpenApp', 0, b'1', b'1', b'0', '1', NOW(), '1', NOW(), b'0')
ON DUPLICATE KEY UPDATE
  `name` = VALUES(`name`),
  `sort` = VALUES(`sort`),
  `path` = VALUES(`path`),
  `component` = VALUES(`component`),
  `component_name` = VALUES(`component_name`),
  `visible` = VALUES(`visible`),
  `status` = 0,
  `deleted` = b'0';

-- ============ 2. 租户套餐授权（tenant_package.menu_ids）============
-- 系统管理（父 1）下的 AI 模型配置：授权给已包含「系统管理」的套餐
UPDATE `tenant_package`
SET `menu_ids` = JSON_ARRAY_APPEND(`menu_ids`, '$', 2600)
WHERE `deleted` = 0 AND JSON_CONTAINS(`menu_ids`, '1') AND NOT JSON_CONTAINS(`menu_ids`, '2600');

UPDATE `tenant_package`
SET `menu_ids` = JSON_ARRAY_APPEND(`menu_ids`, '$', 2601)
WHERE `deleted` = 0 AND JSON_CONTAINS(`menu_ids`, '1') AND NOT JSON_CONTAINS(`menu_ids`, '2601');

-- 工作流中心（父 506910000000001）下的套打模板 / OpenAPI 应用
UPDATE `tenant_package`
SET `menu_ids` = JSON_ARRAY_APPEND(`menu_ids`, '$', 506910000000013)
WHERE `deleted` = 0 AND JSON_CONTAINS(`menu_ids`, '506910000000001') AND NOT JSON_CONTAINS(`menu_ids`, '506910000000013');

UPDATE `tenant_package`
SET `menu_ids` = JSON_ARRAY_APPEND(`menu_ids`, '$', 506910000000014)
WHERE `deleted` = 0 AND JSON_CONTAINS(`menu_ids`, '506910000000001') AND NOT JSON_CONTAINS(`menu_ids`, '506910000000014');

-- ============ 3. 角色授权（platform_role_menu / system_role_menu）============
-- 规则：凡已拥有父菜单授权的角色，自动补发新菜单（含按钮），不重复插入。

-- 3.1 AI 模型配置 → 已拥有「系统管理(1)」的角色（platform）
INSERT INTO `platform_role_menu` (`role_id`, `menu_id`, `creator`, `create_time`, `updater`, `update_time`, `deleted`)
SELECT DISTINCT rm.`role_id`, t.`menu_id`, '1', NOW(), '1', NOW(), b'0'
FROM `platform_role_menu` rm
JOIN (SELECT 2600 AS `menu_id` UNION ALL SELECT 2601) t
WHERE rm.`menu_id` = 1 AND rm.`deleted` = b'0'
  AND NOT EXISTS (
    SELECT 1 FROM `platform_role_menu` x
    WHERE x.`role_id` = rm.`role_id` AND x.`menu_id` = t.`menu_id` AND x.`deleted` = b'0'
  );

-- 3.2 AI 模型配置 → 已拥有「系统管理(1)」的角色（system，租户侧角色）
INSERT INTO `system_role_menu` (`role_id`, `menu_id`, `tenant_id`, `creator`, `create_time`, `updater`, `update_time`, `deleted`)
SELECT DISTINCT rm.`role_id`, t.`menu_id`, rm.`tenant_id`, '1', NOW(), '1', NOW(), b'0'
FROM `system_role_menu` rm
JOIN (SELECT 2600 AS `menu_id` UNION ALL SELECT 2601) t
WHERE rm.`menu_id` = 1 AND rm.`deleted` = b'0'
  AND NOT EXISTS (
    SELECT 1 FROM `system_role_menu` x
    WHERE x.`role_id` = rm.`role_id` AND x.`menu_id` = t.`menu_id` AND x.`deleted` = b'0'
  );

-- 3.3 套打模板 / OpenAPI 应用 → 已拥有「工作流中心(506910000000001)」的角色（platform）
INSERT INTO `platform_role_menu` (`role_id`, `menu_id`, `creator`, `create_time`, `updater`, `update_time`, `deleted`)
SELECT DISTINCT rm.`role_id`, t.`menu_id`, '1', NOW(), '1', NOW(), b'0'
FROM `platform_role_menu` rm
JOIN (SELECT 506910000000013 AS `menu_id` UNION ALL SELECT 506910000000014) t
WHERE rm.`menu_id` = 506910000000001 AND rm.`deleted` = b'0'
  AND NOT EXISTS (
    SELECT 1 FROM `platform_role_menu` x
    WHERE x.`role_id` = rm.`role_id` AND x.`menu_id` = t.`menu_id` AND x.`deleted` = b'0'
  );

-- 3.4 套打模板 / OpenAPI 应用 → 已拥有「工作流中心(506910000000001)」的角色（system）
INSERT INTO `system_role_menu` (`role_id`, `menu_id`, `tenant_id`, `creator`, `create_time`, `updater`, `update_time`, `deleted`)
SELECT DISTINCT rm.`role_id`, t.`menu_id`, rm.`tenant_id`, '1', NOW(), '1', NOW(), b'0'
FROM `system_role_menu` rm
JOIN (SELECT 506910000000013 AS `menu_id` UNION ALL SELECT 506910000000014) t
WHERE rm.`menu_id` = 506910000000001 AND rm.`deleted` = b'0'
  AND NOT EXISTS (
    SELECT 1 FROM `system_role_menu` x
    WHERE x.`role_id` = rm.`role_id` AND x.`menu_id` = t.`menu_id` AND x.`deleted` = b'0'
  );

-- ============ 4. 超级管理员兜底（platform_role id=1 拥有全部菜单，含新菜单）============
INSERT INTO `platform_role_menu` (`role_id`, `menu_id`, `creator`, `create_time`, `updater`, `update_time`, `deleted`)
SELECT 1, t.`menu_id`, '1', NOW(), '1', NOW(), b'0'
FROM (SELECT 2600 AS `menu_id` UNION ALL SELECT 2601 UNION ALL SELECT 506910000000013 UNION ALL SELECT 506910000000014) t
WHERE EXISTS (SELECT 1 FROM `platform_role` r WHERE r.`id` = 1 AND r.`deleted` = b'0')
  AND NOT EXISTS (
    SELECT 1 FROM `platform_role_menu` x
    WHERE x.`role_id` = 1 AND x.`menu_id` = t.`menu_id` AND x.`deleted` = b'0'
  );
