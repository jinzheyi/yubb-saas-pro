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
  `value` varchar(4000) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci NOT NULL DEFAULT '' COMMENT '参数键值',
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
  `size` bigint NOT NULL COMMENT '文件大小（字节）',
  `tenant_id` bigint NOT NULL DEFAULT '0' COMMENT '租户编号；0=平台自有/历史数据',
  `creator` varchar(64) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci DEFAULT '' COMMENT '创建者',
  `create_time` datetime NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '创建时间',
  `updater` varchar(64) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci DEFAULT '' COMMENT '更新者',
  `update_time` datetime NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP COMMENT '更新时间',
  `deleted` bit(1) NOT NULL DEFAULT b'0' COMMENT '是否删除',
  PRIMARY KEY (`id`) USING BTREE,
  KEY `idx_tenant_id` (`tenant_id`)
) ENGINE=InnoDB AUTO_INCREMENT=2128406296181395458 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci ROW_FORMAT=DYNAMIC COMMENT='文件表';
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
  `tenant_id` bigint NOT NULL DEFAULT '0' COMMENT '租户编号；0=平台自有/历史数据',
  `creator` varchar(64) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci DEFAULT '' COMMENT '创建者',
  `create_time` datetime NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '创建时间',
  `updater` varchar(64) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci DEFAULT '' COMMENT '更新者',
  `update_time` datetime NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP COMMENT '更新时间',
  `deleted` bit(1) NOT NULL DEFAULT b'0' COMMENT '是否删除',
  PRIMARY KEY (`id`) USING BTREE,
  UNIQUE KEY `uk_upload_id` (`upload_id`) USING BTREE,
  KEY `idx_expire_time` (`expire_time`) USING BTREE,
  KEY `idx_status_update_time` (`status`,`update_time`) USING BTREE,
  KEY `idx_tenant_id` (`tenant_id`)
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
  `version` varchar(32) COLLATE utf8mb4_unicode_ci DEFAULT NULL COMMENT '版本号',
  `category` varchar(64) COLLATE utf8mb4_unicode_ci DEFAULT NULL COMMENT '分类',
  `detail` text COLLATE utf8mb4_unicode_ci COMMENT '详情（富文本）',
  `price_half_year` bigint DEFAULT NULL COMMENT '半年订阅价（单位：分，NULL=不提供）',
  `price_year` bigint DEFAULT NULL COMMENT '一年订阅价（单位：分，NULL=不提供）',
  `price_permanent` bigint DEFAULT NULL COMMENT '长期订阅价（单位：分，NULL=不提供）',
  `description` text CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci COMMENT '描述',
  `status` tinyint NOT NULL DEFAULT '1' COMMENT '状态（0上架 1下架）,影响的是租户不能下单购买',
  `enable` tinyint NOT NULL DEFAULT '1' COMMENT '状态（0启用 1停用）平台端操作，停用后租户不能使用该插件',
  `creator` varchar(64) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci DEFAULT '' COMMENT '创建者',
  `create_time` datetime NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '创建时间',
  `updater` varchar(64) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci DEFAULT '' COMMENT '更新者',
  `update_time` datetime NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP COMMENT '更新时间',
  `deleted` bit(1) NOT NULL DEFAULT b'0' COMMENT '是否删除',
  PRIMARY KEY (`id`) USING BTREE
) ENGINE=InnoDB AUTO_INCREMENT=505298244644934 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci ROW_FORMAT=DYNAMIC COMMENT='插件应用';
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
  `total_price` bigint DEFAULT NULL COMMENT '订单总金额（单位：分，订单项价格快照之和）',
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
) ENGINE=InnoDB AUTO_INCREMENT=1760312350952767490 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci ROW_FORMAT=DYNAMIC COMMENT='插件订单';
/*!40101 SET character_set_client = @saved_cs_client */;
DROP TABLE IF EXISTS `plug_order_item`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!50503 SET character_set_client = utf8mb4 */;
CREATE TABLE `plug_order_item` (
  `id` bigint NOT NULL AUTO_INCREMENT COMMENT '订单项id',
  `plug_app_id` bigint NOT NULL COMMENT '插件应用id',
  `duration_type` tinyint DEFAULT NULL COMMENT '订阅时长（0半年 1一年 2长期）',
  `duration_days` int DEFAULT NULL COMMENT '订阅天数（长期为 NULL）',
  `price` bigint DEFAULT NULL COMMENT '下单时价格快照（单位：分）',
  `order_no` varchar(64) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci NOT NULL COMMENT '订单编号',
  `creator` varchar(64) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci DEFAULT '' COMMENT '创建者',
  `create_time` datetime NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '创建时间',
  `updater` varchar(64) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci DEFAULT '' COMMENT '更新者',
  `update_time` datetime NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP COMMENT '更新时间',
  `deleted` bit(1) NOT NULL DEFAULT b'0' COMMENT '是否删除',
  `tenant_id` bigint NOT NULL DEFAULT '0' COMMENT '租户编号',
  PRIMARY KEY (`id`) USING BTREE
) ENGINE=InnoDB AUTO_INCREMENT=1760312350889852931 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci ROW_FORMAT=DYNAMIC COMMENT='订单项';
/*!40101 SET character_set_client = @saved_cs_client */;
DROP TABLE IF EXISTS `plug_tenant`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!50503 SET character_set_client = utf8mb4 */;
CREATE TABLE `plug_tenant` (
  `id` bigint NOT NULL AUTO_INCREMENT COMMENT 'id',
  `plug_app_id` bigint NOT NULL COMMENT '插件应用id',
  `status` tinyint NOT NULL DEFAULT '1' COMMENT '状态（0上架 1下架）',
  `enable` tinyint NOT NULL DEFAULT '0' COMMENT '状态（0启用 1停用）平台端操作，停用后租户不能使用该插件',
  `source` tinyint NOT NULL DEFAULT '0' COMMENT '授权来源（0 订购 1 平台赠送 2 试用）',
  `order_no` varchar(64) COLLATE utf8mb4_unicode_ci DEFAULT NULL COMMENT '来源订单号',
  `expire_time` datetime DEFAULT NULL COMMENT '授权到期时间（NULL=永久有效）',
  `sub_status` tinyint NOT NULL DEFAULT '0' COMMENT '订阅状态（0有效 1即将到期 2已到期 3已挂起）',
  `creator` varchar(64) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci DEFAULT '' COMMENT '创建者',
  `create_time` datetime NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '创建时间',
  `updater` varchar(64) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci DEFAULT '' COMMENT '更新者',
  `update_time` datetime NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP COMMENT '更新时间',
  `deleted` bit(1) NOT NULL DEFAULT b'0' COMMENT '是否删除',
  `tenant_id` bigint NOT NULL DEFAULT '0' COMMENT '租户编号',
  PRIMARY KEY (`id`) USING BTREE,
  UNIQUE KEY `uk_tenant_app` (`tenant_id`,`plug_app_id`),
  KEY `idx_expire_time` (`expire_time`),
  KEY `idx_sub_status` (`sub_status`)
) ENGINE=InnoDB AUTO_INCREMENT=1760312550433865730 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci ROW_FORMAT=DYNAMIC COMMENT='租户应用';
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
  `builtin` tinyint NOT NULL DEFAULT '0' COMMENT '是否平台同步内置（1=平台同步产生，租户侧只读）',
  `sync_status` tinyint NOT NULL DEFAULT '0' COMMENT '同步状态（仅平台主数据行 tenant_id=0：0未同步 1已同步）',
  `creator` varchar(64) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci DEFAULT '' COMMENT '创建者',
  `create_time` datetime NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '创建时间',
  `updater` varchar(64) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci DEFAULT '' COMMENT '更新者',
  `update_time` datetime NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP COMMENT '更新时间',
  `deleted` bit(1) NOT NULL DEFAULT b'0' COMMENT '是否删除',
  `tenant_id` bigint NOT NULL DEFAULT '0' COMMENT '租户编号',
  PRIMARY KEY (`id`) USING BTREE
) ENGINE=InnoDB AUTO_INCREMENT=6 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci ROW_FORMAT=DYNAMIC COMMENT='敏感词';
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
  `login_config` text CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci COMMENT '租户自定义登录配置（JSON：验证码开关、登录方式与低代码风格）',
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
/*!40000 ALTER TABLE `platform_oauth2_client` ENABLE KEYS */;
UNLOCK TABLES;

LOCK TABLES `tenant_package` WRITE;
/*!40000 ALTER TABLE `tenant_package` DISABLE KEYS */;
/*!40000 ALTER TABLE `tenant_package` ENABLE KEYS */;
UNLOCK TABLES;

LOCK TABLES `tenant_menu` WRITE;
/*!40000 ALTER TABLE `tenant_menu` DISABLE KEYS */;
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


INSERT INTO `system_notify_template` (`name`, `code`, `nickname`, `content`, `type`, `params`, `status`, `remark`, `creator`, `updater`, `deleted`, `tenant_id`)
SELECT '流程催办提醒', 'bpm-task-urge', '工作流中心', '您有一条待办审批「{processName}」被 {urgerName} 催办，当前节点：{nodeName}，请尽快处理。', 2, '["processName","urgerName","nodeName"]', 0, 'BPM任务催办站内信模板', '1', '1', b'0', 0
FROM DUAL WHERE NOT EXISTS (SELECT 1 FROM `system_notify_template` WHERE `code` = 'bpm-task-urge' AND `deleted` = b'0');

INSERT INTO `system_notify_template` (`name`, `code`, `nickname`, `content`, `type`, `params`, `status`, `remark`, `creator`, `updater`, `deleted`, `tenant_id`)
SELECT '新待办任务提醒', 'bpm-task-created', '工作流中心', '{startUserName} 发起的审批「{processName}」已到达节点「{nodeName}」，请您及时处理。', 2, '["processName","nodeName","startUserName"]', 0, 'BPM新待办任务站内信模板', '1', '1', b'0', 0
FROM DUAL WHERE NOT EXISTS (SELECT 1 FROM `system_notify_template` WHERE `code` = 'bpm-task-created' AND `deleted` = b'0');

INSERT INTO `system_notify_template` (`name`, `code`, `nickname`, `content`, `type`, `params`, `status`, `remark`, `creator`, `updater`, `deleted`, `tenant_id`)
SELECT '流程超时预警提醒', 'bpm-task-timeout-remind', '工作流中心', '您有一条待办审批「{processName}」（节点：{nodeName}）即将超时或已触发超时处理，请及时关注。', 2, '["processName","nodeName"]', 0, 'BPM任务超时预警站内信模板', '1', '1', b'0', 0
FROM DUAL WHERE NOT EXISTS (SELECT 1 FROM `system_notify_template` WHERE `code` = 'bpm-task-timeout-remind' AND `deleted` = b'0');

-- 插件订阅到期提醒站内信模板（PlugExpireRemindJob 使用，租户侧缺失时由 Job 兜底自建）
INSERT INTO `system_notify_template` (`name`, `code`, `nickname`, `content`, `type`, `params`, `status`, `remark`, `creator`, `updater`, `deleted`, `tenant_id`)
SELECT '插件订阅到期提醒', 'plug_expire_remind', '系统', '您租户的插件【{appNames}】订阅将于 {expireTime} 到期，请及时续订，以免影响使用。', 2, '["appNames","expireTime"]', 0, '插件订阅到期前 7 天自动提醒', '1', '1', b'0', 0
FROM DUAL WHERE NOT EXISTS (SELECT 1 FROM `system_notify_template` WHERE `code` = 'plug_expire_remind' AND `deleted` = b'0');

-- 插件订阅定时任务（handler_name 对应 system 模块 job/plug 下的 Spring Bean）
INSERT INTO `infra_job` (`name`, `status`, `handler_name`, `handler_param`, `cron_expression`, `retry_count`, `retry_interval`, `monitor_timeout`, `creator`, `updater`, `deleted`)
SELECT '插件订阅到期提醒 Job', 2, 'plugExpireRemindJob', '', '0 0 3 * * ?', 3, 0, 0, '1', '1', b'0'
FROM DUAL WHERE NOT EXISTS (SELECT 1 FROM `infra_job` WHERE `handler_name` = 'plugExpireRemindJob' AND `deleted` = b'0');

INSERT INTO `infra_job` (`name`, `status`, `handler_name`, `handler_param`, `cron_expression`, `retry_count`, `retry_interval`, `monitor_timeout`, `creator`, `updater`, `deleted`)
SELECT '插件授权到期停用 Job', 2, 'plugExpireJob', '', '0 30 2 * * ?', 3, 0, 0, '1', '1', b'0'
FROM DUAL WHERE NOT EXISTS (SELECT 1 FROM `infra_job` WHERE `handler_name` = 'plugExpireJob' AND `deleted` = b'0');

-- IM 定时任务（handler_name 对应 system 模块 job/im 下的 Spring Bean）
-- 大群未读合并是正确性任务：Redis dirty key 每 1 分钟合并一次到 DB，默认开启
INSERT INTO `infra_job` (`name`, `status`, `handler_name`, `handler_param`, `cron_expression`, `retry_count`, `retry_interval`, `monitor_timeout`, `creator`, `updater`, `deleted`)
SELECT 'IM 大群未读合并 Job', 1, 'imLargeGroupUnreadMergeJob', '', '0 * * * * ?', 3, 0, 0, '1', '1', b'0'
FROM DUAL WHERE NOT EXISTS (SELECT 1 FROM `infra_job` WHERE `handler_name` = 'imLargeGroupUnreadMergeJob' AND `deleted` = b'0');

-- 语音播放状态历史清理：保留 90 天，每日 3:40 分批清理（错开 2:30/3:00 的插件任务）
INSERT INTO `infra_job` (`name`, `status`, `handler_name`, `handler_param`, `cron_expression`, `retry_count`, `retry_interval`, `monitor_timeout`, `creator`, `updater`, `deleted`)
SELECT 'IM 语音播放清理 Job', 1, 'imVoicePlayCleanupJob', '', '0 40 3 * * ?', 3, 0, 0, '1', '1', b'0'
FROM DUAL WHERE NOT EXISTS (SELECT 1 FROM `infra_job` WHERE `handler_name` = 'imVoicePlayCleanupJob' AND `deleted` = b'0');

-- 同步 BPM 菜单（统一「流程办理」，清理分散子菜单）
DELETE FROM `tenant_menu` WHERE `id` IN (506910000000005, 506910000000006, 506910000000007, 506910000000008, 506910000000009);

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
DROP TABLE IF EXISTS `tenant_oauth2_client`;
CREATE TABLE `tenant_oauth2_client` (
  `id` bigint NOT NULL AUTO_INCREMENT COMMENT '编号',
  `tenant_id` bigint NOT NULL DEFAULT '0' COMMENT '租户编号',
  `client_id` varchar(64) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci NOT NULL COMMENT '客户端编号（当前仅支持 tenant / tenant_im_uniappx）',
  `secret` varchar(255) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci DEFAULT NULL COMMENT '客户端密钥（空 = 沿用全局）',
  `name` varchar(255) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci DEFAULT NULL COMMENT '应用名',
  `status` tinyint NOT NULL DEFAULT '0' COMMENT '状态（0 开启 1 停用）',
  `access_token_validity_seconds` int NOT NULL DEFAULT '1800' COMMENT '访问令牌的有效期（秒）',
  `refresh_token_validity_seconds` int NOT NULL DEFAULT '43200' COMMENT '刷新令牌的有效期（秒）',
  `redirect_uris` varchar(2048) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci DEFAULT NULL COMMENT '可重定向的 URI 地址（JSON 数组，空 = 沿用全局）',
  `creator` varchar(64) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci DEFAULT '' COMMENT '创建者',
  `create_time` datetime NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '创建时间',
  `updater` varchar(64) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci DEFAULT '' COMMENT '更新者',
  `update_time` datetime NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP COMMENT '更新时间',
  `deleted` bit(1) NOT NULL DEFAULT b'0' COMMENT '是否删除',
  PRIMARY KEY (`id`) USING BTREE,
  KEY `idx_tenant_client` (`tenant_id`,`client_id`) USING BTREE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci ROW_FORMAT=DYNAMIC COMMENT='租户级 OAuth2 客户端覆盖配置表';

DROP TABLE IF EXISTS `sy_ai_model_config`;
CREATE TABLE `sy_ai_model_config` (
  `id` bigint NOT NULL AUTO_INCREMENT COMMENT 'ä¸»é”®',
  `tenant_id` bigint NOT NULL DEFAULT '0' COMMENT 'ç§Ÿæˆ·ç¼–å·',
  `name` varchar(100) COLLATE utf8mb4_unicode_ci NOT NULL COMMENT 'é…ç½®åç§°',
  `provider` varchar(50) COLLATE utf8mb4_unicode_ci NOT NULL DEFAULT 'openai_compatible' COMMENT 'æä¾›æ–¹æ ‡è¯†',
  `base_url` varchar(500) COLLATE utf8mb4_unicode_ci NOT NULL COMMENT 'æŽ¥å£åœ°å€ï¼ˆå¦‚ https://api.deepseek.com/v1ï¼‰',
  `api_key` varchar(500) COLLATE utf8mb4_unicode_ci DEFAULT '' COMMENT 'API Keyï¼ˆæ•æ„Ÿï¼Œå“åº”è„±æ•ï¼‰',
  `model` varchar(100) COLLATE utf8mb4_unicode_ci NOT NULL COMMENT 'æ¨¡åž‹åç§°',
  `temperature` decimal(4,2) DEFAULT '0.20' COMMENT 'é‡‡æ ·æ¸©åº¦ 0~2',
  `max_tokens` int DEFAULT '1024' COMMENT 'æœ€å¤§è¾“å‡º token',
  `timeout_seconds` int DEFAULT '30' COMMENT 'è¶…æ—¶æ—¶é—´ï¼ˆç§’ï¼‰',
  `enabled` bit(1) NOT NULL DEFAULT b'1' COMMENT 'æ˜¯å¦å¯ç”¨',
  `is_master` bit(1) NOT NULL DEFAULT b'0' COMMENT '是否主配置（每租户唯一，引用处优先取主配置）',
  `system_prompt` varchar(4000) COLLATE utf8mb4_unicode_ci DEFAULT NULL COMMENT 'è‡ªå®šä¹‰ç³»ç»Ÿæç¤ºè¯',
  `remark` varchar(500) COLLATE utf8mb4_unicode_ci DEFAULT NULL COMMENT 'å¤‡æ³¨',
  `creator` varchar(64) COLLATE utf8mb4_unicode_ci DEFAULT '' COMMENT 'åˆ›å»ºè€…',
  `create_time` datetime NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT 'åˆ›å»ºæ—¶é—´',
  `updater` varchar(64) COLLATE utf8mb4_unicode_ci DEFAULT '' COMMENT 'æ›´æ–°è€…',
  `update_time` datetime NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP COMMENT 'æ›´æ–°æ—¶é—´',
  `deleted` bit(1) NOT NULL DEFAULT b'0' COMMENT 'æ˜¯å¦åˆ é™¤',
  PRIMARY KEY (`id`),
  KEY `idx_ai_model_config_tenant_enabled` (`tenant_id`,`enabled`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci COMMENT='AI æ¨¡åž‹é…ç½®è¡¨ï¼ˆå¤–æŽ¥å¤§æ¨¡åž‹ï¼‰';

DROP TABLE IF EXISTS `system_user_leave_balance`;
CREATE TABLE `system_user_leave_balance` (
  `id` bigint NOT NULL AUTO_INCREMENT COMMENT '主键',
  `tenant_id` bigint NOT NULL DEFAULT '0' COMMENT '租户编号',
  `user_id` bigint NOT NULL COMMENT '用户ID',
  `leave_year` int NOT NULL DEFAULT '2026' COMMENT '年度',
  `leave_type` varchar(32) COLLATE utf8mb4_unicode_ci NOT NULL COMMENT '假期类型(annual/compensatory/sick/personal)',
  `total_days` decimal(8,2) NOT NULL DEFAULT '0.00' COMMENT '总额度(天)',
  `used_days` decimal(8,2) NOT NULL DEFAULT '0.00' COMMENT '已使用(天)',
  `frozen_days` decimal(8,2) NOT NULL DEFAULT '0.00' COMMENT '审批中冻结(天)',
  `creator` varchar(64) COLLATE utf8mb4_unicode_ci DEFAULT '' COMMENT '创建者',
  `create_time` datetime NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '创建时间',
  `updater` varchar(64) COLLATE utf8mb4_unicode_ci DEFAULT '' COMMENT '更新者',
  `update_time` datetime NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP COMMENT '更新时间',
  `deleted` bit(1) NOT NULL DEFAULT b'0' COMMENT '是否删除',
  PRIMARY KEY (`id`),
  KEY `idx_leave_user_year` (`tenant_id`,`user_id`,`leave_year`,`leave_type`)
) ENGINE=InnoDB AUTO_INCREMENT=5 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci COMMENT='用户假期余额表';

-- 种子数据（菜单 / OAuth2 客户端 / 租户套餐），与本地权威库同步
INSERT INTO `platform_oauth2_client` VALUES (1,'default','admin123','平台使用','http://test.shengyu.iocoder.cn/a5e2e244368878a366b516805a4aabf1.png','我是描述',0,1800,43200,'[\"http://shengyukj.top/\",\"http://shengyukj.top/\"]','[\"password\",\"authorization_code\",\"implicit\",\"refresh_token\"]','[\"user.read\",\"user.write\"]','[]','[\"user.read\",\"user.write\"]','[]','{}','1','2022-05-11 21:47:12','1','2024-01-21 18:16:13',_binary '\0'),(506659178795077,'tenant','admin123','租户使用','http://127.0.0.1:48080/platform-api/infra/file/4/get/c8ba40f1caf77009434aae5130fa3ad54b25d3a649f67fbe63326933f9b6e40b.png',NULL,0,1800,43200,'[\"http://121.43.32.181\"]','[\"password\",\"authorization_code\",\"implicit\",\"refresh_token\"]','[\"user.read\",\"user.write\"]','[]','[\"user.read\",\"user.write\"]','[]',NULL,'1','2024-01-21 18:21:31','1','2024-01-21 18:22:26',_binary '\0'),(506659178795078,'tenant_im_uniappx','admin123','租户im使用','http://127.0.0.1:48080/platform-api/infra/file/4/get/c8ba40f1caf77009434aae5130fa3ad54b25d3a649f67fbe63326933f9b6e40b.png',NULL,0,1800,43200,'[\"http://121.43.32.181\"]','[\"password\",\"authorization_code\",\"implicit\",\"refresh_token\"]','[\"user.read\",\"user.write\"]','[]','[\"user.read\",\"user.write\"]','[]',NULL,'1','2024-01-21 18:21:31','1','2024-01-21 18:22:26',_binary '\0');
INSERT INTO `tenant_package` VALUES (1790399764110786000,'普通套餐',0,'通用套餐','[1024, 1, 1025, 1026, 1027, 1028, 1029, 1030, 1036, 1037, 1038, 1039, 1040, 1042, 1043, 1045, 1046, 1048, 2083, 1063, 1064, 1065, 1093, 1094, 1095, 1096, 1097, 1098, 1100, 1101, 1102, 1103, 1104, 1105, 1106, 2130, 1107, 2131, 1108, 2132, 509115459203141, 1109, 2133, 2134, 1110, 2135, 1111, 2136, 1112, 2137, 1113, 2138, 1114, 2139, 1115, 2140, 2141, 2142, 2143, 2144, 2145, 2146, 2147, 100, 2148, 101, 2149, 102, 2150, 103, 2151, 104, 2152, 105, 107, 108, 109, 509114757075013, 509113910849605, 509114900414533, 509115017441349, 2447, 2448, 2449, 2450, 2451, 2452, 2453, 509115790061637, 1247, 1248, 1249, 1250, 1251, 1252, 1001, 1002, 1003, 1004, 1005, 1261, 1006, 1007, 1263, 1008, 1264, 1009, 1265, 1010, 1266, 1011, 1267, 1012, 500, 1013, 501, 1014, 1015, 1016, 1017, 1018, 1019, 509115637026885, 1020, 1021, 1022, 1023, 1900000000000000001, 506910000000001, 506910000000002, 506910000000003, 506910000000004, 506910000000010, 506910000000011, 506910000000012, 506910000000013, 506910000000014, 2600, 2601, 506910000000005, 506910000000015, 506910000000100, 506910000000101, 506910000000102, 506910000000103, 506910000000111, 506910000000112, 506910000000121, 506910000000122]','1','2022-02-22 00:54:00','1','2026-12-20 20:59:34',_binary '\0');

-- ============================================================================
-- BPM 工作流引擎表（sy_bpm_*，原 shengyu-bpm.sql，已并入本脚本）
-- ============================================================================
-- ============================================================================
-- 圣钰 SaaS BPM 工作流引擎数据库脚本 (sy_bpm_*)
-- 主键统一采用 ASSIGN_ID；审计字段对齐 TenantBaseDO；无物理外键
-- ============================================================================

SET NAMES utf8mb4;
SET FOREIGN_KEY_CHECKS = 0;

DROP TABLE IF EXISTS `sy_bpm_ext_instance`;
CREATE TABLE `sy_bpm_ext_instance`  (
  `id` bigint NOT NULL COMMENT '主键ID',
  `creator` varchar(64) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci NULL DEFAULT '' COMMENT '创建者',
  `creator_name` varchar(100) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci NULL DEFAULT '' COMMENT '创建者名称',
  `create_time` datetime NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '创建时间',
  `updater` varchar(64) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci NULL DEFAULT '' COMMENT '更新者',
  `updater_name` varchar(100) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci NULL DEFAULT '' COMMENT '更新者名称',
  `update_time` datetime NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP COMMENT '更新时间',
  `deleted` bit(1) NOT NULL DEFAULT b'0' COMMENT '是否删除',
  `tenant_id` bigint NOT NULL DEFAULT 0 COMMENT '租户编号',
  `process_id` bigint NOT NULL COMMENT '流程定义ID',
  `process_name` varchar(5000) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci NULL DEFAULT NULL COMMENT '流程名称',
  `process_type` varchar(100) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci NULL DEFAULT NULL COMMENT '流程类型',
  `task_key` varchar(100) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci NULL DEFAULT NULL COMMENT '模型第一个节点key（发起人）',
  `model_content` longtext CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci NULL COMMENT '流程模型定义JSON内容',
  `process_setting` longtext CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci NULL COMMENT '流程设置',
  `business_id` varchar(200) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci NULL DEFAULT NULL COMMENT '业务主键ID',
  `business_app_id` varchar(200) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci NULL DEFAULT NULL COMMENT '业务系统appId',
  PRIMARY KEY (`id`) USING BTREE,
  INDEX `idx_extinst_business_id`(`business_id` ASC) USING BTREE,
  INDEX `idx_extinst_process_id`(`process_id` ASC) USING BTREE,
  INDEX `idx_extinst_tenant_business`(`tenant_id` ASC, `business_id` ASC) USING BTREE
) ENGINE = InnoDB CHARACTER SET = utf8mb4 COLLATE = utf8mb4_general_ci COMMENT = '扩展流程实例表' ROW_FORMAT = DYNAMIC;


DROP TABLE IF EXISTS `sy_bpm_form_category`;
CREATE TABLE `sy_bpm_form_category`  (
  `id` bigint NOT NULL COMMENT '主键ID',
  `creator` varchar(64) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci NULL DEFAULT '' COMMENT '创建者',
  `creator_name` varchar(100) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci NULL DEFAULT '' COMMENT '创建者名称',
  `create_time` datetime NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '创建时间',
  `updater` varchar(64) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci NULL DEFAULT '' COMMENT '更新者',
  `updater_name` varchar(100) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci NULL DEFAULT '' COMMENT '更新者名称',
  `update_time` datetime NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP COMMENT '更新时间',
  `deleted` bit(1) NOT NULL DEFAULT b'0' COMMENT '是否删除',
  `tenant_id` bigint NOT NULL DEFAULT 0 COMMENT '租户编号',
  `pid` bigint NOT NULL DEFAULT 0 COMMENT '父ID',
  `name` varchar(50) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci NOT NULL COMMENT '名称',
  `remark` varchar(255) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci NULL DEFAULT NULL COMMENT '备注',
  `status` smallint NOT NULL DEFAULT 1 COMMENT '状态 0、禁用 1、正常',
  `sort` smallint NOT NULL DEFAULT 0 COMMENT '排序',
  PRIMARY KEY (`id`) USING BTREE,
  INDEX `idx_formcat_pid`(`pid` ASC) USING BTREE,
  INDEX `idx_formcat_tenant_status`(`tenant_id` ASC, `status` ASC) USING BTREE
) ENGINE = InnoDB CHARACTER SET = utf8mb4 COLLATE = utf8mb4_general_ci COMMENT = '流程表单分类' ROW_FORMAT = DYNAMIC;


DROP TABLE IF EXISTS `sy_bpm_form_template`;
CREATE TABLE `sy_bpm_form_template`  (
  `id` bigint NOT NULL COMMENT '主键ID',
  `creator` varchar(64) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci NULL DEFAULT '' COMMENT '创建者',
  `creator_name` varchar(100) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci NULL DEFAULT '' COMMENT '创建者名称',
  `create_time` datetime NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '创建时间',
  `updater` varchar(64) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci NULL DEFAULT '' COMMENT '更新者',
  `updater_name` varchar(100) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci NULL DEFAULT '' COMMENT '更新者名称',
  `update_time` datetime NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP COMMENT '更新时间',
  `deleted` bit(1) NOT NULL DEFAULT b'0' COMMENT '是否删除',
  `tenant_id` bigint NOT NULL DEFAULT 0 COMMENT '租户编号',
  `form_category_id` bigint NOT NULL COMMENT '表单分类ID',
  `name` varchar(100) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci NOT NULL COMMENT '名称',
  `code` varchar(100) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci NOT NULL COMMENT '唯一编号',
  `type` smallint NOT NULL DEFAULT 0 COMMENT '类型 0，设计表单 1，系统表单',
  `pc_url` varchar(255) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci NULL DEFAULT NULL COMMENT 'PC端地址',
  `app_url` varchar(255) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci NULL DEFAULT NULL COMMENT 'APP端地址',
  `content` longtext CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci NULL COMMENT '内容',
  `remark` varchar(255) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci NULL DEFAULT NULL COMMENT '备注',
  `status` smallint NOT NULL DEFAULT 1 COMMENT '状态 0、禁用 1、正常',
  `sort` smallint NOT NULL DEFAULT 0 COMMENT '排序',
  PRIMARY KEY (`id`) USING BTREE,
  INDEX `idx_formtemp_code_tenant`(`code` ASC, `tenant_id` ASC) USING BTREE,
  INDEX `idx_formtemp_category_id`(`form_category_id` ASC) USING BTREE,
  INDEX `idx_formtemp_tenant_status`(`tenant_id` ASC, `status` ASC) USING BTREE
) ENGINE = InnoDB CHARACTER SET = utf8mb4 COLLATE = utf8mb4_general_ci COMMENT = '流程表单模板' ROW_FORMAT = DYNAMIC;


DROP TABLE IF EXISTS `sy_bpm_his_instance`;
CREATE TABLE `sy_bpm_his_instance`  (
  `id` bigint NOT NULL COMMENT '主键ID',
  `creator` varchar(64) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci NULL DEFAULT '' COMMENT '创建者',
  `creator_name` varchar(100) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci NULL DEFAULT '' COMMENT '创建者名称',
  `create_time` datetime NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '创建时间',
  `updater` varchar(64) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci NULL DEFAULT '' COMMENT '更新者',
  `updater_name` varchar(100) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci NULL DEFAULT '' COMMENT '更新者名称',
  `update_time` datetime NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP COMMENT '更新时间',
  `deleted` bit(1) NOT NULL DEFAULT b'0' COMMENT '是否删除',
  `tenant_id` bigint NOT NULL DEFAULT 0 COMMENT '租户编号',
  `process_id` bigint NOT NULL COMMENT '流程定义ID',
  `parent_instance_id` bigint NULL DEFAULT NULL COMMENT '父流程实例ID',
  `priority` smallint NULL DEFAULT NULL COMMENT '优先级',
  `instance_no` varchar(50) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci NULL DEFAULT NULL COMMENT '流程实例编号',
  `business_key` varchar(100) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci NULL DEFAULT NULL COMMENT '业务KEY',
  `variable` longtext CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci NULL COMMENT '变量json',
  `current_node_name` varchar(100) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci NOT NULL COMMENT '当前所在节点名称',
  `current_node_key` varchar(100) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci NOT NULL COMMENT '当前所在节点key',
  `expire_time` datetime NULL DEFAULT NULL COMMENT '期望完成时间',
  `last_update_by` varchar(50) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci NULL DEFAULT NULL COMMENT '上次更新人',
  `last_update_time` datetime NULL DEFAULT NULL COMMENT '上次更新时间',
  `instance_state` tinyint(1) NOT NULL DEFAULT 0 COMMENT '状态 -2，已暂停状态 -1，暂存待审 0，审批中 1，审批通过 2，审批拒绝 3，撤销审批 4，超时结束 5，强制终止 6，自动通过 7，自动拒绝',
  `end_time` datetime NULL DEFAULT NULL COMMENT '结束时间',
  `duration` bigint NULL DEFAULT NULL COMMENT '处理耗时',
  PRIMARY KEY (`id`) USING BTREE,
  INDEX `idx_his_instance_process_id`(`process_id` ASC) USING BTREE,
  INDEX `idx_hisinst_business_key`(`business_key` ASC) USING BTREE,
  INDEX `idx_hisinst_instance_no`(`instance_no` ASC) USING BTREE,
  INDEX `idx_hisinst_tenant_state`(`tenant_id` ASC, `instance_state` ASC) USING BTREE,
  INDEX `idx_hisinst_create_time`(`create_time` ASC) USING BTREE,
  INDEX `idx_hisinst_tenant_business`(`tenant_id` ASC, `business_key` ASC) USING BTREE
) ENGINE = InnoDB CHARACTER SET = utf8mb4 COLLATE = utf8mb4_general_ci COMMENT = '历史流程实例表' ROW_FORMAT = DYNAMIC;


DROP TABLE IF EXISTS `sy_bpm_his_task`;
CREATE TABLE `sy_bpm_his_task`  (
  `id` bigint NOT NULL COMMENT '主键ID',
  `creator` varchar(64) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci NULL DEFAULT '' COMMENT '创建者',
  `creator_name` varchar(100) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci NULL DEFAULT '' COMMENT '创建者名称',
  `create_time` datetime NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '创建时间',
  `updater` varchar(64) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci NULL DEFAULT '' COMMENT '更新者',
  `updater_name` varchar(100) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci NULL DEFAULT '' COMMENT '更新者名称',
  `update_time` datetime NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP COMMENT '更新时间',
  `deleted` bit(1) NOT NULL DEFAULT b'0' COMMENT '是否删除',
  `tenant_id` bigint NOT NULL DEFAULT 0 COMMENT '租户编号',
  `instance_id` bigint NOT NULL COMMENT '流程实例ID',
  `parent_task_id` bigint NULL DEFAULT NULL COMMENT '父任务ID',
  `call_process_id` bigint NULL DEFAULT NULL COMMENT '调用外部流程定义ID',
  `call_instance_id` bigint NULL DEFAULT NULL COMMENT '调用外部流程实例ID',
  `task_name` varchar(100) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci NOT NULL COMMENT '任务名称',
  `task_key` varchar(100) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci NOT NULL COMMENT '任务 key 唯一标识',
  `task_type` tinyint(1) NOT NULL COMMENT '任务类型 -1，结束节点 0，主办 1，审批 2，抄送 3，条件审批 4，条件分支 5，调用外部流程任务 6，定时器任务 7，触发器任务 8，并行分支 9，包容分支 10，转办 11，委派 12，委派归还 13，代理人任务 14，代理人归还 15，代理人协办 16，被代理人自己完成 17，拿回任务 18，待撤回历史任务 19，拒绝任务 20，跳转任务 21，驳回跳转 22，路由跳转 23，路由分支 24，驳回重新审批跳转 25，暂存待审 30，自动通过 31，自动拒绝',
  `perform_type` tinyint(1) NULL DEFAULT NULL COMMENT '参与类型 0，发起 1，按顺序依次审批 2，会签 3，或签 4，票签 6，定时器 7，触发器 9，抄送',
  `action_url` varchar(200) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci NULL DEFAULT NULL COMMENT '任务处理的url',
  `variable` longtext CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci NULL COMMENT '变量json',
  `assignor_id` varchar(100) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci NULL DEFAULT NULL COMMENT '委托人ID',
  `assignor` varchar(255) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci NULL DEFAULT NULL COMMENT '委托人',
  `expire_time` datetime NULL DEFAULT NULL COMMENT '任务期望完成时间',
  `remind_time` datetime NULL DEFAULT NULL COMMENT '提醒时间',
  `remind_repeat` smallint NOT NULL DEFAULT 0 COMMENT '提醒次数',
  `viewed` smallint NOT NULL DEFAULT 0 COMMENT '已阅 0，否 1，是',
  `finish_time` datetime NULL DEFAULT NULL COMMENT '任务完成时间',
  `task_state` tinyint(1) NOT NULL DEFAULT 0 COMMENT '任务状态 0，活动 1，跳转 2，完成 3，拒绝 4，撤销审批 5，超时 6，终止 7，驳回终止 8，自动完成 9，自动驳回 10，自动跳转 11，驳回跳转 12，驳回重新审批跳转 13，路由跳转',
  `duration` bigint NULL DEFAULT NULL COMMENT '处理耗时',
  PRIMARY KEY (`id`) USING BTREE,
  INDEX `idx_his_task_instance_id`(`instance_id` ASC) USING BTREE,
  INDEX `idx_his_task_parent_task_id`(`parent_task_id` ASC) USING BTREE,
  INDEX `idx_histask_task_key_state`(`task_key` ASC, `task_state` ASC) USING BTREE,
  INDEX `idx_histask_create_time`(`create_time` ASC) USING BTREE,
  INDEX `idx_histask_inst_type`(`instance_id` ASC, `task_type` ASC) USING BTREE
) ENGINE = InnoDB CHARACTER SET = utf8mb4 COLLATE = utf8mb4_general_ci COMMENT = '历史任务表' ROW_FORMAT = DYNAMIC;


DROP TABLE IF EXISTS `sy_bpm_his_task_actor`;
CREATE TABLE `sy_bpm_his_task_actor`  (
  `id` bigint NOT NULL COMMENT '主键ID',
  `creator` varchar(64) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci NULL DEFAULT '' COMMENT '创建者',
  `creator_name` varchar(100) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci NULL DEFAULT '' COMMENT '创建者名称',
  `create_time` datetime NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '创建时间',
  `updater` varchar(64) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci NULL DEFAULT '' COMMENT '更新者',
  `updater_name` varchar(100) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci NULL DEFAULT '' COMMENT '更新者名称',
  `update_time` datetime NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP COMMENT '更新时间',
  `deleted` bit(1) NOT NULL DEFAULT b'0' COMMENT '是否删除',
  `tenant_id` bigint NOT NULL DEFAULT 0 COMMENT '租户编号',
  `instance_id` bigint NOT NULL COMMENT '流程实例ID',
  `task_id` bigint NOT NULL COMMENT '任务ID',
  `actor_id` varchar(100) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci NOT NULL COMMENT '参与者ID',
  `actor_name` varchar(100) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci NOT NULL COMMENT '参与者名称',
  `actor_type` int NOT NULL COMMENT '参与者类型 0，用户 1，角色 2，部门',
  `weight` int NULL DEFAULT NULL COMMENT '权重，票签任务时，该值为不同处理人员的分量比例，代理任务时，该值为 1 时为代理人，或签任务时，该值为 1 时为或签处理人',
  `agent_id` varchar(100) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci NULL DEFAULT NULL COMMENT '代理人ID',
  `agent_type` int NULL DEFAULT NULL COMMENT '代理人类型 0，代理 1，被代理 2，认领角色 3，认领部门',
  `extend` longtext CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci NULL COMMENT '扩展json',
  `viewed` smallint NOT NULL DEFAULT 0 COMMENT '已阅 0，否 1，是',
  `resubmit` tinyint(1) NOT NULL DEFAULT 0 COMMENT '是否重新提交 0：否 1：是',
  PRIMARY KEY (`id`) USING BTREE,
  INDEX `idx_his_task_actor_task_id`(`task_id` ASC) USING BTREE,
  INDEX `idx_histactor_instance_id`(`instance_id` ASC) USING BTREE,
  INDEX `idx_histactor_actor_id`(`actor_id` ASC) USING BTREE,
  INDEX `idx_histactor_task_actor`(`task_id` ASC, `actor_id` ASC) USING BTREE
) ENGINE = InnoDB CHARACTER SET = utf8mb4 COLLATE = utf8mb4_general_ci COMMENT = '历史任务参与者表' ROW_FORMAT = DYNAMIC;


DROP TABLE IF EXISTS `sy_bpm_instance`;
CREATE TABLE `sy_bpm_instance`  (
  `id` bigint NOT NULL COMMENT '主键ID',
  `creator` varchar(64) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci NULL DEFAULT '' COMMENT '创建者',
  `creator_name` varchar(100) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci NULL DEFAULT '' COMMENT '创建者名称',
  `create_time` datetime NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '创建时间',
  `updater` varchar(64) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci NULL DEFAULT '' COMMENT '更新者',
  `updater_name` varchar(100) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci NULL DEFAULT '' COMMENT '更新者名称',
  `update_time` datetime NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP COMMENT '更新时间',
  `deleted` bit(1) NOT NULL DEFAULT b'0' COMMENT '是否删除',
  `tenant_id` bigint NOT NULL DEFAULT 0 COMMENT '租户编号',
  `process_id` bigint NOT NULL COMMENT '流程定义ID',
  `parent_instance_id` bigint NULL DEFAULT NULL COMMENT '父流程实例ID',
  `priority` smallint NULL DEFAULT NULL COMMENT '优先级',
  `instance_no` varchar(50) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci NULL DEFAULT NULL COMMENT '流程实例编号',
  `business_key` varchar(100) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci NULL DEFAULT NULL COMMENT '业务KEY',
  `variable` longtext CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci NULL COMMENT '变量json',
  `current_node_name` varchar(100) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci NOT NULL COMMENT '当前所在节点名称',
  `current_node_key` varchar(100) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci NOT NULL COMMENT '当前所在节点key',
  `expire_time` datetime NULL DEFAULT NULL COMMENT '期望完成时间',
  `last_update_by` varchar(50) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci NULL DEFAULT NULL COMMENT '上次更新人',
  `last_update_time` datetime NULL DEFAULT NULL COMMENT '上次更新时间',
  PRIMARY KEY (`id`) USING BTREE,
  INDEX `idx_instance_process_id`(`process_id` ASC) USING BTREE,
  INDEX `idx_inst_business_key`(`business_key` ASC) USING BTREE,
  INDEX `idx_inst_instance_no`(`instance_no` ASC) USING BTREE,
  INDEX `idx_inst_tenant`(`tenant_id` ASC) USING BTREE,
  INDEX `idx_inst_tenant_business`(`tenant_id` ASC, `business_key` ASC) USING BTREE
) ENGINE = InnoDB CHARACTER SET = utf8mb4 COLLATE = utf8mb4_general_ci COMMENT = '流程实例表' ROW_FORMAT = DYNAMIC;


DROP TABLE IF EXISTS `sy_bpm_process`;
CREATE TABLE `sy_bpm_process`  (
  `id` bigint NOT NULL COMMENT '主键ID',
  `creator` varchar(64) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci NULL DEFAULT '' COMMENT '创建者',
  `creator_name` varchar(100) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci NULL DEFAULT '' COMMENT '创建者名称',
  `create_time` datetime NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '创建时间',
  `updater` varchar(64) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci NULL DEFAULT '' COMMENT '更新者',
  `updater_name` varchar(100) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci NULL DEFAULT '' COMMENT '更新者名称',
  `update_time` datetime NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP COMMENT '更新时间',
  `deleted` bit(1) NOT NULL DEFAULT b'0' COMMENT '是否删除',
  `tenant_id` bigint NOT NULL DEFAULT 0 COMMENT '租户编号',
  `process_key` varchar(100) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci NOT NULL COMMENT '流程定义 key 唯一标识',
  `process_name` varchar(100) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci NOT NULL COMMENT '流程定义名称',
  `process_icon` varchar(255) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci NULL DEFAULT NULL COMMENT '流程图标地址',
  `process_type` varchar(100) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci NULL DEFAULT NULL COMMENT '流程类型',
  `process_version` int NOT NULL DEFAULT 1 COMMENT '流程版本，默认 1',
  `instance_url` varchar(200) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci NULL DEFAULT NULL COMMENT '实例地址',
  `remark` varchar(255) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci NULL DEFAULT NULL COMMENT '备注说明',
  `use_scope` smallint NOT NULL DEFAULT 0 COMMENT '使用范围 0，全员 1，指定人员（业务关联） 2，均不可提交',
  `process_state` smallint NOT NULL DEFAULT 0 COMMENT '流程状态 0，不可用 1，可用',
  `model_content` longtext CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci NULL COMMENT '流程模型定义JSON内容',
  `sort` smallint NULL DEFAULT NULL COMMENT '排序',
  PRIMARY KEY (`id`) USING BTREE,
  INDEX `idx_process_name`(`process_name` ASC) USING BTREE,
  INDEX `idx_proc_key_version_tenant`(`process_key` ASC, `process_version` ASC, `tenant_id` ASC) USING BTREE,
  INDEX `idx_proc_tenant_state`(`tenant_id` ASC, `process_state` ASC) USING BTREE
) ENGINE = InnoDB CHARACTER SET = utf8mb4 COLLATE = utf8mb4_general_ci COMMENT = '流程定义表' ROW_FORMAT = DYNAMIC;


DROP TABLE IF EXISTS `sy_bpm_process_actor`;
CREATE TABLE `sy_bpm_process_actor`  (
  `id` bigint NOT NULL COMMENT '主键ID',
  `creator` varchar(64) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci NULL DEFAULT '' COMMENT '创建者',
  `creator_name` varchar(100) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci NULL DEFAULT '' COMMENT '创建者名称',
  `create_time` datetime NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '创建时间',
  `updater` varchar(64) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci NULL DEFAULT '' COMMENT '更新者',
  `updater_name` varchar(100) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci NULL DEFAULT '' COMMENT '更新者名称',
  `update_time` datetime NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP COMMENT '更新时间',
  `deleted` bit(1) NOT NULL DEFAULT b'0' COMMENT '是否删除',
  `tenant_id` bigint NOT NULL DEFAULT 0 COMMENT '租户编号',
  `process_id` bigint NOT NULL COMMENT '流程定义ID',
  `actor_id` bigint NOT NULL COMMENT '参与者ID',
  `actor_name` varchar(255) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci NOT NULL COMMENT '参与者',
  `actor_type` smallint NOT NULL COMMENT '参与者类型 0，角色 1，部门',
  PRIMARY KEY (`id`) USING BTREE,
  INDEX `idx_procactor_process_id`(`process_id` ASC) USING BTREE
) ENGINE = InnoDB CHARACTER SET = utf8mb4 COLLATE = utf8mb4_general_ci COMMENT = '流程定义参与者' ROW_FORMAT = DYNAMIC;


DROP TABLE IF EXISTS `sy_bpm_process_approval`;
CREATE TABLE `sy_bpm_process_approval`  (
  `id` bigint NOT NULL COMMENT '主键ID',
  `creator` varchar(64) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci NULL DEFAULT '' COMMENT '创建者',
  `creator_name` varchar(100) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci NULL DEFAULT '' COMMENT '创建者名称',
  `create_time` datetime NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '创建时间',
  `updater` varchar(64) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci NULL DEFAULT '' COMMENT '更新者',
  `updater_name` varchar(100) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci NULL DEFAULT '' COMMENT '更新者名称',
  `update_time` datetime NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP COMMENT '更新时间',
  `deleted` bit(1) NOT NULL DEFAULT b'0' COMMENT '是否删除',
  `tenant_id` bigint NOT NULL DEFAULT 0 COMMENT '租户编号',
  `instance_id` bigint NOT NULL COMMENT '流程实例ID',
  `task_id` bigint NULL DEFAULT NULL COMMENT '流程任务ID',
  `task_name` varchar(100) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci NULL DEFAULT NULL COMMENT '任务名称',
  `task_key` varchar(100) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci NULL DEFAULT NULL COMMENT '任务 key 唯一标识',
  `type` smallint NOT NULL COMMENT '审批类型 0，评论 1，提交 2，抄送 3，办理 4，驳回 5，认领 6，转办 7，委派 8，跳转 9，拿回 10，唤醒 11，前加签 12，并加签 13，后加签 14，减签 15，撤销 16，终止 17，超时',
  `content` longtext CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci NULL COMMENT '操作 json 内容',
  `attachments` longtext CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci NULL COMMENT '附件 json 内容',
  PRIMARY KEY (`id`) USING BTREE,
  INDEX `idx_apprv_instance_id`(`instance_id` ASC) USING BTREE,
  INDEX `idx_apprv_task_id`(`task_id` ASC) USING BTREE,
  INDEX `idx_apprv_inst_time`(`instance_id` ASC, `create_time` ASC) USING BTREE
) ENGINE = InnoDB CHARACTER SET = utf8mb4 COLLATE = utf8mb4_general_ci COMMENT = '流程审批记录' ROW_FORMAT = DYNAMIC;


DROP TABLE IF EXISTS `sy_bpm_process_category`;
CREATE TABLE `sy_bpm_process_category`  (
  `id` bigint NOT NULL COMMENT '主键ID',
  `creator` varchar(64) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci NULL DEFAULT '' COMMENT '创建者',
  `creator_name` varchar(100) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci NULL DEFAULT '' COMMENT '创建者名称',
  `create_time` datetime NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '创建时间',
  `updater` varchar(64) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci NULL DEFAULT '' COMMENT '更新者',
  `updater_name` varchar(100) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci NULL DEFAULT '' COMMENT '更新者名称',
  `update_time` datetime NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP COMMENT '更新时间',
  `deleted` bit(1) NOT NULL DEFAULT b'0' COMMENT '是否删除',
  `tenant_id` bigint NOT NULL DEFAULT 0 COMMENT '租户编号',
  `name` varchar(50) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci NOT NULL COMMENT '名称',
  `remark` varchar(255) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci NULL DEFAULT NULL COMMENT '备注',
  `sort` smallint NOT NULL DEFAULT 0 COMMENT '排序',
  `parent_id` bigint NULL DEFAULT NULL COMMENT '父级分类id',
  PRIMARY KEY (`id`) USING BTREE,
  INDEX `idx_proccat_tenant`(`tenant_id` ASC) USING BTREE
) ENGINE = InnoDB CHARACTER SET = utf8mb4 COLLATE = utf8mb4_general_ci COMMENT = '流程分类' ROW_FORMAT = DYNAMIC;


DROP TABLE IF EXISTS `sy_bpm_process_configure`;
CREATE TABLE `sy_bpm_process_configure`  (
  `id` bigint NOT NULL COMMENT '主键ID',
  `creator` varchar(64) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci NULL DEFAULT '' COMMENT '创建者',
  `creator_name` varchar(100) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci NULL DEFAULT '' COMMENT '创建者名称',
  `create_time` datetime NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '创建时间',
  `updater` varchar(64) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci NULL DEFAULT '' COMMENT '更新者',
  `updater_name` varchar(100) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci NULL DEFAULT '' COMMENT '更新者名称',
  `update_time` datetime NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP COMMENT '更新时间',
  `deleted` bit(1) NOT NULL DEFAULT b'0' COMMENT '是否删除',
  `tenant_id` bigint NOT NULL DEFAULT 0 COMMENT '租户编号',
  `process_id` bigint NOT NULL COMMENT '流程定义ID',
  `category_id` bigint NOT NULL COMMENT '流程分类ID',
  `process_setting` longtext CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci NOT NULL COMMENT '流程设置',
  `process_form` longtext CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci NOT NULL COMMENT '流程表单',
  PRIMARY KEY (`id`) USING BTREE,
  INDEX `idx_procconf_process_id`(`process_id` ASC) USING BTREE
) ENGINE = InnoDB CHARACTER SET = utf8mb4 COLLATE = utf8mb4_general_ci COMMENT = '流程定义配置' ROW_FORMAT = DYNAMIC;


DROP TABLE IF EXISTS `sy_bpm_process_form`;
CREATE TABLE `sy_bpm_process_form`  (
  `id` bigint NOT NULL COMMENT '主键ID',
  `creator` varchar(64) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci NULL DEFAULT '' COMMENT '创建者',
  `creator_name` varchar(100) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci NULL DEFAULT '' COMMENT '创建者名称',
  `create_time` datetime NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '创建时间',
  `updater` varchar(64) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci NULL DEFAULT '' COMMENT '更新者',
  `updater_name` varchar(100) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci NULL DEFAULT '' COMMENT '更新者名称',
  `update_time` datetime NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP COMMENT '更新时间',
  `deleted` bit(1) NOT NULL DEFAULT b'0' COMMENT '是否删除',
  `tenant_id` bigint NOT NULL DEFAULT 0 COMMENT '租户编号',
  `instance_id` bigint NOT NULL COMMENT '流程实例ID',
  `content` longtext CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci NOT NULL COMMENT '表单内容',
  PRIMARY KEY (`id`) USING BTREE,
  INDEX `idx_procform_instance_id`(`instance_id` ASC) USING BTREE
) ENGINE = InnoDB CHARACTER SET = utf8mb4 COLLATE = utf8mb4_general_ci COMMENT = '流程定义表单' ROW_FORMAT = DYNAMIC;


DROP TABLE IF EXISTS `sy_bpm_process_permission`;
CREATE TABLE `sy_bpm_process_permission`  (
  `id` bigint NOT NULL COMMENT '主键ID',
  `creator` varchar(64) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci NULL DEFAULT '' COMMENT '创建者',
  `creator_name` varchar(100) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci NULL DEFAULT '' COMMENT '创建者名称',
  `create_time` datetime NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '创建时间',
  `updater` varchar(64) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci NULL DEFAULT '' COMMENT '更新者',
  `updater_name` varchar(100) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci NULL DEFAULT '' COMMENT '更新者名称',
  `update_time` datetime NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP COMMENT '更新时间',
  `deleted` bit(1) NOT NULL DEFAULT b'0' COMMENT '是否删除',
  `tenant_id` bigint NOT NULL DEFAULT 0 COMMENT '租户编号',
  `process_id` bigint NOT NULL COMMENT '流程定义ID',
  `user_id` varchar(200) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci NOT NULL COMMENT '用户ID',
  `user_name` varchar(50) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci NULL DEFAULT NULL COMMENT '用户名',
  `operate_approval` smallint NOT NULL DEFAULT 0 COMMENT '允许编辑/停用/删除审批 0，否 1，是',
  `operate_owner` smallint NOT NULL DEFAULT 0 COMMENT '允许添加/移除审批负责人 0，否 1，是',
  `operate_data` smallint NOT NULL DEFAULT 0 COMMENT '允许审批数据查询与操作 0，否 1，是',
  PRIMARY KEY (`id`) USING BTREE,
  INDEX `idx_perm_process_id`(`process_id` ASC) USING BTREE,
  INDEX `idx_perm_user_id`(`user_id` ASC) USING BTREE,
  INDEX `idx_perm_proc_user`(`process_id` ASC, `user_id` ASC) USING BTREE
) ENGINE = InnoDB CHARACTER SET = utf8mb4 COLLATE = utf8mb4_general_ci COMMENT = '流程定义权限' ROW_FORMAT = DYNAMIC;


DROP TABLE IF EXISTS `sy_bpm_task`;
CREATE TABLE `sy_bpm_task`  (
  `id` bigint NOT NULL COMMENT '主键ID',
  `creator` varchar(64) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci NULL DEFAULT '' COMMENT '创建者',
  `creator_name` varchar(100) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci NULL DEFAULT '' COMMENT '创建者名称',
  `create_time` datetime NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '创建时间',
  `updater` varchar(64) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci NULL DEFAULT '' COMMENT '更新者',
  `updater_name` varchar(100) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci NULL DEFAULT '' COMMENT '更新者名称',
  `update_time` datetime NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP COMMENT '更新时间',
  `deleted` bit(1) NOT NULL DEFAULT b'0' COMMENT '是否删除',
  `tenant_id` bigint NOT NULL DEFAULT 0 COMMENT '租户编号',
  `instance_id` bigint NOT NULL COMMENT '流程实例ID',
  `parent_task_id` bigint NULL DEFAULT NULL COMMENT '父任务ID',
  `task_name` varchar(100) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci NOT NULL COMMENT '任务名称',
  `task_key` varchar(100) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci NOT NULL COMMENT '任务 key 唯一标识',
  `task_type` tinyint(1) NOT NULL COMMENT '任务类型 -1，结束节点 0，主办 1，审批 2，抄送 3，条件审批 4，条件分支 5，调用外部流程任务 6，定时器任务 7，触发器任务 8，并行分支 9，包容分支 10，转办 11，委派 12，委派归还 13，代理人任务 14，代理人归还 15，代理人协办 16，被代理人自己完成 17，拿回任务 18，待撤回历史任务 19，拒绝任务 20，跳转任务 21，驳回跳转 22，路由跳转 23，路由分支 24，驳回重新审批跳转 25，暂存待审 30，自动通过 31，自动拒绝',
  `perform_type` tinyint(1) NULL DEFAULT NULL COMMENT '参与类型 0，发起 1，按顺序依次审批 2，会签 3，或签 4，票签 6，定时器 7，触发器 9，抄送',
  `action_url` varchar(200) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci NULL DEFAULT NULL COMMENT '任务处理的url',
  `variable` longtext CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci NULL COMMENT '变量json',
  `assignor_id` varchar(100) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci NULL DEFAULT NULL COMMENT '委托人ID',
  `assignor` varchar(255) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci NULL DEFAULT NULL COMMENT '委托人',
  `expire_time` datetime NULL DEFAULT NULL COMMENT '任务期望完成时间',
  `remind_time` datetime NULL DEFAULT NULL COMMENT '提醒时间',
  `remind_repeat` smallint NOT NULL DEFAULT 0 COMMENT '提醒次数',
  `viewed` smallint NOT NULL DEFAULT 0 COMMENT '已阅 0，否 1，是',
  PRIMARY KEY (`id`) USING BTREE,
  INDEX `idx_task_instance_id`(`instance_id` ASC) USING BTREE,
  INDEX `idx_task_task_key`(`task_key` ASC) USING BTREE,
  INDEX `idx_task_assignor_id`(`assignor_id` ASC) USING BTREE,
  INDEX `idx_task_expire_time`(`expire_time` ASC) USING BTREE
) ENGINE = InnoDB CHARACTER SET = utf8mb4 COLLATE = utf8mb4_general_ci COMMENT = '任务表' ROW_FORMAT = DYNAMIC;


DROP TABLE IF EXISTS `sy_bpm_task_actor`;
CREATE TABLE `sy_bpm_task_actor`  (
  `id` bigint NOT NULL COMMENT '主键ID',
  `creator` varchar(64) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci NULL DEFAULT '' COMMENT '创建者',
  `creator_name` varchar(100) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci NULL DEFAULT '' COMMENT '创建者名称',
  `create_time` datetime NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '创建时间',
  `updater` varchar(64) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci NULL DEFAULT '' COMMENT '更新者',
  `updater_name` varchar(100) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci NULL DEFAULT '' COMMENT '更新者名称',
  `update_time` datetime NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP COMMENT '更新时间',
  `deleted` bit(1) NOT NULL DEFAULT b'0' COMMENT '是否删除',
  `tenant_id` bigint NOT NULL DEFAULT 0 COMMENT '租户编号',
  `instance_id` bigint NOT NULL COMMENT '流程实例ID',
  `task_id` bigint NOT NULL COMMENT '任务ID',
  `actor_id` varchar(100) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci NOT NULL COMMENT '参与者ID',
  `actor_name` varchar(100) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci NOT NULL COMMENT '参与者名称',
  `actor_type` int NOT NULL COMMENT '参与者类型 0，用户 1，角色 2，部门',
  `weight` int NULL DEFAULT NULL COMMENT '权重，票签任务时，该值为不同处理人员的分量比例，代理任务时，该值为 1 时为代理人，或签任务时，该值为 1 时为或签处理人',
  `agent_id` varchar(100) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci NULL DEFAULT NULL COMMENT '代理人ID',
  `agent_type` int NULL DEFAULT NULL COMMENT '代理人类型 0，代理 1，被代理 2，认领角色 3，认领部门',
  `extend` longtext CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci NULL COMMENT '扩展json',
  `viewed` smallint NOT NULL DEFAULT 0 COMMENT '已阅 0，否 1，是',
  PRIMARY KEY (`id`) USING BTREE,
  INDEX `idx_task_actor_task_id`(`task_id` ASC) USING BTREE,
  INDEX `idx_taskactor_instance_id`(`instance_id` ASC) USING BTREE,
  INDEX `idx_taskactor_actor_id`(`actor_id` ASC) USING BTREE,
  INDEX `idx_taskactor_actor_viewed`(`actor_id` ASC, `viewed` ASC) USING BTREE
) ENGINE = InnoDB CHARACTER SET = utf8mb4 COLLATE = utf8mb4_general_ci COMMENT = '任务参与者表' ROW_FORMAT = DYNAMIC;


DROP TABLE IF EXISTS `sy_bpm_transfer_configure`;
CREATE TABLE `sy_bpm_transfer_configure`  (
  `id` bigint NOT NULL COMMENT '主键 ID',
  `creator` varchar(64) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci NULL DEFAULT '' COMMENT '创建者',
  `creator_name` varchar(100) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci NULL DEFAULT '' COMMENT '创建者名称',
  `create_time` datetime NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '创建时间',
  `updater` varchar(64) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci NULL DEFAULT '' COMMENT '更新者',
  `updater_name` varchar(100) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci NULL DEFAULT '' COMMENT '更新者名称',
  `update_time` datetime NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP COMMENT '更新时间',
  `deleted` bit(1) NOT NULL DEFAULT b'0' COMMENT '是否删除',
  `tenant_id` bigint NOT NULL DEFAULT 0 COMMENT '租户编号',
  `user_id` varchar(200) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci NOT NULL COMMENT '用户ID',
  `begin_time` datetime NOT NULL COMMENT '转办开始时间',
  `end_time` datetime NOT NULL COMMENT '转办结束时间',
  `transfer_id` varchar(200) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci NOT NULL COMMENT '转办人ID',
  `enable` int NULL DEFAULT 1 COMMENT '是否启用（1=启用 0=禁用）',
  `process_scope` varchar(1024) DEFAULT NULL COMMENT '生效流程范围(processKey列表JSON,为空表示全部流程)',
  `transfer_existing` tinyint(1) NOT NULL DEFAULT 0 COMMENT '是否同步转交当前名下在途待办(1=是 0=否)',
  PRIMARY KEY (`id`) USING BTREE,
  INDEX `idx_transf_user_id`(`user_id` ASC) USING BTREE,
  INDEX `idx_transf_user_time`(`user_id` ASC, `begin_time` ASC, `end_time` ASC) USING BTREE
) ENGINE = InnoDB CHARACTER SET = utf8mb4 COLLATE = utf8mb4_0900_ai_ci COMMENT = '流程转办配置' ROW_FORMAT = DYNAMIC;

CREATE TABLE IF NOT EXISTS `sy_bpm_audit_log` (
  `id` bigint NOT NULL COMMENT '主键',
  `tenant_id` bigint NOT NULL DEFAULT 0 COMMENT '租户编号',
  `instance_id` bigint DEFAULT NULL COMMENT '流程实例ID',
  `task_id` bigint DEFAULT NULL COMMENT '关联任务ID',
  `action_type` varchar(64) NOT NULL COMMENT '干预动作类型',
  `operator_id` varchar(64) DEFAULT NULL COMMENT '操作人ID',
  `operator_name` varchar(128) DEFAULT NULL COMMENT '操作人名称',
  `reason` varchar(500) DEFAULT NULL COMMENT '操作原因',
  `before_json` longtext CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci NULL COMMENT '变更前数据快照JSON',
  `after_json` longtext CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci NULL COMMENT '变更后数据快照JSON',
  `hook_type` varchar(32) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci NULL DEFAULT 'OPERATION' COMMENT '触发来源: OPERATION/TIMEOUT_AUTO/HOOK/ALERT',
  `trace_id` varchar(128) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci NULL DEFAULT NULL COMMENT '链路追踪ID',
  `creator` varchar(64) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci NULL DEFAULT '' COMMENT '创建者',
  `creator_name` varchar(64) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci NULL DEFAULT NULL COMMENT '创建人名称',
  `create_time` datetime NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '创建时间',
  `updater` varchar(64) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci NULL DEFAULT '' COMMENT '更新者',
  `updater_name` varchar(64) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci NULL DEFAULT NULL COMMENT '更新人名称',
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




SET FOREIGN_KEY_CHECKS = 1;


-- ----------------------------
-- 工作流中心（BPM）租户端菜单初始化（tenant_menu & tenant_package）
-- ----------------------------

UPDATE `tenant_package`
SET `menu_ids` = JSON_MERGE_PRESERVE(`menu_ids`, '[506910000000001,506910000000002,506910000000003,506910000000004,506910000000012,506910000000010,506910000000011]')
WHERE NOT JSON_CONTAINS(`menu_ids`, '506910000000001');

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

-- ============ 5. 流程分组管理员（按分组授权流程维护权限） ============
ALTER TABLE `sy_bpm_process_category`
  ADD COLUMN `admin_ids` varchar(512) DEFAULT NULL COMMENT '分组管理员用户ID列表(逗号分隔,为空表示不限制)';


-- Synced missing BPM tables from shengyu-saas.sql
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

-- ============================================================================
-- 地区表（platform_area，原 upgrade-platform-area-db.sql，已并入本脚本）
-- ============================================================================
-- ============================================================================
-- 地区数据 DB 化：platform_area（全局表，platform 前缀已在租户忽略列表）
-- 数据源：shengyu-core area.csv（世界国家 + 中国行政区划，id=行政区划编码）
-- id 空间与静态数据一致：IP 定位等 AreaUtils 引用不受影响
-- 90000000+ 号段预留给平台端维护新增的节点
-- ============================================================================
SET NAMES utf8mb4;
SET FOREIGN_KEY_CHECKS = 0;

DROP TABLE IF EXISTS `platform_area`;
CREATE TABLE `platform_area` (
  `id` bigint NOT NULL COMMENT '地区编号（行政区划编码；维护新增节点使用 90000000+ 号段）',
  `parent_id` bigint NOT NULL DEFAULT 0 COMMENT '父地区编号',
  `name` varchar(64) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci NOT NULL COMMENT '地区名称',
  `type` tinyint NOT NULL COMMENT '地区类型：1 国家 2 省份 3 城市 4 地区（区县） 5 街道',
  `creator` varchar(64) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci NULL DEFAULT '' COMMENT '创建者',
  `updater` varchar(64) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci NULL DEFAULT '' COMMENT '更新者',
  `create_time` datetime NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '创建时间',
  `update_time` datetime NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP COMMENT '更新时间',
  `deleted` bit(1) NOT NULL DEFAULT b'0' COMMENT '是否删除',
  PRIMARY KEY (`id`) USING BTREE,
  KEY `idx_parent_id` (`parent_id`) USING BTREE
) ENGINE = InnoDB CHARACTER SET = utf8mb4 COLLATE = utf8mb4_general_ci COMMENT = '地区表（平台统一维护）';

SET FOREIGN_KEY_CHECKS = 1;

-- ============================================================================
-- 菜单按钮：平台端地区管理维护权限（父菜单 506920000000001 地区管理）
-- ============================================================================
UPDATE `platform_menu` SET `component` = 'system/area/index', `component_name` = 'SystemArea', `path` = 'area', `permission` = '' WHERE `id` = 506920000000001;

-- 种子数据（来源 area.csv）

INSERT INTO `platform_area` (`id`, `parent_id`, `name`, `type`, `creator`, `updater`, `create_time`, `update_time`) VALUES
  (1, 0, '中国', 1, '1', '1', NOW(), NOW()),
  (2, 0, '蒙古', 1, '1', '1', NOW(), NOW()),
  (3, 0, '朝鲜', 1, '1', '1', NOW(), NOW()),
  (4, 0, '韩国', 1, '1', '1', NOW(), NOW()),
  (5, 0, '日本', 1, '1', '1', NOW(), NOW()),
  (6, 0, '菲律宾', 1, '1', '1', NOW(), NOW()),
  (7, 0, '越南', 1, '1', '1', NOW(), NOW()),
  (8, 0, '老挝', 1, '1', '1', NOW(), NOW()),
  (9, 0, '柬埔寨', 1, '1', '1', NOW(), NOW()),
  (10, 0, '缅甸', 1, '1', '1', NOW(), NOW()),
  (11, 0, '泰国', 1, '1', '1', NOW(), NOW()),
  (12, 0, '马来西亚', 1, '1', '1', NOW(), NOW()),
  (13, 0, '文莱', 1, '1', '1', NOW(), NOW()),
  (14, 0, '新加坡', 1, '1', '1', NOW(), NOW()),
  (15, 0, '印度尼西亚', 1, '1', '1', NOW(), NOW()),
  (16, 0, '东帝汶', 1, '1', '1', NOW(), NOW()),
  (17, 0, '尼泊尔', 1, '1', '1', NOW(), NOW()),
  (18, 0, '不丹', 1, '1', '1', NOW(), NOW()),
  (19, 0, '孟加拉国', 1, '1', '1', NOW(), NOW()),
  (20, 0, '印度', 1, '1', '1', NOW(), NOW()),
  (21, 0, '巴基斯坦', 1, '1', '1', NOW(), NOW()),
  (22, 0, '斯里兰卡', 1, '1', '1', NOW(), NOW()),
  (23, 0, '马尔代夫', 1, '1', '1', NOW(), NOW()),
  (24, 0, '哈萨克斯坦', 1, '1', '1', NOW(), NOW()),
  (25, 0, '吉尔吉斯斯坦', 1, '1', '1', NOW(), NOW()),
  (26, 0, '塔吉克斯坦', 1, '1', '1', NOW(), NOW()),
  (27, 0, '乌兹别克斯坦', 1, '1', '1', NOW(), NOW()),
  (28, 0, '土库曼斯坦', 1, '1', '1', NOW(), NOW()),
  (29, 0, '阿富汗', 1, '1', '1', NOW(), NOW()),
  (30, 0, '伊拉克', 1, '1', '1', NOW(), NOW()),
  (31, 0, '伊朗', 1, '1', '1', NOW(), NOW()),
  (32, 0, '叙利亚', 1, '1', '1', NOW(), NOW()),
  (33, 0, '约旦', 1, '1', '1', NOW(), NOW()),
  (34, 0, '黎巴嫩', 1, '1', '1', NOW(), NOW()),
  (35, 0, '以色列', 1, '1', '1', NOW(), NOW()),
  (36, 0, '巴勒斯坦', 1, '1', '1', NOW(), NOW()),
  (37, 0, '沙特阿拉伯', 1, '1', '1', NOW(), NOW()),
  (38, 0, '巴林', 1, '1', '1', NOW(), NOW()),
  (39, 0, '卡塔尔', 1, '1', '1', NOW(), NOW()),
  (40, 0, '科威特', 1, '1', '1', NOW(), NOW()),
  (41, 0, '阿拉伯联合酋长国', 1, '1', '1', NOW(), NOW()),
  (42, 0, '阿曼', 1, '1', '1', NOW(), NOW()),
  (43, 0, '也门', 1, '1', '1', NOW(), NOW()),
  (44, 0, '格鲁吉亚', 1, '1', '1', NOW(), NOW()),
  (45, 0, '亚美尼亚', 1, '1', '1', NOW(), NOW()),
  (46, 0, '阿塞拜疆', 1, '1', '1', NOW(), NOW()),
  (47, 0, '土耳其', 1, '1', '1', NOW(), NOW()),
  (48, 0, '塞浦路斯', 1, '1', '1', NOW(), NOW()),
  (49, 0, '芬兰', 1, '1', '1', NOW(), NOW()),
  (50, 0, '瑞典', 1, '1', '1', NOW(), NOW()),
  (51, 0, '挪威', 1, '1', '1', NOW(), NOW()),
  (52, 0, '冰岛', 1, '1', '1', NOW(), NOW()),
  (53, 0, '丹麦', 1, '1', '1', NOW(), NOW()),
  (54, 0, '爱沙尼亚', 1, '1', '1', NOW(), NOW()),
  (55, 0, '拉脱维亚', 1, '1', '1', NOW(), NOW()),
  (56, 0, '立陶宛', 1, '1', '1', NOW(), NOW()),
  (57, 0, '白俄罗斯', 1, '1', '1', NOW(), NOW()),
  (58, 0, '俄罗斯', 1, '1', '1', NOW(), NOW()),
  (59, 0, '乌克兰', 1, '1', '1', NOW(), NOW()),
  (60, 0, '摩尔多瓦', 1, '1', '1', NOW(), NOW()),
  (61, 0, '波兰', 1, '1', '1', NOW(), NOW()),
  (62, 0, '捷克', 1, '1', '1', NOW(), NOW()),
  (63, 0, '斯洛伐克', 1, '1', '1', NOW(), NOW()),
  (64, 0, '匈牙利', 1, '1', '1', NOW(), NOW()),
  (65, 0, '德国', 1, '1', '1', NOW(), NOW()),
  (66, 0, '奥地利', 1, '1', '1', NOW(), NOW()),
  (67, 0, '瑞士', 1, '1', '1', NOW(), NOW()),
  (68, 0, '列支敦士登', 1, '1', '1', NOW(), NOW()),
  (69, 0, '英国', 1, '1', '1', NOW(), NOW()),
  (70, 0, '爱尔兰', 1, '1', '1', NOW(), NOW()),
  (71, 0, '荷兰', 1, '1', '1', NOW(), NOW()),
  (72, 0, '比利时', 1, '1', '1', NOW(), NOW()),
  (73, 0, '卢森堡', 1, '1', '1', NOW(), NOW()),
  (74, 0, '法国', 1, '1', '1', NOW(), NOW()),
  (75, 0, '摩纳哥', 1, '1', '1', NOW(), NOW()),
  (76, 0, '罗马尼亚', 1, '1', '1', NOW(), NOW()),
  (77, 0, '保加利亚', 1, '1', '1', NOW(), NOW()),
  (78, 0, '塞尔维亚', 1, '1', '1', NOW(), NOW()),
  (79, 0, '马其顿', 1, '1', '1', NOW(), NOW()),
  (80, 0, '阿尔巴尼亚', 1, '1', '1', NOW(), NOW()),
  (81, 0, '希腊', 1, '1', '1', NOW(), NOW()),
  (82, 0, '斯洛文尼亚', 1, '1', '1', NOW(), NOW()),
  (83, 0, '克罗地亚', 1, '1', '1', NOW(), NOW()),
  (84, 0, '波斯尼亚和墨塞哥维那', 1, '1', '1', NOW(), NOW()),
  (85, 0, '意大利', 1, '1', '1', NOW(), NOW()),
  (86, 0, '梵蒂冈', 1, '1', '1', NOW(), NOW()),
  (87, 0, '圣马力诺', 1, '1', '1', NOW(), NOW()),
  (88, 0, '马耳他', 1, '1', '1', NOW(), NOW()),
  (89, 0, '西班牙', 1, '1', '1', NOW(), NOW()),
  (90, 0, '葡萄牙', 1, '1', '1', NOW(), NOW()),
  (91, 0, '安道尔共和国', 1, '1', '1', NOW(), NOW()),
  (92, 0, '埃及', 1, '1', '1', NOW(), NOW()),
  (93, 0, '利比亚', 1, '1', '1', NOW(), NOW()),
  (94, 0, '苏丹', 1, '1', '1', NOW(), NOW()),
  (95, 0, '突尼斯', 1, '1', '1', NOW(), NOW()),
  (96, 0, '阿尔及利亚', 1, '1', '1', NOW(), NOW()),
  (97, 0, '摩洛哥', 1, '1', '1', NOW(), NOW()),
  (98, 0, '亚速尔群岛', 1, '1', '1', NOW(), NOW()),
  (99, 0, '马德拉群岛', 1, '1', '1', NOW(), NOW()),
  (100, 0, '埃塞俄比亚', 1, '1', '1', NOW(), NOW()),
  (101, 0, '厄立特里亚', 1, '1', '1', NOW(), NOW()),
  (102, 0, '索马里', 1, '1', '1', NOW(), NOW()),
  (103, 0, '吉布提', 1, '1', '1', NOW(), NOW()),
  (104, 0, '肯尼亚', 1, '1', '1', NOW(), NOW()),
  (105, 0, '坦桑尼亚', 1, '1', '1', NOW(), NOW()),
  (106, 0, '乌干达', 1, '1', '1', NOW(), NOW()),
  (107, 0, '卢旺达', 1, '1', '1', NOW(), NOW()),
  (108, 0, '布隆迪', 1, '1', '1', NOW(), NOW()),
  (109, 0, '塞舌尔', 1, '1', '1', NOW(), NOW()),
  (110, 0, '圣多美及普林西比', 1, '1', '1', NOW(), NOW()),
  (111, 0, '塞内加尔', 1, '1', '1', NOW(), NOW()),
  (112, 0, '冈比亚', 1, '1', '1', NOW(), NOW()),
  (113, 0, '马里', 1, '1', '1', NOW(), NOW()),
  (114, 0, '布基纳法索', 1, '1', '1', NOW(), NOW()),
  (115, 0, '几内亚', 1, '1', '1', NOW(), NOW()),
  (116, 0, '几内亚比绍', 1, '1', '1', NOW(), NOW()),
  (117, 0, '佛得角', 1, '1', '1', NOW(), NOW()),
  (118, 0, '塞拉利昂', 1, '1', '1', NOW(), NOW()),
  (119, 0, '利比里亚', 1, '1', '1', NOW(), NOW()),
  (120, 0, '科特迪瓦', 1, '1', '1', NOW(), NOW()),
  (121, 0, '加纳', 1, '1', '1', NOW(), NOW()),
  (122, 0, '多哥', 1, '1', '1', NOW(), NOW()),
  (123, 0, '贝宁', 1, '1', '1', NOW(), NOW()),
  (124, 0, '尼日尔', 1, '1', '1', NOW(), NOW()),
  (125, 0, '加那利群岛', 1, '1', '1', NOW(), NOW()),
  (126, 0, '赞比亚', 1, '1', '1', NOW(), NOW()),
  (127, 0, '安哥拉', 1, '1', '1', NOW(), NOW()),
  (128, 0, '津巴布韦', 1, '1', '1', NOW(), NOW()),
  (129, 0, '马拉维', 1, '1', '1', NOW(), NOW()),
  (130, 0, '莫桑比克', 1, '1', '1', NOW(), NOW()),
  (131, 0, '博茨瓦纳', 1, '1', '1', NOW(), NOW()),
  (132, 0, '纳米比亚', 1, '1', '1', NOW(), NOW()),
  (133, 0, '南非', 1, '1', '1', NOW(), NOW()),
  (134, 0, '斯威士兰', 1, '1', '1', NOW(), NOW()),
  (135, 0, '莱索托', 1, '1', '1', NOW(), NOW()),
  (136, 0, '马达加斯加', 1, '1', '1', NOW(), NOW()),
  (137, 0, '科摩罗', 1, '1', '1', NOW(), NOW()),
  (138, 0, '毛里求斯', 1, '1', '1', NOW(), NOW()),
  (139, 0, '留尼旺', 1, '1', '1', NOW(), NOW()),
  (140, 0, '圣赫勒拿', 1, '1', '1', NOW(), NOW()),
  (141, 0, '澳大利亚', 1, '1', '1', NOW(), NOW()),
  (142, 0, '新西兰', 1, '1', '1', NOW(), NOW()),
  (143, 0, '巴布亚新几内亚', 1, '1', '1', NOW(), NOW()),
  (144, 0, '所罗门群岛', 1, '1', '1', NOW(), NOW()),
  (145, 0, '瓦努阿图共和国', 1, '1', '1', NOW(), NOW()),
  (146, 0, '密克罗尼西亚', 1, '1', '1', NOW(), NOW()),
  (147, 0, '马绍尔群岛', 1, '1', '1', NOW(), NOW()),
  (148, 0, '帕劳', 1, '1', '1', NOW(), NOW()),
  (149, 0, '瑙鲁', 1, '1', '1', NOW(), NOW()),
  (150, 0, '基里巴斯', 1, '1', '1', NOW(), NOW()),
  (151, 0, '图瓦卢', 1, '1', '1', NOW(), NOW()),
  (152, 0, '萨摩亚', 1, '1', '1', NOW(), NOW()),
  (153, 0, '斐济', 1, '1', '1', NOW(), NOW()),
  (154, 0, '汤加', 1, '1', '1', NOW(), NOW()),
  (155, 0, '库克群岛', 1, '1', '1', NOW(), NOW()),
  (156, 0, '关岛', 1, '1', '1', NOW(), NOW()),
  (157, 0, '新喀里多尼亚', 1, '1', '1', NOW(), NOW()),
  (158, 0, '法属波利尼西亚', 1, '1', '1', NOW(), NOW()),
  (159, 0, '皮特凯恩岛', 1, '1', '1', NOW(), NOW()),
  (160, 0, '瓦利斯与富图纳', 1, '1', '1', NOW(), NOW()),
  (161, 0, '纽埃', 1, '1', '1', NOW(), NOW()),
  (162, 0, '托克劳', 1, '1', '1', NOW(), NOW()),
  (163, 0, '美属萨摩亚', 1, '1', '1', NOW(), NOW()),
  (164, 0, '北马里亚纳', 1, '1', '1', NOW(), NOW()),
  (165, 0, '加拿大', 1, '1', '1', NOW(), NOW()),
  (166, 0, '美国', 1, '1', '1', NOW(), NOW()),
  (167, 0, '墨西哥', 1, '1', '1', NOW(), NOW()),
  (168, 0, '格陵兰', 1, '1', '1', NOW(), NOW()),
  (169, 0, '危地马拉', 1, '1', '1', NOW(), NOW()),
  (170, 0, '伯利兹', 1, '1', '1', NOW(), NOW()),
  (171, 0, '萨尔瓦多', 1, '1', '1', NOW(), NOW()),
  (172, 0, '洪都拉斯', 1, '1', '1', NOW(), NOW()),
  (173, 0, '尼加拉瓜', 1, '1', '1', NOW(), NOW()),
  (174, 0, '哥斯达黎加', 1, '1', '1', NOW(), NOW()),
  (175, 0, '巴拿马', 1, '1', '1', NOW(), NOW()),
  (176, 0, '巴哈马', 1, '1', '1', NOW(), NOW()),
  (177, 0, '古巴', 1, '1', '1', NOW(), NOW()),
  (178, 0, '牙买加', 1, '1', '1', NOW(), NOW()),
  (179, 0, '海地', 1, '1', '1', NOW(), NOW()),
  (180, 0, '多米尼加共和国', 1, '1', '1', NOW(), NOW()),
  (181, 0, '安提瓜和巴布达', 1, '1', '1', NOW(), NOW()),
  (182, 0, '圣基茨和尼维斯', 1, '1', '1', NOW(), NOW()),
  (183, 0, '多米尼克', 1, '1', '1', NOW(), NOW()),
  (184, 0, '圣卢西亚', 1, '1', '1', NOW(), NOW()),
  (185, 0, '圣文森特和格林纳丁斯', 1, '1', '1', NOW(), NOW()),
  (186, 0, '格林纳达', 1, '1', '1', NOW(), NOW()),
  (187, 0, '巴巴多斯', 1, '1', '1', NOW(), NOW()),
  (188, 0, '特立尼达和多巴哥', 1, '1', '1', NOW(), NOW()),
  (189, 0, '波多黎各', 1, '1', '1', NOW(), NOW()),
  (190, 0, '英属维尔京群岛', 1, '1', '1', NOW(), NOW()),
  (191, 0, '美属维尔京群岛', 1, '1', '1', NOW(), NOW()),
  (192, 0, '安圭拉', 1, '1', '1', NOW(), NOW()),
  (193, 0, '蒙特塞拉特岛', 1, '1', '1', NOW(), NOW()),
  (194, 0, '瓜德罗普', 1, '1', '1', NOW(), NOW()),
  (195, 0, '马提尼克', 1, '1', '1', NOW(), NOW()),
  (196, 0, '荷属安的列斯', 1, '1', '1', NOW(), NOW()),
  (197, 0, '阿鲁巴', 1, '1', '1', NOW(), NOW()),
  (198, 0, '特克斯和凯科斯群岛', 1, '1', '1', NOW(), NOW()),
  (199, 0, '开曼群岛', 1, '1', '1', NOW(), NOW()),
  (200, 0, '百慕大', 1, '1', '1', NOW(), NOW()),
  (201, 0, '哥伦比亚', 1, '1', '1', NOW(), NOW()),
  (202, 0, '委内瑞拉', 1, '1', '1', NOW(), NOW()),
  (203, 0, '圭亚那', 1, '1', '1', NOW(), NOW()),
  (204, 0, '法属圭亚那', 1, '1', '1', NOW(), NOW()),
  (205, 0, '苏里南', 1, '1', '1', NOW(), NOW()),
  (206, 0, '厄瓜多尔', 1, '1', '1', NOW(), NOW()),
  (207, 0, '秘鲁', 1, '1', '1', NOW(), NOW()),
  (208, 0, '玻利维亚', 1, '1', '1', NOW(), NOW()),
  (209, 0, '巴西', 1, '1', '1', NOW(), NOW()),
  (210, 0, '智利', 1, '1', '1', NOW(), NOW()),
  (211, 0, '阿根廷', 1, '1', '1', NOW(), NOW()),
  (212, 0, '乌拉圭', 1, '1', '1', NOW(), NOW()),
  (213, 0, '巴拉圭', 1, '1', '1', NOW(), NOW()),
  (214, 0, '波黑', 1, '1', '1', NOW(), NOW()),
  (215, 0, '直布罗陀', 1, '1', '1', NOW(), NOW()),
  (216, 0, '新喀里多尼亚群岛', 1, '1', '1', NOW(), NOW()),
  (217, 0, '瓦利斯和富图纳群岛', 1, '1', '1', NOW(), NOW()),
  (218, 0, '泽西岛', 1, '1', '1', NOW(), NOW()),
  (219, 0, '黑山', 1, '1', '1', NOW(), NOW()),
  (220, 0, '英属马恩岛', 1, '1', '1', NOW(), NOW()),
  (221, 0, '尼日利亚', 1, '1', '1', NOW(), NOW()),
  (222, 0, '喀麦隆', 1, '1', '1', NOW(), NOW()),
  (223, 0, '加蓬', 1, '1', '1', NOW(), NOW()),
  (224, 0, '乍得', 1, '1', '1', NOW(), NOW()),
  (225, 0, '刚果共和国', 1, '1', '1', NOW(), NOW()),
  (226, 0, '中非共和国', 1, '1', '1', NOW(), NOW()),
  (227, 0, '南苏丹', 1, '1', '1', NOW(), NOW()),
  (228, 0, '赤道几内亚', 1, '1', '1', NOW(), NOW()),
  (229, 0, '毛里塔尼亚', 1, '1', '1', NOW(), NOW()),
  (230, 0, '刚果民主共和国', 1, '1', '1', NOW(), NOW()),
  (231, 0, '留尼汪岛', 1, '1', '1', NOW(), NOW()),
  (232, 0, '格陵兰岛', 1, '1', '1', NOW(), NOW()),
  (233, 0, '法罗群岛', 1, '1', '1', NOW(), NOW()),
  (234, 0, '根西岛', 1, '1', '1', NOW(), NOW()),
  (235, 0, '百慕大群岛', 1, '1', '1', NOW(), NOW()),
  (236, 0, '圣皮埃尔和密克隆群岛', 1, '1', '1', NOW(), NOW()),
  (237, 0, '法属圣马丁', 1, '1', '1', NOW(), NOW()),
  (238, 0, '奥兰群岛', 1, '1', '1', NOW(), NOW()),
  (239, 0, '北马里亚纳群岛', 1, '1', '1', NOW(), NOW()),
  (240, 0, '库拉索', 1, '1', '1', NOW(), NOW()),
  (241, 0, '博内尔岛', 1, '1', '1', NOW(), NOW()),
  (242, 0, '圣马丁岛', 1, '1', '1', NOW(), NOW()),
  (243, 0, '圣巴泰勒米岛', 1, '1', '1', NOW(), NOW()),
  (244, 0, '福克兰群岛', 1, '1', '1', NOW(), NOW()),
  (245, 0, '圣多美和普林西比', 1, '1', '1', NOW(), NOW()),
  (246, 0, '英属印度洋领地', 1, '1', '1', NOW(), NOW()),
  (247, 0, '东萨摩亚', 1, '1', '1', NOW(), NOW()),
  (248, 0, '诺福克岛', 1, '1', '1', NOW(), NOW()),
  (110000, 1, '北京', 2, '1', '1', NOW(), NOW()),
  (120000, 1, '天津', 2, '1', '1', NOW(), NOW()),
  (130000, 1, '河北省', 2, '1', '1', NOW(), NOW()),
  (140000, 1, '山西省', 2, '1', '1', NOW(), NOW()),
  (150000, 1, '内蒙古自治区', 2, '1', '1', NOW(), NOW()),
  (210000, 1, '辽宁省', 2, '1', '1', NOW(), NOW()),
  (220000, 1, '吉林省', 2, '1', '1', NOW(), NOW()),
  (230000, 1, '黑龙江省', 2, '1', '1', NOW(), NOW()),
  (310000, 1, '上海', 2, '1', '1', NOW(), NOW()),
  (320000, 1, '江苏省', 2, '1', '1', NOW(), NOW()),
  (330000, 1, '浙江省', 2, '1', '1', NOW(), NOW()),
  (340000, 1, '安徽省', 2, '1', '1', NOW(), NOW()),
  (350000, 1, '福建省', 2, '1', '1', NOW(), NOW()),
  (360000, 1, '江西省', 2, '1', '1', NOW(), NOW()),
  (370000, 1, '山东省', 2, '1', '1', NOW(), NOW()),
  (410000, 1, '河南省', 2, '1', '1', NOW(), NOW()),
  (420000, 1, '湖北省', 2, '1', '1', NOW(), NOW()),
  (430000, 1, '湖南省', 2, '1', '1', NOW(), NOW()),
  (440000, 1, '广东省', 2, '1', '1', NOW(), NOW()),
  (450000, 1, '广西壮族自治区', 2, '1', '1', NOW(), NOW()),
  (460000, 1, '海南省', 2, '1', '1', NOW(), NOW()),
  (500000, 1, '重庆', 2, '1', '1', NOW(), NOW()),
  (510000, 1, '四川省', 2, '1', '1', NOW(), NOW()),
  (520000, 1, '贵州省', 2, '1', '1', NOW(), NOW()),
  (530000, 1, '云南省', 2, '1', '1', NOW(), NOW()),
  (540000, 1, '西藏自治区', 2, '1', '1', NOW(), NOW()),
  (610000, 1, '陕西省', 2, '1', '1', NOW(), NOW()),
  (620000, 1, '甘肃省', 2, '1', '1', NOW(), NOW()),
  (630000, 1, '青海省', 2, '1', '1', NOW(), NOW()),
  (640000, 1, '宁夏回族自治区', 2, '1', '1', NOW(), NOW()),
  (650000, 1, '新疆维吾尔自治区', 2, '1', '1', NOW(), NOW()),
  (110100, 110000, '北京市', 3, '1', '1', NOW(), NOW()),
  (120100, 120000, '天津市', 3, '1', '1', NOW(), NOW()),
  (130100, 130000, '石家庄市', 3, '1', '1', NOW(), NOW()),
  (130200, 130000, '唐山市', 3, '1', '1', NOW(), NOW()),
  (130300, 130000, '秦皇岛市', 3, '1', '1', NOW(), NOW()),
  (130400, 130000, '邯郸市', 3, '1', '1', NOW(), NOW()),
  (130500, 130000, '邢台市', 3, '1', '1', NOW(), NOW()),
  (130600, 130000, '保定市', 3, '1', '1', NOW(), NOW()),
  (130700, 130000, '张家口市', 3, '1', '1', NOW(), NOW()),
  (130800, 130000, '承德市', 3, '1', '1', NOW(), NOW()),
  (130900, 130000, '沧州市', 3, '1', '1', NOW(), NOW()),
  (131000, 130000, '廊坊市', 3, '1', '1', NOW(), NOW()),
  (131100, 130000, '衡水市', 3, '1', '1', NOW(), NOW()),
  (140100, 140000, '太原市', 3, '1', '1', NOW(), NOW()),
  (140200, 140000, '大同市', 3, '1', '1', NOW(), NOW()),
  (140300, 140000, '阳泉市', 3, '1', '1', NOW(), NOW()),
  (140400, 140000, '长治市', 3, '1', '1', NOW(), NOW()),
  (140500, 140000, '晋城市', 3, '1', '1', NOW(), NOW()),
  (140600, 140000, '朔州市', 3, '1', '1', NOW(), NOW()),
  (140700, 140000, '晋中市', 3, '1', '1', NOW(), NOW()),
  (140800, 140000, '运城市', 3, '1', '1', NOW(), NOW()),
  (140900, 140000, '忻州市', 3, '1', '1', NOW(), NOW()),
  (141000, 140000, '临汾市', 3, '1', '1', NOW(), NOW()),
  (141100, 140000, '吕梁市', 3, '1', '1', NOW(), NOW()),
  (150100, 150000, '呼和浩特市', 3, '1', '1', NOW(), NOW()),
  (150200, 150000, '包头市', 3, '1', '1', NOW(), NOW()),
  (150300, 150000, '乌海市', 3, '1', '1', NOW(), NOW()),
  (150400, 150000, '赤峰市', 3, '1', '1', NOW(), NOW()),
  (150500, 150000, '通辽市', 3, '1', '1', NOW(), NOW()),
  (150600, 150000, '鄂尔多斯市', 3, '1', '1', NOW(), NOW()),
  (150700, 150000, '呼伦贝尔市', 3, '1', '1', NOW(), NOW()),
  (150800, 150000, '巴彦淖尔市', 3, '1', '1', NOW(), NOW()),
  (150900, 150000, '乌兰察布市', 3, '1', '1', NOW(), NOW()),
  (152200, 150000, '兴安盟', 3, '1', '1', NOW(), NOW()),
  (152500, 150000, '锡林郭勒盟', 3, '1', '1', NOW(), NOW()),
  (152900, 150000, '阿拉善盟', 3, '1', '1', NOW(), NOW()),
  (210100, 210000, '沈阳市', 3, '1', '1', NOW(), NOW()),
  (210200, 210000, '大连市', 3, '1', '1', NOW(), NOW()),
  (210300, 210000, '鞍山市', 3, '1', '1', NOW(), NOW()),
  (210400, 210000, '抚顺市', 3, '1', '1', NOW(), NOW()),
  (210500, 210000, '本溪市', 3, '1', '1', NOW(), NOW()),
  (210600, 210000, '丹东市', 3, '1', '1', NOW(), NOW()),
  (210700, 210000, '锦州市', 3, '1', '1', NOW(), NOW()),
  (210800, 210000, '营口市', 3, '1', '1', NOW(), NOW()),
  (210900, 210000, '阜新市', 3, '1', '1', NOW(), NOW()),
  (211000, 210000, '辽阳市', 3, '1', '1', NOW(), NOW()),
  (211100, 210000, '盘锦市', 3, '1', '1', NOW(), NOW()),
  (211200, 210000, '铁岭市', 3, '1', '1', NOW(), NOW()),
  (211300, 210000, '朝阳市', 3, '1', '1', NOW(), NOW()),
  (211400, 210000, '葫芦岛市', 3, '1', '1', NOW(), NOW()),
  (220100, 220000, '长春市', 3, '1', '1', NOW(), NOW()),
  (220200, 220000, '吉林市', 3, '1', '1', NOW(), NOW()),
  (220300, 220000, '四平市', 3, '1', '1', NOW(), NOW()),
  (220400, 220000, '辽源市', 3, '1', '1', NOW(), NOW()),
  (220500, 220000, '通化市', 3, '1', '1', NOW(), NOW()),
  (220600, 220000, '白山市', 3, '1', '1', NOW(), NOW()),
  (220700, 220000, '松原市', 3, '1', '1', NOW(), NOW()),
  (220800, 220000, '白城市', 3, '1', '1', NOW(), NOW()),
  (222400, 220000, '延边朝鲜族自治州', 3, '1', '1', NOW(), NOW()),
  (230100, 230000, '哈尔滨市', 3, '1', '1', NOW(), NOW()),
  (230200, 230000, '齐齐哈尔市', 3, '1', '1', NOW(), NOW()),
  (230300, 230000, '鸡西市', 3, '1', '1', NOW(), NOW()),
  (230400, 230000, '鹤岗市', 3, '1', '1', NOW(), NOW()),
  (230500, 230000, '双鸭山市', 3, '1', '1', NOW(), NOW()),
  (230600, 230000, '大庆市', 3, '1', '1', NOW(), NOW()),
  (230700, 230000, '伊春市', 3, '1', '1', NOW(), NOW()),
  (230800, 230000, '佳木斯市', 3, '1', '1', NOW(), NOW()),
  (230900, 230000, '七台河市', 3, '1', '1', NOW(), NOW()),
  (231000, 230000, '牡丹江市', 3, '1', '1', NOW(), NOW()),
  (231100, 230000, '黑河市', 3, '1', '1', NOW(), NOW()),
  (231200, 230000, '绥化市', 3, '1', '1', NOW(), NOW()),
  (232700, 230000, '大兴安岭地区', 3, '1', '1', NOW(), NOW()),
  (310100, 310000, '上海市', 3, '1', '1', NOW(), NOW()),
  (320100, 320000, '南京市', 3, '1', '1', NOW(), NOW()),
  (320200, 320000, '无锡市', 3, '1', '1', NOW(), NOW()),
  (320300, 320000, '徐州市', 3, '1', '1', NOW(), NOW()),
  (320400, 320000, '常州市', 3, '1', '1', NOW(), NOW()),
  (320500, 320000, '苏州市', 3, '1', '1', NOW(), NOW()),
  (320600, 320000, '南通市', 3, '1', '1', NOW(), NOW()),
  (320700, 320000, '连云港市', 3, '1', '1', NOW(), NOW()),
  (320800, 320000, '淮安市', 3, '1', '1', NOW(), NOW()),
  (320900, 320000, '盐城市', 3, '1', '1', NOW(), NOW()),
  (321000, 320000, '扬州市', 3, '1', '1', NOW(), NOW()),
  (321100, 320000, '镇江市', 3, '1', '1', NOW(), NOW()),
  (321200, 320000, '泰州市', 3, '1', '1', NOW(), NOW()),
  (321300, 320000, '宿迁市', 3, '1', '1', NOW(), NOW()),
  (330100, 330000, '杭州市', 3, '1', '1', NOW(), NOW()),
  (330200, 330000, '宁波市', 3, '1', '1', NOW(), NOW()),
  (330300, 330000, '温州市', 3, '1', '1', NOW(), NOW()),
  (330400, 330000, '嘉兴市', 3, '1', '1', NOW(), NOW()),
  (330500, 330000, '湖州市', 3, '1', '1', NOW(), NOW()),
  (330600, 330000, '绍兴市', 3, '1', '1', NOW(), NOW()),
  (330700, 330000, '金华市', 3, '1', '1', NOW(), NOW()),
  (330800, 330000, '衢州市', 3, '1', '1', NOW(), NOW()),
  (330900, 330000, '舟山市', 3, '1', '1', NOW(), NOW()),
  (331000, 330000, '台州市', 3, '1', '1', NOW(), NOW()),
  (331100, 330000, '丽水市', 3, '1', '1', NOW(), NOW()),
  (340100, 340000, '合肥市', 3, '1', '1', NOW(), NOW()),
  (340200, 340000, '芜湖市', 3, '1', '1', NOW(), NOW()),
  (340300, 340000, '蚌埠市', 3, '1', '1', NOW(), NOW()),
  (340400, 340000, '淮南市', 3, '1', '1', NOW(), NOW()),
  (340500, 340000, '马鞍山市', 3, '1', '1', NOW(), NOW()),
  (340600, 340000, '淮北市', 3, '1', '1', NOW(), NOW()),
  (340700, 340000, '铜陵市', 3, '1', '1', NOW(), NOW()),
  (340800, 340000, '安庆市', 3, '1', '1', NOW(), NOW()),
  (341000, 340000, '黄山市', 3, '1', '1', NOW(), NOW()),
  (341100, 340000, '滁州市', 3, '1', '1', NOW(), NOW()),
  (341200, 340000, '阜阳市', 3, '1', '1', NOW(), NOW()),
  (341300, 340000, '宿州市', 3, '1', '1', NOW(), NOW()),
  (341500, 340000, '六安市', 3, '1', '1', NOW(), NOW()),
  (341600, 340000, '亳州市', 3, '1', '1', NOW(), NOW()),
  (341700, 340000, '池州市', 3, '1', '1', NOW(), NOW()),
  (341800, 340000, '宣城市', 3, '1', '1', NOW(), NOW()),
  (350100, 350000, '福州市', 3, '1', '1', NOW(), NOW()),
  (350200, 350000, '厦门市', 3, '1', '1', NOW(), NOW()),
  (350300, 350000, '莆田市', 3, '1', '1', NOW(), NOW()),
  (350400, 350000, '三明市', 3, '1', '1', NOW(), NOW()),
  (350500, 350000, '泉州市', 3, '1', '1', NOW(), NOW()),
  (350600, 350000, '漳州市', 3, '1', '1', NOW(), NOW()),
  (350700, 350000, '南平市', 3, '1', '1', NOW(), NOW()),
  (350800, 350000, '龙岩市', 3, '1', '1', NOW(), NOW()),
  (350900, 350000, '宁德市', 3, '1', '1', NOW(), NOW()),
  (360100, 360000, '南昌市', 3, '1', '1', NOW(), NOW()),
  (360200, 360000, '景德镇市', 3, '1', '1', NOW(), NOW()),
  (360300, 360000, '萍乡市', 3, '1', '1', NOW(), NOW()),
  (360400, 360000, '九江市', 3, '1', '1', NOW(), NOW()),
  (360500, 360000, '新余市', 3, '1', '1', NOW(), NOW()),
  (360600, 360000, '鹰潭市', 3, '1', '1', NOW(), NOW()),
  (360700, 360000, '赣州市', 3, '1', '1', NOW(), NOW()),
  (360800, 360000, '吉安市', 3, '1', '1', NOW(), NOW()),
  (360900, 360000, '宜春市', 3, '1', '1', NOW(), NOW()),
  (361000, 360000, '抚州市', 3, '1', '1', NOW(), NOW()),
  (361100, 360000, '上饶市', 3, '1', '1', NOW(), NOW()),
  (370100, 370000, '济南市', 3, '1', '1', NOW(), NOW()),
  (370200, 370000, '青岛市', 3, '1', '1', NOW(), NOW()),
  (370300, 370000, '淄博市', 3, '1', '1', NOW(), NOW()),
  (370400, 370000, '枣庄市', 3, '1', '1', NOW(), NOW()),
  (370500, 370000, '东营市', 3, '1', '1', NOW(), NOW()),
  (370600, 370000, '烟台市', 3, '1', '1', NOW(), NOW()),
  (370700, 370000, '潍坊市', 3, '1', '1', NOW(), NOW()),
  (370800, 370000, '济宁市', 3, '1', '1', NOW(), NOW()),
  (370900, 370000, '泰安市', 3, '1', '1', NOW(), NOW()),
  (371000, 370000, '威海市', 3, '1', '1', NOW(), NOW()),
  (371100, 370000, '日照市', 3, '1', '1', NOW(), NOW()),
  (371300, 370000, '临沂市', 3, '1', '1', NOW(), NOW()),
  (371400, 370000, '德州市', 3, '1', '1', NOW(), NOW()),
  (371500, 370000, '聊城市', 3, '1', '1', NOW(), NOW()),
  (371600, 370000, '滨州市', 3, '1', '1', NOW(), NOW()),
  (371700, 370000, '菏泽市', 3, '1', '1', NOW(), NOW()),
  (410100, 410000, '郑州市', 3, '1', '1', NOW(), NOW()),
  (410200, 410000, '开封市', 3, '1', '1', NOW(), NOW()),
  (410300, 410000, '洛阳市', 3, '1', '1', NOW(), NOW()),
  (410400, 410000, '平顶山市', 3, '1', '1', NOW(), NOW()),
  (410500, 410000, '安阳市', 3, '1', '1', NOW(), NOW()),
  (410600, 410000, '鹤壁市', 3, '1', '1', NOW(), NOW()),
  (410700, 410000, '新乡市', 3, '1', '1', NOW(), NOW()),
  (410800, 410000, '焦作市', 3, '1', '1', NOW(), NOW()),
  (410900, 410000, '濮阳市', 3, '1', '1', NOW(), NOW()),
  (411000, 410000, '许昌市', 3, '1', '1', NOW(), NOW()),
  (411100, 410000, '漯河市', 3, '1', '1', NOW(), NOW()),
  (411200, 410000, '三门峡市', 3, '1', '1', NOW(), NOW()),
  (411300, 410000, '南阳市', 3, '1', '1', NOW(), NOW()),
  (411400, 410000, '商丘市', 3, '1', '1', NOW(), NOW()),
  (411500, 410000, '信阳市', 3, '1', '1', NOW(), NOW()),
  (411600, 410000, '周口市', 3, '1', '1', NOW(), NOW()),
  (411700, 410000, '驻马店市', 3, '1', '1', NOW(), NOW()),
  (419000, 410000, '省直辖县级行政区划', 3, '1', '1', NOW(), NOW()),
  (420100, 420000, '武汉市', 3, '1', '1', NOW(), NOW()),
  (420200, 420000, '黄石市', 3, '1', '1', NOW(), NOW()),
  (420300, 420000, '十堰市', 3, '1', '1', NOW(), NOW()),
  (420500, 420000, '宜昌市', 3, '1', '1', NOW(), NOW()),
  (420600, 420000, '襄阳市', 3, '1', '1', NOW(), NOW()),
  (420700, 420000, '鄂州市', 3, '1', '1', NOW(), NOW()),
  (420800, 420000, '荆门市', 3, '1', '1', NOW(), NOW()),
  (420900, 420000, '孝感市', 3, '1', '1', NOW(), NOW()),
  (421000, 420000, '荆州市', 3, '1', '1', NOW(), NOW()),
  (421100, 420000, '黄冈市', 3, '1', '1', NOW(), NOW()),
  (421200, 420000, '咸宁市', 3, '1', '1', NOW(), NOW()),
  (421300, 420000, '随州市', 3, '1', '1', NOW(), NOW()),
  (422800, 420000, '恩施土家族苗族自治州', 3, '1', '1', NOW(), NOW()),
  (429000, 420000, '省直辖县级行政区划', 3, '1', '1', NOW(), NOW()),
  (430100, 430000, '长沙市', 3, '1', '1', NOW(), NOW()),
  (430200, 430000, '株洲市', 3, '1', '1', NOW(), NOW()),
  (430300, 430000, '湘潭市', 3, '1', '1', NOW(), NOW()),
  (430400, 430000, '衡阳市', 3, '1', '1', NOW(), NOW()),
  (430500, 430000, '邵阳市', 3, '1', '1', NOW(), NOW()),
  (430600, 430000, '岳阳市', 3, '1', '1', NOW(), NOW()),
  (430700, 430000, '常德市', 3, '1', '1', NOW(), NOW()),
  (430800, 430000, '张家界市', 3, '1', '1', NOW(), NOW()),
  (430900, 430000, '益阳市', 3, '1', '1', NOW(), NOW()),
  (431000, 430000, '郴州市', 3, '1', '1', NOW(), NOW()),
  (431100, 430000, '永州市', 3, '1', '1', NOW(), NOW()),
  (431200, 430000, '怀化市', 3, '1', '1', NOW(), NOW()),
  (431300, 430000, '娄底市', 3, '1', '1', NOW(), NOW()),
  (433100, 430000, '湘西土家族苗族自治州', 3, '1', '1', NOW(), NOW()),
  (440100, 440000, '广州市', 3, '1', '1', NOW(), NOW()),
  (440200, 440000, '韶关市', 3, '1', '1', NOW(), NOW()),
  (440300, 440000, '深圳市', 3, '1', '1', NOW(), NOW()),
  (440400, 440000, '珠海市', 3, '1', '1', NOW(), NOW()),
  (440500, 440000, '汕头市', 3, '1', '1', NOW(), NOW()),
  (440600, 440000, '佛山市', 3, '1', '1', NOW(), NOW()),
  (440700, 440000, '江门市', 3, '1', '1', NOW(), NOW()),
  (440800, 440000, '湛江市', 3, '1', '1', NOW(), NOW()),
  (440900, 440000, '茂名市', 3, '1', '1', NOW(), NOW()),
  (441200, 440000, '肇庆市', 3, '1', '1', NOW(), NOW()),
  (441300, 440000, '惠州市', 3, '1', '1', NOW(), NOW()),
  (441400, 440000, '梅州市', 3, '1', '1', NOW(), NOW()),
  (441500, 440000, '汕尾市', 3, '1', '1', NOW(), NOW()),
  (441600, 440000, '河源市', 3, '1', '1', NOW(), NOW()),
  (441700, 440000, '阳江市', 3, '1', '1', NOW(), NOW()),
  (441800, 440000, '清远市', 3, '1', '1', NOW(), NOW()),
  (441900, 440000, '东莞市', 3, '1', '1', NOW(), NOW()),
  (441901, 441900, '莞城区', 4, '1', '1', NOW(), NOW()),
  (441902, 441900, '南城区', 4, '1', '1', NOW(), NOW()),
  (441904, 441900, '万江区', 4, '1', '1', NOW(), NOW()),
  (441905, 441900, '石碣镇', 4, '1', '1', NOW(), NOW()),
  (441906, 441900, '石龙镇', 4, '1', '1', NOW(), NOW()),
  (441907, 441900, '茶山镇', 4, '1', '1', NOW(), NOW()),
  (441908, 441900, '石排镇', 4, '1', '1', NOW(), NOW()),
  (441909, 441900, '企石镇', 4, '1', '1', NOW(), NOW()),
  (441910, 441900, '横沥镇', 4, '1', '1', NOW(), NOW());
INSERT INTO `platform_area` (`id`, `parent_id`, `name`, `type`, `creator`, `updater`, `create_time`, `update_time`) VALUES
  (441911, 441900, '桥头镇', 4, '1', '1', NOW(), NOW()),
  (441912, 441900, '谢岗镇', 4, '1', '1', NOW(), NOW()),
  (441913, 441900, '东坑镇', 4, '1', '1', NOW(), NOW()),
  (441914, 441900, '常平镇', 4, '1', '1', NOW(), NOW()),
  (441915, 441900, '寮步镇', 4, '1', '1', NOW(), NOW()),
  (441916, 441900, '大朗镇', 4, '1', '1', NOW(), NOW()),
  (441917, 441900, '麻涌镇', 4, '1', '1', NOW(), NOW()),
  (441918, 441900, '中堂镇', 4, '1', '1', NOW(), NOW()),
  (441919, 441900, '高埗镇', 4, '1', '1', NOW(), NOW()),
  (441920, 441900, '樟木头镇', 4, '1', '1', NOW(), NOW()),
  (441921, 441900, '大岭山镇', 4, '1', '1', NOW(), NOW()),
  (441922, 441900, '望牛墩镇', 4, '1', '1', NOW(), NOW()),
  (441923, 441900, '黄江镇', 4, '1', '1', NOW(), NOW()),
  (441924, 441900, '洪梅镇', 4, '1', '1', NOW(), NOW()),
  (441925, 441900, '清溪镇', 4, '1', '1', NOW(), NOW()),
  (441926, 441900, '沙田镇', 4, '1', '1', NOW(), NOW()),
  (441927, 441900, '道滘镇', 4, '1', '1', NOW(), NOW()),
  (441928, 441900, '塘厦镇', 4, '1', '1', NOW(), NOW()),
  (441929, 441900, '虎门镇', 4, '1', '1', NOW(), NOW()),
  (441930, 441900, '厚街镇', 4, '1', '1', NOW(), NOW()),
  (441931, 441900, '凤岗镇', 4, '1', '1', NOW(), NOW()),
  (441932, 441900, '长安镇', 4, '1', '1', NOW(), NOW()),
  (442000, 440000, '中山市', 3, '1', '1', NOW(), NOW()),
  (445100, 440000, '潮州市', 3, '1', '1', NOW(), NOW()),
  (445200, 440000, '揭阳市', 3, '1', '1', NOW(), NOW()),
  (445300, 440000, '云浮市', 3, '1', '1', NOW(), NOW()),
  (450100, 450000, '南宁市', 3, '1', '1', NOW(), NOW()),
  (450200, 450000, '柳州市', 3, '1', '1', NOW(), NOW()),
  (450300, 450000, '桂林市', 3, '1', '1', NOW(), NOW()),
  (450400, 450000, '梧州市', 3, '1', '1', NOW(), NOW()),
  (450500, 450000, '北海市', 3, '1', '1', NOW(), NOW()),
  (450600, 450000, '防城港市', 3, '1', '1', NOW(), NOW()),
  (450700, 450000, '钦州市', 3, '1', '1', NOW(), NOW()),
  (450800, 450000, '贵港市', 3, '1', '1', NOW(), NOW()),
  (450900, 450000, '玉林市', 3, '1', '1', NOW(), NOW()),
  (451000, 450000, '百色市', 3, '1', '1', NOW(), NOW()),
  (451100, 450000, '贺州市', 3, '1', '1', NOW(), NOW()),
  (451200, 450000, '河池市', 3, '1', '1', NOW(), NOW()),
  (451300, 450000, '来宾市', 3, '1', '1', NOW(), NOW()),
  (451400, 450000, '崇左市', 3, '1', '1', NOW(), NOW()),
  (460100, 460000, '海口市', 3, '1', '1', NOW(), NOW()),
  (460200, 460000, '三亚市', 3, '1', '1', NOW(), NOW()),
  (460300, 460000, '三沙市', 3, '1', '1', NOW(), NOW()),
  (460400, 460000, '儋州市', 3, '1', '1', NOW(), NOW()),
  (469000, 460000, '省直辖县级行政区划', 3, '1', '1', NOW(), NOW()),
  (500100, 500000, '重庆市', 3, '1', '1', NOW(), NOW()),
  (510100, 510000, '成都市', 3, '1', '1', NOW(), NOW()),
  (510300, 510000, '自贡市', 3, '1', '1', NOW(), NOW()),
  (510400, 510000, '攀枝花市', 3, '1', '1', NOW(), NOW()),
  (510500, 510000, '泸州市', 3, '1', '1', NOW(), NOW()),
  (510600, 510000, '德阳市', 3, '1', '1', NOW(), NOW()),
  (510700, 510000, '绵阳市', 3, '1', '1', NOW(), NOW()),
  (510800, 510000, '广元市', 3, '1', '1', NOW(), NOW()),
  (510900, 510000, '遂宁市', 3, '1', '1', NOW(), NOW()),
  (511000, 510000, '内江市', 3, '1', '1', NOW(), NOW()),
  (511100, 510000, '乐山市', 3, '1', '1', NOW(), NOW()),
  (511300, 510000, '南充市', 3, '1', '1', NOW(), NOW()),
  (511400, 510000, '眉山市', 3, '1', '1', NOW(), NOW()),
  (511500, 510000, '宜宾市', 3, '1', '1', NOW(), NOW()),
  (511600, 510000, '广安市', 3, '1', '1', NOW(), NOW()),
  (511700, 510000, '达州市', 3, '1', '1', NOW(), NOW()),
  (511800, 510000, '雅安市', 3, '1', '1', NOW(), NOW()),
  (511900, 510000, '巴中市', 3, '1', '1', NOW(), NOW()),
  (512000, 510000, '资阳市', 3, '1', '1', NOW(), NOW()),
  (513200, 510000, '阿坝藏族羌族自治州', 3, '1', '1', NOW(), NOW()),
  (513300, 510000, '甘孜藏族自治州', 3, '1', '1', NOW(), NOW()),
  (513400, 510000, '凉山彝族自治州', 3, '1', '1', NOW(), NOW()),
  (520100, 520000, '贵阳市', 3, '1', '1', NOW(), NOW()),
  (520200, 520000, '六盘水市', 3, '1', '1', NOW(), NOW()),
  (520300, 520000, '遵义市', 3, '1', '1', NOW(), NOW()),
  (520400, 520000, '安顺市', 3, '1', '1', NOW(), NOW()),
  (520500, 520000, '毕节市', 3, '1', '1', NOW(), NOW()),
  (520600, 520000, '铜仁市', 3, '1', '1', NOW(), NOW()),
  (522300, 520000, '黔西南布依族苗族自治州', 3, '1', '1', NOW(), NOW()),
  (522600, 520000, '黔东南苗族侗族自治州', 3, '1', '1', NOW(), NOW()),
  (522700, 520000, '黔南布依族苗族自治州', 3, '1', '1', NOW(), NOW()),
  (530100, 530000, '昆明市', 3, '1', '1', NOW(), NOW()),
  (530300, 530000, '曲靖市', 3, '1', '1', NOW(), NOW()),
  (530400, 530000, '玉溪市', 3, '1', '1', NOW(), NOW()),
  (530500, 530000, '保山市', 3, '1', '1', NOW(), NOW()),
  (530600, 530000, '昭通市', 3, '1', '1', NOW(), NOW()),
  (530700, 530000, '丽江市', 3, '1', '1', NOW(), NOW()),
  (530800, 530000, '普洱市', 3, '1', '1', NOW(), NOW()),
  (530900, 530000, '临沧市', 3, '1', '1', NOW(), NOW()),
  (532300, 530000, '楚雄彝族自治州', 3, '1', '1', NOW(), NOW()),
  (532500, 530000, '红河哈尼族彝族自治州', 3, '1', '1', NOW(), NOW()),
  (532600, 530000, '文山壮族苗族自治州', 3, '1', '1', NOW(), NOW()),
  (532800, 530000, '西双版纳傣族自治州', 3, '1', '1', NOW(), NOW()),
  (532900, 530000, '大理白族自治州', 3, '1', '1', NOW(), NOW()),
  (533100, 530000, '德宏傣族景颇族自治州', 3, '1', '1', NOW(), NOW()),
  (533300, 530000, '怒江傈僳族自治州', 3, '1', '1', NOW(), NOW()),
  (533400, 530000, '迪庆藏族自治州', 3, '1', '1', NOW(), NOW()),
  (540100, 540000, '拉萨市', 3, '1', '1', NOW(), NOW()),
  (540200, 540000, '日喀则市', 3, '1', '1', NOW(), NOW()),
  (540300, 540000, '昌都市', 3, '1', '1', NOW(), NOW()),
  (540400, 540000, '林芝市', 3, '1', '1', NOW(), NOW()),
  (540500, 540000, '山南市', 3, '1', '1', NOW(), NOW()),
  (540600, 540000, '那曲市', 3, '1', '1', NOW(), NOW()),
  (542500, 540000, '阿里地区', 3, '1', '1', NOW(), NOW()),
  (610100, 610000, '西安市', 3, '1', '1', NOW(), NOW()),
  (610200, 610000, '铜川市', 3, '1', '1', NOW(), NOW()),
  (610300, 610000, '宝鸡市', 3, '1', '1', NOW(), NOW()),
  (610400, 610000, '咸阳市', 3, '1', '1', NOW(), NOW()),
  (610500, 610000, '渭南市', 3, '1', '1', NOW(), NOW()),
  (610600, 610000, '延安市', 3, '1', '1', NOW(), NOW()),
  (610700, 610000, '汉中市', 3, '1', '1', NOW(), NOW()),
  (610800, 610000, '榆林市', 3, '1', '1', NOW(), NOW()),
  (610900, 610000, '安康市', 3, '1', '1', NOW(), NOW()),
  (611000, 610000, '商洛市', 3, '1', '1', NOW(), NOW()),
  (620100, 620000, '兰州市', 3, '1', '1', NOW(), NOW()),
  (620200, 620000, '嘉峪关市', 3, '1', '1', NOW(), NOW()),
  (620300, 620000, '金昌市', 3, '1', '1', NOW(), NOW()),
  (620400, 620000, '白银市', 3, '1', '1', NOW(), NOW()),
  (620500, 620000, '天水市', 3, '1', '1', NOW(), NOW()),
  (620600, 620000, '武威市', 3, '1', '1', NOW(), NOW()),
  (620700, 620000, '张掖市', 3, '1', '1', NOW(), NOW()),
  (620800, 620000, '平凉市', 3, '1', '1', NOW(), NOW()),
  (620900, 620000, '酒泉市', 3, '1', '1', NOW(), NOW()),
  (621000, 620000, '庆阳市', 3, '1', '1', NOW(), NOW()),
  (621100, 620000, '定西市', 3, '1', '1', NOW(), NOW()),
  (621200, 620000, '陇南市', 3, '1', '1', NOW(), NOW()),
  (622900, 620000, '临夏回族自治州', 3, '1', '1', NOW(), NOW()),
  (623000, 620000, '甘南藏族自治州', 3, '1', '1', NOW(), NOW()),
  (630100, 630000, '西宁市', 3, '1', '1', NOW(), NOW()),
  (630200, 630000, '海东市', 3, '1', '1', NOW(), NOW()),
  (632200, 630000, '海北藏族自治州', 3, '1', '1', NOW(), NOW()),
  (632300, 630000, '黄南藏族自治州', 3, '1', '1', NOW(), NOW()),
  (632500, 630000, '海南藏族自治州', 3, '1', '1', NOW(), NOW()),
  (632600, 630000, '果洛藏族自治州', 3, '1', '1', NOW(), NOW()),
  (632700, 630000, '玉树藏族自治州', 3, '1', '1', NOW(), NOW()),
  (632800, 630000, '海西蒙古族藏族自治州', 3, '1', '1', NOW(), NOW()),
  (640100, 640000, '银川市', 3, '1', '1', NOW(), NOW()),
  (640200, 640000, '石嘴山市', 3, '1', '1', NOW(), NOW()),
  (640300, 640000, '吴忠市', 3, '1', '1', NOW(), NOW()),
  (640400, 640000, '固原市', 3, '1', '1', NOW(), NOW()),
  (640500, 640000, '中卫市', 3, '1', '1', NOW(), NOW()),
  (650100, 650000, '乌鲁木齐市', 3, '1', '1', NOW(), NOW()),
  (650200, 650000, '克拉玛依市', 3, '1', '1', NOW(), NOW()),
  (650400, 650000, '吐鲁番市', 3, '1', '1', NOW(), NOW()),
  (650500, 650000, '哈密市', 3, '1', '1', NOW(), NOW()),
  (652300, 650000, '昌吉回族自治州', 3, '1', '1', NOW(), NOW()),
  (652700, 650000, '博尔塔拉蒙古自治州', 3, '1', '1', NOW(), NOW()),
  (652800, 650000, '巴音郭楞蒙古自治州', 3, '1', '1', NOW(), NOW()),
  (652900, 650000, '阿克苏地区', 3, '1', '1', NOW(), NOW()),
  (653000, 650000, '克孜勒苏柯尔克孜自治州', 3, '1', '1', NOW(), NOW()),
  (653100, 650000, '喀什地区', 3, '1', '1', NOW(), NOW()),
  (653200, 650000, '和田地区', 3, '1', '1', NOW(), NOW()),
  (654000, 650000, '伊犁哈萨克自治州', 3, '1', '1', NOW(), NOW()),
  (654200, 650000, '塔城地区', 3, '1', '1', NOW(), NOW()),
  (654300, 650000, '阿勒泰地区', 3, '1', '1', NOW(), NOW()),
  (659000, 650000, '自治区直辖县级行政区划', 3, '1', '1', NOW(), NOW()),
  (110101, 110100, '东城区', 4, '1', '1', NOW(), NOW()),
  (110102, 110100, '西城区', 4, '1', '1', NOW(), NOW()),
  (110105, 110100, '朝阳区', 4, '1', '1', NOW(), NOW()),
  (110106, 110100, '丰台区', 4, '1', '1', NOW(), NOW()),
  (110107, 110100, '石景山区', 4, '1', '1', NOW(), NOW()),
  (110108, 110100, '海淀区', 4, '1', '1', NOW(), NOW()),
  (110109, 110100, '门头沟区', 4, '1', '1', NOW(), NOW()),
  (110111, 110100, '房山区', 4, '1', '1', NOW(), NOW()),
  (110112, 110100, '通州区', 4, '1', '1', NOW(), NOW()),
  (110113, 110100, '顺义区', 4, '1', '1', NOW(), NOW()),
  (110114, 110100, '昌平区', 4, '1', '1', NOW(), NOW()),
  (110115, 110100, '大兴区', 4, '1', '1', NOW(), NOW()),
  (110116, 110100, '怀柔区', 4, '1', '1', NOW(), NOW()),
  (110117, 110100, '平谷区', 4, '1', '1', NOW(), NOW()),
  (110118, 110100, '密云区', 4, '1', '1', NOW(), NOW()),
  (110119, 110100, '延庆区', 4, '1', '1', NOW(), NOW()),
  (120101, 120100, '和平区', 4, '1', '1', NOW(), NOW()),
  (120102, 120100, '河东区', 4, '1', '1', NOW(), NOW()),
  (120103, 120100, '河西区', 4, '1', '1', NOW(), NOW()),
  (120104, 120100, '南开区', 4, '1', '1', NOW(), NOW()),
  (120105, 120100, '河北区', 4, '1', '1', NOW(), NOW()),
  (120106, 120100, '红桥区', 4, '1', '1', NOW(), NOW()),
  (120110, 120100, '东丽区', 4, '1', '1', NOW(), NOW()),
  (120111, 120100, '西青区', 4, '1', '1', NOW(), NOW()),
  (120112, 120100, '津南区', 4, '1', '1', NOW(), NOW()),
  (120113, 120100, '北辰区', 4, '1', '1', NOW(), NOW()),
  (120114, 120100, '武清区', 4, '1', '1', NOW(), NOW()),
  (120115, 120100, '宝坻区', 4, '1', '1', NOW(), NOW()),
  (120116, 120100, '滨海新区', 4, '1', '1', NOW(), NOW()),
  (120117, 120100, '宁河区', 4, '1', '1', NOW(), NOW()),
  (120118, 120100, '静海区', 4, '1', '1', NOW(), NOW()),
  (120119, 120100, '蓟州区', 4, '1', '1', NOW(), NOW()),
  (130102, 130100, '长安区', 4, '1', '1', NOW(), NOW()),
  (130104, 130100, '桥西区', 4, '1', '1', NOW(), NOW()),
  (130105, 130100, '新华区', 4, '1', '1', NOW(), NOW()),
  (130107, 130100, '井陉矿区', 4, '1', '1', NOW(), NOW()),
  (130108, 130100, '裕华区', 4, '1', '1', NOW(), NOW()),
  (130109, 130100, '藁城区', 4, '1', '1', NOW(), NOW()),
  (130110, 130100, '鹿泉区', 4, '1', '1', NOW(), NOW()),
  (130111, 130100, '栾城区', 4, '1', '1', NOW(), NOW()),
  (130121, 130100, '井陉县', 4, '1', '1', NOW(), NOW()),
  (130123, 130100, '正定县', 4, '1', '1', NOW(), NOW()),
  (130125, 130100, '行唐县', 4, '1', '1', NOW(), NOW()),
  (130126, 130100, '灵寿县', 4, '1', '1', NOW(), NOW()),
  (130127, 130100, '高邑县', 4, '1', '1', NOW(), NOW()),
  (130128, 130100, '深泽县', 4, '1', '1', NOW(), NOW()),
  (130129, 130100, '赞皇县', 4, '1', '1', NOW(), NOW()),
  (130130, 130100, '无极县', 4, '1', '1', NOW(), NOW()),
  (130131, 130100, '平山县', 4, '1', '1', NOW(), NOW()),
  (130132, 130100, '元氏县', 4, '1', '1', NOW(), NOW()),
  (130133, 130100, '赵县', 4, '1', '1', NOW(), NOW()),
  (130171, 130100, '石家庄高新技术产业开发区', 4, '1', '1', NOW(), NOW()),
  (130172, 130100, '石家庄循环化工园区', 4, '1', '1', NOW(), NOW()),
  (130181, 130100, '辛集市', 4, '1', '1', NOW(), NOW()),
  (130183, 130100, '晋州市', 4, '1', '1', NOW(), NOW()),
  (130184, 130100, '新乐市', 4, '1', '1', NOW(), NOW()),
  (130202, 130200, '路南区', 4, '1', '1', NOW(), NOW()),
  (130203, 130200, '路北区', 4, '1', '1', NOW(), NOW()),
  (130204, 130200, '古冶区', 4, '1', '1', NOW(), NOW()),
  (130205, 130200, '开平区', 4, '1', '1', NOW(), NOW()),
  (130207, 130200, '丰南区', 4, '1', '1', NOW(), NOW()),
  (130208, 130200, '丰润区', 4, '1', '1', NOW(), NOW()),
  (130209, 130200, '曹妃甸区', 4, '1', '1', NOW(), NOW()),
  (130224, 130200, '滦南县', 4, '1', '1', NOW(), NOW()),
  (130225, 130200, '乐亭县', 4, '1', '1', NOW(), NOW()),
  (130227, 130200, '迁西县', 4, '1', '1', NOW(), NOW()),
  (130229, 130200, '玉田县', 4, '1', '1', NOW(), NOW()),
  (130271, 130200, '河北唐山芦台经济开发区', 4, '1', '1', NOW(), NOW()),
  (130272, 130200, '唐山市汉沽管理区', 4, '1', '1', NOW(), NOW()),
  (130273, 130200, '唐山高新技术产业开发区', 4, '1', '1', NOW(), NOW()),
  (130274, 130200, '河北唐山海港经济开发区', 4, '1', '1', NOW(), NOW()),
  (130281, 130200, '遵化市', 4, '1', '1', NOW(), NOW()),
  (130283, 130200, '迁安市', 4, '1', '1', NOW(), NOW()),
  (130284, 130200, '滦州市', 4, '1', '1', NOW(), NOW()),
  (130302, 130300, '海港区', 4, '1', '1', NOW(), NOW()),
  (130303, 130300, '山海关区', 4, '1', '1', NOW(), NOW()),
  (130304, 130300, '北戴河区', 4, '1', '1', NOW(), NOW()),
  (130306, 130300, '抚宁区', 4, '1', '1', NOW(), NOW()),
  (130321, 130300, '青龙满族自治县', 4, '1', '1', NOW(), NOW()),
  (130322, 130300, '昌黎县', 4, '1', '1', NOW(), NOW()),
  (130324, 130300, '卢龙县', 4, '1', '1', NOW(), NOW()),
  (130371, 130300, '秦皇岛市经济技术开发区', 4, '1', '1', NOW(), NOW()),
  (130372, 130300, '北戴河新区', 4, '1', '1', NOW(), NOW()),
  (130402, 130400, '邯山区', 4, '1', '1', NOW(), NOW()),
  (130403, 130400, '丛台区', 4, '1', '1', NOW(), NOW()),
  (130404, 130400, '复兴区', 4, '1', '1', NOW(), NOW()),
  (130406, 130400, '峰峰矿区', 4, '1', '1', NOW(), NOW()),
  (130407, 130400, '肥乡区', 4, '1', '1', NOW(), NOW()),
  (130408, 130400, '永年区', 4, '1', '1', NOW(), NOW()),
  (130423, 130400, '临漳县', 4, '1', '1', NOW(), NOW()),
  (130424, 130400, '成安县', 4, '1', '1', NOW(), NOW()),
  (130425, 130400, '大名县', 4, '1', '1', NOW(), NOW()),
  (130426, 130400, '涉县', 4, '1', '1', NOW(), NOW()),
  (130427, 130400, '磁县', 4, '1', '1', NOW(), NOW()),
  (130430, 130400, '邱县', 4, '1', '1', NOW(), NOW()),
  (130431, 130400, '鸡泽县', 4, '1', '1', NOW(), NOW()),
  (130432, 130400, '广平县', 4, '1', '1', NOW(), NOW()),
  (130433, 130400, '馆陶县', 4, '1', '1', NOW(), NOW()),
  (130434, 130400, '魏县', 4, '1', '1', NOW(), NOW()),
  (130435, 130400, '曲周县', 4, '1', '1', NOW(), NOW()),
  (130471, 130400, '邯郸经济技术开发区', 4, '1', '1', NOW(), NOW()),
  (130473, 130400, '邯郸冀南新区', 4, '1', '1', NOW(), NOW()),
  (130481, 130400, '武安市', 4, '1', '1', NOW(), NOW()),
  (130502, 130500, '襄都区', 4, '1', '1', NOW(), NOW()),
  (130503, 130500, '信都区', 4, '1', '1', NOW(), NOW()),
  (130505, 130500, '任泽区', 4, '1', '1', NOW(), NOW()),
  (130506, 130500, '南和区', 4, '1', '1', NOW(), NOW()),
  (130522, 130500, '临城县', 4, '1', '1', NOW(), NOW()),
  (130523, 130500, '内丘县', 4, '1', '1', NOW(), NOW()),
  (130524, 130500, '柏乡县', 4, '1', '1', NOW(), NOW()),
  (130525, 130500, '隆尧县', 4, '1', '1', NOW(), NOW()),
  (130528, 130500, '宁晋县', 4, '1', '1', NOW(), NOW()),
  (130529, 130500, '巨鹿县', 4, '1', '1', NOW(), NOW()),
  (130530, 130500, '新河县', 4, '1', '1', NOW(), NOW()),
  (130531, 130500, '广宗县', 4, '1', '1', NOW(), NOW()),
  (130532, 130500, '平乡县', 4, '1', '1', NOW(), NOW()),
  (130533, 130500, '威县', 4, '1', '1', NOW(), NOW()),
  (130534, 130500, '清河县', 4, '1', '1', NOW(), NOW()),
  (130535, 130500, '临西县', 4, '1', '1', NOW(), NOW()),
  (130571, 130500, '河北邢台经济开发区', 4, '1', '1', NOW(), NOW()),
  (130581, 130500, '南宫市', 4, '1', '1', NOW(), NOW()),
  (130582, 130500, '沙河市', 4, '1', '1', NOW(), NOW()),
  (130602, 130600, '竞秀区', 4, '1', '1', NOW(), NOW()),
  (130606, 130600, '莲池区', 4, '1', '1', NOW(), NOW()),
  (130607, 130600, '满城区', 4, '1', '1', NOW(), NOW()),
  (130608, 130600, '清苑区', 4, '1', '1', NOW(), NOW()),
  (130609, 130600, '徐水区', 4, '1', '1', NOW(), NOW()),
  (130623, 130600, '涞水县', 4, '1', '1', NOW(), NOW()),
  (130624, 130600, '阜平县', 4, '1', '1', NOW(), NOW()),
  (130626, 130600, '定兴县', 4, '1', '1', NOW(), NOW()),
  (130627, 130600, '唐县', 4, '1', '1', NOW(), NOW()),
  (130628, 130600, '高阳县', 4, '1', '1', NOW(), NOW()),
  (130629, 130600, '容城县', 4, '1', '1', NOW(), NOW()),
  (130630, 130600, '涞源县', 4, '1', '1', NOW(), NOW()),
  (130631, 130600, '望都县', 4, '1', '1', NOW(), NOW()),
  (130632, 130600, '安新县', 4, '1', '1', NOW(), NOW()),
  (130633, 130600, '易县', 4, '1', '1', NOW(), NOW()),
  (130634, 130600, '曲阳县', 4, '1', '1', NOW(), NOW()),
  (130635, 130600, '蠡县', 4, '1', '1', NOW(), NOW()),
  (130636, 130600, '顺平县', 4, '1', '1', NOW(), NOW()),
  (130637, 130600, '博野县', 4, '1', '1', NOW(), NOW()),
  (130638, 130600, '雄县', 4, '1', '1', NOW(), NOW()),
  (130671, 130600, '保定高新技术产业开发区', 4, '1', '1', NOW(), NOW()),
  (130672, 130600, '保定白沟新城', 4, '1', '1', NOW(), NOW()),
  (130681, 130600, '涿州市', 4, '1', '1', NOW(), NOW()),
  (130682, 130600, '定州市', 4, '1', '1', NOW(), NOW()),
  (130683, 130600, '安国市', 4, '1', '1', NOW(), NOW()),
  (130684, 130600, '高碑店市', 4, '1', '1', NOW(), NOW()),
  (130702, 130700, '桥东区', 4, '1', '1', NOW(), NOW()),
  (130703, 130700, '桥西区', 4, '1', '1', NOW(), NOW()),
  (130705, 130700, '宣化区', 4, '1', '1', NOW(), NOW()),
  (130706, 130700, '下花园区', 4, '1', '1', NOW(), NOW()),
  (130708, 130700, '万全区', 4, '1', '1', NOW(), NOW()),
  (130709, 130700, '崇礼区', 4, '1', '1', NOW(), NOW()),
  (130722, 130700, '张北县', 4, '1', '1', NOW(), NOW()),
  (130723, 130700, '康保县', 4, '1', '1', NOW(), NOW()),
  (130724, 130700, '沽源县', 4, '1', '1', NOW(), NOW()),
  (130725, 130700, '尚义县', 4, '1', '1', NOW(), NOW()),
  (130726, 130700, '蔚县', 4, '1', '1', NOW(), NOW()),
  (130727, 130700, '阳原县', 4, '1', '1', NOW(), NOW()),
  (130728, 130700, '怀安县', 4, '1', '1', NOW(), NOW()),
  (130730, 130700, '怀来县', 4, '1', '1', NOW(), NOW()),
  (130731, 130700, '涿鹿县', 4, '1', '1', NOW(), NOW()),
  (130732, 130700, '赤城县', 4, '1', '1', NOW(), NOW()),
  (130771, 130700, '张家口经济开发区', 4, '1', '1', NOW(), NOW()),
  (130772, 130700, '张家口市察北管理区', 4, '1', '1', NOW(), NOW()),
  (130773, 130700, '张家口市塞北管理区', 4, '1', '1', NOW(), NOW()),
  (130802, 130800, '双桥区', 4, '1', '1', NOW(), NOW()),
  (130803, 130800, '双滦区', 4, '1', '1', NOW(), NOW()),
  (130804, 130800, '鹰手营子矿区', 4, '1', '1', NOW(), NOW()),
  (130821, 130800, '承德县', 4, '1', '1', NOW(), NOW()),
  (130822, 130800, '兴隆县', 4, '1', '1', NOW(), NOW()),
  (130824, 130800, '滦平县', 4, '1', '1', NOW(), NOW()),
  (130825, 130800, '隆化县', 4, '1', '1', NOW(), NOW()),
  (130826, 130800, '丰宁满族自治县', 4, '1', '1', NOW(), NOW()),
  (130827, 130800, '宽城满族自治县', 4, '1', '1', NOW(), NOW()),
  (130828, 130800, '围场满族蒙古族自治县', 4, '1', '1', NOW(), NOW()),
  (130871, 130800, '承德高新技术产业开发区', 4, '1', '1', NOW(), NOW()),
  (130881, 130800, '平泉市', 4, '1', '1', NOW(), NOW()),
  (130902, 130900, '新华区', 4, '1', '1', NOW(), NOW()),
  (130903, 130900, '运河区', 4, '1', '1', NOW(), NOW()),
  (130921, 130900, '沧县', 4, '1', '1', NOW(), NOW()),
  (130922, 130900, '青县', 4, '1', '1', NOW(), NOW()),
  (130923, 130900, '东光县', 4, '1', '1', NOW(), NOW()),
  (130924, 130900, '海兴县', 4, '1', '1', NOW(), NOW()),
  (130925, 130900, '盐山县', 4, '1', '1', NOW(), NOW()),
  (130926, 130900, '肃宁县', 4, '1', '1', NOW(), NOW()),
  (130927, 130900, '南皮县', 4, '1', '1', NOW(), NOW()),
  (130928, 130900, '吴桥县', 4, '1', '1', NOW(), NOW()),
  (130929, 130900, '献县', 4, '1', '1', NOW(), NOW()),
  (130930, 130900, '孟村回族自治县', 4, '1', '1', NOW(), NOW()),
  (130971, 130900, '河北沧州经济开发区', 4, '1', '1', NOW(), NOW()),
  (130972, 130900, '沧州高新技术产业开发区', 4, '1', '1', NOW(), NOW()),
  (130973, 130900, '沧州渤海新区', 4, '1', '1', NOW(), NOW()),
  (130981, 130900, '泊头市', 4, '1', '1', NOW(), NOW()),
  (130982, 130900, '任丘市', 4, '1', '1', NOW(), NOW()),
  (130983, 130900, '黄骅市', 4, '1', '1', NOW(), NOW()),
  (130984, 130900, '河间市', 4, '1', '1', NOW(), NOW()),
  (131002, 131000, '安次区', 4, '1', '1', NOW(), NOW()),
  (131003, 131000, '广阳区', 4, '1', '1', NOW(), NOW()),
  (131022, 131000, '固安县', 4, '1', '1', NOW(), NOW()),
  (131023, 131000, '永清县', 4, '1', '1', NOW(), NOW()),
  (131024, 131000, '香河县', 4, '1', '1', NOW(), NOW()),
  (131025, 131000, '大城县', 4, '1', '1', NOW(), NOW()),
  (131026, 131000, '文安县', 4, '1', '1', NOW(), NOW()),
  (131028, 131000, '大厂回族自治县', 4, '1', '1', NOW(), NOW()),
  (131071, 131000, '廊坊经济技术开发区', 4, '1', '1', NOW(), NOW()),
  (131081, 131000, '霸州市', 4, '1', '1', NOW(), NOW()),
  (131082, 131000, '三河市', 4, '1', '1', NOW(), NOW()),
  (131102, 131100, '桃城区', 4, '1', '1', NOW(), NOW()),
  (131103, 131100, '冀州区', 4, '1', '1', NOW(), NOW()),
  (131121, 131100, '枣强县', 4, '1', '1', NOW(), NOW()),
  (131122, 131100, '武邑县', 4, '1', '1', NOW(), NOW()),
  (131123, 131100, '武强县', 4, '1', '1', NOW(), NOW()),
  (131124, 131100, '饶阳县', 4, '1', '1', NOW(), NOW()),
  (131125, 131100, '安平县', 4, '1', '1', NOW(), NOW()),
  (131126, 131100, '故城县', 4, '1', '1', NOW(), NOW()),
  (131127, 131100, '景县', 4, '1', '1', NOW(), NOW()),
  (131128, 131100, '阜城县', 4, '1', '1', NOW(), NOW()),
  (131171, 131100, '河北衡水高新技术产业开发区', 4, '1', '1', NOW(), NOW()),
  (131172, 131100, '衡水滨湖新区', 4, '1', '1', NOW(), NOW()),
  (131182, 131100, '深州市', 4, '1', '1', NOW(), NOW()),
  (140105, 140100, '小店区', 4, '1', '1', NOW(), NOW()),
  (140106, 140100, '迎泽区', 4, '1', '1', NOW(), NOW()),
  (140107, 140100, '杏花岭区', 4, '1', '1', NOW(), NOW()),
  (140108, 140100, '尖草坪区', 4, '1', '1', NOW(), NOW()),
  (140109, 140100, '万柏林区', 4, '1', '1', NOW(), NOW()),
  (140110, 140100, '晋源区', 4, '1', '1', NOW(), NOW()),
  (140121, 140100, '清徐县', 4, '1', '1', NOW(), NOW()),
  (140122, 140100, '阳曲县', 4, '1', '1', NOW(), NOW()),
  (140123, 140100, '娄烦县', 4, '1', '1', NOW(), NOW()),
  (140171, 140100, '山西转型综合改革示范区', 4, '1', '1', NOW(), NOW()),
  (140181, 140100, '古交市', 4, '1', '1', NOW(), NOW()),
  (140212, 140200, '新荣区', 4, '1', '1', NOW(), NOW()),
  (140213, 140200, '平城区', 4, '1', '1', NOW(), NOW()),
  (140214, 140200, '云冈区', 4, '1', '1', NOW(), NOW()),
  (140215, 140200, '云州区', 4, '1', '1', NOW(), NOW()),
  (140221, 140200, '阳高县', 4, '1', '1', NOW(), NOW()),
  (140222, 140200, '天镇县', 4, '1', '1', NOW(), NOW()),
  (140223, 140200, '广灵县', 4, '1', '1', NOW(), NOW()),
  (140224, 140200, '灵丘县', 4, '1', '1', NOW(), NOW()),
  (140225, 140200, '浑源县', 4, '1', '1', NOW(), NOW()),
  (140226, 140200, '左云县', 4, '1', '1', NOW(), NOW()),
  (140271, 140200, '山西大同经济开发区', 4, '1', '1', NOW(), NOW()),
  (140302, 140300, '城区', 4, '1', '1', NOW(), NOW()),
  (140303, 140300, '矿区', 4, '1', '1', NOW(), NOW()),
  (140311, 140300, '郊区', 4, '1', '1', NOW(), NOW()),
  (140321, 140300, '平定县', 4, '1', '1', NOW(), NOW()),
  (140322, 140300, '盂县', 4, '1', '1', NOW(), NOW()),
  (140403, 140400, '潞州区', 4, '1', '1', NOW(), NOW()),
  (140404, 140400, '上党区', 4, '1', '1', NOW(), NOW()),
  (140405, 140400, '屯留区', 4, '1', '1', NOW(), NOW()),
  (140406, 140400, '潞城区', 4, '1', '1', NOW(), NOW()),
  (140423, 140400, '襄垣县', 4, '1', '1', NOW(), NOW()),
  (140425, 140400, '平顺县', 4, '1', '1', NOW(), NOW()),
  (140426, 140400, '黎城县', 4, '1', '1', NOW(), NOW()),
  (140427, 140400, '壶关县', 4, '1', '1', NOW(), NOW()),
  (140428, 140400, '长子县', 4, '1', '1', NOW(), NOW()),
  (140429, 140400, '武乡县', 4, '1', '1', NOW(), NOW()),
  (140430, 140400, '沁县', 4, '1', '1', NOW(), NOW()),
  (140431, 140400, '沁源县', 4, '1', '1', NOW(), NOW()),
  (140471, 140400, '山西长治高新技术产业园区', 4, '1', '1', NOW(), NOW()),
  (140502, 140500, '城区', 4, '1', '1', NOW(), NOW()),
  (140521, 140500, '沁水县', 4, '1', '1', NOW(), NOW()),
  (140522, 140500, '阳城县', 4, '1', '1', NOW(), NOW()),
  (140524, 140500, '陵川县', 4, '1', '1', NOW(), NOW()),
  (140525, 140500, '泽州县', 4, '1', '1', NOW(), NOW()),
  (140581, 140500, '高平市', 4, '1', '1', NOW(), NOW()),
  (140602, 140600, '朔城区', 4, '1', '1', NOW(), NOW()),
  (140603, 140600, '平鲁区', 4, '1', '1', NOW(), NOW()),
  (140621, 140600, '山阴县', 4, '1', '1', NOW(), NOW()),
  (140622, 140600, '应县', 4, '1', '1', NOW(), NOW()),
  (140623, 140600, '右玉县', 4, '1', '1', NOW(), NOW()),
  (140671, 140600, '山西朔州经济开发区', 4, '1', '1', NOW(), NOW()),
  (140681, 140600, '怀仁市', 4, '1', '1', NOW(), NOW()),
  (140702, 140700, '榆次区', 4, '1', '1', NOW(), NOW()),
  (140703, 140700, '太谷区', 4, '1', '1', NOW(), NOW()),
  (140721, 140700, '榆社县', 4, '1', '1', NOW(), NOW()),
  (140722, 140700, '左权县', 4, '1', '1', NOW(), NOW()),
  (140723, 140700, '和顺县', 4, '1', '1', NOW(), NOW()),
  (140724, 140700, '昔阳县', 4, '1', '1', NOW(), NOW()),
  (140725, 140700, '寿阳县', 4, '1', '1', NOW(), NOW()),
  (140727, 140700, '祁县', 4, '1', '1', NOW(), NOW()),
  (140728, 140700, '平遥县', 4, '1', '1', NOW(), NOW()),
  (140729, 140700, '灵石县', 4, '1', '1', NOW(), NOW()),
  (140781, 140700, '介休市', 4, '1', '1', NOW(), NOW()),
  (140802, 140800, '盐湖区', 4, '1', '1', NOW(), NOW()),
  (140821, 140800, '临猗县', 4, '1', '1', NOW(), NOW()),
  (140822, 140800, '万荣县', 4, '1', '1', NOW(), NOW()),
  (140823, 140800, '闻喜县', 4, '1', '1', NOW(), NOW()),
  (140824, 140800, '稷山县', 4, '1', '1', NOW(), NOW()),
  (140825, 140800, '新绛县', 4, '1', '1', NOW(), NOW()),
  (140826, 140800, '绛县', 4, '1', '1', NOW(), NOW()),
  (140827, 140800, '垣曲县', 4, '1', '1', NOW(), NOW()),
  (140828, 140800, '夏县', 4, '1', '1', NOW(), NOW()),
  (140829, 140800, '平陆县', 4, '1', '1', NOW(), NOW()),
  (140830, 140800, '芮城县', 4, '1', '1', NOW(), NOW()),
  (140881, 140800, '永济市', 4, '1', '1', NOW(), NOW()),
  (140882, 140800, '河津市', 4, '1', '1', NOW(), NOW()),
  (140902, 140900, '忻府区', 4, '1', '1', NOW(), NOW()),
  (140921, 140900, '定襄县', 4, '1', '1', NOW(), NOW()),
  (140922, 140900, '五台县', 4, '1', '1', NOW(), NOW()),
  (140923, 140900, '代县', 4, '1', '1', NOW(), NOW()),
  (140924, 140900, '繁峙县', 4, '1', '1', NOW(), NOW()),
  (140925, 140900, '宁武县', 4, '1', '1', NOW(), NOW()),
  (140926, 140900, '静乐县', 4, '1', '1', NOW(), NOW()),
  (140927, 140900, '神池县', 4, '1', '1', NOW(), NOW()),
  (140928, 140900, '五寨县', 4, '1', '1', NOW(), NOW()),
  (140929, 140900, '岢岚县', 4, '1', '1', NOW(), NOW()),
  (140930, 140900, '河曲县', 4, '1', '1', NOW(), NOW()),
  (140931, 140900, '保德县', 4, '1', '1', NOW(), NOW()),
  (140932, 140900, '偏关县', 4, '1', '1', NOW(), NOW()),
  (140971, 140900, '五台山风景名胜区', 4, '1', '1', NOW(), NOW()),
  (140981, 140900, '原平市', 4, '1', '1', NOW(), NOW()),
  (141002, 141000, '尧都区', 4, '1', '1', NOW(), NOW()),
  (141021, 141000, '曲沃县', 4, '1', '1', NOW(), NOW()),
  (141022, 141000, '翼城县', 4, '1', '1', NOW(), NOW()),
  (141023, 141000, '襄汾县', 4, '1', '1', NOW(), NOW()),
  (141024, 141000, '洪洞县', 4, '1', '1', NOW(), NOW()),
  (141025, 141000, '古县', 4, '1', '1', NOW(), NOW()),
  (141026, 141000, '安泽县', 4, '1', '1', NOW(), NOW()),
  (141027, 141000, '浮山县', 4, '1', '1', NOW(), NOW()),
  (141028, 141000, '吉县', 4, '1', '1', NOW(), NOW()),
  (141029, 141000, '乡宁县', 4, '1', '1', NOW(), NOW()),
  (141030, 141000, '大宁县', 4, '1', '1', NOW(), NOW()),
  (141031, 141000, '隰县', 4, '1', '1', NOW(), NOW()),
  (141032, 141000, '永和县', 4, '1', '1', NOW(), NOW()),
  (141033, 141000, '蒲县', 4, '1', '1', NOW(), NOW()),
  (141034, 141000, '汾西县', 4, '1', '1', NOW(), NOW()),
  (141081, 141000, '侯马市', 4, '1', '1', NOW(), NOW()),
  (141082, 141000, '霍州市', 4, '1', '1', NOW(), NOW()),
  (141102, 141100, '离石区', 4, '1', '1', NOW(), NOW()),
  (141121, 141100, '文水县', 4, '1', '1', NOW(), NOW()),
  (141122, 141100, '交城县', 4, '1', '1', NOW(), NOW()),
  (141123, 141100, '兴县', 4, '1', '1', NOW(), NOW()),
  (141124, 141100, '临县', 4, '1', '1', NOW(), NOW()),
  (141125, 141100, '柳林县', 4, '1', '1', NOW(), NOW()),
  (141126, 141100, '石楼县', 4, '1', '1', NOW(), NOW()),
  (141127, 141100, '岚县', 4, '1', '1', NOW(), NOW()),
  (141128, 141100, '方山县', 4, '1', '1', NOW(), NOW()),
  (141129, 141100, '中阳县', 4, '1', '1', NOW(), NOW()),
  (141130, 141100, '交口县', 4, '1', '1', NOW(), NOW()),
  (141181, 141100, '孝义市', 4, '1', '1', NOW(), NOW()),
  (141182, 141100, '汾阳市', 4, '1', '1', NOW(), NOW()),
  (150102, 150100, '新城区', 4, '1', '1', NOW(), NOW()),
  (150103, 150100, '回民区', 4, '1', '1', NOW(), NOW()),
  (150104, 150100, '玉泉区', 4, '1', '1', NOW(), NOW()),
  (150105, 150100, '赛罕区', 4, '1', '1', NOW(), NOW()),
  (150121, 150100, '土默特左旗', 4, '1', '1', NOW(), NOW());
INSERT INTO `platform_area` (`id`, `parent_id`, `name`, `type`, `creator`, `updater`, `create_time`, `update_time`) VALUES
  (150122, 150100, '托克托县', 4, '1', '1', NOW(), NOW()),
  (150123, 150100, '和林格尔县', 4, '1', '1', NOW(), NOW()),
  (150124, 150100, '清水河县', 4, '1', '1', NOW(), NOW()),
  (150125, 150100, '武川县', 4, '1', '1', NOW(), NOW()),
  (150172, 150100, '呼和浩特经济技术开发区', 4, '1', '1', NOW(), NOW()),
  (150202, 150200, '东河区', 4, '1', '1', NOW(), NOW()),
  (150203, 150200, '昆都仑区', 4, '1', '1', NOW(), NOW()),
  (150204, 150200, '青山区', 4, '1', '1', NOW(), NOW()),
  (150205, 150200, '石拐区', 4, '1', '1', NOW(), NOW()),
  (150206, 150200, '白云鄂博矿区', 4, '1', '1', NOW(), NOW()),
  (150207, 150200, '九原区', 4, '1', '1', NOW(), NOW()),
  (150221, 150200, '土默特右旗', 4, '1', '1', NOW(), NOW()),
  (150222, 150200, '固阳县', 4, '1', '1', NOW(), NOW()),
  (150223, 150200, '达尔罕茂明安联合旗', 4, '1', '1', NOW(), NOW()),
  (150271, 150200, '包头稀土高新技术产业开发区', 4, '1', '1', NOW(), NOW()),
  (150302, 150300, '海勃湾区', 4, '1', '1', NOW(), NOW()),
  (150303, 150300, '海南区', 4, '1', '1', NOW(), NOW()),
  (150304, 150300, '乌达区', 4, '1', '1', NOW(), NOW()),
  (150402, 150400, '红山区', 4, '1', '1', NOW(), NOW()),
  (150403, 150400, '元宝山区', 4, '1', '1', NOW(), NOW()),
  (150404, 150400, '松山区', 4, '1', '1', NOW(), NOW()),
  (150421, 150400, '阿鲁科尔沁旗', 4, '1', '1', NOW(), NOW()),
  (150422, 150400, '巴林左旗', 4, '1', '1', NOW(), NOW()),
  (150423, 150400, '巴林右旗', 4, '1', '1', NOW(), NOW()),
  (150424, 150400, '林西县', 4, '1', '1', NOW(), NOW()),
  (150425, 150400, '克什克腾旗', 4, '1', '1', NOW(), NOW()),
  (150426, 150400, '翁牛特旗', 4, '1', '1', NOW(), NOW()),
  (150428, 150400, '喀喇沁旗', 4, '1', '1', NOW(), NOW()),
  (150429, 150400, '宁城县', 4, '1', '1', NOW(), NOW()),
  (150430, 150400, '敖汉旗', 4, '1', '1', NOW(), NOW()),
  (150502, 150500, '科尔沁区', 4, '1', '1', NOW(), NOW()),
  (150521, 150500, '科尔沁左翼中旗', 4, '1', '1', NOW(), NOW()),
  (150522, 150500, '科尔沁左翼后旗', 4, '1', '1', NOW(), NOW()),
  (150523, 150500, '开鲁县', 4, '1', '1', NOW(), NOW()),
  (150524, 150500, '库伦旗', 4, '1', '1', NOW(), NOW()),
  (150525, 150500, '奈曼旗', 4, '1', '1', NOW(), NOW()),
  (150526, 150500, '扎鲁特旗', 4, '1', '1', NOW(), NOW()),
  (150571, 150500, '通辽经济技术开发区', 4, '1', '1', NOW(), NOW()),
  (150581, 150500, '霍林郭勒市', 4, '1', '1', NOW(), NOW()),
  (150602, 150600, '东胜区', 4, '1', '1', NOW(), NOW()),
  (150603, 150600, '康巴什区', 4, '1', '1', NOW(), NOW()),
  (150621, 150600, '达拉特旗', 4, '1', '1', NOW(), NOW()),
  (150622, 150600, '准格尔旗', 4, '1', '1', NOW(), NOW()),
  (150623, 150600, '鄂托克前旗', 4, '1', '1', NOW(), NOW()),
  (150624, 150600, '鄂托克旗', 4, '1', '1', NOW(), NOW()),
  (150625, 150600, '杭锦旗', 4, '1', '1', NOW(), NOW()),
  (150626, 150600, '乌审旗', 4, '1', '1', NOW(), NOW()),
  (150627, 150600, '伊金霍洛旗', 4, '1', '1', NOW(), NOW()),
  (150702, 150700, '海拉尔区', 4, '1', '1', NOW(), NOW()),
  (150703, 150700, '扎赉诺尔区', 4, '1', '1', NOW(), NOW()),
  (150721, 150700, '阿荣旗', 4, '1', '1', NOW(), NOW()),
  (150722, 150700, '莫力达瓦达斡尔族自治旗', 4, '1', '1', NOW(), NOW()),
  (150723, 150700, '鄂伦春自治旗', 4, '1', '1', NOW(), NOW()),
  (150724, 150700, '鄂温克族自治旗', 4, '1', '1', NOW(), NOW()),
  (150725, 150700, '陈巴尔虎旗', 4, '1', '1', NOW(), NOW()),
  (150726, 150700, '新巴尔虎左旗', 4, '1', '1', NOW(), NOW()),
  (150727, 150700, '新巴尔虎右旗', 4, '1', '1', NOW(), NOW()),
  (150781, 150700, '满洲里市', 4, '1', '1', NOW(), NOW()),
  (150782, 150700, '牙克石市', 4, '1', '1', NOW(), NOW()),
  (150783, 150700, '扎兰屯市', 4, '1', '1', NOW(), NOW()),
  (150784, 150700, '额尔古纳市', 4, '1', '1', NOW(), NOW()),
  (150785, 150700, '根河市', 4, '1', '1', NOW(), NOW()),
  (150802, 150800, '临河区', 4, '1', '1', NOW(), NOW()),
  (150821, 150800, '五原县', 4, '1', '1', NOW(), NOW()),
  (150822, 150800, '磴口县', 4, '1', '1', NOW(), NOW()),
  (150823, 150800, '乌拉特前旗', 4, '1', '1', NOW(), NOW()),
  (150824, 150800, '乌拉特中旗', 4, '1', '1', NOW(), NOW()),
  (150825, 150800, '乌拉特后旗', 4, '1', '1', NOW(), NOW()),
  (150826, 150800, '杭锦后旗', 4, '1', '1', NOW(), NOW()),
  (150902, 150900, '集宁区', 4, '1', '1', NOW(), NOW()),
  (150921, 150900, '卓资县', 4, '1', '1', NOW(), NOW()),
  (150922, 150900, '化德县', 4, '1', '1', NOW(), NOW()),
  (150923, 150900, '商都县', 4, '1', '1', NOW(), NOW()),
  (150924, 150900, '兴和县', 4, '1', '1', NOW(), NOW()),
  (150925, 150900, '凉城县', 4, '1', '1', NOW(), NOW()),
  (150926, 150900, '察哈尔右翼前旗', 4, '1', '1', NOW(), NOW()),
  (150927, 150900, '察哈尔右翼中旗', 4, '1', '1', NOW(), NOW()),
  (150928, 150900, '察哈尔右翼后旗', 4, '1', '1', NOW(), NOW()),
  (150929, 150900, '四子王旗', 4, '1', '1', NOW(), NOW()),
  (150981, 150900, '丰镇市', 4, '1', '1', NOW(), NOW()),
  (152201, 152200, '乌兰浩特市', 4, '1', '1', NOW(), NOW()),
  (152202, 152200, '阿尔山市', 4, '1', '1', NOW(), NOW()),
  (152221, 152200, '科尔沁右翼前旗', 4, '1', '1', NOW(), NOW()),
  (152222, 152200, '科尔沁右翼中旗', 4, '1', '1', NOW(), NOW()),
  (152223, 152200, '扎赉特旗', 4, '1', '1', NOW(), NOW()),
  (152224, 152200, '突泉县', 4, '1', '1', NOW(), NOW()),
  (152501, 152500, '二连浩特市', 4, '1', '1', NOW(), NOW()),
  (152502, 152500, '锡林浩特市', 4, '1', '1', NOW(), NOW()),
  (152522, 152500, '阿巴嘎旗', 4, '1', '1', NOW(), NOW()),
  (152523, 152500, '苏尼特左旗', 4, '1', '1', NOW(), NOW()),
  (152524, 152500, '苏尼特右旗', 4, '1', '1', NOW(), NOW()),
  (152525, 152500, '东乌珠穆沁旗', 4, '1', '1', NOW(), NOW()),
  (152526, 152500, '西乌珠穆沁旗', 4, '1', '1', NOW(), NOW()),
  (152527, 152500, '太仆寺旗', 4, '1', '1', NOW(), NOW()),
  (152528, 152500, '镶黄旗', 4, '1', '1', NOW(), NOW()),
  (152529, 152500, '正镶白旗', 4, '1', '1', NOW(), NOW()),
  (152530, 152500, '正蓝旗', 4, '1', '1', NOW(), NOW()),
  (152531, 152500, '多伦县', 4, '1', '1', NOW(), NOW()),
  (152571, 152500, '乌拉盖管委会', 4, '1', '1', NOW(), NOW()),
  (152921, 152900, '阿拉善左旗', 4, '1', '1', NOW(), NOW()),
  (152922, 152900, '阿拉善右旗', 4, '1', '1', NOW(), NOW()),
  (152923, 152900, '额济纳旗', 4, '1', '1', NOW(), NOW()),
  (152971, 152900, '内蒙古阿拉善高新技术产业开发区', 4, '1', '1', NOW(), NOW()),
  (210102, 210100, '和平区', 4, '1', '1', NOW(), NOW()),
  (210103, 210100, '沈河区', 4, '1', '1', NOW(), NOW()),
  (210104, 210100, '大东区', 4, '1', '1', NOW(), NOW()),
  (210105, 210100, '皇姑区', 4, '1', '1', NOW(), NOW()),
  (210106, 210100, '铁西区', 4, '1', '1', NOW(), NOW()),
  (210111, 210100, '苏家屯区', 4, '1', '1', NOW(), NOW()),
  (210112, 210100, '浑南区', 4, '1', '1', NOW(), NOW()),
  (210113, 210100, '沈北新区', 4, '1', '1', NOW(), NOW()),
  (210114, 210100, '于洪区', 4, '1', '1', NOW(), NOW()),
  (210115, 210100, '辽中区', 4, '1', '1', NOW(), NOW()),
  (210123, 210100, '康平县', 4, '1', '1', NOW(), NOW()),
  (210124, 210100, '法库县', 4, '1', '1', NOW(), NOW()),
  (210181, 210100, '新民市', 4, '1', '1', NOW(), NOW()),
  (210202, 210200, '中山区', 4, '1', '1', NOW(), NOW()),
  (210203, 210200, '西岗区', 4, '1', '1', NOW(), NOW()),
  (210204, 210200, '沙河口区', 4, '1', '1', NOW(), NOW()),
  (210211, 210200, '甘井子区', 4, '1', '1', NOW(), NOW()),
  (210212, 210200, '旅顺口区', 4, '1', '1', NOW(), NOW()),
  (210213, 210200, '金州区', 4, '1', '1', NOW(), NOW()),
  (210214, 210200, '普兰店区', 4, '1', '1', NOW(), NOW()),
  (210224, 210200, '长海县', 4, '1', '1', NOW(), NOW()),
  (210281, 210200, '瓦房店市', 4, '1', '1', NOW(), NOW()),
  (210283, 210200, '庄河市', 4, '1', '1', NOW(), NOW()),
  (210302, 210300, '铁东区', 4, '1', '1', NOW(), NOW()),
  (210303, 210300, '铁西区', 4, '1', '1', NOW(), NOW()),
  (210304, 210300, '立山区', 4, '1', '1', NOW(), NOW()),
  (210311, 210300, '千山区', 4, '1', '1', NOW(), NOW()),
  (210321, 210300, '台安县', 4, '1', '1', NOW(), NOW()),
  (210323, 210300, '岫岩满族自治县', 4, '1', '1', NOW(), NOW()),
  (210381, 210300, '海城市', 4, '1', '1', NOW(), NOW()),
  (210402, 210400, '新抚区', 4, '1', '1', NOW(), NOW()),
  (210403, 210400, '东洲区', 4, '1', '1', NOW(), NOW()),
  (210404, 210400, '望花区', 4, '1', '1', NOW(), NOW()),
  (210411, 210400, '顺城区', 4, '1', '1', NOW(), NOW()),
  (210421, 210400, '抚顺县', 4, '1', '1', NOW(), NOW()),
  (210422, 210400, '新宾满族自治县', 4, '1', '1', NOW(), NOW()),
  (210423, 210400, '清原满族自治县', 4, '1', '1', NOW(), NOW()),
  (210502, 210500, '平山区', 4, '1', '1', NOW(), NOW()),
  (210503, 210500, '溪湖区', 4, '1', '1', NOW(), NOW()),
  (210504, 210500, '明山区', 4, '1', '1', NOW(), NOW()),
  (210505, 210500, '南芬区', 4, '1', '1', NOW(), NOW()),
  (210521, 210500, '本溪满族自治县', 4, '1', '1', NOW(), NOW()),
  (210522, 210500, '桓仁满族自治县', 4, '1', '1', NOW(), NOW()),
  (210602, 210600, '元宝区', 4, '1', '1', NOW(), NOW()),
  (210603, 210600, '振兴区', 4, '1', '1', NOW(), NOW()),
  (210604, 210600, '振安区', 4, '1', '1', NOW(), NOW()),
  (210624, 210600, '宽甸满族自治县', 4, '1', '1', NOW(), NOW()),
  (210681, 210600, '东港市', 4, '1', '1', NOW(), NOW()),
  (210682, 210600, '凤城市', 4, '1', '1', NOW(), NOW()),
  (210702, 210700, '古塔区', 4, '1', '1', NOW(), NOW()),
  (210703, 210700, '凌河区', 4, '1', '1', NOW(), NOW()),
  (210711, 210700, '太和区', 4, '1', '1', NOW(), NOW()),
  (210726, 210700, '黑山县', 4, '1', '1', NOW(), NOW()),
  (210727, 210700, '义县', 4, '1', '1', NOW(), NOW()),
  (210781, 210700, '凌海市', 4, '1', '1', NOW(), NOW()),
  (210782, 210700, '北镇市', 4, '1', '1', NOW(), NOW()),
  (210802, 210800, '站前区', 4, '1', '1', NOW(), NOW()),
  (210803, 210800, '西市区', 4, '1', '1', NOW(), NOW()),
  (210804, 210800, '鲅鱼圈区', 4, '1', '1', NOW(), NOW()),
  (210811, 210800, '老边区', 4, '1', '1', NOW(), NOW()),
  (210881, 210800, '盖州市', 4, '1', '1', NOW(), NOW()),
  (210882, 210800, '大石桥市', 4, '1', '1', NOW(), NOW()),
  (210902, 210900, '海州区', 4, '1', '1', NOW(), NOW()),
  (210903, 210900, '新邱区', 4, '1', '1', NOW(), NOW()),
  (210904, 210900, '太平区', 4, '1', '1', NOW(), NOW()),
  (210905, 210900, '清河门区', 4, '1', '1', NOW(), NOW()),
  (210911, 210900, '细河区', 4, '1', '1', NOW(), NOW()),
  (210921, 210900, '阜新蒙古族自治县', 4, '1', '1', NOW(), NOW()),
  (210922, 210900, '彰武县', 4, '1', '1', NOW(), NOW()),
  (211002, 211000, '白塔区', 4, '1', '1', NOW(), NOW()),
  (211003, 211000, '文圣区', 4, '1', '1', NOW(), NOW()),
  (211004, 211000, '宏伟区', 4, '1', '1', NOW(), NOW()),
  (211005, 211000, '弓长岭区', 4, '1', '1', NOW(), NOW()),
  (211011, 211000, '太子河区', 4, '1', '1', NOW(), NOW()),
  (211021, 211000, '辽阳县', 4, '1', '1', NOW(), NOW()),
  (211081, 211000, '灯塔市', 4, '1', '1', NOW(), NOW()),
  (211102, 211100, '双台子区', 4, '1', '1', NOW(), NOW()),
  (211103, 211100, '兴隆台区', 4, '1', '1', NOW(), NOW()),
  (211104, 211100, '大洼区', 4, '1', '1', NOW(), NOW()),
  (211122, 211100, '盘山县', 4, '1', '1', NOW(), NOW()),
  (211202, 211200, '银州区', 4, '1', '1', NOW(), NOW()),
  (211204, 211200, '清河区', 4, '1', '1', NOW(), NOW()),
  (211221, 211200, '铁岭县', 4, '1', '1', NOW(), NOW()),
  (211223, 211200, '西丰县', 4, '1', '1', NOW(), NOW()),
  (211224, 211200, '昌图县', 4, '1', '1', NOW(), NOW()),
  (211281, 211200, '调兵山市', 4, '1', '1', NOW(), NOW()),
  (211282, 211200, '开原市', 4, '1', '1', NOW(), NOW()),
  (211302, 211300, '双塔区', 4, '1', '1', NOW(), NOW()),
  (211303, 211300, '龙城区', 4, '1', '1', NOW(), NOW()),
  (211321, 211300, '朝阳县', 4, '1', '1', NOW(), NOW()),
  (211322, 211300, '建平县', 4, '1', '1', NOW(), NOW()),
  (211324, 211300, '喀喇沁左翼蒙古族自治县', 4, '1', '1', NOW(), NOW()),
  (211381, 211300, '北票市', 4, '1', '1', NOW(), NOW()),
  (211382, 211300, '凌源市', 4, '1', '1', NOW(), NOW()),
  (211402, 211400, '连山区', 4, '1', '1', NOW(), NOW()),
  (211403, 211400, '龙港区', 4, '1', '1', NOW(), NOW()),
  (211404, 211400, '南票区', 4, '1', '1', NOW(), NOW()),
  (211421, 211400, '绥中县', 4, '1', '1', NOW(), NOW()),
  (211422, 211400, '建昌县', 4, '1', '1', NOW(), NOW()),
  (211481, 211400, '兴城市', 4, '1', '1', NOW(), NOW()),
  (220102, 220100, '南关区', 4, '1', '1', NOW(), NOW()),
  (220103, 220100, '宽城区', 4, '1', '1', NOW(), NOW()),
  (220104, 220100, '朝阳区', 4, '1', '1', NOW(), NOW()),
  (220105, 220100, '二道区', 4, '1', '1', NOW(), NOW()),
  (220106, 220100, '绿园区', 4, '1', '1', NOW(), NOW()),
  (220112, 220100, '双阳区', 4, '1', '1', NOW(), NOW()),
  (220113, 220100, '九台区', 4, '1', '1', NOW(), NOW()),
  (220122, 220100, '农安县', 4, '1', '1', NOW(), NOW()),
  (220171, 220100, '长春经济技术开发区', 4, '1', '1', NOW(), NOW()),
  (220172, 220100, '长春净月高新技术产业开发区', 4, '1', '1', NOW(), NOW()),
  (220173, 220100, '长春高新技术产业开发区', 4, '1', '1', NOW(), NOW()),
  (220174, 220100, '长春汽车经济技术开发区', 4, '1', '1', NOW(), NOW()),
  (220182, 220100, '榆树市', 4, '1', '1', NOW(), NOW()),
  (220183, 220100, '德惠市', 4, '1', '1', NOW(), NOW()),
  (220184, 220100, '公主岭市', 4, '1', '1', NOW(), NOW()),
  (220202, 220200, '昌邑区', 4, '1', '1', NOW(), NOW()),
  (220203, 220200, '龙潭区', 4, '1', '1', NOW(), NOW()),
  (220204, 220200, '船营区', 4, '1', '1', NOW(), NOW()),
  (220211, 220200, '丰满区', 4, '1', '1', NOW(), NOW()),
  (220221, 220200, '永吉县', 4, '1', '1', NOW(), NOW()),
  (220271, 220200, '吉林经济开发区', 4, '1', '1', NOW(), NOW()),
  (220272, 220200, '吉林高新技术产业开发区', 4, '1', '1', NOW(), NOW()),
  (220273, 220200, '吉林中国新加坡食品区', 4, '1', '1', NOW(), NOW()),
  (220281, 220200, '蛟河市', 4, '1', '1', NOW(), NOW()),
  (220282, 220200, '桦甸市', 4, '1', '1', NOW(), NOW()),
  (220283, 220200, '舒兰市', 4, '1', '1', NOW(), NOW()),
  (220284, 220200, '磐石市', 4, '1', '1', NOW(), NOW()),
  (220302, 220300, '铁西区', 4, '1', '1', NOW(), NOW()),
  (220303, 220300, '铁东区', 4, '1', '1', NOW(), NOW()),
  (220322, 220300, '梨树县', 4, '1', '1', NOW(), NOW()),
  (220323, 220300, '伊通满族自治县', 4, '1', '1', NOW(), NOW()),
  (220382, 220300, '双辽市', 4, '1', '1', NOW(), NOW()),
  (220402, 220400, '龙山区', 4, '1', '1', NOW(), NOW()),
  (220403, 220400, '西安区', 4, '1', '1', NOW(), NOW()),
  (220421, 220400, '东丰县', 4, '1', '1', NOW(), NOW()),
  (220422, 220400, '东辽县', 4, '1', '1', NOW(), NOW()),
  (220502, 220500, '东昌区', 4, '1', '1', NOW(), NOW()),
  (220503, 220500, '二道江区', 4, '1', '1', NOW(), NOW()),
  (220521, 220500, '通化县', 4, '1', '1', NOW(), NOW()),
  (220523, 220500, '辉南县', 4, '1', '1', NOW(), NOW()),
  (220524, 220500, '柳河县', 4, '1', '1', NOW(), NOW()),
  (220581, 220500, '梅河口市', 4, '1', '1', NOW(), NOW()),
  (220582, 220500, '集安市', 4, '1', '1', NOW(), NOW()),
  (220602, 220600, '浑江区', 4, '1', '1', NOW(), NOW()),
  (220605, 220600, '江源区', 4, '1', '1', NOW(), NOW()),
  (220621, 220600, '抚松县', 4, '1', '1', NOW(), NOW()),
  (220622, 220600, '靖宇县', 4, '1', '1', NOW(), NOW()),
  (220623, 220600, '长白朝鲜族自治县', 4, '1', '1', NOW(), NOW()),
  (220681, 220600, '临江市', 4, '1', '1', NOW(), NOW()),
  (220702, 220700, '宁江区', 4, '1', '1', NOW(), NOW()),
  (220721, 220700, '前郭尔罗斯蒙古族自治县', 4, '1', '1', NOW(), NOW()),
  (220722, 220700, '长岭县', 4, '1', '1', NOW(), NOW()),
  (220723, 220700, '乾安县', 4, '1', '1', NOW(), NOW()),
  (220771, 220700, '吉林松原经济开发区', 4, '1', '1', NOW(), NOW()),
  (220781, 220700, '扶余市', 4, '1', '1', NOW(), NOW()),
  (220802, 220800, '洮北区', 4, '1', '1', NOW(), NOW()),
  (220821, 220800, '镇赉县', 4, '1', '1', NOW(), NOW()),
  (220822, 220800, '通榆县', 4, '1', '1', NOW(), NOW()),
  (220871, 220800, '吉林白城经济开发区', 4, '1', '1', NOW(), NOW()),
  (220881, 220800, '洮南市', 4, '1', '1', NOW(), NOW()),
  (220882, 220800, '大安市', 4, '1', '1', NOW(), NOW()),
  (222401, 222400, '延吉市', 4, '1', '1', NOW(), NOW()),
  (222402, 222400, '图们市', 4, '1', '1', NOW(), NOW()),
  (222403, 222400, '敦化市', 4, '1', '1', NOW(), NOW()),
  (222404, 222400, '珲春市', 4, '1', '1', NOW(), NOW()),
  (222405, 222400, '龙井市', 4, '1', '1', NOW(), NOW()),
  (222406, 222400, '和龙市', 4, '1', '1', NOW(), NOW()),
  (222424, 222400, '汪清县', 4, '1', '1', NOW(), NOW()),
  (222426, 222400, '安图县', 4, '1', '1', NOW(), NOW()),
  (230102, 230100, '道里区', 4, '1', '1', NOW(), NOW()),
  (230103, 230100, '南岗区', 4, '1', '1', NOW(), NOW()),
  (230104, 230100, '道外区', 4, '1', '1', NOW(), NOW()),
  (230108, 230100, '平房区', 4, '1', '1', NOW(), NOW()),
  (230109, 230100, '松北区', 4, '1', '1', NOW(), NOW()),
  (230110, 230100, '香坊区', 4, '1', '1', NOW(), NOW()),
  (230111, 230100, '呼兰区', 4, '1', '1', NOW(), NOW()),
  (230112, 230100, '阿城区', 4, '1', '1', NOW(), NOW()),
  (230113, 230100, '双城区', 4, '1', '1', NOW(), NOW()),
  (230123, 230100, '依兰县', 4, '1', '1', NOW(), NOW()),
  (230124, 230100, '方正县', 4, '1', '1', NOW(), NOW()),
  (230125, 230100, '宾县', 4, '1', '1', NOW(), NOW()),
  (230126, 230100, '巴彦县', 4, '1', '1', NOW(), NOW()),
  (230127, 230100, '木兰县', 4, '1', '1', NOW(), NOW()),
  (230128, 230100, '通河县', 4, '1', '1', NOW(), NOW()),
  (230129, 230100, '延寿县', 4, '1', '1', NOW(), NOW()),
  (230183, 230100, '尚志市', 4, '1', '1', NOW(), NOW()),
  (230184, 230100, '五常市', 4, '1', '1', NOW(), NOW()),
  (230202, 230200, '龙沙区', 4, '1', '1', NOW(), NOW()),
  (230203, 230200, '建华区', 4, '1', '1', NOW(), NOW()),
  (230204, 230200, '铁锋区', 4, '1', '1', NOW(), NOW()),
  (230205, 230200, '昂昂溪区', 4, '1', '1', NOW(), NOW()),
  (230206, 230200, '富拉尔基区', 4, '1', '1', NOW(), NOW()),
  (230207, 230200, '碾子山区', 4, '1', '1', NOW(), NOW()),
  (230208, 230200, '梅里斯达斡尔族区', 4, '1', '1', NOW(), NOW()),
  (230221, 230200, '龙江县', 4, '1', '1', NOW(), NOW()),
  (230223, 230200, '依安县', 4, '1', '1', NOW(), NOW()),
  (230224, 230200, '泰来县', 4, '1', '1', NOW(), NOW()),
  (230225, 230200, '甘南县', 4, '1', '1', NOW(), NOW()),
  (230227, 230200, '富裕县', 4, '1', '1', NOW(), NOW()),
  (230229, 230200, '克山县', 4, '1', '1', NOW(), NOW()),
  (230230, 230200, '克东县', 4, '1', '1', NOW(), NOW()),
  (230231, 230200, '拜泉县', 4, '1', '1', NOW(), NOW()),
  (230281, 230200, '讷河市', 4, '1', '1', NOW(), NOW()),
  (230302, 230300, '鸡冠区', 4, '1', '1', NOW(), NOW()),
  (230303, 230300, '恒山区', 4, '1', '1', NOW(), NOW()),
  (230304, 230300, '滴道区', 4, '1', '1', NOW(), NOW()),
  (230305, 230300, '梨树区', 4, '1', '1', NOW(), NOW()),
  (230306, 230300, '城子河区', 4, '1', '1', NOW(), NOW()),
  (230307, 230300, '麻山区', 4, '1', '1', NOW(), NOW()),
  (230321, 230300, '鸡东县', 4, '1', '1', NOW(), NOW()),
  (230381, 230300, '虎林市', 4, '1', '1', NOW(), NOW()),
  (230382, 230300, '密山市', 4, '1', '1', NOW(), NOW()),
  (230402, 230400, '向阳区', 4, '1', '1', NOW(), NOW()),
  (230403, 230400, '工农区', 4, '1', '1', NOW(), NOW()),
  (230404, 230400, '南山区', 4, '1', '1', NOW(), NOW()),
  (230405, 230400, '兴安区', 4, '1', '1', NOW(), NOW()),
  (230406, 230400, '东山区', 4, '1', '1', NOW(), NOW()),
  (230407, 230400, '兴山区', 4, '1', '1', NOW(), NOW()),
  (230421, 230400, '萝北县', 4, '1', '1', NOW(), NOW()),
  (230422, 230400, '绥滨县', 4, '1', '1', NOW(), NOW()),
  (230502, 230500, '尖山区', 4, '1', '1', NOW(), NOW()),
  (230503, 230500, '岭东区', 4, '1', '1', NOW(), NOW()),
  (230505, 230500, '四方台区', 4, '1', '1', NOW(), NOW()),
  (230506, 230500, '宝山区', 4, '1', '1', NOW(), NOW()),
  (230521, 230500, '集贤县', 4, '1', '1', NOW(), NOW()),
  (230522, 230500, '友谊县', 4, '1', '1', NOW(), NOW()),
  (230523, 230500, '宝清县', 4, '1', '1', NOW(), NOW()),
  (230524, 230500, '饶河县', 4, '1', '1', NOW(), NOW()),
  (230602, 230600, '萨尔图区', 4, '1', '1', NOW(), NOW()),
  (230603, 230600, '龙凤区', 4, '1', '1', NOW(), NOW()),
  (230604, 230600, '让胡路区', 4, '1', '1', NOW(), NOW()),
  (230605, 230600, '红岗区', 4, '1', '1', NOW(), NOW()),
  (230606, 230600, '大同区', 4, '1', '1', NOW(), NOW()),
  (230621, 230600, '肇州县', 4, '1', '1', NOW(), NOW()),
  (230622, 230600, '肇源县', 4, '1', '1', NOW(), NOW()),
  (230623, 230600, '林甸县', 4, '1', '1', NOW(), NOW()),
  (230624, 230600, '杜尔伯特蒙古族自治县', 4, '1', '1', NOW(), NOW()),
  (230671, 230600, '大庆高新技术产业开发区', 4, '1', '1', NOW(), NOW()),
  (230717, 230700, '伊美区', 4, '1', '1', NOW(), NOW()),
  (230718, 230700, '乌翠区', 4, '1', '1', NOW(), NOW()),
  (230719, 230700, '友好区', 4, '1', '1', NOW(), NOW()),
  (230722, 230700, '嘉荫县', 4, '1', '1', NOW(), NOW()),
  (230723, 230700, '汤旺县', 4, '1', '1', NOW(), NOW()),
  (230724, 230700, '丰林县', 4, '1', '1', NOW(), NOW()),
  (230725, 230700, '大箐山县', 4, '1', '1', NOW(), NOW()),
  (230726, 230700, '南岔县', 4, '1', '1', NOW(), NOW()),
  (230751, 230700, '金林区', 4, '1', '1', NOW(), NOW()),
  (230781, 230700, '铁力市', 4, '1', '1', NOW(), NOW()),
  (230803, 230800, '向阳区', 4, '1', '1', NOW(), NOW()),
  (230804, 230800, '前进区', 4, '1', '1', NOW(), NOW()),
  (230805, 230800, '东风区', 4, '1', '1', NOW(), NOW()),
  (230811, 230800, '郊区', 4, '1', '1', NOW(), NOW()),
  (230822, 230800, '桦南县', 4, '1', '1', NOW(), NOW()),
  (230826, 230800, '桦川县', 4, '1', '1', NOW(), NOW()),
  (230828, 230800, '汤原县', 4, '1', '1', NOW(), NOW()),
  (230881, 230800, '同江市', 4, '1', '1', NOW(), NOW()),
  (230882, 230800, '富锦市', 4, '1', '1', NOW(), NOW()),
  (230883, 230800, '抚远市', 4, '1', '1', NOW(), NOW()),
  (230902, 230900, '新兴区', 4, '1', '1', NOW(), NOW()),
  (230903, 230900, '桃山区', 4, '1', '1', NOW(), NOW()),
  (230904, 230900, '茄子河区', 4, '1', '1', NOW(), NOW()),
  (230921, 230900, '勃利县', 4, '1', '1', NOW(), NOW()),
  (231002, 231000, '东安区', 4, '1', '1', NOW(), NOW()),
  (231003, 231000, '阳明区', 4, '1', '1', NOW(), NOW()),
  (231004, 231000, '爱民区', 4, '1', '1', NOW(), NOW()),
  (231005, 231000, '西安区', 4, '1', '1', NOW(), NOW()),
  (231025, 231000, '林口县', 4, '1', '1', NOW(), NOW()),
  (231071, 231000, '牡丹江经济技术开发区', 4, '1', '1', NOW(), NOW()),
  (231081, 231000, '绥芬河市', 4, '1', '1', NOW(), NOW()),
  (231083, 231000, '海林市', 4, '1', '1', NOW(), NOW()),
  (231084, 231000, '宁安市', 4, '1', '1', NOW(), NOW()),
  (231085, 231000, '穆棱市', 4, '1', '1', NOW(), NOW()),
  (231086, 231000, '东宁市', 4, '1', '1', NOW(), NOW()),
  (231102, 231100, '爱辉区', 4, '1', '1', NOW(), NOW()),
  (231123, 231100, '逊克县', 4, '1', '1', NOW(), NOW()),
  (231124, 231100, '孙吴县', 4, '1', '1', NOW(), NOW()),
  (231181, 231100, '北安市', 4, '1', '1', NOW(), NOW()),
  (231182, 231100, '五大连池市', 4, '1', '1', NOW(), NOW()),
  (231183, 231100, '嫩江市', 4, '1', '1', NOW(), NOW()),
  (231202, 231200, '北林区', 4, '1', '1', NOW(), NOW()),
  (231221, 231200, '望奎县', 4, '1', '1', NOW(), NOW()),
  (231222, 231200, '兰西县', 4, '1', '1', NOW(), NOW()),
  (231223, 231200, '青冈县', 4, '1', '1', NOW(), NOW()),
  (231224, 231200, '庆安县', 4, '1', '1', NOW(), NOW()),
  (231225, 231200, '明水县', 4, '1', '1', NOW(), NOW()),
  (231226, 231200, '绥棱县', 4, '1', '1', NOW(), NOW()),
  (231281, 231200, '安达市', 4, '1', '1', NOW(), NOW()),
  (231282, 231200, '肇东市', 4, '1', '1', NOW(), NOW()),
  (231283, 231200, '海伦市', 4, '1', '1', NOW(), NOW()),
  (232701, 232700, '漠河市', 4, '1', '1', NOW(), NOW()),
  (232721, 232700, '呼玛县', 4, '1', '1', NOW(), NOW()),
  (232722, 232700, '塔河县', 4, '1', '1', NOW(), NOW()),
  (232761, 232700, '加格达奇区', 4, '1', '1', NOW(), NOW()),
  (232762, 232700, '松岭区', 4, '1', '1', NOW(), NOW()),
  (232763, 232700, '新林区', 4, '1', '1', NOW(), NOW()),
  (232764, 232700, '呼中区', 4, '1', '1', NOW(), NOW()),
  (310101, 310100, '黄浦区', 4, '1', '1', NOW(), NOW()),
  (310104, 310100, '徐汇区', 4, '1', '1', NOW(), NOW()),
  (310105, 310100, '长宁区', 4, '1', '1', NOW(), NOW()),
  (310106, 310100, '静安区', 4, '1', '1', NOW(), NOW()),
  (310107, 310100, '普陀区', 4, '1', '1', NOW(), NOW()),
  (310109, 310100, '虹口区', 4, '1', '1', NOW(), NOW()),
  (310110, 310100, '杨浦区', 4, '1', '1', NOW(), NOW()),
  (310112, 310100, '闵行区', 4, '1', '1', NOW(), NOW()),
  (310113, 310100, '宝山区', 4, '1', '1', NOW(), NOW()),
  (310114, 310100, '嘉定区', 4, '1', '1', NOW(), NOW()),
  (310115, 310100, '浦东新区', 4, '1', '1', NOW(), NOW()),
  (310116, 310100, '金山区', 4, '1', '1', NOW(), NOW()),
  (310117, 310100, '松江区', 4, '1', '1', NOW(), NOW()),
  (310118, 310100, '青浦区', 4, '1', '1', NOW(), NOW()),
  (310120, 310100, '奉贤区', 4, '1', '1', NOW(), NOW()),
  (310151, 310100, '崇明区', 4, '1', '1', NOW(), NOW()),
  (320102, 320100, '玄武区', 4, '1', '1', NOW(), NOW()),
  (320104, 320100, '秦淮区', 4, '1', '1', NOW(), NOW()),
  (320105, 320100, '建邺区', 4, '1', '1', NOW(), NOW()),
  (320106, 320100, '鼓楼区', 4, '1', '1', NOW(), NOW()),
  (320111, 320100, '浦口区', 4, '1', '1', NOW(), NOW()),
  (320113, 320100, '栖霞区', 4, '1', '1', NOW(), NOW()),
  (320114, 320100, '雨花台区', 4, '1', '1', NOW(), NOW()),
  (320115, 320100, '江宁区', 4, '1', '1', NOW(), NOW()),
  (320116, 320100, '六合区', 4, '1', '1', NOW(), NOW()),
  (320117, 320100, '溧水区', 4, '1', '1', NOW(), NOW()),
  (320118, 320100, '高淳区', 4, '1', '1', NOW(), NOW()),
  (320205, 320200, '锡山区', 4, '1', '1', NOW(), NOW()),
  (320206, 320200, '惠山区', 4, '1', '1', NOW(), NOW()),
  (320211, 320200, '滨湖区', 4, '1', '1', NOW(), NOW()),
  (320213, 320200, '梁溪区', 4, '1', '1', NOW(), NOW()),
  (320214, 320200, '新吴区', 4, '1', '1', NOW(), NOW()),
  (320281, 320200, '江阴市', 4, '1', '1', NOW(), NOW()),
  (320282, 320200, '宜兴市', 4, '1', '1', NOW(), NOW()),
  (320302, 320300, '鼓楼区', 4, '1', '1', NOW(), NOW()),
  (320303, 320300, '云龙区', 4, '1', '1', NOW(), NOW()),
  (320305, 320300, '贾汪区', 4, '1', '1', NOW(), NOW()),
  (320311, 320300, '泉山区', 4, '1', '1', NOW(), NOW()),
  (320312, 320300, '铜山区', 4, '1', '1', NOW(), NOW()),
  (320321, 320300, '丰县', 4, '1', '1', NOW(), NOW()),
  (320322, 320300, '沛县', 4, '1', '1', NOW(), NOW()),
  (320324, 320300, '睢宁县', 4, '1', '1', NOW(), NOW()),
  (320371, 320300, '徐州经济技术开发区', 4, '1', '1', NOW(), NOW()),
  (320381, 320300, '新沂市', 4, '1', '1', NOW(), NOW()),
  (320382, 320300, '邳州市', 4, '1', '1', NOW(), NOW()),
  (320402, 320400, '天宁区', 4, '1', '1', NOW(), NOW()),
  (320404, 320400, '钟楼区', 4, '1', '1', NOW(), NOW()),
  (320411, 320400, '新北区', 4, '1', '1', NOW(), NOW()),
  (320412, 320400, '武进区', 4, '1', '1', NOW(), NOW()),
  (320413, 320400, '金坛区', 4, '1', '1', NOW(), NOW()),
  (320481, 320400, '溧阳市', 4, '1', '1', NOW(), NOW()),
  (320505, 320500, '虎丘区', 4, '1', '1', NOW(), NOW()),
  (320506, 320500, '吴中区', 4, '1', '1', NOW(), NOW()),
  (320507, 320500, '相城区', 4, '1', '1', NOW(), NOW()),
  (320508, 320500, '姑苏区', 4, '1', '1', NOW(), NOW()),
  (320509, 320500, '吴江区', 4, '1', '1', NOW(), NOW()),
  (320571, 320500, '苏州工业园区', 4, '1', '1', NOW(), NOW()),
  (320581, 320500, '常熟市', 4, '1', '1', NOW(), NOW()),
  (320582, 320500, '张家港市', 4, '1', '1', NOW(), NOW()),
  (320583, 320500, '昆山市', 4, '1', '1', NOW(), NOW()),
  (320585, 320500, '太仓市', 4, '1', '1', NOW(), NOW()),
  (320612, 320600, '通州区', 4, '1', '1', NOW(), NOW()),
  (320613, 320600, '崇川区', 4, '1', '1', NOW(), NOW()),
  (320614, 320600, '海门区', 4, '1', '1', NOW(), NOW()),
  (320623, 320600, '如东县', 4, '1', '1', NOW(), NOW()),
  (320671, 320600, '南通经济技术开发区', 4, '1', '1', NOW(), NOW()),
  (320681, 320600, '启东市', 4, '1', '1', NOW(), NOW()),
  (320682, 320600, '如皋市', 4, '1', '1', NOW(), NOW()),
  (320685, 320600, '海安市', 4, '1', '1', NOW(), NOW()),
  (320703, 320700, '连云区', 4, '1', '1', NOW(), NOW()),
  (320706, 320700, '海州区', 4, '1', '1', NOW(), NOW()),
  (320707, 320700, '赣榆区', 4, '1', '1', NOW(), NOW()),
  (320722, 320700, '东海县', 4, '1', '1', NOW(), NOW()),
  (320723, 320700, '灌云县', 4, '1', '1', NOW(), NOW()),
  (320724, 320700, '灌南县', 4, '1', '1', NOW(), NOW()),
  (320771, 320700, '连云港经济技术开发区', 4, '1', '1', NOW(), NOW()),
  (320772, 320700, '连云港高新技术产业开发区', 4, '1', '1', NOW(), NOW()),
  (320803, 320800, '淮安区', 4, '1', '1', NOW(), NOW()),
  (320804, 320800, '淮阴区', 4, '1', '1', NOW(), NOW()),
  (320812, 320800, '清江浦区', 4, '1', '1', NOW(), NOW()),
  (320813, 320800, '洪泽区', 4, '1', '1', NOW(), NOW()),
  (320826, 320800, '涟水县', 4, '1', '1', NOW(), NOW()),
  (320830, 320800, '盱眙县', 4, '1', '1', NOW(), NOW()),
  (320831, 320800, '金湖县', 4, '1', '1', NOW(), NOW()),
  (320871, 320800, '淮安经济技术开发区', 4, '1', '1', NOW(), NOW()),
  (320902, 320900, '亭湖区', 4, '1', '1', NOW(), NOW()),
  (320903, 320900, '盐都区', 4, '1', '1', NOW(), NOW()),
  (320904, 320900, '大丰区', 4, '1', '1', NOW(), NOW()),
  (320921, 320900, '响水县', 4, '1', '1', NOW(), NOW()),
  (320922, 320900, '滨海县', 4, '1', '1', NOW(), NOW()),
  (320923, 320900, '阜宁县', 4, '1', '1', NOW(), NOW()),
  (320924, 320900, '射阳县', 4, '1', '1', NOW(), NOW()),
  (320925, 320900, '建湖县', 4, '1', '1', NOW(), NOW()),
  (320971, 320900, '盐城经济技术开发区', 4, '1', '1', NOW(), NOW()),
  (320981, 320900, '东台市', 4, '1', '1', NOW(), NOW()),
  (321002, 321000, '广陵区', 4, '1', '1', NOW(), NOW()),
  (321003, 321000, '邗江区', 4, '1', '1', NOW(), NOW()),
  (321012, 321000, '江都区', 4, '1', '1', NOW(), NOW()),
  (321023, 321000, '宝应县', 4, '1', '1', NOW(), NOW()),
  (321071, 321000, '扬州经济技术开发区', 4, '1', '1', NOW(), NOW()),
  (321081, 321000, '仪征市', 4, '1', '1', NOW(), NOW());
INSERT INTO `platform_area` (`id`, `parent_id`, `name`, `type`, `creator`, `updater`, `create_time`, `update_time`) VALUES
  (321084, 321000, '高邮市', 4, '1', '1', NOW(), NOW()),
  (321102, 321100, '京口区', 4, '1', '1', NOW(), NOW()),
  (321111, 321100, '润州区', 4, '1', '1', NOW(), NOW()),
  (321112, 321100, '丹徒区', 4, '1', '1', NOW(), NOW()),
  (321171, 321100, '镇江新区', 4, '1', '1', NOW(), NOW()),
  (321181, 321100, '丹阳市', 4, '1', '1', NOW(), NOW()),
  (321182, 321100, '扬中市', 4, '1', '1', NOW(), NOW()),
  (321183, 321100, '句容市', 4, '1', '1', NOW(), NOW()),
  (321202, 321200, '海陵区', 4, '1', '1', NOW(), NOW()),
  (321203, 321200, '高港区', 4, '1', '1', NOW(), NOW()),
  (321204, 321200, '姜堰区', 4, '1', '1', NOW(), NOW()),
  (321271, 321200, '泰州医药高新技术产业开发区', 4, '1', '1', NOW(), NOW()),
  (321281, 321200, '兴化市', 4, '1', '1', NOW(), NOW()),
  (321282, 321200, '靖江市', 4, '1', '1', NOW(), NOW()),
  (321283, 321200, '泰兴市', 4, '1', '1', NOW(), NOW()),
  (321302, 321300, '宿城区', 4, '1', '1', NOW(), NOW()),
  (321311, 321300, '宿豫区', 4, '1', '1', NOW(), NOW()),
  (321322, 321300, '沭阳县', 4, '1', '1', NOW(), NOW()),
  (321323, 321300, '泗阳县', 4, '1', '1', NOW(), NOW()),
  (321324, 321300, '泗洪县', 4, '1', '1', NOW(), NOW()),
  (321371, 321300, '宿迁经济技术开发区', 4, '1', '1', NOW(), NOW()),
  (330102, 330100, '上城区', 4, '1', '1', NOW(), NOW()),
  (330105, 330100, '拱墅区', 4, '1', '1', NOW(), NOW()),
  (330106, 330100, '西湖区', 4, '1', '1', NOW(), NOW()),
  (330108, 330100, '滨江区', 4, '1', '1', NOW(), NOW()),
  (330109, 330100, '萧山区', 4, '1', '1', NOW(), NOW()),
  (330110, 330100, '余杭区', 4, '1', '1', NOW(), NOW()),
  (330111, 330100, '富阳区', 4, '1', '1', NOW(), NOW()),
  (330112, 330100, '临安区', 4, '1', '1', NOW(), NOW()),
  (330113, 330100, '临平区', 4, '1', '1', NOW(), NOW()),
  (330114, 330100, '钱塘区', 4, '1', '1', NOW(), NOW()),
  (330122, 330100, '桐庐县', 4, '1', '1', NOW(), NOW()),
  (330127, 330100, '淳安县', 4, '1', '1', NOW(), NOW()),
  (330182, 330100, '建德市', 4, '1', '1', NOW(), NOW()),
  (330203, 330200, '海曙区', 4, '1', '1', NOW(), NOW()),
  (330205, 330200, '江北区', 4, '1', '1', NOW(), NOW()),
  (330206, 330200, '北仑区', 4, '1', '1', NOW(), NOW()),
  (330211, 330200, '镇海区', 4, '1', '1', NOW(), NOW()),
  (330212, 330200, '鄞州区', 4, '1', '1', NOW(), NOW()),
  (330213, 330200, '奉化区', 4, '1', '1', NOW(), NOW()),
  (330225, 330200, '象山县', 4, '1', '1', NOW(), NOW()),
  (330226, 330200, '宁海县', 4, '1', '1', NOW(), NOW()),
  (330281, 330200, '余姚市', 4, '1', '1', NOW(), NOW()),
  (330282, 330200, '慈溪市', 4, '1', '1', NOW(), NOW()),
  (330302, 330300, '鹿城区', 4, '1', '1', NOW(), NOW()),
  (330303, 330300, '龙湾区', 4, '1', '1', NOW(), NOW()),
  (330304, 330300, '瓯海区', 4, '1', '1', NOW(), NOW()),
  (330305, 330300, '洞头区', 4, '1', '1', NOW(), NOW()),
  (330324, 330300, '永嘉县', 4, '1', '1', NOW(), NOW()),
  (330326, 330300, '平阳县', 4, '1', '1', NOW(), NOW()),
  (330327, 330300, '苍南县', 4, '1', '1', NOW(), NOW()),
  (330328, 330300, '文成县', 4, '1', '1', NOW(), NOW()),
  (330329, 330300, '泰顺县', 4, '1', '1', NOW(), NOW()),
  (330371, 330300, '温州经济技术开发区', 4, '1', '1', NOW(), NOW()),
  (330381, 330300, '瑞安市', 4, '1', '1', NOW(), NOW()),
  (330382, 330300, '乐清市', 4, '1', '1', NOW(), NOW()),
  (330383, 330300, '龙港市', 4, '1', '1', NOW(), NOW()),
  (330402, 330400, '南湖区', 4, '1', '1', NOW(), NOW()),
  (330411, 330400, '秀洲区', 4, '1', '1', NOW(), NOW()),
  (330421, 330400, '嘉善县', 4, '1', '1', NOW(), NOW()),
  (330424, 330400, '海盐县', 4, '1', '1', NOW(), NOW()),
  (330481, 330400, '海宁市', 4, '1', '1', NOW(), NOW()),
  (330482, 330400, '平湖市', 4, '1', '1', NOW(), NOW()),
  (330483, 330400, '桐乡市', 4, '1', '1', NOW(), NOW()),
  (330502, 330500, '吴兴区', 4, '1', '1', NOW(), NOW()),
  (330503, 330500, '南浔区', 4, '1', '1', NOW(), NOW()),
  (330521, 330500, '德清县', 4, '1', '1', NOW(), NOW()),
  (330522, 330500, '长兴县', 4, '1', '1', NOW(), NOW()),
  (330523, 330500, '安吉县', 4, '1', '1', NOW(), NOW()),
  (330602, 330600, '越城区', 4, '1', '1', NOW(), NOW()),
  (330603, 330600, '柯桥区', 4, '1', '1', NOW(), NOW()),
  (330604, 330600, '上虞区', 4, '1', '1', NOW(), NOW()),
  (330624, 330600, '新昌县', 4, '1', '1', NOW(), NOW()),
  (330681, 330600, '诸暨市', 4, '1', '1', NOW(), NOW()),
  (330683, 330600, '嵊州市', 4, '1', '1', NOW(), NOW()),
  (330702, 330700, '婺城区', 4, '1', '1', NOW(), NOW()),
  (330703, 330700, '金东区', 4, '1', '1', NOW(), NOW()),
  (330723, 330700, '武义县', 4, '1', '1', NOW(), NOW()),
  (330726, 330700, '浦江县', 4, '1', '1', NOW(), NOW()),
  (330727, 330700, '磐安县', 4, '1', '1', NOW(), NOW()),
  (330781, 330700, '兰溪市', 4, '1', '1', NOW(), NOW()),
  (330782, 330700, '义乌市', 4, '1', '1', NOW(), NOW()),
  (330783, 330700, '东阳市', 4, '1', '1', NOW(), NOW()),
  (330784, 330700, '永康市', 4, '1', '1', NOW(), NOW()),
  (330802, 330800, '柯城区', 4, '1', '1', NOW(), NOW()),
  (330803, 330800, '衢江区', 4, '1', '1', NOW(), NOW()),
  (330822, 330800, '常山县', 4, '1', '1', NOW(), NOW()),
  (330824, 330800, '开化县', 4, '1', '1', NOW(), NOW()),
  (330825, 330800, '龙游县', 4, '1', '1', NOW(), NOW()),
  (330881, 330800, '江山市', 4, '1', '1', NOW(), NOW()),
  (330902, 330900, '定海区', 4, '1', '1', NOW(), NOW()),
  (330903, 330900, '普陀区', 4, '1', '1', NOW(), NOW()),
  (330921, 330900, '岱山县', 4, '1', '1', NOW(), NOW()),
  (330922, 330900, '嵊泗县', 4, '1', '1', NOW(), NOW()),
  (331002, 331000, '椒江区', 4, '1', '1', NOW(), NOW()),
  (331003, 331000, '黄岩区', 4, '1', '1', NOW(), NOW()),
  (331004, 331000, '路桥区', 4, '1', '1', NOW(), NOW()),
  (331022, 331000, '三门县', 4, '1', '1', NOW(), NOW()),
  (331023, 331000, '天台县', 4, '1', '1', NOW(), NOW()),
  (331024, 331000, '仙居县', 4, '1', '1', NOW(), NOW()),
  (331081, 331000, '温岭市', 4, '1', '1', NOW(), NOW()),
  (331082, 331000, '临海市', 4, '1', '1', NOW(), NOW()),
  (331083, 331000, '玉环市', 4, '1', '1', NOW(), NOW()),
  (331102, 331100, '莲都区', 4, '1', '1', NOW(), NOW()),
  (331121, 331100, '青田县', 4, '1', '1', NOW(), NOW()),
  (331122, 331100, '缙云县', 4, '1', '1', NOW(), NOW()),
  (331123, 331100, '遂昌县', 4, '1', '1', NOW(), NOW()),
  (331124, 331100, '松阳县', 4, '1', '1', NOW(), NOW()),
  (331125, 331100, '云和县', 4, '1', '1', NOW(), NOW()),
  (331126, 331100, '庆元县', 4, '1', '1', NOW(), NOW()),
  (331127, 331100, '景宁畲族自治县', 4, '1', '1', NOW(), NOW()),
  (331181, 331100, '龙泉市', 4, '1', '1', NOW(), NOW()),
  (340102, 340100, '瑶海区', 4, '1', '1', NOW(), NOW()),
  (340103, 340100, '庐阳区', 4, '1', '1', NOW(), NOW()),
  (340104, 340100, '蜀山区', 4, '1', '1', NOW(), NOW()),
  (340111, 340100, '包河区', 4, '1', '1', NOW(), NOW()),
  (340121, 340100, '长丰县', 4, '1', '1', NOW(), NOW()),
  (340122, 340100, '肥东县', 4, '1', '1', NOW(), NOW()),
  (340123, 340100, '肥西县', 4, '1', '1', NOW(), NOW()),
  (340124, 340100, '庐江县', 4, '1', '1', NOW(), NOW()),
  (340171, 340100, '合肥高新技术产业开发区', 4, '1', '1', NOW(), NOW()),
  (340172, 340100, '合肥经济技术开发区', 4, '1', '1', NOW(), NOW()),
  (340173, 340100, '合肥新站高新技术产业开发区', 4, '1', '1', NOW(), NOW()),
  (340181, 340100, '巢湖市', 4, '1', '1', NOW(), NOW()),
  (340202, 340200, '镜湖区', 4, '1', '1', NOW(), NOW()),
  (340207, 340200, '鸠江区', 4, '1', '1', NOW(), NOW()),
  (340209, 340200, '弋江区', 4, '1', '1', NOW(), NOW()),
  (340210, 340200, '湾沚区', 4, '1', '1', NOW(), NOW()),
  (340212, 340200, '繁昌区', 4, '1', '1', NOW(), NOW()),
  (340223, 340200, '南陵县', 4, '1', '1', NOW(), NOW()),
  (340271, 340200, '芜湖经济技术开发区', 4, '1', '1', NOW(), NOW()),
  (340272, 340200, '安徽芜湖三山经济开发区', 4, '1', '1', NOW(), NOW()),
  (340281, 340200, '无为市', 4, '1', '1', NOW(), NOW()),
  (340302, 340300, '龙子湖区', 4, '1', '1', NOW(), NOW()),
  (340303, 340300, '蚌山区', 4, '1', '1', NOW(), NOW()),
  (340304, 340300, '禹会区', 4, '1', '1', NOW(), NOW()),
  (340311, 340300, '淮上区', 4, '1', '1', NOW(), NOW()),
  (340321, 340300, '怀远县', 4, '1', '1', NOW(), NOW()),
  (340322, 340300, '五河县', 4, '1', '1', NOW(), NOW()),
  (340323, 340300, '固镇县', 4, '1', '1', NOW(), NOW()),
  (340371, 340300, '蚌埠市高新技术开发区', 4, '1', '1', NOW(), NOW()),
  (340372, 340300, '蚌埠市经济开发区', 4, '1', '1', NOW(), NOW()),
  (340402, 340400, '大通区', 4, '1', '1', NOW(), NOW()),
  (340403, 340400, '田家庵区', 4, '1', '1', NOW(), NOW()),
  (340404, 340400, '谢家集区', 4, '1', '1', NOW(), NOW()),
  (340405, 340400, '八公山区', 4, '1', '1', NOW(), NOW()),
  (340406, 340400, '潘集区', 4, '1', '1', NOW(), NOW()),
  (340421, 340400, '凤台县', 4, '1', '1', NOW(), NOW()),
  (340422, 340400, '寿县', 4, '1', '1', NOW(), NOW()),
  (340503, 340500, '花山区', 4, '1', '1', NOW(), NOW()),
  (340504, 340500, '雨山区', 4, '1', '1', NOW(), NOW()),
  (340506, 340500, '博望区', 4, '1', '1', NOW(), NOW()),
  (340521, 340500, '当涂县', 4, '1', '1', NOW(), NOW()),
  (340522, 340500, '含山县', 4, '1', '1', NOW(), NOW()),
  (340523, 340500, '和县', 4, '1', '1', NOW(), NOW()),
  (340602, 340600, '杜集区', 4, '1', '1', NOW(), NOW()),
  (340603, 340600, '相山区', 4, '1', '1', NOW(), NOW()),
  (340604, 340600, '烈山区', 4, '1', '1', NOW(), NOW()),
  (340621, 340600, '濉溪县', 4, '1', '1', NOW(), NOW()),
  (340705, 340700, '铜官区', 4, '1', '1', NOW(), NOW()),
  (340706, 340700, '义安区', 4, '1', '1', NOW(), NOW()),
  (340711, 340700, '郊区', 4, '1', '1', NOW(), NOW()),
  (340722, 340700, '枞阳县', 4, '1', '1', NOW(), NOW()),
  (340802, 340800, '迎江区', 4, '1', '1', NOW(), NOW()),
  (340803, 340800, '大观区', 4, '1', '1', NOW(), NOW()),
  (340811, 340800, '宜秀区', 4, '1', '1', NOW(), NOW()),
  (340822, 340800, '怀宁县', 4, '1', '1', NOW(), NOW()),
  (340825, 340800, '太湖县', 4, '1', '1', NOW(), NOW()),
  (340826, 340800, '宿松县', 4, '1', '1', NOW(), NOW()),
  (340827, 340800, '望江县', 4, '1', '1', NOW(), NOW()),
  (340828, 340800, '岳西县', 4, '1', '1', NOW(), NOW()),
  (340871, 340800, '安徽安庆经济开发区', 4, '1', '1', NOW(), NOW()),
  (340881, 340800, '桐城市', 4, '1', '1', NOW(), NOW()),
  (340882, 340800, '潜山市', 4, '1', '1', NOW(), NOW()),
  (341002, 341000, '屯溪区', 4, '1', '1', NOW(), NOW()),
  (341003, 341000, '黄山区', 4, '1', '1', NOW(), NOW()),
  (341004, 341000, '徽州区', 4, '1', '1', NOW(), NOW()),
  (341021, 341000, '歙县', 4, '1', '1', NOW(), NOW()),
  (341022, 341000, '休宁县', 4, '1', '1', NOW(), NOW()),
  (341023, 341000, '黟县', 4, '1', '1', NOW(), NOW()),
  (341024, 341000, '祁门县', 4, '1', '1', NOW(), NOW()),
  (341102, 341100, '琅琊区', 4, '1', '1', NOW(), NOW()),
  (341103, 341100, '南谯区', 4, '1', '1', NOW(), NOW()),
  (341122, 341100, '来安县', 4, '1', '1', NOW(), NOW()),
  (341124, 341100, '全椒县', 4, '1', '1', NOW(), NOW()),
  (341125, 341100, '定远县', 4, '1', '1', NOW(), NOW()),
  (341126, 341100, '凤阳县', 4, '1', '1', NOW(), NOW()),
  (341171, 341100, '中新苏滁高新技术产业开发区', 4, '1', '1', NOW(), NOW()),
  (341172, 341100, '滁州经济技术开发区', 4, '1', '1', NOW(), NOW()),
  (341181, 341100, '天长市', 4, '1', '1', NOW(), NOW()),
  (341182, 341100, '明光市', 4, '1', '1', NOW(), NOW()),
  (341202, 341200, '颍州区', 4, '1', '1', NOW(), NOW()),
  (341203, 341200, '颍东区', 4, '1', '1', NOW(), NOW()),
  (341204, 341200, '颍泉区', 4, '1', '1', NOW(), NOW()),
  (341221, 341200, '临泉县', 4, '1', '1', NOW(), NOW()),
  (341222, 341200, '太和县', 4, '1', '1', NOW(), NOW()),
  (341225, 341200, '阜南县', 4, '1', '1', NOW(), NOW()),
  (341226, 341200, '颍上县', 4, '1', '1', NOW(), NOW()),
  (341271, 341200, '阜阳合肥现代产业园区', 4, '1', '1', NOW(), NOW()),
  (341272, 341200, '阜阳经济技术开发区', 4, '1', '1', NOW(), NOW()),
  (341282, 341200, '界首市', 4, '1', '1', NOW(), NOW()),
  (341302, 341300, '埇桥区', 4, '1', '1', NOW(), NOW()),
  (341321, 341300, '砀山县', 4, '1', '1', NOW(), NOW()),
  (341322, 341300, '萧县', 4, '1', '1', NOW(), NOW()),
  (341323, 341300, '灵璧县', 4, '1', '1', NOW(), NOW()),
  (341324, 341300, '泗县', 4, '1', '1', NOW(), NOW()),
  (341371, 341300, '宿州马鞍山现代产业园区', 4, '1', '1', NOW(), NOW()),
  (341372, 341300, '宿州经济技术开发区', 4, '1', '1', NOW(), NOW()),
  (341502, 341500, '金安区', 4, '1', '1', NOW(), NOW()),
  (341503, 341500, '裕安区', 4, '1', '1', NOW(), NOW()),
  (341504, 341500, '叶集区', 4, '1', '1', NOW(), NOW()),
  (341522, 341500, '霍邱县', 4, '1', '1', NOW(), NOW()),
  (341523, 341500, '舒城县', 4, '1', '1', NOW(), NOW()),
  (341524, 341500, '金寨县', 4, '1', '1', NOW(), NOW()),
  (341525, 341500, '霍山县', 4, '1', '1', NOW(), NOW()),
  (341602, 341600, '谯城区', 4, '1', '1', NOW(), NOW()),
  (341621, 341600, '涡阳县', 4, '1', '1', NOW(), NOW()),
  (341622, 341600, '蒙城县', 4, '1', '1', NOW(), NOW()),
  (341623, 341600, '利辛县', 4, '1', '1', NOW(), NOW()),
  (341702, 341700, '贵池区', 4, '1', '1', NOW(), NOW()),
  (341721, 341700, '东至县', 4, '1', '1', NOW(), NOW()),
  (341722, 341700, '石台县', 4, '1', '1', NOW(), NOW()),
  (341723, 341700, '青阳县', 4, '1', '1', NOW(), NOW()),
  (341802, 341800, '宣州区', 4, '1', '1', NOW(), NOW()),
  (341821, 341800, '郎溪县', 4, '1', '1', NOW(), NOW()),
  (341823, 341800, '泾县', 4, '1', '1', NOW(), NOW()),
  (341824, 341800, '绩溪县', 4, '1', '1', NOW(), NOW()),
  (341825, 341800, '旌德县', 4, '1', '1', NOW(), NOW()),
  (341871, 341800, '宣城市经济开发区', 4, '1', '1', NOW(), NOW()),
  (341881, 341800, '宁国市', 4, '1', '1', NOW(), NOW()),
  (341882, 341800, '广德市', 4, '1', '1', NOW(), NOW()),
  (350102, 350100, '鼓楼区', 4, '1', '1', NOW(), NOW()),
  (350103, 350100, '台江区', 4, '1', '1', NOW(), NOW()),
  (350104, 350100, '仓山区', 4, '1', '1', NOW(), NOW()),
  (350105, 350100, '马尾区', 4, '1', '1', NOW(), NOW()),
  (350111, 350100, '晋安区', 4, '1', '1', NOW(), NOW()),
  (350112, 350100, '长乐区', 4, '1', '1', NOW(), NOW()),
  (350121, 350100, '闽侯县', 4, '1', '1', NOW(), NOW()),
  (350122, 350100, '连江县', 4, '1', '1', NOW(), NOW()),
  (350123, 350100, '罗源县', 4, '1', '1', NOW(), NOW()),
  (350124, 350100, '闽清县', 4, '1', '1', NOW(), NOW()),
  (350125, 350100, '永泰县', 4, '1', '1', NOW(), NOW()),
  (350128, 350100, '平潭县', 4, '1', '1', NOW(), NOW()),
  (350181, 350100, '福清市', 4, '1', '1', NOW(), NOW()),
  (350203, 350200, '思明区', 4, '1', '1', NOW(), NOW()),
  (350205, 350200, '海沧区', 4, '1', '1', NOW(), NOW()),
  (350206, 350200, '湖里区', 4, '1', '1', NOW(), NOW()),
  (350211, 350200, '集美区', 4, '1', '1', NOW(), NOW()),
  (350212, 350200, '同安区', 4, '1', '1', NOW(), NOW()),
  (350213, 350200, '翔安区', 4, '1', '1', NOW(), NOW()),
  (350302, 350300, '城厢区', 4, '1', '1', NOW(), NOW()),
  (350303, 350300, '涵江区', 4, '1', '1', NOW(), NOW()),
  (350304, 350300, '荔城区', 4, '1', '1', NOW(), NOW()),
  (350305, 350300, '秀屿区', 4, '1', '1', NOW(), NOW()),
  (350322, 350300, '仙游县', 4, '1', '1', NOW(), NOW()),
  (350404, 350400, '三元区', 4, '1', '1', NOW(), NOW()),
  (350405, 350400, '沙县区', 4, '1', '1', NOW(), NOW()),
  (350421, 350400, '明溪县', 4, '1', '1', NOW(), NOW()),
  (350423, 350400, '清流县', 4, '1', '1', NOW(), NOW()),
  (350424, 350400, '宁化县', 4, '1', '1', NOW(), NOW()),
  (350425, 350400, '大田县', 4, '1', '1', NOW(), NOW()),
  (350426, 350400, '尤溪县', 4, '1', '1', NOW(), NOW()),
  (350428, 350400, '将乐县', 4, '1', '1', NOW(), NOW()),
  (350429, 350400, '泰宁县', 4, '1', '1', NOW(), NOW()),
  (350430, 350400, '建宁县', 4, '1', '1', NOW(), NOW()),
  (350481, 350400, '永安市', 4, '1', '1', NOW(), NOW()),
  (350502, 350500, '鲤城区', 4, '1', '1', NOW(), NOW()),
  (350503, 350500, '丰泽区', 4, '1', '1', NOW(), NOW()),
  (350504, 350500, '洛江区', 4, '1', '1', NOW(), NOW()),
  (350505, 350500, '泉港区', 4, '1', '1', NOW(), NOW()),
  (350521, 350500, '惠安县', 4, '1', '1', NOW(), NOW()),
  (350524, 350500, '安溪县', 4, '1', '1', NOW(), NOW()),
  (350525, 350500, '永春县', 4, '1', '1', NOW(), NOW()),
  (350526, 350500, '德化县', 4, '1', '1', NOW(), NOW()),
  (350527, 350500, '金门县', 4, '1', '1', NOW(), NOW()),
  (350581, 350500, '石狮市', 4, '1', '1', NOW(), NOW()),
  (350582, 350500, '晋江市', 4, '1', '1', NOW(), NOW()),
  (350583, 350500, '南安市', 4, '1', '1', NOW(), NOW()),
  (350602, 350600, '芗城区', 4, '1', '1', NOW(), NOW()),
  (350603, 350600, '龙文区', 4, '1', '1', NOW(), NOW()),
  (350604, 350600, '龙海区', 4, '1', '1', NOW(), NOW()),
  (350605, 350600, '长泰区', 4, '1', '1', NOW(), NOW()),
  (350622, 350600, '云霄县', 4, '1', '1', NOW(), NOW()),
  (350623, 350600, '漳浦县', 4, '1', '1', NOW(), NOW()),
  (350624, 350600, '诏安县', 4, '1', '1', NOW(), NOW()),
  (350626, 350600, '东山县', 4, '1', '1', NOW(), NOW()),
  (350627, 350600, '南靖县', 4, '1', '1', NOW(), NOW()),
  (350628, 350600, '平和县', 4, '1', '1', NOW(), NOW()),
  (350629, 350600, '华安县', 4, '1', '1', NOW(), NOW()),
  (350702, 350700, '延平区', 4, '1', '1', NOW(), NOW()),
  (350703, 350700, '建阳区', 4, '1', '1', NOW(), NOW()),
  (350721, 350700, '顺昌县', 4, '1', '1', NOW(), NOW()),
  (350722, 350700, '浦城县', 4, '1', '1', NOW(), NOW()),
  (350723, 350700, '光泽县', 4, '1', '1', NOW(), NOW()),
  (350724, 350700, '松溪县', 4, '1', '1', NOW(), NOW()),
  (350725, 350700, '政和县', 4, '1', '1', NOW(), NOW()),
  (350781, 350700, '邵武市', 4, '1', '1', NOW(), NOW()),
  (350782, 350700, '武夷山市', 4, '1', '1', NOW(), NOW()),
  (350783, 350700, '建瓯市', 4, '1', '1', NOW(), NOW()),
  (350802, 350800, '新罗区', 4, '1', '1', NOW(), NOW()),
  (350803, 350800, '永定区', 4, '1', '1', NOW(), NOW()),
  (350821, 350800, '长汀县', 4, '1', '1', NOW(), NOW()),
  (350823, 350800, '上杭县', 4, '1', '1', NOW(), NOW()),
  (350824, 350800, '武平县', 4, '1', '1', NOW(), NOW()),
  (350825, 350800, '连城县', 4, '1', '1', NOW(), NOW()),
  (350881, 350800, '漳平市', 4, '1', '1', NOW(), NOW()),
  (350902, 350900, '蕉城区', 4, '1', '1', NOW(), NOW()),
  (350921, 350900, '霞浦县', 4, '1', '1', NOW(), NOW()),
  (350922, 350900, '古田县', 4, '1', '1', NOW(), NOW()),
  (350923, 350900, '屏南县', 4, '1', '1', NOW(), NOW()),
  (350924, 350900, '寿宁县', 4, '1', '1', NOW(), NOW()),
  (350925, 350900, '周宁县', 4, '1', '1', NOW(), NOW()),
  (350926, 350900, '柘荣县', 4, '1', '1', NOW(), NOW()),
  (350981, 350900, '福安市', 4, '1', '1', NOW(), NOW()),
  (350982, 350900, '福鼎市', 4, '1', '1', NOW(), NOW()),
  (360102, 360100, '东湖区', 4, '1', '1', NOW(), NOW()),
  (360103, 360100, '西湖区', 4, '1', '1', NOW(), NOW()),
  (360104, 360100, '青云谱区', 4, '1', '1', NOW(), NOW()),
  (360111, 360100, '青山湖区', 4, '1', '1', NOW(), NOW()),
  (360112, 360100, '新建区', 4, '1', '1', NOW(), NOW()),
  (360113, 360100, '红谷滩区', 4, '1', '1', NOW(), NOW()),
  (360121, 360100, '南昌县', 4, '1', '1', NOW(), NOW()),
  (360123, 360100, '安义县', 4, '1', '1', NOW(), NOW()),
  (360124, 360100, '进贤县', 4, '1', '1', NOW(), NOW()),
  (360202, 360200, '昌江区', 4, '1', '1', NOW(), NOW()),
  (360203, 360200, '珠山区', 4, '1', '1', NOW(), NOW()),
  (360222, 360200, '浮梁县', 4, '1', '1', NOW(), NOW()),
  (360281, 360200, '乐平市', 4, '1', '1', NOW(), NOW()),
  (360302, 360300, '安源区', 4, '1', '1', NOW(), NOW()),
  (360313, 360300, '湘东区', 4, '1', '1', NOW(), NOW()),
  (360321, 360300, '莲花县', 4, '1', '1', NOW(), NOW()),
  (360322, 360300, '上栗县', 4, '1', '1', NOW(), NOW()),
  (360323, 360300, '芦溪县', 4, '1', '1', NOW(), NOW()),
  (360402, 360400, '濂溪区', 4, '1', '1', NOW(), NOW()),
  (360403, 360400, '浔阳区', 4, '1', '1', NOW(), NOW()),
  (360404, 360400, '柴桑区', 4, '1', '1', NOW(), NOW()),
  (360423, 360400, '武宁县', 4, '1', '1', NOW(), NOW()),
  (360424, 360400, '修水县', 4, '1', '1', NOW(), NOW()),
  (360425, 360400, '永修县', 4, '1', '1', NOW(), NOW()),
  (360426, 360400, '德安县', 4, '1', '1', NOW(), NOW()),
  (360428, 360400, '都昌县', 4, '1', '1', NOW(), NOW()),
  (360429, 360400, '湖口县', 4, '1', '1', NOW(), NOW()),
  (360430, 360400, '彭泽县', 4, '1', '1', NOW(), NOW()),
  (360481, 360400, '瑞昌市', 4, '1', '1', NOW(), NOW()),
  (360482, 360400, '共青城市', 4, '1', '1', NOW(), NOW()),
  (360483, 360400, '庐山市', 4, '1', '1', NOW(), NOW()),
  (360502, 360500, '渝水区', 4, '1', '1', NOW(), NOW()),
  (360521, 360500, '分宜县', 4, '1', '1', NOW(), NOW()),
  (360602, 360600, '月湖区', 4, '1', '1', NOW(), NOW()),
  (360603, 360600, '余江区', 4, '1', '1', NOW(), NOW()),
  (360681, 360600, '贵溪市', 4, '1', '1', NOW(), NOW()),
  (360702, 360700, '章贡区', 4, '1', '1', NOW(), NOW()),
  (360703, 360700, '南康区', 4, '1', '1', NOW(), NOW()),
  (360704, 360700, '赣县区', 4, '1', '1', NOW(), NOW()),
  (360722, 360700, '信丰县', 4, '1', '1', NOW(), NOW()),
  (360723, 360700, '大余县', 4, '1', '1', NOW(), NOW()),
  (360724, 360700, '上犹县', 4, '1', '1', NOW(), NOW()),
  (360725, 360700, '崇义县', 4, '1', '1', NOW(), NOW()),
  (360726, 360700, '安远县', 4, '1', '1', NOW(), NOW()),
  (360728, 360700, '定南县', 4, '1', '1', NOW(), NOW()),
  (360729, 360700, '全南县', 4, '1', '1', NOW(), NOW()),
  (360730, 360700, '宁都县', 4, '1', '1', NOW(), NOW()),
  (360731, 360700, '于都县', 4, '1', '1', NOW(), NOW()),
  (360732, 360700, '兴国县', 4, '1', '1', NOW(), NOW()),
  (360733, 360700, '会昌县', 4, '1', '1', NOW(), NOW()),
  (360734, 360700, '寻乌县', 4, '1', '1', NOW(), NOW()),
  (360735, 360700, '石城县', 4, '1', '1', NOW(), NOW()),
  (360781, 360700, '瑞金市', 4, '1', '1', NOW(), NOW()),
  (360783, 360700, '龙南市', 4, '1', '1', NOW(), NOW()),
  (360802, 360800, '吉州区', 4, '1', '1', NOW(), NOW()),
  (360803, 360800, '青原区', 4, '1', '1', NOW(), NOW()),
  (360821, 360800, '吉安县', 4, '1', '1', NOW(), NOW()),
  (360822, 360800, '吉水县', 4, '1', '1', NOW(), NOW()),
  (360823, 360800, '峡江县', 4, '1', '1', NOW(), NOW()),
  (360824, 360800, '新干县', 4, '1', '1', NOW(), NOW()),
  (360825, 360800, '永丰县', 4, '1', '1', NOW(), NOW()),
  (360826, 360800, '泰和县', 4, '1', '1', NOW(), NOW()),
  (360827, 360800, '遂川县', 4, '1', '1', NOW(), NOW()),
  (360828, 360800, '万安县', 4, '1', '1', NOW(), NOW()),
  (360829, 360800, '安福县', 4, '1', '1', NOW(), NOW()),
  (360830, 360800, '永新县', 4, '1', '1', NOW(), NOW()),
  (360881, 360800, '井冈山市', 4, '1', '1', NOW(), NOW()),
  (360902, 360900, '袁州区', 4, '1', '1', NOW(), NOW()),
  (360921, 360900, '奉新县', 4, '1', '1', NOW(), NOW()),
  (360922, 360900, '万载县', 4, '1', '1', NOW(), NOW()),
  (360923, 360900, '上高县', 4, '1', '1', NOW(), NOW()),
  (360924, 360900, '宜丰县', 4, '1', '1', NOW(), NOW()),
  (360925, 360900, '靖安县', 4, '1', '1', NOW(), NOW()),
  (360926, 360900, '铜鼓县', 4, '1', '1', NOW(), NOW()),
  (360981, 360900, '丰城市', 4, '1', '1', NOW(), NOW()),
  (360982, 360900, '樟树市', 4, '1', '1', NOW(), NOW()),
  (360983, 360900, '高安市', 4, '1', '1', NOW(), NOW()),
  (361002, 361000, '临川区', 4, '1', '1', NOW(), NOW()),
  (361003, 361000, '东乡区', 4, '1', '1', NOW(), NOW()),
  (361021, 361000, '南城县', 4, '1', '1', NOW(), NOW()),
  (361022, 361000, '黎川县', 4, '1', '1', NOW(), NOW()),
  (361023, 361000, '南丰县', 4, '1', '1', NOW(), NOW()),
  (361024, 361000, '崇仁县', 4, '1', '1', NOW(), NOW()),
  (361025, 361000, '乐安县', 4, '1', '1', NOW(), NOW()),
  (361026, 361000, '宜黄县', 4, '1', '1', NOW(), NOW()),
  (361027, 361000, '金溪县', 4, '1', '1', NOW(), NOW()),
  (361028, 361000, '资溪县', 4, '1', '1', NOW(), NOW()),
  (361030, 361000, '广昌县', 4, '1', '1', NOW(), NOW()),
  (361102, 361100, '信州区', 4, '1', '1', NOW(), NOW()),
  (361103, 361100, '广丰区', 4, '1', '1', NOW(), NOW()),
  (361104, 361100, '广信区', 4, '1', '1', NOW(), NOW()),
  (361123, 361100, '玉山县', 4, '1', '1', NOW(), NOW()),
  (361124, 361100, '铅山县', 4, '1', '1', NOW(), NOW()),
  (361125, 361100, '横峰县', 4, '1', '1', NOW(), NOW()),
  (361126, 361100, '弋阳县', 4, '1', '1', NOW(), NOW()),
  (361127, 361100, '余干县', 4, '1', '1', NOW(), NOW()),
  (361128, 361100, '鄱阳县', 4, '1', '1', NOW(), NOW()),
  (361129, 361100, '万年县', 4, '1', '1', NOW(), NOW()),
  (361130, 361100, '婺源县', 4, '1', '1', NOW(), NOW()),
  (361181, 361100, '德兴市', 4, '1', '1', NOW(), NOW()),
  (370102, 370100, '历下区', 4, '1', '1', NOW(), NOW()),
  (370103, 370100, '市中区', 4, '1', '1', NOW(), NOW()),
  (370104, 370100, '槐荫区', 4, '1', '1', NOW(), NOW()),
  (370105, 370100, '天桥区', 4, '1', '1', NOW(), NOW()),
  (370112, 370100, '历城区', 4, '1', '1', NOW(), NOW()),
  (370113, 370100, '长清区', 4, '1', '1', NOW(), NOW()),
  (370114, 370100, '章丘区', 4, '1', '1', NOW(), NOW()),
  (370115, 370100, '济阳区', 4, '1', '1', NOW(), NOW()),
  (370116, 370100, '莱芜区', 4, '1', '1', NOW(), NOW()),
  (370117, 370100, '钢城区', 4, '1', '1', NOW(), NOW()),
  (370124, 370100, '平阴县', 4, '1', '1', NOW(), NOW()),
  (370126, 370100, '商河县', 4, '1', '1', NOW(), NOW()),
  (370171, 370100, '济南高新技术产业开发区', 4, '1', '1', NOW(), NOW()),
  (370202, 370200, '市南区', 4, '1', '1', NOW(), NOW()),
  (370203, 370200, '市北区', 4, '1', '1', NOW(), NOW()),
  (370211, 370200, '黄岛区', 4, '1', '1', NOW(), NOW()),
  (370212, 370200, '崂山区', 4, '1', '1', NOW(), NOW()),
  (370213, 370200, '李沧区', 4, '1', '1', NOW(), NOW()),
  (370214, 370200, '城阳区', 4, '1', '1', NOW(), NOW()),
  (370215, 370200, '即墨区', 4, '1', '1', NOW(), NOW()),
  (370271, 370200, '青岛高新技术产业开发区', 4, '1', '1', NOW(), NOW()),
  (370281, 370200, '胶州市', 4, '1', '1', NOW(), NOW()),
  (370283, 370200, '平度市', 4, '1', '1', NOW(), NOW()),
  (370285, 370200, '莱西市', 4, '1', '1', NOW(), NOW()),
  (370302, 370300, '淄川区', 4, '1', '1', NOW(), NOW()),
  (370303, 370300, '张店区', 4, '1', '1', NOW(), NOW()),
  (370304, 370300, '博山区', 4, '1', '1', NOW(), NOW()),
  (370305, 370300, '临淄区', 4, '1', '1', NOW(), NOW()),
  (370306, 370300, '周村区', 4, '1', '1', NOW(), NOW()),
  (370321, 370300, '桓台县', 4, '1', '1', NOW(), NOW()),
  (370322, 370300, '高青县', 4, '1', '1', NOW(), NOW()),
  (370323, 370300, '沂源县', 4, '1', '1', NOW(), NOW()),
  (370402, 370400, '市中区', 4, '1', '1', NOW(), NOW()),
  (370403, 370400, '薛城区', 4, '1', '1', NOW(), NOW()),
  (370404, 370400, '峄城区', 4, '1', '1', NOW(), NOW()),
  (370405, 370400, '台儿庄区', 4, '1', '1', NOW(), NOW()),
  (370406, 370400, '山亭区', 4, '1', '1', NOW(), NOW()),
  (370481, 370400, '滕州市', 4, '1', '1', NOW(), NOW()),
  (370502, 370500, '东营区', 4, '1', '1', NOW(), NOW()),
  (370503, 370500, '河口区', 4, '1', '1', NOW(), NOW()),
  (370505, 370500, '垦利区', 4, '1', '1', NOW(), NOW()),
  (370522, 370500, '利津县', 4, '1', '1', NOW(), NOW()),
  (370523, 370500, '广饶县', 4, '1', '1', NOW(), NOW()),
  (370571, 370500, '东营经济技术开发区', 4, '1', '1', NOW(), NOW()),
  (370572, 370500, '东营港经济开发区', 4, '1', '1', NOW(), NOW()),
  (370602, 370600, '芝罘区', 4, '1', '1', NOW(), NOW()),
  (370611, 370600, '福山区', 4, '1', '1', NOW(), NOW()),
  (370612, 370600, '牟平区', 4, '1', '1', NOW(), NOW()),
  (370613, 370600, '莱山区', 4, '1', '1', NOW(), NOW()),
  (370614, 370600, '蓬莱区', 4, '1', '1', NOW(), NOW()),
  (370671, 370600, '烟台高新技术产业开发区', 4, '1', '1', NOW(), NOW()),
  (370672, 370600, '烟台经济技术开发区', 4, '1', '1', NOW(), NOW()),
  (370681, 370600, '龙口市', 4, '1', '1', NOW(), NOW()),
  (370682, 370600, '莱阳市', 4, '1', '1', NOW(), NOW()),
  (370683, 370600, '莱州市', 4, '1', '1', NOW(), NOW()),
  (370685, 370600, '招远市', 4, '1', '1', NOW(), NOW()),
  (370686, 370600, '栖霞市', 4, '1', '1', NOW(), NOW()),
  (370687, 370600, '海阳市', 4, '1', '1', NOW(), NOW()),
  (370702, 370700, '潍城区', 4, '1', '1', NOW(), NOW()),
  (370703, 370700, '寒亭区', 4, '1', '1', NOW(), NOW()),
  (370704, 370700, '坊子区', 4, '1', '1', NOW(), NOW()),
  (370705, 370700, '奎文区', 4, '1', '1', NOW(), NOW()),
  (370724, 370700, '临朐县', 4, '1', '1', NOW(), NOW()),
  (370725, 370700, '昌乐县', 4, '1', '1', NOW(), NOW()),
  (370772, 370700, '潍坊滨海经济技术开发区', 4, '1', '1', NOW(), NOW()),
  (370781, 370700, '青州市', 4, '1', '1', NOW(), NOW()),
  (370782, 370700, '诸城市', 4, '1', '1', NOW(), NOW()),
  (370783, 370700, '寿光市', 4, '1', '1', NOW(), NOW()),
  (370784, 370700, '安丘市', 4, '1', '1', NOW(), NOW()),
  (370785, 370700, '高密市', 4, '1', '1', NOW(), NOW()),
  (370786, 370700, '昌邑市', 4, '1', '1', NOW(), NOW()),
  (370811, 370800, '任城区', 4, '1', '1', NOW(), NOW()),
  (370812, 370800, '兖州区', 4, '1', '1', NOW(), NOW()),
  (370826, 370800, '微山县', 4, '1', '1', NOW(), NOW()),
  (370827, 370800, '鱼台县', 4, '1', '1', NOW(), NOW()),
  (370828, 370800, '金乡县', 4, '1', '1', NOW(), NOW()),
  (370829, 370800, '嘉祥县', 4, '1', '1', NOW(), NOW()),
  (370830, 370800, '汶上县', 4, '1', '1', NOW(), NOW()),
  (370831, 370800, '泗水县', 4, '1', '1', NOW(), NOW()),
  (370832, 370800, '梁山县', 4, '1', '1', NOW(), NOW()),
  (370871, 370800, '济宁高新技术产业开发区', 4, '1', '1', NOW(), NOW()),
  (370881, 370800, '曲阜市', 4, '1', '1', NOW(), NOW()),
  (370883, 370800, '邹城市', 4, '1', '1', NOW(), NOW()),
  (370902, 370900, '泰山区', 4, '1', '1', NOW(), NOW()),
  (370911, 370900, '岱岳区', 4, '1', '1', NOW(), NOW());
INSERT INTO `platform_area` (`id`, `parent_id`, `name`, `type`, `creator`, `updater`, `create_time`, `update_time`) VALUES
  (370921, 370900, '宁阳县', 4, '1', '1', NOW(), NOW()),
  (370923, 370900, '东平县', 4, '1', '1', NOW(), NOW()),
  (370982, 370900, '新泰市', 4, '1', '1', NOW(), NOW()),
  (370983, 370900, '肥城市', 4, '1', '1', NOW(), NOW()),
  (371002, 371000, '环翠区', 4, '1', '1', NOW(), NOW()),
  (371003, 371000, '文登区', 4, '1', '1', NOW(), NOW()),
  (371071, 371000, '威海火炬高技术产业开发区', 4, '1', '1', NOW(), NOW()),
  (371072, 371000, '威海经济技术开发区', 4, '1', '1', NOW(), NOW()),
  (371073, 371000, '威海临港经济技术开发区', 4, '1', '1', NOW(), NOW()),
  (371082, 371000, '荣成市', 4, '1', '1', NOW(), NOW()),
  (371083, 371000, '乳山市', 4, '1', '1', NOW(), NOW()),
  (371102, 371100, '东港区', 4, '1', '1', NOW(), NOW()),
  (371103, 371100, '岚山区', 4, '1', '1', NOW(), NOW()),
  (371121, 371100, '五莲县', 4, '1', '1', NOW(), NOW()),
  (371122, 371100, '莒县', 4, '1', '1', NOW(), NOW()),
  (371171, 371100, '日照经济技术开发区', 4, '1', '1', NOW(), NOW()),
  (371302, 371300, '兰山区', 4, '1', '1', NOW(), NOW()),
  (371311, 371300, '罗庄区', 4, '1', '1', NOW(), NOW()),
  (371312, 371300, '河东区', 4, '1', '1', NOW(), NOW()),
  (371321, 371300, '沂南县', 4, '1', '1', NOW(), NOW()),
  (371322, 371300, '郯城县', 4, '1', '1', NOW(), NOW()),
  (371323, 371300, '沂水县', 4, '1', '1', NOW(), NOW()),
  (371324, 371300, '兰陵县', 4, '1', '1', NOW(), NOW()),
  (371325, 371300, '费县', 4, '1', '1', NOW(), NOW()),
  (371326, 371300, '平邑县', 4, '1', '1', NOW(), NOW()),
  (371327, 371300, '莒南县', 4, '1', '1', NOW(), NOW()),
  (371328, 371300, '蒙阴县', 4, '1', '1', NOW(), NOW()),
  (371329, 371300, '临沭县', 4, '1', '1', NOW(), NOW()),
  (371371, 371300, '临沂高新技术产业开发区', 4, '1', '1', NOW(), NOW()),
  (371402, 371400, '德城区', 4, '1', '1', NOW(), NOW()),
  (371403, 371400, '陵城区', 4, '1', '1', NOW(), NOW()),
  (371422, 371400, '宁津县', 4, '1', '1', NOW(), NOW()),
  (371423, 371400, '庆云县', 4, '1', '1', NOW(), NOW()),
  (371424, 371400, '临邑县', 4, '1', '1', NOW(), NOW()),
  (371425, 371400, '齐河县', 4, '1', '1', NOW(), NOW()),
  (371426, 371400, '平原县', 4, '1', '1', NOW(), NOW()),
  (371427, 371400, '夏津县', 4, '1', '1', NOW(), NOW()),
  (371428, 371400, '武城县', 4, '1', '1', NOW(), NOW()),
  (371471, 371400, '德州经济技术开发区', 4, '1', '1', NOW(), NOW()),
  (371472, 371400, '德州运河经济开发区', 4, '1', '1', NOW(), NOW()),
  (371481, 371400, '乐陵市', 4, '1', '1', NOW(), NOW()),
  (371482, 371400, '禹城市', 4, '1', '1', NOW(), NOW()),
  (371502, 371500, '东昌府区', 4, '1', '1', NOW(), NOW()),
  (371503, 371500, '茌平区', 4, '1', '1', NOW(), NOW()),
  (371521, 371500, '阳谷县', 4, '1', '1', NOW(), NOW()),
  (371522, 371500, '莘县', 4, '1', '1', NOW(), NOW()),
  (371524, 371500, '东阿县', 4, '1', '1', NOW(), NOW()),
  (371525, 371500, '冠县', 4, '1', '1', NOW(), NOW()),
  (371526, 371500, '高唐县', 4, '1', '1', NOW(), NOW()),
  (371581, 371500, '临清市', 4, '1', '1', NOW(), NOW()),
  (371602, 371600, '滨城区', 4, '1', '1', NOW(), NOW()),
  (371603, 371600, '沾化区', 4, '1', '1', NOW(), NOW()),
  (371621, 371600, '惠民县', 4, '1', '1', NOW(), NOW()),
  (371622, 371600, '阳信县', 4, '1', '1', NOW(), NOW()),
  (371623, 371600, '无棣县', 4, '1', '1', NOW(), NOW()),
  (371625, 371600, '博兴县', 4, '1', '1', NOW(), NOW()),
  (371681, 371600, '邹平市', 4, '1', '1', NOW(), NOW()),
  (371702, 371700, '牡丹区', 4, '1', '1', NOW(), NOW()),
  (371703, 371700, '定陶区', 4, '1', '1', NOW(), NOW()),
  (371721, 371700, '曹县', 4, '1', '1', NOW(), NOW()),
  (371722, 371700, '单县', 4, '1', '1', NOW(), NOW()),
  (371723, 371700, '成武县', 4, '1', '1', NOW(), NOW()),
  (371724, 371700, '巨野县', 4, '1', '1', NOW(), NOW()),
  (371725, 371700, '郓城县', 4, '1', '1', NOW(), NOW()),
  (371726, 371700, '鄄城县', 4, '1', '1', NOW(), NOW()),
  (371728, 371700, '东明县', 4, '1', '1', NOW(), NOW()),
  (371771, 371700, '菏泽经济技术开发区', 4, '1', '1', NOW(), NOW()),
  (371772, 371700, '菏泽高新技术开发区', 4, '1', '1', NOW(), NOW()),
  (410102, 410100, '中原区', 4, '1', '1', NOW(), NOW()),
  (410103, 410100, '二七区', 4, '1', '1', NOW(), NOW()),
  (410104, 410100, '管城回族区', 4, '1', '1', NOW(), NOW()),
  (410105, 410100, '金水区', 4, '1', '1', NOW(), NOW()),
  (410106, 410100, '上街区', 4, '1', '1', NOW(), NOW()),
  (410108, 410100, '惠济区', 4, '1', '1', NOW(), NOW()),
  (410122, 410100, '中牟县', 4, '1', '1', NOW(), NOW()),
  (410171, 410100, '郑州经济技术开发区', 4, '1', '1', NOW(), NOW()),
  (410172, 410100, '郑州高新技术产业开发区', 4, '1', '1', NOW(), NOW()),
  (410173, 410100, '郑州航空港经济综合实验区', 4, '1', '1', NOW(), NOW()),
  (410181, 410100, '巩义市', 4, '1', '1', NOW(), NOW()),
  (410182, 410100, '荥阳市', 4, '1', '1', NOW(), NOW()),
  (410183, 410100, '新密市', 4, '1', '1', NOW(), NOW()),
  (410184, 410100, '新郑市', 4, '1', '1', NOW(), NOW()),
  (410185, 410100, '登封市', 4, '1', '1', NOW(), NOW()),
  (410202, 410200, '龙亭区', 4, '1', '1', NOW(), NOW()),
  (410203, 410200, '顺河回族区', 4, '1', '1', NOW(), NOW()),
  (410204, 410200, '鼓楼区', 4, '1', '1', NOW(), NOW()),
  (410205, 410200, '禹王台区', 4, '1', '1', NOW(), NOW()),
  (410212, 410200, '祥符区', 4, '1', '1', NOW(), NOW()),
  (410221, 410200, '杞县', 4, '1', '1', NOW(), NOW()),
  (410222, 410200, '通许县', 4, '1', '1', NOW(), NOW()),
  (410223, 410200, '尉氏县', 4, '1', '1', NOW(), NOW()),
  (410225, 410200, '兰考县', 4, '1', '1', NOW(), NOW()),
  (410302, 410300, '老城区', 4, '1', '1', NOW(), NOW()),
  (410303, 410300, '西工区', 4, '1', '1', NOW(), NOW()),
  (410304, 410300, '瀍河回族区', 4, '1', '1', NOW(), NOW()),
  (410305, 410300, '涧西区', 4, '1', '1', NOW(), NOW()),
  (410307, 410300, '偃师区', 4, '1', '1', NOW(), NOW()),
  (410308, 410300, '孟津区', 4, '1', '1', NOW(), NOW()),
  (410311, 410300, '洛龙区', 4, '1', '1', NOW(), NOW()),
  (410323, 410300, '新安县', 4, '1', '1', NOW(), NOW()),
  (410324, 410300, '栾川县', 4, '1', '1', NOW(), NOW()),
  (410325, 410300, '嵩县', 4, '1', '1', NOW(), NOW()),
  (410326, 410300, '汝阳县', 4, '1', '1', NOW(), NOW()),
  (410327, 410300, '宜阳县', 4, '1', '1', NOW(), NOW()),
  (410328, 410300, '洛宁县', 4, '1', '1', NOW(), NOW()),
  (410329, 410300, '伊川县', 4, '1', '1', NOW(), NOW()),
  (410371, 410300, '洛阳高新技术产业开发区', 4, '1', '1', NOW(), NOW()),
  (410402, 410400, '新华区', 4, '1', '1', NOW(), NOW()),
  (410403, 410400, '卫东区', 4, '1', '1', NOW(), NOW()),
  (410404, 410400, '石龙区', 4, '1', '1', NOW(), NOW()),
  (410411, 410400, '湛河区', 4, '1', '1', NOW(), NOW()),
  (410421, 410400, '宝丰县', 4, '1', '1', NOW(), NOW()),
  (410422, 410400, '叶县', 4, '1', '1', NOW(), NOW()),
  (410423, 410400, '鲁山县', 4, '1', '1', NOW(), NOW()),
  (410425, 410400, '郏县', 4, '1', '1', NOW(), NOW()),
  (410471, 410400, '平顶山高新技术产业开发区', 4, '1', '1', NOW(), NOW()),
  (410472, 410400, '平顶山市城乡一体化示范区', 4, '1', '1', NOW(), NOW()),
  (410481, 410400, '舞钢市', 4, '1', '1', NOW(), NOW()),
  (410482, 410400, '汝州市', 4, '1', '1', NOW(), NOW()),
  (410502, 410500, '文峰区', 4, '1', '1', NOW(), NOW()),
  (410503, 410500, '北关区', 4, '1', '1', NOW(), NOW()),
  (410505, 410500, '殷都区', 4, '1', '1', NOW(), NOW()),
  (410506, 410500, '龙安区', 4, '1', '1', NOW(), NOW()),
  (410522, 410500, '安阳县', 4, '1', '1', NOW(), NOW()),
  (410523, 410500, '汤阴县', 4, '1', '1', NOW(), NOW()),
  (410526, 410500, '滑县', 4, '1', '1', NOW(), NOW()),
  (410527, 410500, '内黄县', 4, '1', '1', NOW(), NOW()),
  (410571, 410500, '安阳高新技术产业开发区', 4, '1', '1', NOW(), NOW()),
  (410581, 410500, '林州市', 4, '1', '1', NOW(), NOW()),
  (410602, 410600, '鹤山区', 4, '1', '1', NOW(), NOW()),
  (410603, 410600, '山城区', 4, '1', '1', NOW(), NOW()),
  (410611, 410600, '淇滨区', 4, '1', '1', NOW(), NOW()),
  (410621, 410600, '浚县', 4, '1', '1', NOW(), NOW()),
  (410622, 410600, '淇县', 4, '1', '1', NOW(), NOW()),
  (410671, 410600, '鹤壁经济技术开发区', 4, '1', '1', NOW(), NOW()),
  (410702, 410700, '红旗区', 4, '1', '1', NOW(), NOW()),
  (410703, 410700, '卫滨区', 4, '1', '1', NOW(), NOW()),
  (410704, 410700, '凤泉区', 4, '1', '1', NOW(), NOW()),
  (410711, 410700, '牧野区', 4, '1', '1', NOW(), NOW()),
  (410721, 410700, '新乡县', 4, '1', '1', NOW(), NOW()),
  (410724, 410700, '获嘉县', 4, '1', '1', NOW(), NOW()),
  (410725, 410700, '原阳县', 4, '1', '1', NOW(), NOW()),
  (410726, 410700, '延津县', 4, '1', '1', NOW(), NOW()),
  (410727, 410700, '封丘县', 4, '1', '1', NOW(), NOW()),
  (410771, 410700, '新乡高新技术产业开发区', 4, '1', '1', NOW(), NOW()),
  (410772, 410700, '新乡经济技术开发区', 4, '1', '1', NOW(), NOW()),
  (410773, 410700, '新乡市平原城乡一体化示范区', 4, '1', '1', NOW(), NOW()),
  (410781, 410700, '卫辉市', 4, '1', '1', NOW(), NOW()),
  (410782, 410700, '辉县市', 4, '1', '1', NOW(), NOW()),
  (410783, 410700, '长垣市', 4, '1', '1', NOW(), NOW()),
  (410802, 410800, '解放区', 4, '1', '1', NOW(), NOW()),
  (410803, 410800, '中站区', 4, '1', '1', NOW(), NOW()),
  (410804, 410800, '马村区', 4, '1', '1', NOW(), NOW()),
  (410811, 410800, '山阳区', 4, '1', '1', NOW(), NOW()),
  (410821, 410800, '修武县', 4, '1', '1', NOW(), NOW()),
  (410822, 410800, '博爱县', 4, '1', '1', NOW(), NOW()),
  (410823, 410800, '武陟县', 4, '1', '1', NOW(), NOW()),
  (410825, 410800, '温县', 4, '1', '1', NOW(), NOW()),
  (410871, 410800, '焦作城乡一体化示范区', 4, '1', '1', NOW(), NOW()),
  (410882, 410800, '沁阳市', 4, '1', '1', NOW(), NOW()),
  (410883, 410800, '孟州市', 4, '1', '1', NOW(), NOW()),
  (410902, 410900, '华龙区', 4, '1', '1', NOW(), NOW()),
  (410922, 410900, '清丰县', 4, '1', '1', NOW(), NOW()),
  (410923, 410900, '南乐县', 4, '1', '1', NOW(), NOW()),
  (410926, 410900, '范县', 4, '1', '1', NOW(), NOW()),
  (410927, 410900, '台前县', 4, '1', '1', NOW(), NOW()),
  (410928, 410900, '濮阳县', 4, '1', '1', NOW(), NOW()),
  (410971, 410900, '河南濮阳工业园区', 4, '1', '1', NOW(), NOW()),
  (410972, 410900, '濮阳经济技术开发区', 4, '1', '1', NOW(), NOW()),
  (411002, 411000, '魏都区', 4, '1', '1', NOW(), NOW()),
  (411003, 411000, '建安区', 4, '1', '1', NOW(), NOW()),
  (411024, 411000, '鄢陵县', 4, '1', '1', NOW(), NOW()),
  (411025, 411000, '襄城县', 4, '1', '1', NOW(), NOW()),
  (411071, 411000, '许昌经济技术开发区', 4, '1', '1', NOW(), NOW()),
  (411081, 411000, '禹州市', 4, '1', '1', NOW(), NOW()),
  (411082, 411000, '长葛市', 4, '1', '1', NOW(), NOW()),
  (411102, 411100, '源汇区', 4, '1', '1', NOW(), NOW()),
  (411103, 411100, '郾城区', 4, '1', '1', NOW(), NOW()),
  (411104, 411100, '召陵区', 4, '1', '1', NOW(), NOW()),
  (411121, 411100, '舞阳县', 4, '1', '1', NOW(), NOW()),
  (411122, 411100, '临颍县', 4, '1', '1', NOW(), NOW()),
  (411171, 411100, '漯河经济技术开发区', 4, '1', '1', NOW(), NOW()),
  (411202, 411200, '湖滨区', 4, '1', '1', NOW(), NOW()),
  (411203, 411200, '陕州区', 4, '1', '1', NOW(), NOW()),
  (411221, 411200, '渑池县', 4, '1', '1', NOW(), NOW()),
  (411224, 411200, '卢氏县', 4, '1', '1', NOW(), NOW()),
  (411271, 411200, '河南三门峡经济开发区', 4, '1', '1', NOW(), NOW()),
  (411281, 411200, '义马市', 4, '1', '1', NOW(), NOW()),
  (411282, 411200, '灵宝市', 4, '1', '1', NOW(), NOW()),
  (411302, 411300, '宛城区', 4, '1', '1', NOW(), NOW()),
  (411303, 411300, '卧龙区', 4, '1', '1', NOW(), NOW()),
  (411321, 411300, '南召县', 4, '1', '1', NOW(), NOW()),
  (411322, 411300, '方城县', 4, '1', '1', NOW(), NOW()),
  (411323, 411300, '西峡县', 4, '1', '1', NOW(), NOW()),
  (411324, 411300, '镇平县', 4, '1', '1', NOW(), NOW()),
  (411325, 411300, '内乡县', 4, '1', '1', NOW(), NOW()),
  (411326, 411300, '淅川县', 4, '1', '1', NOW(), NOW()),
  (411327, 411300, '社旗县', 4, '1', '1', NOW(), NOW()),
  (411328, 411300, '唐河县', 4, '1', '1', NOW(), NOW()),
  (411329, 411300, '新野县', 4, '1', '1', NOW(), NOW()),
  (411330, 411300, '桐柏县', 4, '1', '1', NOW(), NOW()),
  (411371, 411300, '南阳高新技术产业开发区', 4, '1', '1', NOW(), NOW()),
  (411372, 411300, '南阳市城乡一体化示范区', 4, '1', '1', NOW(), NOW()),
  (411381, 411300, '邓州市', 4, '1', '1', NOW(), NOW()),
  (411402, 411400, '梁园区', 4, '1', '1', NOW(), NOW()),
  (411403, 411400, '睢阳区', 4, '1', '1', NOW(), NOW()),
  (411421, 411400, '民权县', 4, '1', '1', NOW(), NOW()),
  (411422, 411400, '睢县', 4, '1', '1', NOW(), NOW()),
  (411423, 411400, '宁陵县', 4, '1', '1', NOW(), NOW()),
  (411424, 411400, '柘城县', 4, '1', '1', NOW(), NOW()),
  (411425, 411400, '虞城县', 4, '1', '1', NOW(), NOW()),
  (411426, 411400, '夏邑县', 4, '1', '1', NOW(), NOW()),
  (411471, 411400, '豫东综合物流产业聚集区', 4, '1', '1', NOW(), NOW()),
  (411472, 411400, '河南商丘经济开发区', 4, '1', '1', NOW(), NOW()),
  (411481, 411400, '永城市', 4, '1', '1', NOW(), NOW()),
  (411502, 411500, '浉河区', 4, '1', '1', NOW(), NOW()),
  (411503, 411500, '平桥区', 4, '1', '1', NOW(), NOW()),
  (411521, 411500, '罗山县', 4, '1', '1', NOW(), NOW()),
  (411522, 411500, '光山县', 4, '1', '1', NOW(), NOW()),
  (411523, 411500, '新县', 4, '1', '1', NOW(), NOW()),
  (411524, 411500, '商城县', 4, '1', '1', NOW(), NOW()),
  (411525, 411500, '固始县', 4, '1', '1', NOW(), NOW()),
  (411526, 411500, '潢川县', 4, '1', '1', NOW(), NOW()),
  (411527, 411500, '淮滨县', 4, '1', '1', NOW(), NOW()),
  (411528, 411500, '息县', 4, '1', '1', NOW(), NOW()),
  (411571, 411500, '信阳高新技术产业开发区', 4, '1', '1', NOW(), NOW()),
  (411602, 411600, '川汇区', 4, '1', '1', NOW(), NOW()),
  (411603, 411600, '淮阳区', 4, '1', '1', NOW(), NOW()),
  (411621, 411600, '扶沟县', 4, '1', '1', NOW(), NOW()),
  (411622, 411600, '西华县', 4, '1', '1', NOW(), NOW()),
  (411623, 411600, '商水县', 4, '1', '1', NOW(), NOW()),
  (411624, 411600, '沈丘县', 4, '1', '1', NOW(), NOW()),
  (411625, 411600, '郸城县', 4, '1', '1', NOW(), NOW()),
  (411627, 411600, '太康县', 4, '1', '1', NOW(), NOW()),
  (411628, 411600, '鹿邑县', 4, '1', '1', NOW(), NOW()),
  (411671, 411600, '河南周口经济开发区', 4, '1', '1', NOW(), NOW()),
  (411681, 411600, '项城市', 4, '1', '1', NOW(), NOW()),
  (411702, 411700, '驿城区', 4, '1', '1', NOW(), NOW()),
  (411721, 411700, '西平县', 4, '1', '1', NOW(), NOW()),
  (411722, 411700, '上蔡县', 4, '1', '1', NOW(), NOW()),
  (411723, 411700, '平舆县', 4, '1', '1', NOW(), NOW()),
  (411724, 411700, '正阳县', 4, '1', '1', NOW(), NOW()),
  (411725, 411700, '确山县', 4, '1', '1', NOW(), NOW()),
  (411726, 411700, '泌阳县', 4, '1', '1', NOW(), NOW()),
  (411727, 411700, '汝南县', 4, '1', '1', NOW(), NOW()),
  (411728, 411700, '遂平县', 4, '1', '1', NOW(), NOW()),
  (411729, 411700, '新蔡县', 4, '1', '1', NOW(), NOW()),
  (411771, 411700, '河南驻马店经济开发区', 4, '1', '1', NOW(), NOW()),
  (419001, 419000, '济源市', 4, '1', '1', NOW(), NOW()),
  (420102, 420100, '江岸区', 4, '1', '1', NOW(), NOW()),
  (420103, 420100, '江汉区', 4, '1', '1', NOW(), NOW()),
  (420104, 420100, '硚口区', 4, '1', '1', NOW(), NOW()),
  (420105, 420100, '汉阳区', 4, '1', '1', NOW(), NOW()),
  (420106, 420100, '武昌区', 4, '1', '1', NOW(), NOW()),
  (420107, 420100, '青山区', 4, '1', '1', NOW(), NOW()),
  (420111, 420100, '洪山区', 4, '1', '1', NOW(), NOW()),
  (420112, 420100, '东西湖区', 4, '1', '1', NOW(), NOW()),
  (420113, 420100, '汉南区', 4, '1', '1', NOW(), NOW()),
  (420114, 420100, '蔡甸区', 4, '1', '1', NOW(), NOW()),
  (420115, 420100, '江夏区', 4, '1', '1', NOW(), NOW()),
  (420116, 420100, '黄陂区', 4, '1', '1', NOW(), NOW()),
  (420117, 420100, '新洲区', 4, '1', '1', NOW(), NOW()),
  (420202, 420200, '黄石港区', 4, '1', '1', NOW(), NOW()),
  (420203, 420200, '西塞山区', 4, '1', '1', NOW(), NOW()),
  (420204, 420200, '下陆区', 4, '1', '1', NOW(), NOW()),
  (420205, 420200, '铁山区', 4, '1', '1', NOW(), NOW()),
  (420222, 420200, '阳新县', 4, '1', '1', NOW(), NOW()),
  (420281, 420200, '大冶市', 4, '1', '1', NOW(), NOW()),
  (420302, 420300, '茅箭区', 4, '1', '1', NOW(), NOW()),
  (420303, 420300, '张湾区', 4, '1', '1', NOW(), NOW()),
  (420304, 420300, '郧阳区', 4, '1', '1', NOW(), NOW()),
  (420322, 420300, '郧西县', 4, '1', '1', NOW(), NOW()),
  (420323, 420300, '竹山县', 4, '1', '1', NOW(), NOW()),
  (420324, 420300, '竹溪县', 4, '1', '1', NOW(), NOW()),
  (420325, 420300, '房县', 4, '1', '1', NOW(), NOW()),
  (420381, 420300, '丹江口市', 4, '1', '1', NOW(), NOW()),
  (420502, 420500, '西陵区', 4, '1', '1', NOW(), NOW()),
  (420503, 420500, '伍家岗区', 4, '1', '1', NOW(), NOW()),
  (420504, 420500, '点军区', 4, '1', '1', NOW(), NOW()),
  (420505, 420500, '猇亭区', 4, '1', '1', NOW(), NOW()),
  (420506, 420500, '夷陵区', 4, '1', '1', NOW(), NOW()),
  (420525, 420500, '远安县', 4, '1', '1', NOW(), NOW()),
  (420526, 420500, '兴山县', 4, '1', '1', NOW(), NOW()),
  (420527, 420500, '秭归县', 4, '1', '1', NOW(), NOW()),
  (420528, 420500, '长阳土家族自治县', 4, '1', '1', NOW(), NOW()),
  (420529, 420500, '五峰土家族自治县', 4, '1', '1', NOW(), NOW()),
  (420581, 420500, '宜都市', 4, '1', '1', NOW(), NOW()),
  (420582, 420500, '当阳市', 4, '1', '1', NOW(), NOW()),
  (420583, 420500, '枝江市', 4, '1', '1', NOW(), NOW()),
  (420602, 420600, '襄城区', 4, '1', '1', NOW(), NOW()),
  (420606, 420600, '樊城区', 4, '1', '1', NOW(), NOW()),
  (420607, 420600, '襄州区', 4, '1', '1', NOW(), NOW()),
  (420624, 420600, '南漳县', 4, '1', '1', NOW(), NOW()),
  (420625, 420600, '谷城县', 4, '1', '1', NOW(), NOW()),
  (420626, 420600, '保康县', 4, '1', '1', NOW(), NOW()),
  (420682, 420600, '老河口市', 4, '1', '1', NOW(), NOW()),
  (420683, 420600, '枣阳市', 4, '1', '1', NOW(), NOW()),
  (420684, 420600, '宜城市', 4, '1', '1', NOW(), NOW()),
  (420702, 420700, '梁子湖区', 4, '1', '1', NOW(), NOW()),
  (420703, 420700, '华容区', 4, '1', '1', NOW(), NOW()),
  (420704, 420700, '鄂城区', 4, '1', '1', NOW(), NOW()),
  (420802, 420800, '东宝区', 4, '1', '1', NOW(), NOW()),
  (420804, 420800, '掇刀区', 4, '1', '1', NOW(), NOW()),
  (420822, 420800, '沙洋县', 4, '1', '1', NOW(), NOW()),
  (420881, 420800, '钟祥市', 4, '1', '1', NOW(), NOW()),
  (420882, 420800, '京山市', 4, '1', '1', NOW(), NOW()),
  (420902, 420900, '孝南区', 4, '1', '1', NOW(), NOW()),
  (420921, 420900, '孝昌县', 4, '1', '1', NOW(), NOW()),
  (420922, 420900, '大悟县', 4, '1', '1', NOW(), NOW()),
  (420923, 420900, '云梦县', 4, '1', '1', NOW(), NOW()),
  (420981, 420900, '应城市', 4, '1', '1', NOW(), NOW()),
  (420982, 420900, '安陆市', 4, '1', '1', NOW(), NOW()),
  (420984, 420900, '汉川市', 4, '1', '1', NOW(), NOW()),
  (421002, 421000, '沙市区', 4, '1', '1', NOW(), NOW()),
  (421003, 421000, '荆州区', 4, '1', '1', NOW(), NOW()),
  (421022, 421000, '公安县', 4, '1', '1', NOW(), NOW()),
  (421024, 421000, '江陵县', 4, '1', '1', NOW(), NOW()),
  (421071, 421000, '荆州经济技术开发区', 4, '1', '1', NOW(), NOW()),
  (421081, 421000, '石首市', 4, '1', '1', NOW(), NOW()),
  (421083, 421000, '洪湖市', 4, '1', '1', NOW(), NOW()),
  (421087, 421000, '松滋市', 4, '1', '1', NOW(), NOW()),
  (421088, 421000, '监利市', 4, '1', '1', NOW(), NOW()),
  (421102, 421100, '黄州区', 4, '1', '1', NOW(), NOW()),
  (421121, 421100, '团风县', 4, '1', '1', NOW(), NOW()),
  (421122, 421100, '红安县', 4, '1', '1', NOW(), NOW()),
  (421123, 421100, '罗田县', 4, '1', '1', NOW(), NOW()),
  (421124, 421100, '英山县', 4, '1', '1', NOW(), NOW()),
  (421125, 421100, '浠水县', 4, '1', '1', NOW(), NOW()),
  (421126, 421100, '蕲春县', 4, '1', '1', NOW(), NOW()),
  (421127, 421100, '黄梅县', 4, '1', '1', NOW(), NOW()),
  (421171, 421100, '龙感湖管理区', 4, '1', '1', NOW(), NOW()),
  (421181, 421100, '麻城市', 4, '1', '1', NOW(), NOW()),
  (421182, 421100, '武穴市', 4, '1', '1', NOW(), NOW()),
  (421202, 421200, '咸安区', 4, '1', '1', NOW(), NOW()),
  (421221, 421200, '嘉鱼县', 4, '1', '1', NOW(), NOW()),
  (421222, 421200, '通城县', 4, '1', '1', NOW(), NOW()),
  (421223, 421200, '崇阳县', 4, '1', '1', NOW(), NOW()),
  (421224, 421200, '通山县', 4, '1', '1', NOW(), NOW()),
  (421281, 421200, '赤壁市', 4, '1', '1', NOW(), NOW()),
  (421303, 421300, '曾都区', 4, '1', '1', NOW(), NOW()),
  (421321, 421300, '随县', 4, '1', '1', NOW(), NOW()),
  (421381, 421300, '广水市', 4, '1', '1', NOW(), NOW()),
  (422801, 422800, '恩施市', 4, '1', '1', NOW(), NOW()),
  (422802, 422800, '利川市', 4, '1', '1', NOW(), NOW()),
  (422822, 422800, '建始县', 4, '1', '1', NOW(), NOW()),
  (422823, 422800, '巴东县', 4, '1', '1', NOW(), NOW()),
  (422825, 422800, '宣恩县', 4, '1', '1', NOW(), NOW()),
  (422826, 422800, '咸丰县', 4, '1', '1', NOW(), NOW()),
  (422827, 422800, '来凤县', 4, '1', '1', NOW(), NOW()),
  (422828, 422800, '鹤峰县', 4, '1', '1', NOW(), NOW()),
  (429004, 429000, '仙桃市', 4, '1', '1', NOW(), NOW()),
  (429005, 429000, '潜江市', 4, '1', '1', NOW(), NOW()),
  (429006, 429000, '天门市', 4, '1', '1', NOW(), NOW()),
  (429021, 429000, '神农架林区', 4, '1', '1', NOW(), NOW()),
  (430102, 430100, '芙蓉区', 4, '1', '1', NOW(), NOW()),
  (430103, 430100, '天心区', 4, '1', '1', NOW(), NOW()),
  (430104, 430100, '岳麓区', 4, '1', '1', NOW(), NOW()),
  (430105, 430100, '开福区', 4, '1', '1', NOW(), NOW()),
  (430111, 430100, '雨花区', 4, '1', '1', NOW(), NOW()),
  (430112, 430100, '望城区', 4, '1', '1', NOW(), NOW()),
  (430121, 430100, '长沙县', 4, '1', '1', NOW(), NOW()),
  (430181, 430100, '浏阳市', 4, '1', '1', NOW(), NOW()),
  (430182, 430100, '宁乡市', 4, '1', '1', NOW(), NOW()),
  (430202, 430200, '荷塘区', 4, '1', '1', NOW(), NOW()),
  (430203, 430200, '芦淞区', 4, '1', '1', NOW(), NOW()),
  (430204, 430200, '石峰区', 4, '1', '1', NOW(), NOW()),
  (430211, 430200, '天元区', 4, '1', '1', NOW(), NOW()),
  (430212, 430200, '渌口区', 4, '1', '1', NOW(), NOW()),
  (430223, 430200, '攸县', 4, '1', '1', NOW(), NOW()),
  (430224, 430200, '茶陵县', 4, '1', '1', NOW(), NOW()),
  (430225, 430200, '炎陵县', 4, '1', '1', NOW(), NOW()),
  (430271, 430200, '云龙示范区', 4, '1', '1', NOW(), NOW()),
  (430281, 430200, '醴陵市', 4, '1', '1', NOW(), NOW()),
  (430302, 430300, '雨湖区', 4, '1', '1', NOW(), NOW()),
  (430304, 430300, '岳塘区', 4, '1', '1', NOW(), NOW()),
  (430321, 430300, '湘潭县', 4, '1', '1', NOW(), NOW()),
  (430371, 430300, '湖南湘潭高新技术产业园区', 4, '1', '1', NOW(), NOW()),
  (430372, 430300, '湘潭昭山示范区', 4, '1', '1', NOW(), NOW()),
  (430373, 430300, '湘潭九华示范区', 4, '1', '1', NOW(), NOW()),
  (430381, 430300, '湘乡市', 4, '1', '1', NOW(), NOW()),
  (430382, 430300, '韶山市', 4, '1', '1', NOW(), NOW()),
  (430405, 430400, '珠晖区', 4, '1', '1', NOW(), NOW()),
  (430406, 430400, '雁峰区', 4, '1', '1', NOW(), NOW()),
  (430407, 430400, '石鼓区', 4, '1', '1', NOW(), NOW()),
  (430408, 430400, '蒸湘区', 4, '1', '1', NOW(), NOW()),
  (430412, 430400, '南岳区', 4, '1', '1', NOW(), NOW()),
  (430421, 430400, '衡阳县', 4, '1', '1', NOW(), NOW()),
  (430422, 430400, '衡南县', 4, '1', '1', NOW(), NOW()),
  (430423, 430400, '衡山县', 4, '1', '1', NOW(), NOW()),
  (430424, 430400, '衡东县', 4, '1', '1', NOW(), NOW()),
  (430426, 430400, '祁东县', 4, '1', '1', NOW(), NOW()),
  (430471, 430400, '衡阳综合保税区', 4, '1', '1', NOW(), NOW()),
  (430472, 430400, '湖南衡阳高新技术产业园区', 4, '1', '1', NOW(), NOW()),
  (430473, 430400, '湖南衡阳松木经济开发区', 4, '1', '1', NOW(), NOW()),
  (430481, 430400, '耒阳市', 4, '1', '1', NOW(), NOW()),
  (430482, 430400, '常宁市', 4, '1', '1', NOW(), NOW()),
  (430502, 430500, '双清区', 4, '1', '1', NOW(), NOW()),
  (430503, 430500, '大祥区', 4, '1', '1', NOW(), NOW()),
  (430511, 430500, '北塔区', 4, '1', '1', NOW(), NOW()),
  (430522, 430500, '新邵县', 4, '1', '1', NOW(), NOW()),
  (430523, 430500, '邵阳县', 4, '1', '1', NOW(), NOW()),
  (430524, 430500, '隆回县', 4, '1', '1', NOW(), NOW()),
  (430525, 430500, '洞口县', 4, '1', '1', NOW(), NOW()),
  (430527, 430500, '绥宁县', 4, '1', '1', NOW(), NOW()),
  (430528, 430500, '新宁县', 4, '1', '1', NOW(), NOW()),
  (430529, 430500, '城步苗族自治县', 4, '1', '1', NOW(), NOW()),
  (430581, 430500, '武冈市', 4, '1', '1', NOW(), NOW()),
  (430582, 430500, '邵东市', 4, '1', '1', NOW(), NOW()),
  (430602, 430600, '岳阳楼区', 4, '1', '1', NOW(), NOW()),
  (430603, 430600, '云溪区', 4, '1', '1', NOW(), NOW()),
  (430611, 430600, '君山区', 4, '1', '1', NOW(), NOW()),
  (430621, 430600, '岳阳县', 4, '1', '1', NOW(), NOW()),
  (430623, 430600, '华容县', 4, '1', '1', NOW(), NOW()),
  (430624, 430600, '湘阴县', 4, '1', '1', NOW(), NOW()),
  (430626, 430600, '平江县', 4, '1', '1', NOW(), NOW()),
  (430671, 430600, '岳阳市屈原管理区', 4, '1', '1', NOW(), NOW()),
  (430681, 430600, '汨罗市', 4, '1', '1', NOW(), NOW()),
  (430682, 430600, '临湘市', 4, '1', '1', NOW(), NOW()),
  (430702, 430700, '武陵区', 4, '1', '1', NOW(), NOW()),
  (430703, 430700, '鼎城区', 4, '1', '1', NOW(), NOW()),
  (430721, 430700, '安乡县', 4, '1', '1', NOW(), NOW()),
  (430722, 430700, '汉寿县', 4, '1', '1', NOW(), NOW()),
  (430723, 430700, '澧县', 4, '1', '1', NOW(), NOW()),
  (430724, 430700, '临澧县', 4, '1', '1', NOW(), NOW()),
  (430725, 430700, '桃源县', 4, '1', '1', NOW(), NOW()),
  (430726, 430700, '石门县', 4, '1', '1', NOW(), NOW()),
  (430771, 430700, '常德市西洞庭管理区', 4, '1', '1', NOW(), NOW()),
  (430781, 430700, '津市市', 4, '1', '1', NOW(), NOW()),
  (430802, 430800, '永定区', 4, '1', '1', NOW(), NOW()),
  (430811, 430800, '武陵源区', 4, '1', '1', NOW(), NOW()),
  (430821, 430800, '慈利县', 4, '1', '1', NOW(), NOW()),
  (430822, 430800, '桑植县', 4, '1', '1', NOW(), NOW()),
  (430902, 430900, '资阳区', 4, '1', '1', NOW(), NOW()),
  (430903, 430900, '赫山区', 4, '1', '1', NOW(), NOW()),
  (430921, 430900, '南县', 4, '1', '1', NOW(), NOW()),
  (430922, 430900, '桃江县', 4, '1', '1', NOW(), NOW()),
  (430923, 430900, '安化县', 4, '1', '1', NOW(), NOW()),
  (430971, 430900, '益阳市大通湖管理区', 4, '1', '1', NOW(), NOW()),
  (430972, 430900, '湖南益阳高新技术产业园区', 4, '1', '1', NOW(), NOW()),
  (430981, 430900, '沅江市', 4, '1', '1', NOW(), NOW()),
  (431002, 431000, '北湖区', 4, '1', '1', NOW(), NOW()),
  (431003, 431000, '苏仙区', 4, '1', '1', NOW(), NOW()),
  (431021, 431000, '桂阳县', 4, '1', '1', NOW(), NOW()),
  (431022, 431000, '宜章县', 4, '1', '1', NOW(), NOW()),
  (431023, 431000, '永兴县', 4, '1', '1', NOW(), NOW()),
  (431024, 431000, '嘉禾县', 4, '1', '1', NOW(), NOW()),
  (431025, 431000, '临武县', 4, '1', '1', NOW(), NOW()),
  (431026, 431000, '汝城县', 4, '1', '1', NOW(), NOW()),
  (431027, 431000, '桂东县', 4, '1', '1', NOW(), NOW()),
  (431028, 431000, '安仁县', 4, '1', '1', NOW(), NOW()),
  (431081, 431000, '资兴市', 4, '1', '1', NOW(), NOW()),
  (431102, 431100, '零陵区', 4, '1', '1', NOW(), NOW()),
  (431103, 431100, '冷水滩区', 4, '1', '1', NOW(), NOW()),
  (431122, 431100, '东安县', 4, '1', '1', NOW(), NOW()),
  (431123, 431100, '双牌县', 4, '1', '1', NOW(), NOW()),
  (431124, 431100, '道县', 4, '1', '1', NOW(), NOW()),
  (431125, 431100, '江永县', 4, '1', '1', NOW(), NOW()),
  (431126, 431100, '宁远县', 4, '1', '1', NOW(), NOW()),
  (431127, 431100, '蓝山县', 4, '1', '1', NOW(), NOW()),
  (431128, 431100, '新田县', 4, '1', '1', NOW(), NOW()),
  (431129, 431100, '江华瑶族自治县', 4, '1', '1', NOW(), NOW()),
  (431171, 431100, '永州经济技术开发区', 4, '1', '1', NOW(), NOW()),
  (431173, 431100, '永州市回龙圩管理区', 4, '1', '1', NOW(), NOW()),
  (431181, 431100, '祁阳市', 4, '1', '1', NOW(), NOW()),
  (431202, 431200, '鹤城区', 4, '1', '1', NOW(), NOW()),
  (431221, 431200, '中方县', 4, '1', '1', NOW(), NOW()),
  (431222, 431200, '沅陵县', 4, '1', '1', NOW(), NOW()),
  (431223, 431200, '辰溪县', 4, '1', '1', NOW(), NOW()),
  (431224, 431200, '溆浦县', 4, '1', '1', NOW(), NOW()),
  (431225, 431200, '会同县', 4, '1', '1', NOW(), NOW()),
  (431226, 431200, '麻阳苗族自治县', 4, '1', '1', NOW(), NOW()),
  (431227, 431200, '新晃侗族自治县', 4, '1', '1', NOW(), NOW()),
  (431228, 431200, '芷江侗族自治县', 4, '1', '1', NOW(), NOW()),
  (431229, 431200, '靖州苗族侗族自治县', 4, '1', '1', NOW(), NOW()),
  (431230, 431200, '通道侗族自治县', 4, '1', '1', NOW(), NOW()),
  (431271, 431200, '怀化市洪江管理区', 4, '1', '1', NOW(), NOW()),
  (431281, 431200, '洪江市', 4, '1', '1', NOW(), NOW()),
  (431302, 431300, '娄星区', 4, '1', '1', NOW(), NOW()),
  (431321, 431300, '双峰县', 4, '1', '1', NOW(), NOW()),
  (431322, 431300, '新化县', 4, '1', '1', NOW(), NOW()),
  (431381, 431300, '冷水江市', 4, '1', '1', NOW(), NOW()),
  (431382, 431300, '涟源市', 4, '1', '1', NOW(), NOW()),
  (433101, 433100, '吉首市', 4, '1', '1', NOW(), NOW()),
  (433122, 433100, '泸溪县', 4, '1', '1', NOW(), NOW()),
  (433123, 433100, '凤凰县', 4, '1', '1', NOW(), NOW()),
  (433124, 433100, '花垣县', 4, '1', '1', NOW(), NOW()),
  (433125, 433100, '保靖县', 4, '1', '1', NOW(), NOW()),
  (433126, 433100, '古丈县', 4, '1', '1', NOW(), NOW()),
  (433127, 433100, '永顺县', 4, '1', '1', NOW(), NOW()),
  (433130, 433100, '龙山县', 4, '1', '1', NOW(), NOW()),
  (440103, 440100, '荔湾区', 4, '1', '1', NOW(), NOW()),
  (440104, 440100, '越秀区', 4, '1', '1', NOW(), NOW()),
  (440105, 440100, '海珠区', 4, '1', '1', NOW(), NOW()),
  (440106, 440100, '天河区', 4, '1', '1', NOW(), NOW()),
  (440111, 440100, '白云区', 4, '1', '1', NOW(), NOW()),
  (440112, 440100, '黄埔区', 4, '1', '1', NOW(), NOW()),
  (440113, 440100, '番禺区', 4, '1', '1', NOW(), NOW()),
  (440114, 440100, '花都区', 4, '1', '1', NOW(), NOW()),
  (440115, 440100, '南沙区', 4, '1', '1', NOW(), NOW()),
  (440117, 440100, '从化区', 4, '1', '1', NOW(), NOW());
INSERT INTO `platform_area` (`id`, `parent_id`, `name`, `type`, `creator`, `updater`, `create_time`, `update_time`) VALUES
  (440118, 440100, '增城区', 4, '1', '1', NOW(), NOW()),
  (440203, 440200, '武江区', 4, '1', '1', NOW(), NOW()),
  (440204, 440200, '浈江区', 4, '1', '1', NOW(), NOW()),
  (440205, 440200, '曲江区', 4, '1', '1', NOW(), NOW()),
  (440222, 440200, '始兴县', 4, '1', '1', NOW(), NOW()),
  (440224, 440200, '仁化县', 4, '1', '1', NOW(), NOW()),
  (440229, 440200, '翁源县', 4, '1', '1', NOW(), NOW()),
  (440232, 440200, '乳源瑶族自治县', 4, '1', '1', NOW(), NOW()),
  (440233, 440200, '新丰县', 4, '1', '1', NOW(), NOW()),
  (440281, 440200, '乐昌市', 4, '1', '1', NOW(), NOW()),
  (440282, 440200, '南雄市', 4, '1', '1', NOW(), NOW()),
  (440303, 440300, '罗湖区', 4, '1', '1', NOW(), NOW()),
  (440304, 440300, '福田区', 4, '1', '1', NOW(), NOW()),
  (440305, 440300, '南山区', 4, '1', '1', NOW(), NOW()),
  (440306, 440300, '宝安区', 4, '1', '1', NOW(), NOW()),
  (440307, 440300, '龙岗区', 4, '1', '1', NOW(), NOW()),
  (440308, 440300, '盐田区', 4, '1', '1', NOW(), NOW()),
  (440309, 440300, '龙华区', 4, '1', '1', NOW(), NOW()),
  (440310, 440300, '坪山区', 4, '1', '1', NOW(), NOW()),
  (440311, 440300, '光明区', 4, '1', '1', NOW(), NOW()),
  (440402, 440400, '香洲区', 4, '1', '1', NOW(), NOW()),
  (440403, 440400, '斗门区', 4, '1', '1', NOW(), NOW()),
  (440404, 440400, '金湾区', 4, '1', '1', NOW(), NOW()),
  (440507, 440500, '龙湖区', 4, '1', '1', NOW(), NOW()),
  (440511, 440500, '金平区', 4, '1', '1', NOW(), NOW()),
  (440512, 440500, '濠江区', 4, '1', '1', NOW(), NOW()),
  (440513, 440500, '潮阳区', 4, '1', '1', NOW(), NOW()),
  (440514, 440500, '潮南区', 4, '1', '1', NOW(), NOW()),
  (440515, 440500, '澄海区', 4, '1', '1', NOW(), NOW()),
  (440523, 440500, '南澳县', 4, '1', '1', NOW(), NOW()),
  (440604, 440600, '禅城区', 4, '1', '1', NOW(), NOW()),
  (440605, 440600, '南海区', 4, '1', '1', NOW(), NOW()),
  (440606, 440600, '顺德区', 4, '1', '1', NOW(), NOW()),
  (440607, 440600, '三水区', 4, '1', '1', NOW(), NOW()),
  (440608, 440600, '高明区', 4, '1', '1', NOW(), NOW()),
  (440703, 440700, '蓬江区', 4, '1', '1', NOW(), NOW()),
  (440704, 440700, '江海区', 4, '1', '1', NOW(), NOW()),
  (440705, 440700, '新会区', 4, '1', '1', NOW(), NOW()),
  (440781, 440700, '台山市', 4, '1', '1', NOW(), NOW()),
  (440783, 440700, '开平市', 4, '1', '1', NOW(), NOW()),
  (440784, 440700, '鹤山市', 4, '1', '1', NOW(), NOW()),
  (440785, 440700, '恩平市', 4, '1', '1', NOW(), NOW()),
  (440802, 440800, '赤坎区', 4, '1', '1', NOW(), NOW()),
  (440803, 440800, '霞山区', 4, '1', '1', NOW(), NOW()),
  (440804, 440800, '坡头区', 4, '1', '1', NOW(), NOW()),
  (440811, 440800, '麻章区', 4, '1', '1', NOW(), NOW()),
  (440823, 440800, '遂溪县', 4, '1', '1', NOW(), NOW()),
  (440825, 440800, '徐闻县', 4, '1', '1', NOW(), NOW()),
  (440881, 440800, '廉江市', 4, '1', '1', NOW(), NOW()),
  (440882, 440800, '雷州市', 4, '1', '1', NOW(), NOW()),
  (440883, 440800, '吴川市', 4, '1', '1', NOW(), NOW()),
  (440902, 440900, '茂南区', 4, '1', '1', NOW(), NOW()),
  (440904, 440900, '电白区', 4, '1', '1', NOW(), NOW()),
  (440981, 440900, '高州市', 4, '1', '1', NOW(), NOW()),
  (440982, 440900, '化州市', 4, '1', '1', NOW(), NOW()),
  (440983, 440900, '信宜市', 4, '1', '1', NOW(), NOW()),
  (441202, 441200, '端州区', 4, '1', '1', NOW(), NOW()),
  (441203, 441200, '鼎湖区', 4, '1', '1', NOW(), NOW()),
  (441204, 441200, '高要区', 4, '1', '1', NOW(), NOW()),
  (441223, 441200, '广宁县', 4, '1', '1', NOW(), NOW()),
  (441224, 441200, '怀集县', 4, '1', '1', NOW(), NOW()),
  (441225, 441200, '封开县', 4, '1', '1', NOW(), NOW()),
  (441226, 441200, '德庆县', 4, '1', '1', NOW(), NOW()),
  (441284, 441200, '四会市', 4, '1', '1', NOW(), NOW()),
  (441302, 441300, '惠城区', 4, '1', '1', NOW(), NOW()),
  (441303, 441300, '惠阳区', 4, '1', '1', NOW(), NOW()),
  (441322, 441300, '博罗县', 4, '1', '1', NOW(), NOW()),
  (441323, 441300, '惠东县', 4, '1', '1', NOW(), NOW()),
  (441324, 441300, '龙门县', 4, '1', '1', NOW(), NOW()),
  (441402, 441400, '梅江区', 4, '1', '1', NOW(), NOW()),
  (441403, 441400, '梅县区', 4, '1', '1', NOW(), NOW()),
  (441422, 441400, '大埔县', 4, '1', '1', NOW(), NOW()),
  (441423, 441400, '丰顺县', 4, '1', '1', NOW(), NOW()),
  (441424, 441400, '五华县', 4, '1', '1', NOW(), NOW()),
  (441426, 441400, '平远县', 4, '1', '1', NOW(), NOW()),
  (441427, 441400, '蕉岭县', 4, '1', '1', NOW(), NOW()),
  (441481, 441400, '兴宁市', 4, '1', '1', NOW(), NOW()),
  (441502, 441500, '城区', 4, '1', '1', NOW(), NOW()),
  (441521, 441500, '海丰县', 4, '1', '1', NOW(), NOW()),
  (441523, 441500, '陆河县', 4, '1', '1', NOW(), NOW()),
  (441581, 441500, '陆丰市', 4, '1', '1', NOW(), NOW()),
  (441602, 441600, '源城区', 4, '1', '1', NOW(), NOW()),
  (441621, 441600, '紫金县', 4, '1', '1', NOW(), NOW()),
  (441622, 441600, '龙川县', 4, '1', '1', NOW(), NOW()),
  (441623, 441600, '连平县', 4, '1', '1', NOW(), NOW()),
  (441624, 441600, '和平县', 4, '1', '1', NOW(), NOW()),
  (441625, 441600, '东源县', 4, '1', '1', NOW(), NOW()),
  (441702, 441700, '江城区', 4, '1', '1', NOW(), NOW()),
  (441704, 441700, '阳东区', 4, '1', '1', NOW(), NOW()),
  (441721, 441700, '阳西县', 4, '1', '1', NOW(), NOW()),
  (441781, 441700, '阳春市', 4, '1', '1', NOW(), NOW()),
  (441802, 441800, '清城区', 4, '1', '1', NOW(), NOW()),
  (441803, 441800, '清新区', 4, '1', '1', NOW(), NOW()),
  (441821, 441800, '佛冈县', 4, '1', '1', NOW(), NOW()),
  (441823, 441800, '阳山县', 4, '1', '1', NOW(), NOW()),
  (441825, 441800, '连山壮族瑶族自治县', 4, '1', '1', NOW(), NOW()),
  (441826, 441800, '连南瑶族自治县', 4, '1', '1', NOW(), NOW()),
  (441881, 441800, '英德市', 4, '1', '1', NOW(), NOW()),
  (441882, 441800, '连州市', 4, '1', '1', NOW(), NOW()),
  (445102, 445100, '湘桥区', 4, '1', '1', NOW(), NOW()),
  (445103, 445100, '潮安区', 4, '1', '1', NOW(), NOW()),
  (445122, 445100, '饶平县', 4, '1', '1', NOW(), NOW()),
  (445202, 445200, '榕城区', 4, '1', '1', NOW(), NOW()),
  (445203, 445200, '揭东区', 4, '1', '1', NOW(), NOW()),
  (445222, 445200, '揭西县', 4, '1', '1', NOW(), NOW()),
  (445224, 445200, '惠来县', 4, '1', '1', NOW(), NOW()),
  (445281, 445200, '普宁市', 4, '1', '1', NOW(), NOW()),
  (445302, 445300, '云城区', 4, '1', '1', NOW(), NOW()),
  (445303, 445300, '云安区', 4, '1', '1', NOW(), NOW()),
  (445321, 445300, '新兴县', 4, '1', '1', NOW(), NOW()),
  (445322, 445300, '郁南县', 4, '1', '1', NOW(), NOW()),
  (445381, 445300, '罗定市', 4, '1', '1', NOW(), NOW()),
  (450102, 450100, '兴宁区', 4, '1', '1', NOW(), NOW()),
  (450103, 450100, '青秀区', 4, '1', '1', NOW(), NOW()),
  (450105, 450100, '江南区', 4, '1', '1', NOW(), NOW()),
  (450107, 450100, '西乡塘区', 4, '1', '1', NOW(), NOW()),
  (450108, 450100, '良庆区', 4, '1', '1', NOW(), NOW()),
  (450109, 450100, '邕宁区', 4, '1', '1', NOW(), NOW()),
  (450110, 450100, '武鸣区', 4, '1', '1', NOW(), NOW()),
  (450123, 450100, '隆安县', 4, '1', '1', NOW(), NOW()),
  (450124, 450100, '马山县', 4, '1', '1', NOW(), NOW()),
  (450125, 450100, '上林县', 4, '1', '1', NOW(), NOW()),
  (450126, 450100, '宾阳县', 4, '1', '1', NOW(), NOW()),
  (450181, 450100, '横州市', 4, '1', '1', NOW(), NOW()),
  (450202, 450200, '城中区', 4, '1', '1', NOW(), NOW()),
  (450203, 450200, '鱼峰区', 4, '1', '1', NOW(), NOW()),
  (450204, 450200, '柳南区', 4, '1', '1', NOW(), NOW()),
  (450205, 450200, '柳北区', 4, '1', '1', NOW(), NOW()),
  (450206, 450200, '柳江区', 4, '1', '1', NOW(), NOW()),
  (450222, 450200, '柳城县', 4, '1', '1', NOW(), NOW()),
  (450223, 450200, '鹿寨县', 4, '1', '1', NOW(), NOW()),
  (450224, 450200, '融安县', 4, '1', '1', NOW(), NOW()),
  (450225, 450200, '融水苗族自治县', 4, '1', '1', NOW(), NOW()),
  (450226, 450200, '三江侗族自治县', 4, '1', '1', NOW(), NOW()),
  (450302, 450300, '秀峰区', 4, '1', '1', NOW(), NOW()),
  (450303, 450300, '叠彩区', 4, '1', '1', NOW(), NOW()),
  (450304, 450300, '象山区', 4, '1', '1', NOW(), NOW()),
  (450305, 450300, '七星区', 4, '1', '1', NOW(), NOW()),
  (450311, 450300, '雁山区', 4, '1', '1', NOW(), NOW()),
  (450312, 450300, '临桂区', 4, '1', '1', NOW(), NOW()),
  (450321, 450300, '阳朔县', 4, '1', '1', NOW(), NOW()),
  (450323, 450300, '灵川县', 4, '1', '1', NOW(), NOW()),
  (450324, 450300, '全州县', 4, '1', '1', NOW(), NOW()),
  (450325, 450300, '兴安县', 4, '1', '1', NOW(), NOW()),
  (450326, 450300, '永福县', 4, '1', '1', NOW(), NOW()),
  (450327, 450300, '灌阳县', 4, '1', '1', NOW(), NOW()),
  (450328, 450300, '龙胜各族自治县', 4, '1', '1', NOW(), NOW()),
  (450329, 450300, '资源县', 4, '1', '1', NOW(), NOW()),
  (450330, 450300, '平乐县', 4, '1', '1', NOW(), NOW()),
  (450332, 450300, '恭城瑶族自治县', 4, '1', '1', NOW(), NOW()),
  (450381, 450300, '荔浦市', 4, '1', '1', NOW(), NOW()),
  (450403, 450400, '万秀区', 4, '1', '1', NOW(), NOW()),
  (450405, 450400, '长洲区', 4, '1', '1', NOW(), NOW()),
  (450406, 450400, '龙圩区', 4, '1', '1', NOW(), NOW()),
  (450421, 450400, '苍梧县', 4, '1', '1', NOW(), NOW()),
  (450422, 450400, '藤县', 4, '1', '1', NOW(), NOW()),
  (450423, 450400, '蒙山县', 4, '1', '1', NOW(), NOW()),
  (450481, 450400, '岑溪市', 4, '1', '1', NOW(), NOW()),
  (450502, 450500, '海城区', 4, '1', '1', NOW(), NOW()),
  (450503, 450500, '银海区', 4, '1', '1', NOW(), NOW()),
  (450512, 450500, '铁山港区', 4, '1', '1', NOW(), NOW()),
  (450521, 450500, '合浦县', 4, '1', '1', NOW(), NOW()),
  (450602, 450600, '港口区', 4, '1', '1', NOW(), NOW()),
  (450603, 450600, '防城区', 4, '1', '1', NOW(), NOW()),
  (450621, 450600, '上思县', 4, '1', '1', NOW(), NOW()),
  (450681, 450600, '东兴市', 4, '1', '1', NOW(), NOW()),
  (450702, 450700, '钦南区', 4, '1', '1', NOW(), NOW()),
  (450703, 450700, '钦北区', 4, '1', '1', NOW(), NOW()),
  (450721, 450700, '灵山县', 4, '1', '1', NOW(), NOW()),
  (450722, 450700, '浦北县', 4, '1', '1', NOW(), NOW()),
  (450802, 450800, '港北区', 4, '1', '1', NOW(), NOW()),
  (450803, 450800, '港南区', 4, '1', '1', NOW(), NOW()),
  (450804, 450800, '覃塘区', 4, '1', '1', NOW(), NOW()),
  (450821, 450800, '平南县', 4, '1', '1', NOW(), NOW()),
  (450881, 450800, '桂平市', 4, '1', '1', NOW(), NOW()),
  (450902, 450900, '玉州区', 4, '1', '1', NOW(), NOW()),
  (450903, 450900, '福绵区', 4, '1', '1', NOW(), NOW()),
  (450921, 450900, '容县', 4, '1', '1', NOW(), NOW()),
  (450922, 450900, '陆川县', 4, '1', '1', NOW(), NOW()),
  (450923, 450900, '博白县', 4, '1', '1', NOW(), NOW()),
  (450924, 450900, '兴业县', 4, '1', '1', NOW(), NOW()),
  (450981, 450900, '北流市', 4, '1', '1', NOW(), NOW()),
  (451002, 451000, '右江区', 4, '1', '1', NOW(), NOW()),
  (451003, 451000, '田阳区', 4, '1', '1', NOW(), NOW()),
  (451022, 451000, '田东县', 4, '1', '1', NOW(), NOW()),
  (451024, 451000, '德保县', 4, '1', '1', NOW(), NOW()),
  (451026, 451000, '那坡县', 4, '1', '1', NOW(), NOW()),
  (451027, 451000, '凌云县', 4, '1', '1', NOW(), NOW()),
  (451028, 451000, '乐业县', 4, '1', '1', NOW(), NOW()),
  (451029, 451000, '田林县', 4, '1', '1', NOW(), NOW()),
  (451030, 451000, '西林县', 4, '1', '1', NOW(), NOW()),
  (451031, 451000, '隆林各族自治县', 4, '1', '1', NOW(), NOW()),
  (451081, 451000, '靖西市', 4, '1', '1', NOW(), NOW()),
  (451082, 451000, '平果市', 4, '1', '1', NOW(), NOW()),
  (451102, 451100, '八步区', 4, '1', '1', NOW(), NOW()),
  (451103, 451100, '平桂区', 4, '1', '1', NOW(), NOW()),
  (451121, 451100, '昭平县', 4, '1', '1', NOW(), NOW()),
  (451122, 451100, '钟山县', 4, '1', '1', NOW(), NOW()),
  (451123, 451100, '富川瑶族自治县', 4, '1', '1', NOW(), NOW()),
  (451202, 451200, '金城江区', 4, '1', '1', NOW(), NOW()),
  (451203, 451200, '宜州区', 4, '1', '1', NOW(), NOW()),
  (451221, 451200, '南丹县', 4, '1', '1', NOW(), NOW()),
  (451222, 451200, '天峨县', 4, '1', '1', NOW(), NOW()),
  (451223, 451200, '凤山县', 4, '1', '1', NOW(), NOW()),
  (451224, 451200, '东兰县', 4, '1', '1', NOW(), NOW()),
  (451225, 451200, '罗城仫佬族自治县', 4, '1', '1', NOW(), NOW()),
  (451226, 451200, '环江毛南族自治县', 4, '1', '1', NOW(), NOW()),
  (451227, 451200, '巴马瑶族自治县', 4, '1', '1', NOW(), NOW()),
  (451228, 451200, '都安瑶族自治县', 4, '1', '1', NOW(), NOW()),
  (451229, 451200, '大化瑶族自治县', 4, '1', '1', NOW(), NOW()),
  (451302, 451300, '兴宾区', 4, '1', '1', NOW(), NOW()),
  (451321, 451300, '忻城县', 4, '1', '1', NOW(), NOW()),
  (451322, 451300, '象州县', 4, '1', '1', NOW(), NOW()),
  (451323, 451300, '武宣县', 4, '1', '1', NOW(), NOW()),
  (451324, 451300, '金秀瑶族自治县', 4, '1', '1', NOW(), NOW()),
  (451381, 451300, '合山市', 4, '1', '1', NOW(), NOW()),
  (451402, 451400, '江州区', 4, '1', '1', NOW(), NOW()),
  (451421, 451400, '扶绥县', 4, '1', '1', NOW(), NOW()),
  (451422, 451400, '宁明县', 4, '1', '1', NOW(), NOW()),
  (451423, 451400, '龙州县', 4, '1', '1', NOW(), NOW()),
  (451424, 451400, '大新县', 4, '1', '1', NOW(), NOW()),
  (451425, 451400, '天等县', 4, '1', '1', NOW(), NOW()),
  (451481, 451400, '凭祥市', 4, '1', '1', NOW(), NOW()),
  (460105, 460100, '秀英区', 4, '1', '1', NOW(), NOW()),
  (460106, 460100, '龙华区', 4, '1', '1', NOW(), NOW()),
  (460107, 460100, '琼山区', 4, '1', '1', NOW(), NOW()),
  (460108, 460100, '美兰区', 4, '1', '1', NOW(), NOW()),
  (460202, 460200, '海棠区', 4, '1', '1', NOW(), NOW()),
  (460203, 460200, '吉阳区', 4, '1', '1', NOW(), NOW()),
  (460204, 460200, '天涯区', 4, '1', '1', NOW(), NOW()),
  (460205, 460200, '崖州区', 4, '1', '1', NOW(), NOW()),
  (460321, 460300, '西沙群岛', 4, '1', '1', NOW(), NOW()),
  (460322, 460300, '南沙群岛', 4, '1', '1', NOW(), NOW()),
  (460323, 460300, '中沙群岛的岛礁及其海域', 4, '1', '1', NOW(), NOW()),
  (469001, 469000, '五指山市', 4, '1', '1', NOW(), NOW()),
  (469002, 469000, '琼海市', 4, '1', '1', NOW(), NOW()),
  (469005, 469000, '文昌市', 4, '1', '1', NOW(), NOW()),
  (469006, 469000, '万宁市', 4, '1', '1', NOW(), NOW()),
  (469007, 469000, '东方市', 4, '1', '1', NOW(), NOW()),
  (469021, 469000, '定安县', 4, '1', '1', NOW(), NOW()),
  (469022, 469000, '屯昌县', 4, '1', '1', NOW(), NOW()),
  (469023, 469000, '澄迈县', 4, '1', '1', NOW(), NOW()),
  (469024, 469000, '临高县', 4, '1', '1', NOW(), NOW()),
  (469025, 469000, '白沙黎族自治县', 4, '1', '1', NOW(), NOW()),
  (469026, 469000, '昌江黎族自治县', 4, '1', '1', NOW(), NOW()),
  (469027, 469000, '乐东黎族自治县', 4, '1', '1', NOW(), NOW()),
  (469028, 469000, '陵水黎族自治县', 4, '1', '1', NOW(), NOW()),
  (469029, 469000, '保亭黎族苗族自治县', 4, '1', '1', NOW(), NOW()),
  (469030, 469000, '琼中黎族苗族自治县', 4, '1', '1', NOW(), NOW()),
  (500101, 500100, '万州区', 4, '1', '1', NOW(), NOW()),
  (500102, 500100, '涪陵区', 4, '1', '1', NOW(), NOW()),
  (500103, 500100, '渝中区', 4, '1', '1', NOW(), NOW()),
  (500104, 500100, '大渡口区', 4, '1', '1', NOW(), NOW()),
  (500105, 500100, '江北区', 4, '1', '1', NOW(), NOW()),
  (500106, 500100, '沙坪坝区', 4, '1', '1', NOW(), NOW()),
  (500107, 500100, '九龙坡区', 4, '1', '1', NOW(), NOW()),
  (500108, 500100, '南岸区', 4, '1', '1', NOW(), NOW()),
  (500109, 500100, '北碚区', 4, '1', '1', NOW(), NOW()),
  (500110, 500100, '綦江区', 4, '1', '1', NOW(), NOW()),
  (500111, 500100, '大足区', 4, '1', '1', NOW(), NOW()),
  (500112, 500100, '渝北区', 4, '1', '1', NOW(), NOW()),
  (500113, 500100, '巴南区', 4, '1', '1', NOW(), NOW()),
  (500114, 500100, '黔江区', 4, '1', '1', NOW(), NOW()),
  (500115, 500100, '长寿区', 4, '1', '1', NOW(), NOW()),
  (500116, 500100, '江津区', 4, '1', '1', NOW(), NOW()),
  (500117, 500100, '合川区', 4, '1', '1', NOW(), NOW()),
  (500118, 500100, '永川区', 4, '1', '1', NOW(), NOW()),
  (500119, 500100, '南川区', 4, '1', '1', NOW(), NOW()),
  (500120, 500100, '璧山区', 4, '1', '1', NOW(), NOW()),
  (500151, 500100, '铜梁区', 4, '1', '1', NOW(), NOW()),
  (500152, 500100, '潼南区', 4, '1', '1', NOW(), NOW()),
  (500153, 500100, '荣昌区', 4, '1', '1', NOW(), NOW()),
  (500154, 500100, '开州区', 4, '1', '1', NOW(), NOW()),
  (500155, 500100, '梁平区', 4, '1', '1', NOW(), NOW()),
  (500156, 500100, '武隆区', 4, '1', '1', NOW(), NOW()),
  (500229, 500100, '城口县', 4, '1', '1', NOW(), NOW()),
  (500230, 500100, '丰都县', 4, '1', '1', NOW(), NOW()),
  (500231, 500100, '垫江县', 4, '1', '1', NOW(), NOW()),
  (500233, 500100, '忠县', 4, '1', '1', NOW(), NOW()),
  (500235, 500100, '云阳县', 4, '1', '1', NOW(), NOW()),
  (500236, 500100, '奉节县', 4, '1', '1', NOW(), NOW()),
  (500237, 500100, '巫山县', 4, '1', '1', NOW(), NOW()),
  (500238, 500100, '巫溪县', 4, '1', '1', NOW(), NOW()),
  (500240, 500100, '石柱土家族自治县', 4, '1', '1', NOW(), NOW()),
  (500241, 500100, '秀山土家族苗族自治县', 4, '1', '1', NOW(), NOW()),
  (500242, 500100, '酉阳土家族苗族自治县', 4, '1', '1', NOW(), NOW()),
  (500243, 500100, '彭水苗族土家族自治县', 4, '1', '1', NOW(), NOW()),
  (510104, 510100, '锦江区', 4, '1', '1', NOW(), NOW()),
  (510105, 510100, '青羊区', 4, '1', '1', NOW(), NOW()),
  (510106, 510100, '金牛区', 4, '1', '1', NOW(), NOW()),
  (510107, 510100, '武侯区', 4, '1', '1', NOW(), NOW()),
  (510108, 510100, '成华区', 4, '1', '1', NOW(), NOW()),
  (510112, 510100, '龙泉驿区', 4, '1', '1', NOW(), NOW()),
  (510113, 510100, '青白江区', 4, '1', '1', NOW(), NOW()),
  (510114, 510100, '新都区', 4, '1', '1', NOW(), NOW()),
  (510115, 510100, '温江区', 4, '1', '1', NOW(), NOW()),
  (510116, 510100, '双流区', 4, '1', '1', NOW(), NOW()),
  (510117, 510100, '郫都区', 4, '1', '1', NOW(), NOW()),
  (510118, 510100, '新津区', 4, '1', '1', NOW(), NOW()),
  (510121, 510100, '金堂县', 4, '1', '1', NOW(), NOW()),
  (510129, 510100, '大邑县', 4, '1', '1', NOW(), NOW()),
  (510131, 510100, '蒲江县', 4, '1', '1', NOW(), NOW()),
  (510181, 510100, '都江堰市', 4, '1', '1', NOW(), NOW()),
  (510182, 510100, '彭州市', 4, '1', '1', NOW(), NOW()),
  (510183, 510100, '邛崃市', 4, '1', '1', NOW(), NOW()),
  (510184, 510100, '崇州市', 4, '1', '1', NOW(), NOW()),
  (510185, 510100, '简阳市', 4, '1', '1', NOW(), NOW()),
  (510302, 510300, '自流井区', 4, '1', '1', NOW(), NOW()),
  (510303, 510300, '贡井区', 4, '1', '1', NOW(), NOW()),
  (510304, 510300, '大安区', 4, '1', '1', NOW(), NOW()),
  (510311, 510300, '沿滩区', 4, '1', '1', NOW(), NOW()),
  (510321, 510300, '荣县', 4, '1', '1', NOW(), NOW()),
  (510322, 510300, '富顺县', 4, '1', '1', NOW(), NOW()),
  (510402, 510400, '东区', 4, '1', '1', NOW(), NOW()),
  (510403, 510400, '西区', 4, '1', '1', NOW(), NOW()),
  (510411, 510400, '仁和区', 4, '1', '1', NOW(), NOW()),
  (510421, 510400, '米易县', 4, '1', '1', NOW(), NOW()),
  (510422, 510400, '盐边县', 4, '1', '1', NOW(), NOW()),
  (510502, 510500, '江阳区', 4, '1', '1', NOW(), NOW()),
  (510503, 510500, '纳溪区', 4, '1', '1', NOW(), NOW()),
  (510504, 510500, '龙马潭区', 4, '1', '1', NOW(), NOW()),
  (510521, 510500, '泸县', 4, '1', '1', NOW(), NOW()),
  (510522, 510500, '合江县', 4, '1', '1', NOW(), NOW()),
  (510524, 510500, '叙永县', 4, '1', '1', NOW(), NOW()),
  (510525, 510500, '古蔺县', 4, '1', '1', NOW(), NOW()),
  (510603, 510600, '旌阳区', 4, '1', '1', NOW(), NOW()),
  (510604, 510600, '罗江区', 4, '1', '1', NOW(), NOW()),
  (510623, 510600, '中江县', 4, '1', '1', NOW(), NOW()),
  (510681, 510600, '广汉市', 4, '1', '1', NOW(), NOW()),
  (510682, 510600, '什邡市', 4, '1', '1', NOW(), NOW()),
  (510683, 510600, '绵竹市', 4, '1', '1', NOW(), NOW()),
  (510703, 510700, '涪城区', 4, '1', '1', NOW(), NOW()),
  (510704, 510700, '游仙区', 4, '1', '1', NOW(), NOW()),
  (510705, 510700, '安州区', 4, '1', '1', NOW(), NOW()),
  (510722, 510700, '三台县', 4, '1', '1', NOW(), NOW()),
  (510723, 510700, '盐亭县', 4, '1', '1', NOW(), NOW()),
  (510725, 510700, '梓潼县', 4, '1', '1', NOW(), NOW()),
  (510726, 510700, '北川羌族自治县', 4, '1', '1', NOW(), NOW()),
  (510727, 510700, '平武县', 4, '1', '1', NOW(), NOW()),
  (510781, 510700, '江油市', 4, '1', '1', NOW(), NOW()),
  (510802, 510800, '利州区', 4, '1', '1', NOW(), NOW()),
  (510811, 510800, '昭化区', 4, '1', '1', NOW(), NOW()),
  (510812, 510800, '朝天区', 4, '1', '1', NOW(), NOW()),
  (510821, 510800, '旺苍县', 4, '1', '1', NOW(), NOW()),
  (510822, 510800, '青川县', 4, '1', '1', NOW(), NOW()),
  (510823, 510800, '剑阁县', 4, '1', '1', NOW(), NOW()),
  (510824, 510800, '苍溪县', 4, '1', '1', NOW(), NOW()),
  (510903, 510900, '船山区', 4, '1', '1', NOW(), NOW()),
  (510904, 510900, '安居区', 4, '1', '1', NOW(), NOW()),
  (510921, 510900, '蓬溪县', 4, '1', '1', NOW(), NOW()),
  (510923, 510900, '大英县', 4, '1', '1', NOW(), NOW()),
  (510981, 510900, '射洪市', 4, '1', '1', NOW(), NOW()),
  (511002, 511000, '市中区', 4, '1', '1', NOW(), NOW()),
  (511011, 511000, '东兴区', 4, '1', '1', NOW(), NOW()),
  (511024, 511000, '威远县', 4, '1', '1', NOW(), NOW()),
  (511025, 511000, '资中县', 4, '1', '1', NOW(), NOW()),
  (511071, 511000, '内江经济开发区', 4, '1', '1', NOW(), NOW()),
  (511083, 511000, '隆昌市', 4, '1', '1', NOW(), NOW()),
  (511102, 511100, '市中区', 4, '1', '1', NOW(), NOW()),
  (511111, 511100, '沙湾区', 4, '1', '1', NOW(), NOW()),
  (511112, 511100, '五通桥区', 4, '1', '1', NOW(), NOW()),
  (511113, 511100, '金口河区', 4, '1', '1', NOW(), NOW()),
  (511123, 511100, '犍为县', 4, '1', '1', NOW(), NOW()),
  (511124, 511100, '井研县', 4, '1', '1', NOW(), NOW()),
  (511126, 511100, '夹江县', 4, '1', '1', NOW(), NOW()),
  (511129, 511100, '沐川县', 4, '1', '1', NOW(), NOW()),
  (511132, 511100, '峨边彝族自治县', 4, '1', '1', NOW(), NOW()),
  (511133, 511100, '马边彝族自治县', 4, '1', '1', NOW(), NOW()),
  (511181, 511100, '峨眉山市', 4, '1', '1', NOW(), NOW()),
  (511302, 511300, '顺庆区', 4, '1', '1', NOW(), NOW()),
  (511303, 511300, '高坪区', 4, '1', '1', NOW(), NOW()),
  (511304, 511300, '嘉陵区', 4, '1', '1', NOW(), NOW()),
  (511321, 511300, '南部县', 4, '1', '1', NOW(), NOW()),
  (511322, 511300, '营山县', 4, '1', '1', NOW(), NOW()),
  (511323, 511300, '蓬安县', 4, '1', '1', NOW(), NOW()),
  (511324, 511300, '仪陇县', 4, '1', '1', NOW(), NOW()),
  (511325, 511300, '西充县', 4, '1', '1', NOW(), NOW()),
  (511381, 511300, '阆中市', 4, '1', '1', NOW(), NOW()),
  (511402, 511400, '东坡区', 4, '1', '1', NOW(), NOW()),
  (511403, 511400, '彭山区', 4, '1', '1', NOW(), NOW()),
  (511421, 511400, '仁寿县', 4, '1', '1', NOW(), NOW()),
  (511423, 511400, '洪雅县', 4, '1', '1', NOW(), NOW()),
  (511424, 511400, '丹棱县', 4, '1', '1', NOW(), NOW()),
  (511425, 511400, '青神县', 4, '1', '1', NOW(), NOW()),
  (511502, 511500, '翠屏区', 4, '1', '1', NOW(), NOW()),
  (511503, 511500, '南溪区', 4, '1', '1', NOW(), NOW()),
  (511504, 511500, '叙州区', 4, '1', '1', NOW(), NOW()),
  (511523, 511500, '江安县', 4, '1', '1', NOW(), NOW()),
  (511524, 511500, '长宁县', 4, '1', '1', NOW(), NOW()),
  (511525, 511500, '高县', 4, '1', '1', NOW(), NOW()),
  (511526, 511500, '珙县', 4, '1', '1', NOW(), NOW()),
  (511527, 511500, '筠连县', 4, '1', '1', NOW(), NOW()),
  (511528, 511500, '兴文县', 4, '1', '1', NOW(), NOW()),
  (511529, 511500, '屏山县', 4, '1', '1', NOW(), NOW()),
  (511602, 511600, '广安区', 4, '1', '1', NOW(), NOW()),
  (511603, 511600, '前锋区', 4, '1', '1', NOW(), NOW()),
  (511621, 511600, '岳池县', 4, '1', '1', NOW(), NOW()),
  (511622, 511600, '武胜县', 4, '1', '1', NOW(), NOW()),
  (511623, 511600, '邻水县', 4, '1', '1', NOW(), NOW()),
  (511681, 511600, '华蓥市', 4, '1', '1', NOW(), NOW()),
  (511702, 511700, '通川区', 4, '1', '1', NOW(), NOW()),
  (511703, 511700, '达川区', 4, '1', '1', NOW(), NOW()),
  (511722, 511700, '宣汉县', 4, '1', '1', NOW(), NOW()),
  (511723, 511700, '开江县', 4, '1', '1', NOW(), NOW()),
  (511724, 511700, '大竹县', 4, '1', '1', NOW(), NOW()),
  (511725, 511700, '渠县', 4, '1', '1', NOW(), NOW()),
  (511771, 511700, '达州经济开发区', 4, '1', '1', NOW(), NOW()),
  (511781, 511700, '万源市', 4, '1', '1', NOW(), NOW()),
  (511802, 511800, '雨城区', 4, '1', '1', NOW(), NOW()),
  (511803, 511800, '名山区', 4, '1', '1', NOW(), NOW()),
  (511822, 511800, '荥经县', 4, '1', '1', NOW(), NOW()),
  (511823, 511800, '汉源县', 4, '1', '1', NOW(), NOW()),
  (511824, 511800, '石棉县', 4, '1', '1', NOW(), NOW()),
  (511825, 511800, '天全县', 4, '1', '1', NOW(), NOW()),
  (511826, 511800, '芦山县', 4, '1', '1', NOW(), NOW()),
  (511827, 511800, '宝兴县', 4, '1', '1', NOW(), NOW()),
  (511902, 511900, '巴州区', 4, '1', '1', NOW(), NOW()),
  (511903, 511900, '恩阳区', 4, '1', '1', NOW(), NOW()),
  (511921, 511900, '通江县', 4, '1', '1', NOW(), NOW()),
  (511922, 511900, '南江县', 4, '1', '1', NOW(), NOW()),
  (511923, 511900, '平昌县', 4, '1', '1', NOW(), NOW()),
  (511971, 511900, '巴中经济开发区', 4, '1', '1', NOW(), NOW()),
  (512002, 512000, '雁江区', 4, '1', '1', NOW(), NOW()),
  (512021, 512000, '安岳县', 4, '1', '1', NOW(), NOW()),
  (512022, 512000, '乐至县', 4, '1', '1', NOW(), NOW()),
  (513201, 513200, '马尔康市', 4, '1', '1', NOW(), NOW()),
  (513221, 513200, '汶川县', 4, '1', '1', NOW(), NOW()),
  (513222, 513200, '理县', 4, '1', '1', NOW(), NOW()),
  (513223, 513200, '茂县', 4, '1', '1', NOW(), NOW()),
  (513224, 513200, '松潘县', 4, '1', '1', NOW(), NOW()),
  (513225, 513200, '九寨沟县', 4, '1', '1', NOW(), NOW()),
  (513226, 513200, '金川县', 4, '1', '1', NOW(), NOW()),
  (513227, 513200, '小金县', 4, '1', '1', NOW(), NOW()),
  (513228, 513200, '黑水县', 4, '1', '1', NOW(), NOW()),
  (513230, 513200, '壤塘县', 4, '1', '1', NOW(), NOW()),
  (513231, 513200, '阿坝县', 4, '1', '1', NOW(), NOW()),
  (513232, 513200, '若尔盖县', 4, '1', '1', NOW(), NOW()),
  (513233, 513200, '红原县', 4, '1', '1', NOW(), NOW()),
  (513301, 513300, '康定市', 4, '1', '1', NOW(), NOW()),
  (513322, 513300, '泸定县', 4, '1', '1', NOW(), NOW()),
  (513323, 513300, '丹巴县', 4, '1', '1', NOW(), NOW()),
  (513324, 513300, '九龙县', 4, '1', '1', NOW(), NOW()),
  (513325, 513300, '雅江县', 4, '1', '1', NOW(), NOW()),
  (513326, 513300, '道孚县', 4, '1', '1', NOW(), NOW()),
  (513327, 513300, '炉霍县', 4, '1', '1', NOW(), NOW()),
  (513328, 513300, '甘孜县', 4, '1', '1', NOW(), NOW()),
  (513329, 513300, '新龙县', 4, '1', '1', NOW(), NOW()),
  (513330, 513300, '德格县', 4, '1', '1', NOW(), NOW()),
  (513331, 513300, '白玉县', 4, '1', '1', NOW(), NOW()),
  (513332, 513300, '石渠县', 4, '1', '1', NOW(), NOW()),
  (513333, 513300, '色达县', 4, '1', '1', NOW(), NOW()),
  (513334, 513300, '理塘县', 4, '1', '1', NOW(), NOW()),
  (513335, 513300, '巴塘县', 4, '1', '1', NOW(), NOW()),
  (513336, 513300, '乡城县', 4, '1', '1', NOW(), NOW()),
  (513337, 513300, '稻城县', 4, '1', '1', NOW(), NOW()),
  (513338, 513300, '得荣县', 4, '1', '1', NOW(), NOW()),
  (513401, 513400, '西昌市', 4, '1', '1', NOW(), NOW()),
  (513402, 513400, '会理市', 4, '1', '1', NOW(), NOW()),
  (513422, 513400, '木里藏族自治县', 4, '1', '1', NOW(), NOW()),
  (513423, 513400, '盐源县', 4, '1', '1', NOW(), NOW()),
  (513424, 513400, '德昌县', 4, '1', '1', NOW(), NOW()),
  (513426, 513400, '会东县', 4, '1', '1', NOW(), NOW()),
  (513427, 513400, '宁南县', 4, '1', '1', NOW(), NOW()),
  (513428, 513400, '普格县', 4, '1', '1', NOW(), NOW()),
  (513429, 513400, '布拖县', 4, '1', '1', NOW(), NOW()),
  (513430, 513400, '金阳县', 4, '1', '1', NOW(), NOW()),
  (513431, 513400, '昭觉县', 4, '1', '1', NOW(), NOW()),
  (513432, 513400, '喜德县', 4, '1', '1', NOW(), NOW()),
  (513433, 513400, '冕宁县', 4, '1', '1', NOW(), NOW()),
  (513434, 513400, '越西县', 4, '1', '1', NOW(), NOW()),
  (513435, 513400, '甘洛县', 4, '1', '1', NOW(), NOW()),
  (513436, 513400, '美姑县', 4, '1', '1', NOW(), NOW()),
  (513437, 513400, '雷波县', 4, '1', '1', NOW(), NOW()),
  (520102, 520100, '南明区', 4, '1', '1', NOW(), NOW()),
  (520103, 520100, '云岩区', 4, '1', '1', NOW(), NOW()),
  (520111, 520100, '花溪区', 4, '1', '1', NOW(), NOW()),
  (520112, 520100, '乌当区', 4, '1', '1', NOW(), NOW()),
  (520113, 520100, '白云区', 4, '1', '1', NOW(), NOW()),
  (520115, 520100, '观山湖区', 4, '1', '1', NOW(), NOW()),
  (520121, 520100, '开阳县', 4, '1', '1', NOW(), NOW()),
  (520122, 520100, '息烽县', 4, '1', '1', NOW(), NOW()),
  (520123, 520100, '修文县', 4, '1', '1', NOW(), NOW()),
  (520181, 520100, '清镇市', 4, '1', '1', NOW(), NOW()),
  (520201, 520200, '钟山区', 4, '1', '1', NOW(), NOW()),
  (520203, 520200, '六枝特区', 4, '1', '1', NOW(), NOW()),
  (520204, 520200, '水城区', 4, '1', '1', NOW(), NOW()),
  (520281, 520200, '盘州市', 4, '1', '1', NOW(), NOW()),
  (520302, 520300, '红花岗区', 4, '1', '1', NOW(), NOW()),
  (520303, 520300, '汇川区', 4, '1', '1', NOW(), NOW()),
  (520304, 520300, '播州区', 4, '1', '1', NOW(), NOW()),
  (520322, 520300, '桐梓县', 4, '1', '1', NOW(), NOW()),
  (520323, 520300, '绥阳县', 4, '1', '1', NOW(), NOW()),
  (520324, 520300, '正安县', 4, '1', '1', NOW(), NOW()),
  (520325, 520300, '道真仡佬族苗族自治县', 4, '1', '1', NOW(), NOW()),
  (520326, 520300, '务川仡佬族苗族自治县', 4, '1', '1', NOW(), NOW()),
  (520327, 520300, '凤冈县', 4, '1', '1', NOW(), NOW()),
  (520328, 520300, '湄潭县', 4, '1', '1', NOW(), NOW()),
  (520329, 520300, '余庆县', 4, '1', '1', NOW(), NOW()),
  (520330, 520300, '习水县', 4, '1', '1', NOW(), NOW()),
  (520381, 520300, '赤水市', 4, '1', '1', NOW(), NOW());
INSERT INTO `platform_area` (`id`, `parent_id`, `name`, `type`, `creator`, `updater`, `create_time`, `update_time`) VALUES
  (520382, 520300, '仁怀市', 4, '1', '1', NOW(), NOW()),
  (520402, 520400, '西秀区', 4, '1', '1', NOW(), NOW()),
  (520403, 520400, '平坝区', 4, '1', '1', NOW(), NOW()),
  (520422, 520400, '普定县', 4, '1', '1', NOW(), NOW()),
  (520423, 520400, '镇宁布依族苗族自治县', 4, '1', '1', NOW(), NOW()),
  (520424, 520400, '关岭布依族苗族自治县', 4, '1', '1', NOW(), NOW()),
  (520425, 520400, '紫云苗族布依族自治县', 4, '1', '1', NOW(), NOW()),
  (520502, 520500, '七星关区', 4, '1', '1', NOW(), NOW()),
  (520521, 520500, '大方县', 4, '1', '1', NOW(), NOW()),
  (520523, 520500, '金沙县', 4, '1', '1', NOW(), NOW()),
  (520524, 520500, '织金县', 4, '1', '1', NOW(), NOW()),
  (520525, 520500, '纳雍县', 4, '1', '1', NOW(), NOW()),
  (520526, 520500, '威宁彝族回族苗族自治县', 4, '1', '1', NOW(), NOW()),
  (520527, 520500, '赫章县', 4, '1', '1', NOW(), NOW()),
  (520581, 520500, '黔西市', 4, '1', '1', NOW(), NOW()),
  (520602, 520600, '碧江区', 4, '1', '1', NOW(), NOW()),
  (520603, 520600, '万山区', 4, '1', '1', NOW(), NOW()),
  (520621, 520600, '江口县', 4, '1', '1', NOW(), NOW()),
  (520622, 520600, '玉屏侗族自治县', 4, '1', '1', NOW(), NOW()),
  (520623, 520600, '石阡县', 4, '1', '1', NOW(), NOW()),
  (520624, 520600, '思南县', 4, '1', '1', NOW(), NOW()),
  (520625, 520600, '印江土家族苗族自治县', 4, '1', '1', NOW(), NOW()),
  (520626, 520600, '德江县', 4, '1', '1', NOW(), NOW()),
  (520627, 520600, '沿河土家族自治县', 4, '1', '1', NOW(), NOW()),
  (520628, 520600, '松桃苗族自治县', 4, '1', '1', NOW(), NOW()),
  (522301, 522300, '兴义市', 4, '1', '1', NOW(), NOW()),
  (522302, 522300, '兴仁市', 4, '1', '1', NOW(), NOW()),
  (522323, 522300, '普安县', 4, '1', '1', NOW(), NOW()),
  (522324, 522300, '晴隆县', 4, '1', '1', NOW(), NOW()),
  (522325, 522300, '贞丰县', 4, '1', '1', NOW(), NOW()),
  (522326, 522300, '望谟县', 4, '1', '1', NOW(), NOW()),
  (522327, 522300, '册亨县', 4, '1', '1', NOW(), NOW()),
  (522328, 522300, '安龙县', 4, '1', '1', NOW(), NOW()),
  (522601, 522600, '凯里市', 4, '1', '1', NOW(), NOW()),
  (522622, 522600, '黄平县', 4, '1', '1', NOW(), NOW()),
  (522623, 522600, '施秉县', 4, '1', '1', NOW(), NOW()),
  (522624, 522600, '三穗县', 4, '1', '1', NOW(), NOW()),
  (522625, 522600, '镇远县', 4, '1', '1', NOW(), NOW()),
  (522626, 522600, '岑巩县', 4, '1', '1', NOW(), NOW()),
  (522627, 522600, '天柱县', 4, '1', '1', NOW(), NOW()),
  (522628, 522600, '锦屏县', 4, '1', '1', NOW(), NOW()),
  (522629, 522600, '剑河县', 4, '1', '1', NOW(), NOW()),
  (522630, 522600, '台江县', 4, '1', '1', NOW(), NOW()),
  (522631, 522600, '黎平县', 4, '1', '1', NOW(), NOW()),
  (522632, 522600, '榕江县', 4, '1', '1', NOW(), NOW()),
  (522633, 522600, '从江县', 4, '1', '1', NOW(), NOW()),
  (522634, 522600, '雷山县', 4, '1', '1', NOW(), NOW()),
  (522635, 522600, '麻江县', 4, '1', '1', NOW(), NOW()),
  (522636, 522600, '丹寨县', 4, '1', '1', NOW(), NOW()),
  (522701, 522700, '都匀市', 4, '1', '1', NOW(), NOW()),
  (522702, 522700, '福泉市', 4, '1', '1', NOW(), NOW()),
  (522722, 522700, '荔波县', 4, '1', '1', NOW(), NOW()),
  (522723, 522700, '贵定县', 4, '1', '1', NOW(), NOW()),
  (522725, 522700, '瓮安县', 4, '1', '1', NOW(), NOW()),
  (522726, 522700, '独山县', 4, '1', '1', NOW(), NOW()),
  (522727, 522700, '平塘县', 4, '1', '1', NOW(), NOW()),
  (522728, 522700, '罗甸县', 4, '1', '1', NOW(), NOW()),
  (522729, 522700, '长顺县', 4, '1', '1', NOW(), NOW()),
  (522730, 522700, '龙里县', 4, '1', '1', NOW(), NOW()),
  (522731, 522700, '惠水县', 4, '1', '1', NOW(), NOW()),
  (522732, 522700, '三都水族自治县', 4, '1', '1', NOW(), NOW()),
  (530102, 530100, '五华区', 4, '1', '1', NOW(), NOW()),
  (530103, 530100, '盘龙区', 4, '1', '1', NOW(), NOW()),
  (530111, 530100, '官渡区', 4, '1', '1', NOW(), NOW()),
  (530112, 530100, '西山区', 4, '1', '1', NOW(), NOW()),
  (530113, 530100, '东川区', 4, '1', '1', NOW(), NOW()),
  (530114, 530100, '呈贡区', 4, '1', '1', NOW(), NOW()),
  (530115, 530100, '晋宁区', 4, '1', '1', NOW(), NOW()),
  (530124, 530100, '富民县', 4, '1', '1', NOW(), NOW()),
  (530125, 530100, '宜良县', 4, '1', '1', NOW(), NOW()),
  (530126, 530100, '石林彝族自治县', 4, '1', '1', NOW(), NOW()),
  (530127, 530100, '嵩明县', 4, '1', '1', NOW(), NOW()),
  (530128, 530100, '禄劝彝族苗族自治县', 4, '1', '1', NOW(), NOW()),
  (530129, 530100, '寻甸回族彝族自治县', 4, '1', '1', NOW(), NOW()),
  (530181, 530100, '安宁市', 4, '1', '1', NOW(), NOW()),
  (530302, 530300, '麒麟区', 4, '1', '1', NOW(), NOW()),
  (530303, 530300, '沾益区', 4, '1', '1', NOW(), NOW()),
  (530304, 530300, '马龙区', 4, '1', '1', NOW(), NOW()),
  (530322, 530300, '陆良县', 4, '1', '1', NOW(), NOW()),
  (530323, 530300, '师宗县', 4, '1', '1', NOW(), NOW()),
  (530324, 530300, '罗平县', 4, '1', '1', NOW(), NOW()),
  (530325, 530300, '富源县', 4, '1', '1', NOW(), NOW()),
  (530326, 530300, '会泽县', 4, '1', '1', NOW(), NOW()),
  (530381, 530300, '宣威市', 4, '1', '1', NOW(), NOW()),
  (530402, 530400, '红塔区', 4, '1', '1', NOW(), NOW()),
  (530403, 530400, '江川区', 4, '1', '1', NOW(), NOW()),
  (530423, 530400, '通海县', 4, '1', '1', NOW(), NOW()),
  (530424, 530400, '华宁县', 4, '1', '1', NOW(), NOW()),
  (530425, 530400, '易门县', 4, '1', '1', NOW(), NOW()),
  (530426, 530400, '峨山彝族自治县', 4, '1', '1', NOW(), NOW()),
  (530427, 530400, '新平彝族傣族自治县', 4, '1', '1', NOW(), NOW()),
  (530428, 530400, '元江哈尼族彝族傣族自治县', 4, '1', '1', NOW(), NOW()),
  (530481, 530400, '澄江市', 4, '1', '1', NOW(), NOW()),
  (530502, 530500, '隆阳区', 4, '1', '1', NOW(), NOW()),
  (530521, 530500, '施甸县', 4, '1', '1', NOW(), NOW()),
  (530523, 530500, '龙陵县', 4, '1', '1', NOW(), NOW()),
  (530524, 530500, '昌宁县', 4, '1', '1', NOW(), NOW()),
  (530581, 530500, '腾冲市', 4, '1', '1', NOW(), NOW()),
  (530602, 530600, '昭阳区', 4, '1', '1', NOW(), NOW()),
  (530621, 530600, '鲁甸县', 4, '1', '1', NOW(), NOW()),
  (530622, 530600, '巧家县', 4, '1', '1', NOW(), NOW()),
  (530623, 530600, '盐津县', 4, '1', '1', NOW(), NOW()),
  (530624, 530600, '大关县', 4, '1', '1', NOW(), NOW()),
  (530625, 530600, '永善县', 4, '1', '1', NOW(), NOW()),
  (530626, 530600, '绥江县', 4, '1', '1', NOW(), NOW()),
  (530627, 530600, '镇雄县', 4, '1', '1', NOW(), NOW()),
  (530628, 530600, '彝良县', 4, '1', '1', NOW(), NOW()),
  (530629, 530600, '威信县', 4, '1', '1', NOW(), NOW()),
  (530681, 530600, '水富市', 4, '1', '1', NOW(), NOW()),
  (530702, 530700, '古城区', 4, '1', '1', NOW(), NOW()),
  (530721, 530700, '玉龙纳西族自治县', 4, '1', '1', NOW(), NOW()),
  (530722, 530700, '永胜县', 4, '1', '1', NOW(), NOW()),
  (530723, 530700, '华坪县', 4, '1', '1', NOW(), NOW()),
  (530724, 530700, '宁蒗彝族自治县', 4, '1', '1', NOW(), NOW()),
  (530802, 530800, '思茅区', 4, '1', '1', NOW(), NOW()),
  (530821, 530800, '宁洱哈尼族彝族自治县', 4, '1', '1', NOW(), NOW()),
  (530822, 530800, '墨江哈尼族自治县', 4, '1', '1', NOW(), NOW()),
  (530823, 530800, '景东彝族自治县', 4, '1', '1', NOW(), NOW()),
  (530824, 530800, '景谷傣族彝族自治县', 4, '1', '1', NOW(), NOW()),
  (530825, 530800, '镇沅彝族哈尼族拉祜族自治县', 4, '1', '1', NOW(), NOW()),
  (530826, 530800, '江城哈尼族彝族自治县', 4, '1', '1', NOW(), NOW()),
  (530827, 530800, '孟连傣族拉祜族佤族自治县', 4, '1', '1', NOW(), NOW()),
  (530828, 530800, '澜沧拉祜族自治县', 4, '1', '1', NOW(), NOW()),
  (530829, 530800, '西盟佤族自治县', 4, '1', '1', NOW(), NOW()),
  (530902, 530900, '临翔区', 4, '1', '1', NOW(), NOW()),
  (530921, 530900, '凤庆县', 4, '1', '1', NOW(), NOW()),
  (530922, 530900, '云县', 4, '1', '1', NOW(), NOW()),
  (530923, 530900, '永德县', 4, '1', '1', NOW(), NOW()),
  (530924, 530900, '镇康县', 4, '1', '1', NOW(), NOW()),
  (530925, 530900, '双江拉祜族佤族布朗族傣族自治县', 4, '1', '1', NOW(), NOW()),
  (530926, 530900, '耿马傣族佤族自治县', 4, '1', '1', NOW(), NOW()),
  (530927, 530900, '沧源佤族自治县', 4, '1', '1', NOW(), NOW()),
  (532301, 532300, '楚雄市', 4, '1', '1', NOW(), NOW()),
  (532302, 532300, '禄丰市', 4, '1', '1', NOW(), NOW()),
  (532322, 532300, '双柏县', 4, '1', '1', NOW(), NOW()),
  (532323, 532300, '牟定县', 4, '1', '1', NOW(), NOW()),
  (532324, 532300, '南华县', 4, '1', '1', NOW(), NOW()),
  (532325, 532300, '姚安县', 4, '1', '1', NOW(), NOW()),
  (532326, 532300, '大姚县', 4, '1', '1', NOW(), NOW()),
  (532327, 532300, '永仁县', 4, '1', '1', NOW(), NOW()),
  (532328, 532300, '元谋县', 4, '1', '1', NOW(), NOW()),
  (532329, 532300, '武定县', 4, '1', '1', NOW(), NOW()),
  (532501, 532500, '个旧市', 4, '1', '1', NOW(), NOW()),
  (532502, 532500, '开远市', 4, '1', '1', NOW(), NOW()),
  (532503, 532500, '蒙自市', 4, '1', '1', NOW(), NOW()),
  (532504, 532500, '弥勒市', 4, '1', '1', NOW(), NOW()),
  (532523, 532500, '屏边苗族自治县', 4, '1', '1', NOW(), NOW()),
  (532524, 532500, '建水县', 4, '1', '1', NOW(), NOW()),
  (532525, 532500, '石屏县', 4, '1', '1', NOW(), NOW()),
  (532527, 532500, '泸西县', 4, '1', '1', NOW(), NOW()),
  (532528, 532500, '元阳县', 4, '1', '1', NOW(), NOW()),
  (532529, 532500, '红河县', 4, '1', '1', NOW(), NOW()),
  (532530, 532500, '金平苗族瑶族傣族自治县', 4, '1', '1', NOW(), NOW()),
  (532531, 532500, '绿春县', 4, '1', '1', NOW(), NOW()),
  (532532, 532500, '河口瑶族自治县', 4, '1', '1', NOW(), NOW()),
  (532601, 532600, '文山市', 4, '1', '1', NOW(), NOW()),
  (532622, 532600, '砚山县', 4, '1', '1', NOW(), NOW()),
  (532623, 532600, '西畴县', 4, '1', '1', NOW(), NOW()),
  (532624, 532600, '麻栗坡县', 4, '1', '1', NOW(), NOW()),
  (532625, 532600, '马关县', 4, '1', '1', NOW(), NOW()),
  (532626, 532600, '丘北县', 4, '1', '1', NOW(), NOW()),
  (532627, 532600, '广南县', 4, '1', '1', NOW(), NOW()),
  (532628, 532600, '富宁县', 4, '1', '1', NOW(), NOW()),
  (532801, 532800, '景洪市', 4, '1', '1', NOW(), NOW()),
  (532822, 532800, '勐海县', 4, '1', '1', NOW(), NOW()),
  (532823, 532800, '勐腊县', 4, '1', '1', NOW(), NOW()),
  (532901, 532900, '大理市', 4, '1', '1', NOW(), NOW()),
  (532922, 532900, '漾濞彝族自治县', 4, '1', '1', NOW(), NOW()),
  (532923, 532900, '祥云县', 4, '1', '1', NOW(), NOW()),
  (532924, 532900, '宾川县', 4, '1', '1', NOW(), NOW()),
  (532925, 532900, '弥渡县', 4, '1', '1', NOW(), NOW()),
  (532926, 532900, '南涧彝族自治县', 4, '1', '1', NOW(), NOW()),
  (532927, 532900, '巍山彝族回族自治县', 4, '1', '1', NOW(), NOW()),
  (532928, 532900, '永平县', 4, '1', '1', NOW(), NOW()),
  (532929, 532900, '云龙县', 4, '1', '1', NOW(), NOW()),
  (532930, 532900, '洱源县', 4, '1', '1', NOW(), NOW()),
  (532931, 532900, '剑川县', 4, '1', '1', NOW(), NOW()),
  (532932, 532900, '鹤庆县', 4, '1', '1', NOW(), NOW()),
  (533102, 533100, '瑞丽市', 4, '1', '1', NOW(), NOW()),
  (533103, 533100, '芒市', 4, '1', '1', NOW(), NOW()),
  (533122, 533100, '梁河县', 4, '1', '1', NOW(), NOW()),
  (533123, 533100, '盈江县', 4, '1', '1', NOW(), NOW()),
  (533124, 533100, '陇川县', 4, '1', '1', NOW(), NOW()),
  (533301, 533300, '泸水市', 4, '1', '1', NOW(), NOW()),
  (533323, 533300, '福贡县', 4, '1', '1', NOW(), NOW()),
  (533324, 533300, '贡山独龙族怒族自治县', 4, '1', '1', NOW(), NOW()),
  (533325, 533300, '兰坪白族普米族自治县', 4, '1', '1', NOW(), NOW()),
  (533401, 533400, '香格里拉市', 4, '1', '1', NOW(), NOW()),
  (533422, 533400, '德钦县', 4, '1', '1', NOW(), NOW()),
  (533423, 533400, '维西傈僳族自治县', 4, '1', '1', NOW(), NOW()),
  (540102, 540100, '城关区', 4, '1', '1', NOW(), NOW()),
  (540103, 540100, '堆龙德庆区', 4, '1', '1', NOW(), NOW()),
  (540104, 540100, '达孜区', 4, '1', '1', NOW(), NOW()),
  (540121, 540100, '林周县', 4, '1', '1', NOW(), NOW()),
  (540122, 540100, '当雄县', 4, '1', '1', NOW(), NOW()),
  (540123, 540100, '尼木县', 4, '1', '1', NOW(), NOW()),
  (540124, 540100, '曲水县', 4, '1', '1', NOW(), NOW()),
  (540127, 540100, '墨竹工卡县', 4, '1', '1', NOW(), NOW()),
  (540171, 540100, '格尔木藏青工业园区', 4, '1', '1', NOW(), NOW()),
  (540172, 540100, '拉萨经济技术开发区', 4, '1', '1', NOW(), NOW()),
  (540173, 540100, '西藏文化旅游创意园区', 4, '1', '1', NOW(), NOW()),
  (540174, 540100, '达孜工业园区', 4, '1', '1', NOW(), NOW()),
  (540202, 540200, '桑珠孜区', 4, '1', '1', NOW(), NOW()),
  (540221, 540200, '南木林县', 4, '1', '1', NOW(), NOW()),
  (540222, 540200, '江孜县', 4, '1', '1', NOW(), NOW()),
  (540223, 540200, '定日县', 4, '1', '1', NOW(), NOW()),
  (540224, 540200, '萨迦县', 4, '1', '1', NOW(), NOW()),
  (540225, 540200, '拉孜县', 4, '1', '1', NOW(), NOW()),
  (540226, 540200, '昂仁县', 4, '1', '1', NOW(), NOW()),
  (540227, 540200, '谢通门县', 4, '1', '1', NOW(), NOW()),
  (540228, 540200, '白朗县', 4, '1', '1', NOW(), NOW()),
  (540229, 540200, '仁布县', 4, '1', '1', NOW(), NOW()),
  (540230, 540200, '康马县', 4, '1', '1', NOW(), NOW()),
  (540231, 540200, '定结县', 4, '1', '1', NOW(), NOW()),
  (540232, 540200, '仲巴县', 4, '1', '1', NOW(), NOW()),
  (540233, 540200, '亚东县', 4, '1', '1', NOW(), NOW()),
  (540234, 540200, '吉隆县', 4, '1', '1', NOW(), NOW()),
  (540235, 540200, '聂拉木县', 4, '1', '1', NOW(), NOW()),
  (540236, 540200, '萨嘎县', 4, '1', '1', NOW(), NOW()),
  (540237, 540200, '岗巴县', 4, '1', '1', NOW(), NOW()),
  (540302, 540300, '卡若区', 4, '1', '1', NOW(), NOW()),
  (540321, 540300, '江达县', 4, '1', '1', NOW(), NOW()),
  (540322, 540300, '贡觉县', 4, '1', '1', NOW(), NOW()),
  (540323, 540300, '类乌齐县', 4, '1', '1', NOW(), NOW()),
  (540324, 540300, '丁青县', 4, '1', '1', NOW(), NOW()),
  (540325, 540300, '察雅县', 4, '1', '1', NOW(), NOW()),
  (540326, 540300, '八宿县', 4, '1', '1', NOW(), NOW()),
  (540327, 540300, '左贡县', 4, '1', '1', NOW(), NOW()),
  (540328, 540300, '芒康县', 4, '1', '1', NOW(), NOW()),
  (540329, 540300, '洛隆县', 4, '1', '1', NOW(), NOW()),
  (540330, 540300, '边坝县', 4, '1', '1', NOW(), NOW()),
  (540402, 540400, '巴宜区', 4, '1', '1', NOW(), NOW()),
  (540421, 540400, '工布江达县', 4, '1', '1', NOW(), NOW()),
  (540422, 540400, '米林县', 4, '1', '1', NOW(), NOW()),
  (540423, 540400, '墨脱县', 4, '1', '1', NOW(), NOW()),
  (540424, 540400, '波密县', 4, '1', '1', NOW(), NOW()),
  (540425, 540400, '察隅县', 4, '1', '1', NOW(), NOW()),
  (540426, 540400, '朗县', 4, '1', '1', NOW(), NOW()),
  (540502, 540500, '乃东区', 4, '1', '1', NOW(), NOW()),
  (540521, 540500, '扎囊县', 4, '1', '1', NOW(), NOW()),
  (540522, 540500, '贡嘎县', 4, '1', '1', NOW(), NOW()),
  (540523, 540500, '桑日县', 4, '1', '1', NOW(), NOW()),
  (540524, 540500, '琼结县', 4, '1', '1', NOW(), NOW()),
  (540525, 540500, '曲松县', 4, '1', '1', NOW(), NOW()),
  (540526, 540500, '措美县', 4, '1', '1', NOW(), NOW()),
  (540527, 540500, '洛扎县', 4, '1', '1', NOW(), NOW()),
  (540528, 540500, '加查县', 4, '1', '1', NOW(), NOW()),
  (540529, 540500, '隆子县', 4, '1', '1', NOW(), NOW()),
  (540530, 540500, '错那县', 4, '1', '1', NOW(), NOW()),
  (540531, 540500, '浪卡子县', 4, '1', '1', NOW(), NOW()),
  (540602, 540600, '色尼区', 4, '1', '1', NOW(), NOW()),
  (540621, 540600, '嘉黎县', 4, '1', '1', NOW(), NOW()),
  (540622, 540600, '比如县', 4, '1', '1', NOW(), NOW()),
  (540623, 540600, '聂荣县', 4, '1', '1', NOW(), NOW()),
  (540624, 540600, '安多县', 4, '1', '1', NOW(), NOW()),
  (540625, 540600, '申扎县', 4, '1', '1', NOW(), NOW()),
  (540626, 540600, '索县', 4, '1', '1', NOW(), NOW()),
  (540627, 540600, '班戈县', 4, '1', '1', NOW(), NOW()),
  (540628, 540600, '巴青县', 4, '1', '1', NOW(), NOW()),
  (540629, 540600, '尼玛县', 4, '1', '1', NOW(), NOW()),
  (540630, 540600, '双湖县', 4, '1', '1', NOW(), NOW()),
  (542521, 542500, '普兰县', 4, '1', '1', NOW(), NOW()),
  (542522, 542500, '札达县', 4, '1', '1', NOW(), NOW()),
  (542523, 542500, '噶尔县', 4, '1', '1', NOW(), NOW()),
  (542524, 542500, '日土县', 4, '1', '1', NOW(), NOW()),
  (542525, 542500, '革吉县', 4, '1', '1', NOW(), NOW()),
  (542526, 542500, '改则县', 4, '1', '1', NOW(), NOW()),
  (542527, 542500, '措勤县', 4, '1', '1', NOW(), NOW()),
  (610102, 610100, '新城区', 4, '1', '1', NOW(), NOW()),
  (610103, 610100, '碑林区', 4, '1', '1', NOW(), NOW()),
  (610104, 610100, '莲湖区', 4, '1', '1', NOW(), NOW()),
  (610111, 610100, '灞桥区', 4, '1', '1', NOW(), NOW()),
  (610112, 610100, '未央区', 4, '1', '1', NOW(), NOW()),
  (610113, 610100, '雁塔区', 4, '1', '1', NOW(), NOW()),
  (610114, 610100, '阎良区', 4, '1', '1', NOW(), NOW()),
  (610115, 610100, '临潼区', 4, '1', '1', NOW(), NOW()),
  (610116, 610100, '长安区', 4, '1', '1', NOW(), NOW()),
  (610117, 610100, '高陵区', 4, '1', '1', NOW(), NOW()),
  (610118, 610100, '鄠邑区', 4, '1', '1', NOW(), NOW()),
  (610122, 610100, '蓝田县', 4, '1', '1', NOW(), NOW()),
  (610124, 610100, '周至县', 4, '1', '1', NOW(), NOW()),
  (610202, 610200, '王益区', 4, '1', '1', NOW(), NOW()),
  (610203, 610200, '印台区', 4, '1', '1', NOW(), NOW()),
  (610204, 610200, '耀州区', 4, '1', '1', NOW(), NOW()),
  (610222, 610200, '宜君县', 4, '1', '1', NOW(), NOW()),
  (610302, 610300, '渭滨区', 4, '1', '1', NOW(), NOW()),
  (610303, 610300, '金台区', 4, '1', '1', NOW(), NOW()),
  (610304, 610300, '陈仓区', 4, '1', '1', NOW(), NOW()),
  (610305, 610300, '凤翔区', 4, '1', '1', NOW(), NOW()),
  (610323, 610300, '岐山县', 4, '1', '1', NOW(), NOW()),
  (610324, 610300, '扶风县', 4, '1', '1', NOW(), NOW()),
  (610326, 610300, '眉县', 4, '1', '1', NOW(), NOW()),
  (610327, 610300, '陇县', 4, '1', '1', NOW(), NOW()),
  (610328, 610300, '千阳县', 4, '1', '1', NOW(), NOW()),
  (610329, 610300, '麟游县', 4, '1', '1', NOW(), NOW()),
  (610330, 610300, '凤县', 4, '1', '1', NOW(), NOW()),
  (610331, 610300, '太白县', 4, '1', '1', NOW(), NOW()),
  (610402, 610400, '秦都区', 4, '1', '1', NOW(), NOW()),
  (610403, 610400, '杨陵区', 4, '1', '1', NOW(), NOW()),
  (610404, 610400, '渭城区', 4, '1', '1', NOW(), NOW()),
  (610422, 610400, '三原县', 4, '1', '1', NOW(), NOW()),
  (610423, 610400, '泾阳县', 4, '1', '1', NOW(), NOW()),
  (610424, 610400, '乾县', 4, '1', '1', NOW(), NOW()),
  (610425, 610400, '礼泉县', 4, '1', '1', NOW(), NOW()),
  (610426, 610400, '永寿县', 4, '1', '1', NOW(), NOW()),
  (610428, 610400, '长武县', 4, '1', '1', NOW(), NOW()),
  (610429, 610400, '旬邑县', 4, '1', '1', NOW(), NOW()),
  (610430, 610400, '淳化县', 4, '1', '1', NOW(), NOW()),
  (610431, 610400, '武功县', 4, '1', '1', NOW(), NOW()),
  (610481, 610400, '兴平市', 4, '1', '1', NOW(), NOW()),
  (610482, 610400, '彬州市', 4, '1', '1', NOW(), NOW()),
  (610502, 610500, '临渭区', 4, '1', '1', NOW(), NOW()),
  (610503, 610500, '华州区', 4, '1', '1', NOW(), NOW()),
  (610522, 610500, '潼关县', 4, '1', '1', NOW(), NOW()),
  (610523, 610500, '大荔县', 4, '1', '1', NOW(), NOW()),
  (610524, 610500, '合阳县', 4, '1', '1', NOW(), NOW()),
  (610525, 610500, '澄城县', 4, '1', '1', NOW(), NOW()),
  (610526, 610500, '蒲城县', 4, '1', '1', NOW(), NOW()),
  (610527, 610500, '白水县', 4, '1', '1', NOW(), NOW()),
  (610528, 610500, '富平县', 4, '1', '1', NOW(), NOW()),
  (610581, 610500, '韩城市', 4, '1', '1', NOW(), NOW()),
  (610582, 610500, '华阴市', 4, '1', '1', NOW(), NOW()),
  (610602, 610600, '宝塔区', 4, '1', '1', NOW(), NOW()),
  (610603, 610600, '安塞区', 4, '1', '1', NOW(), NOW()),
  (610621, 610600, '延长县', 4, '1', '1', NOW(), NOW()),
  (610622, 610600, '延川县', 4, '1', '1', NOW(), NOW()),
  (610625, 610600, '志丹县', 4, '1', '1', NOW(), NOW()),
  (610626, 610600, '吴起县', 4, '1', '1', NOW(), NOW()),
  (610627, 610600, '甘泉县', 4, '1', '1', NOW(), NOW()),
  (610628, 610600, '富县', 4, '1', '1', NOW(), NOW()),
  (610629, 610600, '洛川县', 4, '1', '1', NOW(), NOW()),
  (610630, 610600, '宜川县', 4, '1', '1', NOW(), NOW()),
  (610631, 610600, '黄龙县', 4, '1', '1', NOW(), NOW()),
  (610632, 610600, '黄陵县', 4, '1', '1', NOW(), NOW()),
  (610681, 610600, '子长市', 4, '1', '1', NOW(), NOW()),
  (610702, 610700, '汉台区', 4, '1', '1', NOW(), NOW()),
  (610703, 610700, '南郑区', 4, '1', '1', NOW(), NOW()),
  (610722, 610700, '城固县', 4, '1', '1', NOW(), NOW()),
  (610723, 610700, '洋县', 4, '1', '1', NOW(), NOW()),
  (610724, 610700, '西乡县', 4, '1', '1', NOW(), NOW()),
  (610725, 610700, '勉县', 4, '1', '1', NOW(), NOW()),
  (610726, 610700, '宁强县', 4, '1', '1', NOW(), NOW()),
  (610727, 610700, '略阳县', 4, '1', '1', NOW(), NOW()),
  (610728, 610700, '镇巴县', 4, '1', '1', NOW(), NOW()),
  (610729, 610700, '留坝县', 4, '1', '1', NOW(), NOW()),
  (610730, 610700, '佛坪县', 4, '1', '1', NOW(), NOW()),
  (610802, 610800, '榆阳区', 4, '1', '1', NOW(), NOW()),
  (610803, 610800, '横山区', 4, '1', '1', NOW(), NOW()),
  (610822, 610800, '府谷县', 4, '1', '1', NOW(), NOW()),
  (610824, 610800, '靖边县', 4, '1', '1', NOW(), NOW()),
  (610825, 610800, '定边县', 4, '1', '1', NOW(), NOW()),
  (610826, 610800, '绥德县', 4, '1', '1', NOW(), NOW()),
  (610827, 610800, '米脂县', 4, '1', '1', NOW(), NOW()),
  (610828, 610800, '佳县', 4, '1', '1', NOW(), NOW()),
  (610829, 610800, '吴堡县', 4, '1', '1', NOW(), NOW()),
  (610830, 610800, '清涧县', 4, '1', '1', NOW(), NOW()),
  (610831, 610800, '子洲县', 4, '1', '1', NOW(), NOW()),
  (610881, 610800, '神木市', 4, '1', '1', NOW(), NOW()),
  (610902, 610900, '汉滨区', 4, '1', '1', NOW(), NOW()),
  (610921, 610900, '汉阴县', 4, '1', '1', NOW(), NOW()),
  (610922, 610900, '石泉县', 4, '1', '1', NOW(), NOW()),
  (610923, 610900, '宁陕县', 4, '1', '1', NOW(), NOW()),
  (610924, 610900, '紫阳县', 4, '1', '1', NOW(), NOW()),
  (610925, 610900, '岚皋县', 4, '1', '1', NOW(), NOW()),
  (610926, 610900, '平利县', 4, '1', '1', NOW(), NOW()),
  (610927, 610900, '镇坪县', 4, '1', '1', NOW(), NOW()),
  (610929, 610900, '白河县', 4, '1', '1', NOW(), NOW()),
  (610981, 610900, '旬阳市', 4, '1', '1', NOW(), NOW()),
  (611002, 611000, '商州区', 4, '1', '1', NOW(), NOW()),
  (611021, 611000, '洛南县', 4, '1', '1', NOW(), NOW()),
  (611022, 611000, '丹凤县', 4, '1', '1', NOW(), NOW()),
  (611023, 611000, '商南县', 4, '1', '1', NOW(), NOW()),
  (611024, 611000, '山阳县', 4, '1', '1', NOW(), NOW()),
  (611025, 611000, '镇安县', 4, '1', '1', NOW(), NOW()),
  (611026, 611000, '柞水县', 4, '1', '1', NOW(), NOW()),
  (620102, 620100, '城关区', 4, '1', '1', NOW(), NOW()),
  (620103, 620100, '七里河区', 4, '1', '1', NOW(), NOW()),
  (620104, 620100, '西固区', 4, '1', '1', NOW(), NOW()),
  (620105, 620100, '安宁区', 4, '1', '1', NOW(), NOW()),
  (620111, 620100, '红古区', 4, '1', '1', NOW(), NOW()),
  (620121, 620100, '永登县', 4, '1', '1', NOW(), NOW()),
  (620122, 620100, '皋兰县', 4, '1', '1', NOW(), NOW()),
  (620123, 620100, '榆中县', 4, '1', '1', NOW(), NOW()),
  (620171, 620100, '兰州新区', 4, '1', '1', NOW(), NOW()),
  (620201, 620200, '嘉峪关市', 4, '1', '1', NOW(), NOW()),
  (620302, 620300, '金川区', 4, '1', '1', NOW(), NOW()),
  (620321, 620300, '永昌县', 4, '1', '1', NOW(), NOW()),
  (620402, 620400, '白银区', 4, '1', '1', NOW(), NOW()),
  (620403, 620400, '平川区', 4, '1', '1', NOW(), NOW()),
  (620421, 620400, '靖远县', 4, '1', '1', NOW(), NOW()),
  (620422, 620400, '会宁县', 4, '1', '1', NOW(), NOW()),
  (620423, 620400, '景泰县', 4, '1', '1', NOW(), NOW()),
  (620502, 620500, '秦州区', 4, '1', '1', NOW(), NOW()),
  (620503, 620500, '麦积区', 4, '1', '1', NOW(), NOW()),
  (620521, 620500, '清水县', 4, '1', '1', NOW(), NOW()),
  (620522, 620500, '秦安县', 4, '1', '1', NOW(), NOW()),
  (620523, 620500, '甘谷县', 4, '1', '1', NOW(), NOW()),
  (620524, 620500, '武山县', 4, '1', '1', NOW(), NOW()),
  (620525, 620500, '张家川回族自治县', 4, '1', '1', NOW(), NOW()),
  (620602, 620600, '凉州区', 4, '1', '1', NOW(), NOW()),
  (620621, 620600, '民勤县', 4, '1', '1', NOW(), NOW()),
  (620622, 620600, '古浪县', 4, '1', '1', NOW(), NOW()),
  (620623, 620600, '天祝藏族自治县', 4, '1', '1', NOW(), NOW()),
  (620702, 620700, '甘州区', 4, '1', '1', NOW(), NOW()),
  (620721, 620700, '肃南裕固族自治县', 4, '1', '1', NOW(), NOW()),
  (620722, 620700, '民乐县', 4, '1', '1', NOW(), NOW()),
  (620723, 620700, '临泽县', 4, '1', '1', NOW(), NOW()),
  (620724, 620700, '高台县', 4, '1', '1', NOW(), NOW()),
  (620725, 620700, '山丹县', 4, '1', '1', NOW(), NOW()),
  (620802, 620800, '崆峒区', 4, '1', '1', NOW(), NOW()),
  (620821, 620800, '泾川县', 4, '1', '1', NOW(), NOW()),
  (620822, 620800, '灵台县', 4, '1', '1', NOW(), NOW()),
  (620823, 620800, '崇信县', 4, '1', '1', NOW(), NOW()),
  (620825, 620800, '庄浪县', 4, '1', '1', NOW(), NOW()),
  (620826, 620800, '静宁县', 4, '1', '1', NOW(), NOW()),
  (620881, 620800, '华亭市', 4, '1', '1', NOW(), NOW()),
  (620902, 620900, '肃州区', 4, '1', '1', NOW(), NOW()),
  (620921, 620900, '金塔县', 4, '1', '1', NOW(), NOW()),
  (620922, 620900, '瓜州县', 4, '1', '1', NOW(), NOW()),
  (620923, 620900, '肃北蒙古族自治县', 4, '1', '1', NOW(), NOW()),
  (620924, 620900, '阿克塞哈萨克族自治县', 4, '1', '1', NOW(), NOW()),
  (620981, 620900, '玉门市', 4, '1', '1', NOW(), NOW()),
  (620982, 620900, '敦煌市', 4, '1', '1', NOW(), NOW()),
  (621002, 621000, '西峰区', 4, '1', '1', NOW(), NOW()),
  (621021, 621000, '庆城县', 4, '1', '1', NOW(), NOW()),
  (621022, 621000, '环县', 4, '1', '1', NOW(), NOW()),
  (621023, 621000, '华池县', 4, '1', '1', NOW(), NOW()),
  (621024, 621000, '合水县', 4, '1', '1', NOW(), NOW()),
  (621025, 621000, '正宁县', 4, '1', '1', NOW(), NOW()),
  (621026, 621000, '宁县', 4, '1', '1', NOW(), NOW()),
  (621027, 621000, '镇原县', 4, '1', '1', NOW(), NOW()),
  (621102, 621100, '安定区', 4, '1', '1', NOW(), NOW()),
  (621121, 621100, '通渭县', 4, '1', '1', NOW(), NOW()),
  (621122, 621100, '陇西县', 4, '1', '1', NOW(), NOW()),
  (621123, 621100, '渭源县', 4, '1', '1', NOW(), NOW()),
  (621124, 621100, '临洮县', 4, '1', '1', NOW(), NOW()),
  (621125, 621100, '漳县', 4, '1', '1', NOW(), NOW()),
  (621126, 621100, '岷县', 4, '1', '1', NOW(), NOW()),
  (621202, 621200, '武都区', 4, '1', '1', NOW(), NOW()),
  (621221, 621200, '成县', 4, '1', '1', NOW(), NOW()),
  (621222, 621200, '文县', 4, '1', '1', NOW(), NOW()),
  (621223, 621200, '宕昌县', 4, '1', '1', NOW(), NOW()),
  (621224, 621200, '康县', 4, '1', '1', NOW(), NOW()),
  (621225, 621200, '西和县', 4, '1', '1', NOW(), NOW()),
  (621226, 621200, '礼县', 4, '1', '1', NOW(), NOW()),
  (621227, 621200, '徽县', 4, '1', '1', NOW(), NOW()),
  (621228, 621200, '两当县', 4, '1', '1', NOW(), NOW()),
  (622901, 622900, '临夏市', 4, '1', '1', NOW(), NOW()),
  (622921, 622900, '临夏县', 4, '1', '1', NOW(), NOW()),
  (622922, 622900, '康乐县', 4, '1', '1', NOW(), NOW()),
  (622923, 622900, '永靖县', 4, '1', '1', NOW(), NOW()),
  (622924, 622900, '广河县', 4, '1', '1', NOW(), NOW()),
  (622925, 622900, '和政县', 4, '1', '1', NOW(), NOW()),
  (622926, 622900, '东乡族自治县', 4, '1', '1', NOW(), NOW()),
  (622927, 622900, '积石山保安族东乡族撒拉族自治县', 4, '1', '1', NOW(), NOW()),
  (623001, 623000, '合作市', 4, '1', '1', NOW(), NOW()),
  (623021, 623000, '临潭县', 4, '1', '1', NOW(), NOW()),
  (623022, 623000, '卓尼县', 4, '1', '1', NOW(), NOW()),
  (623023, 623000, '舟曲县', 4, '1', '1', NOW(), NOW()),
  (623024, 623000, '迭部县', 4, '1', '1', NOW(), NOW()),
  (623025, 623000, '玛曲县', 4, '1', '1', NOW(), NOW()),
  (623026, 623000, '碌曲县', 4, '1', '1', NOW(), NOW()),
  (623027, 623000, '夏河县', 4, '1', '1', NOW(), NOW()),
  (630102, 630100, '城东区', 4, '1', '1', NOW(), NOW()),
  (630103, 630100, '城中区', 4, '1', '1', NOW(), NOW()),
  (630104, 630100, '城西区', 4, '1', '1', NOW(), NOW()),
  (630105, 630100, '城北区', 4, '1', '1', NOW(), NOW()),
  (630106, 630100, '湟中区', 4, '1', '1', NOW(), NOW()),
  (630121, 630100, '大通回族土族自治县', 4, '1', '1', NOW(), NOW()),
  (630123, 630100, '湟源县', 4, '1', '1', NOW(), NOW()),
  (630202, 630200, '乐都区', 4, '1', '1', NOW(), NOW()),
  (630203, 630200, '平安区', 4, '1', '1', NOW(), NOW()),
  (630222, 630200, '民和回族土族自治县', 4, '1', '1', NOW(), NOW()),
  (630223, 630200, '互助土族自治县', 4, '1', '1', NOW(), NOW()),
  (630224, 630200, '化隆回族自治县', 4, '1', '1', NOW(), NOW()),
  (630225, 630200, '循化撒拉族自治县', 4, '1', '1', NOW(), NOW()),
  (632221, 632200, '门源回族自治县', 4, '1', '1', NOW(), NOW()),
  (632222, 632200, '祁连县', 4, '1', '1', NOW(), NOW()),
  (632223, 632200, '海晏县', 4, '1', '1', NOW(), NOW()),
  (632224, 632200, '刚察县', 4, '1', '1', NOW(), NOW()),
  (632301, 632300, '同仁市', 4, '1', '1', NOW(), NOW()),
  (632322, 632300, '尖扎县', 4, '1', '1', NOW(), NOW()),
  (632323, 632300, '泽库县', 4, '1', '1', NOW(), NOW()),
  (632324, 632300, '河南蒙古族自治县', 4, '1', '1', NOW(), NOW()),
  (632521, 632500, '共和县', 4, '1', '1', NOW(), NOW()),
  (632522, 632500, '同德县', 4, '1', '1', NOW(), NOW()),
  (632523, 632500, '贵德县', 4, '1', '1', NOW(), NOW()),
  (632524, 632500, '兴海县', 4, '1', '1', NOW(), NOW()),
  (632525, 632500, '贵南县', 4, '1', '1', NOW(), NOW()),
  (632621, 632600, '玛沁县', 4, '1', '1', NOW(), NOW()),
  (632622, 632600, '班玛县', 4, '1', '1', NOW(), NOW()),
  (632623, 632600, '甘德县', 4, '1', '1', NOW(), NOW()),
  (632624, 632600, '达日县', 4, '1', '1', NOW(), NOW()),
  (632625, 632600, '久治县', 4, '1', '1', NOW(), NOW()),
  (632626, 632600, '玛多县', 4, '1', '1', NOW(), NOW()),
  (632701, 632700, '玉树市', 4, '1', '1', NOW(), NOW()),
  (632722, 632700, '杂多县', 4, '1', '1', NOW(), NOW()),
  (632723, 632700, '称多县', 4, '1', '1', NOW(), NOW()),
  (632724, 632700, '治多县', 4, '1', '1', NOW(), NOW()),
  (632725, 632700, '囊谦县', 4, '1', '1', NOW(), NOW());
INSERT INTO `platform_area` (`id`, `parent_id`, `name`, `type`, `creator`, `updater`, `create_time`, `update_time`) VALUES
  (632726, 632700, '曲麻莱县', 4, '1', '1', NOW(), NOW()),
  (632801, 632800, '格尔木市', 4, '1', '1', NOW(), NOW()),
  (632802, 632800, '德令哈市', 4, '1', '1', NOW(), NOW()),
  (632803, 632800, '茫崖市', 4, '1', '1', NOW(), NOW()),
  (632821, 632800, '乌兰县', 4, '1', '1', NOW(), NOW()),
  (632822, 632800, '都兰县', 4, '1', '1', NOW(), NOW()),
  (632823, 632800, '天峻县', 4, '1', '1', NOW(), NOW()),
  (632857, 632800, '大柴旦行政委员会', 4, '1', '1', NOW(), NOW()),
  (640104, 640100, '兴庆区', 4, '1', '1', NOW(), NOW()),
  (640105, 640100, '西夏区', 4, '1', '1', NOW(), NOW()),
  (640106, 640100, '金凤区', 4, '1', '1', NOW(), NOW()),
  (640121, 640100, '永宁县', 4, '1', '1', NOW(), NOW()),
  (640122, 640100, '贺兰县', 4, '1', '1', NOW(), NOW()),
  (640181, 640100, '灵武市', 4, '1', '1', NOW(), NOW()),
  (640202, 640200, '大武口区', 4, '1', '1', NOW(), NOW()),
  (640205, 640200, '惠农区', 4, '1', '1', NOW(), NOW()),
  (640221, 640200, '平罗县', 4, '1', '1', NOW(), NOW()),
  (640302, 640300, '利通区', 4, '1', '1', NOW(), NOW()),
  (640303, 640300, '红寺堡区', 4, '1', '1', NOW(), NOW()),
  (640323, 640300, '盐池县', 4, '1', '1', NOW(), NOW()),
  (640324, 640300, '同心县', 4, '1', '1', NOW(), NOW()),
  (640381, 640300, '青铜峡市', 4, '1', '1', NOW(), NOW()),
  (640402, 640400, '原州区', 4, '1', '1', NOW(), NOW()),
  (640422, 640400, '西吉县', 4, '1', '1', NOW(), NOW()),
  (640423, 640400, '隆德县', 4, '1', '1', NOW(), NOW()),
  (640424, 640400, '泾源县', 4, '1', '1', NOW(), NOW()),
  (640425, 640400, '彭阳县', 4, '1', '1', NOW(), NOW()),
  (640502, 640500, '沙坡头区', 4, '1', '1', NOW(), NOW()),
  (640521, 640500, '中宁县', 4, '1', '1', NOW(), NOW()),
  (640522, 640500, '海原县', 4, '1', '1', NOW(), NOW()),
  (650102, 650100, '天山区', 4, '1', '1', NOW(), NOW()),
  (650103, 650100, '沙依巴克区', 4, '1', '1', NOW(), NOW()),
  (650104, 650100, '新市区', 4, '1', '1', NOW(), NOW()),
  (650105, 650100, '水磨沟区', 4, '1', '1', NOW(), NOW()),
  (650106, 650100, '头屯河区', 4, '1', '1', NOW(), NOW()),
  (650107, 650100, '达坂城区', 4, '1', '1', NOW(), NOW()),
  (650109, 650100, '米东区', 4, '1', '1', NOW(), NOW()),
  (650121, 650100, '乌鲁木齐县', 4, '1', '1', NOW(), NOW()),
  (650202, 650200, '独山子区', 4, '1', '1', NOW(), NOW()),
  (650203, 650200, '克拉玛依区', 4, '1', '1', NOW(), NOW()),
  (650204, 650200, '白碱滩区', 4, '1', '1', NOW(), NOW()),
  (650205, 650200, '乌尔禾区', 4, '1', '1', NOW(), NOW()),
  (650402, 650400, '高昌区', 4, '1', '1', NOW(), NOW()),
  (650421, 650400, '鄯善县', 4, '1', '1', NOW(), NOW()),
  (650422, 650400, '托克逊县', 4, '1', '1', NOW(), NOW()),
  (650502, 650500, '伊州区', 4, '1', '1', NOW(), NOW()),
  (650521, 650500, '巴里坤哈萨克自治县', 4, '1', '1', NOW(), NOW()),
  (650522, 650500, '伊吾县', 4, '1', '1', NOW(), NOW()),
  (652301, 652300, '昌吉市', 4, '1', '1', NOW(), NOW()),
  (652302, 652300, '阜康市', 4, '1', '1', NOW(), NOW()),
  (652323, 652300, '呼图壁县', 4, '1', '1', NOW(), NOW()),
  (652324, 652300, '玛纳斯县', 4, '1', '1', NOW(), NOW()),
  (652325, 652300, '奇台县', 4, '1', '1', NOW(), NOW()),
  (652327, 652300, '吉木萨尔县', 4, '1', '1', NOW(), NOW()),
  (652328, 652300, '木垒哈萨克自治县', 4, '1', '1', NOW(), NOW()),
  (652701, 652700, '博乐市', 4, '1', '1', NOW(), NOW()),
  (652702, 652700, '阿拉山口市', 4, '1', '1', NOW(), NOW()),
  (652722, 652700, '精河县', 4, '1', '1', NOW(), NOW()),
  (652723, 652700, '温泉县', 4, '1', '1', NOW(), NOW()),
  (652801, 652800, '库尔勒市', 4, '1', '1', NOW(), NOW()),
  (652822, 652800, '轮台县', 4, '1', '1', NOW(), NOW()),
  (652823, 652800, '尉犁县', 4, '1', '1', NOW(), NOW()),
  (652824, 652800, '若羌县', 4, '1', '1', NOW(), NOW()),
  (652825, 652800, '且末县', 4, '1', '1', NOW(), NOW()),
  (652826, 652800, '焉耆回族自治县', 4, '1', '1', NOW(), NOW()),
  (652827, 652800, '和静县', 4, '1', '1', NOW(), NOW()),
  (652828, 652800, '和硕县', 4, '1', '1', NOW(), NOW()),
  (652829, 652800, '博湖县', 4, '1', '1', NOW(), NOW()),
  (652871, 652800, '库尔勒经济技术开发区', 4, '1', '1', NOW(), NOW()),
  (652901, 652900, '阿克苏市', 4, '1', '1', NOW(), NOW()),
  (652902, 652900, '库车市', 4, '1', '1', NOW(), NOW()),
  (652922, 652900, '温宿县', 4, '1', '1', NOW(), NOW()),
  (652924, 652900, '沙雅县', 4, '1', '1', NOW(), NOW()),
  (652925, 652900, '新和县', 4, '1', '1', NOW(), NOW()),
  (652926, 652900, '拜城县', 4, '1', '1', NOW(), NOW()),
  (652927, 652900, '乌什县', 4, '1', '1', NOW(), NOW()),
  (652928, 652900, '阿瓦提县', 4, '1', '1', NOW(), NOW()),
  (652929, 652900, '柯坪县', 4, '1', '1', NOW(), NOW()),
  (653001, 653000, '阿图什市', 4, '1', '1', NOW(), NOW()),
  (653022, 653000, '阿克陶县', 4, '1', '1', NOW(), NOW()),
  (653023, 653000, '阿合奇县', 4, '1', '1', NOW(), NOW()),
  (653024, 653000, '乌恰县', 4, '1', '1', NOW(), NOW()),
  (653101, 653100, '喀什市', 4, '1', '1', NOW(), NOW()),
  (653121, 653100, '疏附县', 4, '1', '1', NOW(), NOW()),
  (653122, 653100, '疏勒县', 4, '1', '1', NOW(), NOW()),
  (653123, 653100, '英吉沙县', 4, '1', '1', NOW(), NOW()),
  (653124, 653100, '泽普县', 4, '1', '1', NOW(), NOW()),
  (653125, 653100, '莎车县', 4, '1', '1', NOW(), NOW()),
  (653126, 653100, '叶城县', 4, '1', '1', NOW(), NOW()),
  (653127, 653100, '麦盖提县', 4, '1', '1', NOW(), NOW()),
  (653128, 653100, '岳普湖县', 4, '1', '1', NOW(), NOW()),
  (653129, 653100, '伽师县', 4, '1', '1', NOW(), NOW()),
  (653130, 653100, '巴楚县', 4, '1', '1', NOW(), NOW()),
  (653131, 653100, '塔什库尔干塔吉克自治县', 4, '1', '1', NOW(), NOW()),
  (653201, 653200, '和田市', 4, '1', '1', NOW(), NOW()),
  (653221, 653200, '和田县', 4, '1', '1', NOW(), NOW()),
  (653222, 653200, '墨玉县', 4, '1', '1', NOW(), NOW()),
  (653223, 653200, '皮山县', 4, '1', '1', NOW(), NOW()),
  (653224, 653200, '洛浦县', 4, '1', '1', NOW(), NOW()),
  (653225, 653200, '策勒县', 4, '1', '1', NOW(), NOW()),
  (653226, 653200, '于田县', 4, '1', '1', NOW(), NOW()),
  (653227, 653200, '民丰县', 4, '1', '1', NOW(), NOW()),
  (654002, 654000, '伊宁市', 4, '1', '1', NOW(), NOW()),
  (654003, 654000, '奎屯市', 4, '1', '1', NOW(), NOW()),
  (654004, 654000, '霍尔果斯市', 4, '1', '1', NOW(), NOW()),
  (654021, 654000, '伊宁县', 4, '1', '1', NOW(), NOW()),
  (654022, 654000, '察布查尔锡伯自治县', 4, '1', '1', NOW(), NOW()),
  (654023, 654000, '霍城县', 4, '1', '1', NOW(), NOW()),
  (654024, 654000, '巩留县', 4, '1', '1', NOW(), NOW()),
  (654025, 654000, '新源县', 4, '1', '1', NOW(), NOW()),
  (654026, 654000, '昭苏县', 4, '1', '1', NOW(), NOW()),
  (654027, 654000, '特克斯县', 4, '1', '1', NOW(), NOW()),
  (654028, 654000, '尼勒克县', 4, '1', '1', NOW(), NOW()),
  (654201, 654200, '塔城市', 4, '1', '1', NOW(), NOW()),
  (654202, 654200, '乌苏市', 4, '1', '1', NOW(), NOW()),
  (654203, 654200, '沙湾市', 4, '1', '1', NOW(), NOW()),
  (654221, 654200, '额敏县', 4, '1', '1', NOW(), NOW()),
  (654224, 654200, '托里县', 4, '1', '1', NOW(), NOW()),
  (654225, 654200, '裕民县', 4, '1', '1', NOW(), NOW()),
  (654226, 654200, '和布克赛尔蒙古自治县', 4, '1', '1', NOW(), NOW()),
  (654301, 654300, '阿勒泰市', 4, '1', '1', NOW(), NOW()),
  (654321, 654300, '布尔津县', 4, '1', '1', NOW(), NOW()),
  (654322, 654300, '富蕴县', 4, '1', '1', NOW(), NOW()),
  (654323, 654300, '福海县', 4, '1', '1', NOW(), NOW()),
  (654324, 654300, '哈巴河县', 4, '1', '1', NOW(), NOW()),
  (654325, 654300, '青河县', 4, '1', '1', NOW(), NOW()),
  (654326, 654300, '吉木乃县', 4, '1', '1', NOW(), NOW()),
  (659001, 659000, '石河子市', 4, '1', '1', NOW(), NOW()),
  (659002, 659000, '阿拉尔市', 4, '1', '1', NOW(), NOW()),
  (659003, 659000, '图木舒克市', 4, '1', '1', NOW(), NOW()),
  (659004, 659000, '五家渠市', 4, '1', '1', NOW(), NOW()),
  (659005, 659000, '北屯市', 4, '1', '1', NOW(), NOW()),
  (659006, 659000, '铁门关市', 4, '1', '1', NOW(), NOW()),
  (659007, 659000, '双河市', 4, '1', '1', NOW(), NOW()),
  (659008, 659000, '可克达拉市', 4, '1', '1', NOW(), NOW()),
  (659009, 659000, '昆玉市', 4, '1', '1', NOW(), NOW()),
  (659010, 659000, '胡杨河市', 4, '1', '1', NOW(), NOW()),
  (659011, 659000, '新星市', 4, '1', '1', NOW(), NOW());

-- ============================================================================
-- 菜单种子数据（tenant_menu / platform_menu，与本地权威库同步，唯一一份）
-- ============================================================================
INSERT INTO `tenant_menu` VALUES (1,'系统管理','',1,10,0,'/system','system',NULL,NULL,0,_binary '',_binary '',_binary '',0,NULL,'admin','2021-01-05 17:03:48','1','2022-04-20 17:03:10',_binary '\0'),(100,'用户管理','system:user:list',2,1,1,'user','user','system/user/index','SystemUser',0,_binary '',_binary '',_binary '',0,NULL,'admin','2021-01-05 17:03:48','1','2023-04-08 08:31:59',_binary '\0'),(101,'角色管理','',2,2,1,'role','peoples','system/role/index','SystemRole',0,_binary '',_binary '',_binary '',0,NULL,'admin','2021-01-05 17:03:48','1','2023-04-08 08:33:59',_binary '\0'),(103,'部门管理','',2,4,1,'dept','tree','system/dept/index','SystemDept',0,_binary '',_binary '',_binary '',0,NULL,'admin','2021-01-05 17:03:48','1','2023-04-08 08:35:32',_binary '\0'),(104,'岗位管理','',2,5,1,'post','post','system/post/index','SystemPost',0,_binary '',_binary '',_binary '',0,NULL,'admin','2021-01-05 17:03:48','1','2023-04-08 08:36:21',_binary '\0'),(107,'通知公告','',2,8,1,'notice','message','system/notice/index','SystemNotice',0,_binary '',_binary '',_binary '',0,NULL,'admin','2021-01-05 17:03:48','1','2023-04-08 08:45:06',_binary '\0'),(108,'审计日志','',1,9,1,'log','log','',NULL,0,_binary '',_binary '',_binary '',0,NULL,'admin','2021-01-05 17:03:48','1','2022-04-20 17:03:10',_binary '\0'),(109,'令牌管理','',2,2,1261,'token','online','system/oauth2/token/index','SystemTokenClient',0,_binary '',_binary '',_binary '',0,NULL,'admin','2021-01-05 17:03:48','1','2023-04-08 08:47:41',_binary '\0'),(500,'操作日志','',2,1,108,'operate-log','form','system/operatelog/index','SystemOperateLog',0,_binary '',_binary '',_binary '',0,NULL,'admin','2021-01-05 17:03:48','1','2023-04-08 08:47:00',_binary '\0'),(501,'登录日志','',2,2,108,'login-log','logininfor','system/loginlog/index','SystemLoginLog',0,_binary '',_binary '',_binary '',0,NULL,'admin','2021-01-05 17:03:48','1','2023-04-08 08:46:18',_binary '\0'),(1001,'用户查询','system:user:query',3,1,100,'','#','',NULL,0,_binary '',_binary '',_binary '',0,NULL,'admin','2021-01-05 17:03:48','','2022-04-20 17:03:10',_binary '\0'),(1002,'用户新增','system:user:create',3,2,100,'','','',NULL,0,_binary '',_binary '',_binary '',0,NULL,'admin','2021-01-05 17:03:48','1','2022-04-20 17:03:10',_binary '\0'),(1003,'用户修改','system:user:update',3,3,100,'','','',NULL,0,_binary '',_binary '',_binary '',0,NULL,'admin','2021-01-05 17:03:48','1','2022-04-20 17:03:10',_binary '\0'),(1004,'用户删除','system:user:delete',3,4,100,'','','',NULL,0,_binary '',_binary '',_binary '',0,NULL,'admin','2021-01-05 17:03:48','1','2022-04-20 17:03:10',_binary '\0'),(1005,'用户导出','system:user:export',3,5,100,'','#','',NULL,0,_binary '',_binary '',_binary '',0,NULL,'admin','2021-01-05 17:03:48','','2022-04-20 17:03:10',_binary '\0'),(1006,'用户导入','system:user:import',3,6,100,'','#','',NULL,0,_binary '',_binary '',_binary '',0,NULL,'admin','2021-01-05 17:03:48','','2022-04-20 17:03:10',_binary '\0'),(1007,'重置密码','system:user:update-password',3,7,100,'','','',NULL,0,_binary '',_binary '',_binary '',0,NULL,'admin','2021-01-05 17:03:48','1','2022-04-20 17:03:10',_binary '\0'),(1008,'角色查询','system:role:query',3,1,101,'','#','',NULL,0,_binary '',_binary '',_binary '',0,NULL,'admin','2021-01-05 17:03:48','','2022-04-20 17:03:10',_binary '\0'),(1009,'角色新增','system:role:create',3,2,101,'','','',NULL,0,_binary '',_binary '',_binary '',0,NULL,'admin','2021-01-05 17:03:48','1','2022-04-20 17:03:10',_binary '\0'),(1010,'角色修改','system:role:update',3,3,101,'','','',NULL,0,_binary '',_binary '',_binary '',0,NULL,'admin','2021-01-05 17:03:48','1','2022-04-20 17:03:10',_binary '\0'),(1011,'角色删除','system:role:delete',3,4,101,'','','',NULL,0,_binary '',_binary '',_binary '',0,NULL,'admin','2021-01-05 17:03:48','1','2022-04-20 17:03:10',_binary '\0'),(1012,'角色导出','system:role:export',3,5,101,'','#','',NULL,0,_binary '',_binary '',_binary '',0,NULL,'admin','2021-01-05 17:03:48','','2022-04-20 17:03:10',_binary '\0'),(1017,'部门查询','system:dept:query',3,1,103,'','#','',NULL,0,_binary '',_binary '',_binary '',0,NULL,'admin','2021-01-05 17:03:48','','2022-04-20 17:03:10',_binary '\0'),(1018,'部门新增','system:dept:create',3,2,103,'','','',NULL,0,_binary '',_binary '',_binary '',0,NULL,'admin','2021-01-05 17:03:48','1','2022-04-20 17:03:10',_binary '\0'),(1019,'部门修改','system:dept:update',3,3,103,'','','',NULL,0,_binary '',_binary '',_binary '',0,NULL,'admin','2021-01-05 17:03:48','1','2022-04-20 17:03:10',_binary '\0'),(1020,'部门删除','system:dept:delete',3,4,103,'','','',NULL,0,_binary '',_binary '',_binary '',0,NULL,'admin','2021-01-05 17:03:48','1','2022-04-20 17:03:10',_binary '\0'),(1021,'岗位查询','system:post:query',3,1,104,'','#','',NULL,0,_binary '',_binary '',_binary '',0,NULL,'admin','2021-01-05 17:03:48','','2022-04-20 17:03:10',_binary '\0'),(1022,'岗位新增','system:post:create',3,2,104,'','','',NULL,0,_binary '',_binary '',_binary '',0,NULL,'admin','2021-01-05 17:03:48','1','2022-04-20 17:03:10',_binary '\0'),(1023,'岗位修改','system:post:update',3,3,104,'','','',NULL,0,_binary '',_binary '',_binary '',0,NULL,'admin','2021-01-05 17:03:48','1','2022-04-20 17:03:10',_binary '\0'),(1024,'岗位删除','system:post:delete',3,4,104,'','','',NULL,0,_binary '',_binary '',_binary '',0,NULL,'admin','2021-01-05 17:03:48','1','2022-04-20 17:03:10',_binary '\0'),(1025,'岗位导出','system:post:export',3,5,104,'','#','',NULL,0,_binary '',_binary '',_binary '',0,NULL,'admin','2021-01-05 17:03:48','','2022-04-20 17:03:10',_binary '\0'),(1036,'公告查询','system:notice:query',3,1,107,'#','#','',NULL,0,_binary '',_binary '',_binary '',0,NULL,'admin','2021-01-05 17:03:48','','2022-04-20 17:03:10',_binary '\0'),(1037,'公告新增','system:notice:create',3,2,107,'','','',NULL,0,_binary '',_binary '',_binary '',0,NULL,'admin','2021-01-05 17:03:48','1','2022-04-20 17:03:10',_binary '\0'),(1038,'公告修改','system:notice:update',3,3,107,'','','',NULL,0,_binary '',_binary '',_binary '',0,NULL,'admin','2021-01-05 17:03:48','1','2022-04-20 17:03:10',_binary '\0'),(1039,'公告删除','system:notice:delete',3,4,107,'','','',NULL,0,_binary '',_binary '',_binary '',0,NULL,'admin','2021-01-05 17:03:48','1','2022-04-20 17:03:10',_binary '\0'),(1040,'操作查询','system:operate-log:query',3,1,500,'','','',NULL,0,_binary '',_binary '',_binary '',0,NULL,'admin','2021-01-05 17:03:48','','2022-04-20 17:03:10',_binary '\0'),(1042,'日志导出','system:operate-log:export',3,2,500,'','','',NULL,0,_binary '',_binary '',_binary '',0,NULL,'admin','2021-01-05 17:03:48','','2022-04-20 17:03:10',_binary '\0'),(1043,'登录查询','system:login-log:query',3,1,501,'#','#','',NULL,0,_binary '',_binary '',_binary '',0,NULL,'admin','2021-01-05 17:03:48','','2022-04-20 17:03:10',_binary '\0'),(1045,'日志导出','system:login-log:export',3,3,501,'#','#','',NULL,0,_binary '',_binary '',_binary '',0,NULL,'admin','2021-01-05 17:03:48','','2022-04-20 17:03:10',_binary '\0'),(1046,'令牌列表','system:oauth2-token:page',3,1,109,'','','',NULL,0,_binary '',_binary '',_binary '',0,NULL,'admin','2021-01-05 17:03:48','1','2022-05-09 23:54:42',_binary '\0'),(1048,'令牌删除','system:oauth2-token:delete',3,2,109,'','','',NULL,0,_binary '',_binary '',_binary '',0,NULL,'admin','2021-01-05 17:03:48','1','2022-05-09 23:54:53',_binary '\0'),(1063,'设置角色菜单权限','system:permission:assign-role-menu',3,6,101,'','','',NULL,0,_binary '',_binary '',_binary '',0,NULL,'','2021-01-06 17:53:44','','2022-04-20 17:03:10',_binary '\0'),(1064,'设置角色数据权限','system:permission:assign-role-data-scope',3,7,101,'','','',NULL,0,_binary '',_binary '',_binary '',0,NULL,'','2021-01-06 17:56:31','','2022-04-20 17:03:10',_binary '\0'),(1065,'设置用户角色','system:permission:assign-user-role',3,8,101,'','','',NULL,0,_binary '',_binary '',_binary '',0,NULL,'','2021-01-07 10:23:28','','2022-04-20 17:03:10',_binary '\0'),(1093,'短信管理','',1,11,1,'sms','validCode',NULL,NULL,0,_binary '',_binary '',_binary '',0,NULL,'1','2021-04-05 01:10:16','1','2024-04-02 22:04:15',_binary ''),(1094,'短信渠道','',2,0,1093,'sms-channel','phone','system/sms/channel/index','SystemSmsChannel',0,_binary '',_binary '',_binary '',0,NULL,'','2021-04-01 11:07:15','1','2024-04-02 22:04:15',_binary ''),(1095,'短信渠道查询','system:sms-channel:query',3,1,1094,'','','',NULL,0,_binary '',_binary '',_binary '',0,NULL,'','2021-04-01 11:07:15','','2024-04-02 22:04:15',_binary ''),(1096,'短信渠道创建','system:sms-channel:create',3,2,1094,'','','',NULL,0,_binary '',_binary '',_binary '',0,NULL,'','2021-04-01 11:07:15','','2024-04-02 22:04:15',_binary ''),(1097,'短信渠道更新','system:sms-channel:update',3,3,1094,'','','',NULL,0,_binary '',_binary '',_binary '',0,NULL,'','2021-04-01 11:07:15','','2024-04-02 22:04:15',_binary ''),(1098,'短信渠道删除','system:sms-channel:delete',3,4,1094,'','','',NULL,0,_binary '',_binary '',_binary '',0,NULL,'','2021-04-01 11:07:15','','2024-04-02 22:04:15',_binary ''),(1100,'短信模板','',2,1,1093,'sms-template','phone','system/sms/template/index','SystemSmsTemplate',0,_binary '',_binary '',_binary '',0,NULL,'','2021-04-01 17:35:17','1','2024-04-02 22:04:15',_binary ''),(1101,'短信模板查询','system:sms-template:query',3,1,1100,'','','',NULL,0,_binary '',_binary '',_binary '',0,NULL,'','2021-04-01 17:35:17','','2024-04-02 22:04:15',_binary ''),(1102,'短信模板创建','system:sms-template:create',3,2,1100,'','','',NULL,0,_binary '',_binary '',_binary '',0,NULL,'','2021-04-01 17:35:17','','2024-04-02 22:04:15',_binary ''),(1103,'短信模板更新','system:sms-template:update',3,3,1100,'','','',NULL,0,_binary '',_binary '',_binary '',0,NULL,'','2021-04-01 17:35:17','','2024-04-02 22:04:15',_binary ''),(1104,'短信模板删除','system:sms-template:delete',3,4,1100,'','','',NULL,0,_binary '',_binary '',_binary '',0,NULL,'','2021-04-01 17:35:17','','2024-04-02 22:04:15',_binary ''),(1105,'短信模板导出','system:sms-template:export',3,5,1100,'','','',NULL,0,_binary '',_binary '',_binary '',0,NULL,'','2021-04-01 17:35:17','','2024-04-02 22:04:15',_binary ''),(1106,'发送测试短信','system:sms-template:send-sms',3,6,1100,'','','',NULL,0,_binary '',_binary '',_binary '',0,NULL,'1','2021-04-11 00:26:40','1','2024-04-02 22:04:15',_binary ''),(1107,'短信日志','',2,2,1093,'sms-log','phone','system/sms/log/index','SystemSmsLog',0,_binary '',_binary '',_binary '',0,NULL,'','2021-04-11 08:37:05','1','2024-04-02 22:04:15',_binary ''),(1108,'短信日志查询','system:sms-log:query',3,1,1107,'','','',NULL,0,_binary '',_binary '',_binary '',0,NULL,'','2021-04-11 08:37:05','','2024-04-02 22:04:15',_binary ''),(1109,'短信日志导出','system:sms-log:export',3,5,1107,'','','',NULL,0,_binary '',_binary '',_binary '',0,NULL,'','2021-04-11 08:37:05','','2024-04-02 22:04:15',_binary ''),(1110,'错误码管理','',2,12,1,'error-code','code','system/errorCode/index','SystemErrorCode',0,_binary '',_binary '',_binary '',0,NULL,'','2021-04-13 21:46:42','1','2024-03-05 22:05:53',_binary ''),(1111,'错误码查询','system:error-code:query',3,1,1110,'','','',NULL,0,_binary '',_binary '',_binary '',0,NULL,'','2021-04-13 21:46:42','','2024-03-05 22:05:49',_binary ''),(1112,'错误码创建','system:error-code:create',3,2,1110,'','','',NULL,0,_binary '',_binary '',_binary '',0,NULL,'','2021-04-13 21:46:42','','2024-03-05 22:05:46',_binary ''),(1113,'错误码更新','system:error-code:update',3,3,1110,'','','',NULL,0,_binary '',_binary '',_binary '',0,NULL,'','2021-04-13 21:46:42','','2024-03-05 22:05:43',_binary ''),(1114,'错误码删除','system:error-code:delete',3,4,1110,'','','',NULL,0,_binary '',_binary '',_binary '',0,NULL,'','2021-04-13 21:46:42','','2024-03-05 22:05:40',_binary ''),(1115,'错误码导出','system:error-code:export',3,5,1110,'','','',NULL,0,_binary '',_binary '',_binary '',0,NULL,'','2021-04-13 21:46:42','','2024-03-05 22:05:37',_binary ''),(1247,'敏感词管理','',2,13,1,'sensitive-word','education','system/sensitiveWord/index','SystemSensitiveWord',0,_binary '',_binary '',_binary '',0,NULL,'','2022-04-07 16:55:03','1','2023-04-08 09:00:40',_binary '\0'),(1248,'敏感词查询','system:sensitive-word:query',3,1,1247,'','','',NULL,0,_binary '',_binary '',_binary '',0,NULL,'','2022-04-07 16:55:03','','2022-04-20 17:03:10',_binary '\0'),(1249,'敏感词创建','system:sensitive-word:create',3,2,1247,'','','',NULL,0,_binary '',_binary '',_binary '',0,NULL,'','2022-04-07 16:55:03','','2022-04-20 17:03:10',_binary '\0'),(1250,'敏感词更新','system:sensitive-word:update',3,3,1247,'','','',NULL,0,_binary '',_binary '',_binary '',0,NULL,'','2022-04-07 16:55:03','','2022-04-20 17:03:10',_binary '\0'),(1251,'敏感词删除','system:sensitive-word:delete',3,4,1247,'','','',NULL,0,_binary '',_binary '',_binary '',0,NULL,'','2022-04-07 16:55:03','','2022-04-20 17:03:10',_binary '\0'),(1252,'敏感词导出','system:sensitive-word:export',3,5,1247,'','','',NULL,0,_binary '',_binary '',_binary '',0,NULL,'','2022-04-07 16:55:03','','2022-04-20 17:03:10',_binary '\0'),(1254,'作者动态','',1,0,0,'https://gitee.com/jinzheyi/yubb-saas-pro','people',NULL,NULL,0,_binary '',_binary '',_binary '',0,NULL,'1','2022-04-23 01:03:15','1','2026-12-20 18:00:36',_binary ''),(1261,'OAuth 2.0','',1,10,1,'oauth2','people',NULL,NULL,0,_binary '',_binary '',_binary '',0,NULL,'1','2022-05-09 23:38:17','1','2022-05-11 23:51:46',_binary '\0'),(1263,'应用管理','',2,0,1261,'oauth2/application','tool','system/oauth2/client/index','SystemOAuth2Client',0,_binary '',_binary '',_binary '',0,NULL,'','2022-05-10 16:26:33','1','2024-03-05 21:52:25',_binary ''),(1264,'客户端查询','system:oauth2-client:query',3,1,1263,'','','',NULL,0,_binary '',_binary '',_binary '',0,NULL,'','2022-05-10 16:26:33','1','2024-03-05 21:52:20',_binary ''),(1265,'客户端创建','system:oauth2-client:create',3,2,1263,'','','',NULL,0,_binary '',_binary '',_binary '',0,NULL,'','2022-05-10 16:26:33','1','2024-03-05 21:52:16',_binary ''),(1266,'客户端更新','system:oauth2-client:update',3,3,1263,'','','',NULL,0,_binary '',_binary '',_binary '',0,NULL,'','2022-05-10 16:26:33','1','2024-03-05 21:52:13',_binary ''),(1267,'客户端删除','system:oauth2-client:delete',3,4,1263,'','','',NULL,0,_binary '',_binary '',_binary '',0,NULL,'','2022-05-10 16:26:33','1','2024-03-05 21:52:09',_binary ''),(2083,'地区管理','',2,14,1,'area','row','system/area/index','SystemArea',0,_binary '',_binary '',_binary '',0,NULL,'1','2022-12-23 17:35:05','1','2026-12-20 21:12:42',_binary ''),(2130,'邮箱管理','',2,11,1,'mail','email',NULL,NULL,0,_binary '',_binary '',_binary '',0,NULL,'1','2023-01-25 17:27:44','1','2024-04-02 22:04:58',_binary ''),(2131,'邮箱账号','',2,0,2130,'mail-account','user','system/mail/account/index','SystemMailAccount',0,_binary '',_binary '',_binary '',0,NULL,'','2023-01-25 09:33:48','1','2024-04-02 22:04:58',_binary ''),(2132,'账号查询','system:mail-account:query',3,1,2131,'','','',NULL,0,_binary '',_binary '',_binary '',0,NULL,'','2023-01-25 09:33:48','','2024-04-02 22:04:58',_binary ''),(2133,'账号创建','system:mail-account:create',3,2,2131,'','','',NULL,0,_binary '',_binary '',_binary '',0,NULL,'','2023-01-25 09:33:48','','2024-04-02 22:04:58',_binary ''),(2134,'账号更新','system:mail-account:update',3,3,2131,'','','',NULL,0,_binary '',_binary '',_binary '',0,NULL,'','2023-01-25 09:33:48','','2024-04-02 22:04:58',_binary ''),(2135,'账号删除','system:mail-account:delete',3,4,2131,'','','',NULL,0,_binary '',_binary '',_binary '',0,NULL,'','2023-01-25 09:33:48','','2024-04-02 22:04:58',_binary ''),(2136,'邮件模版','',2,0,2130,'mail-template','education','system/mail/template/index','SystemMailTemplate',0,_binary '',_binary '',_binary '',0,NULL,'','2023-01-25 12:05:31','1','2024-04-02 22:04:58',_binary ''),(2137,'模版查询','system:mail-template:query',3,1,2136,'','','',NULL,0,_binary '',_binary '',_binary '',0,NULL,'','2023-01-25 12:05:31','','2024-04-02 22:04:58',_binary ''),(2138,'模版创建','system:mail-template:create',3,2,2136,'','','',NULL,0,_binary '',_binary '',_binary '',0,NULL,'','2023-01-25 12:05:31','','2024-04-02 22:04:58',_binary ''),(2139,'模版更新','system:mail-template:update',3,3,2136,'','','',NULL,0,_binary '',_binary '',_binary '',0,NULL,'','2023-01-25 12:05:31','','2024-04-02 22:04:58',_binary ''),(2140,'模版删除','system:mail-template:delete',3,4,2136,'','','',NULL,0,_binary '',_binary '',_binary '',0,NULL,'','2023-01-25 12:05:31','','2024-04-02 22:04:58',_binary ''),(2141,'邮件记录','',2,0,2130,'mail-log','log','system/mail/log/index','SystemMailLog',0,_binary '',_binary '',_binary '',0,NULL,'','2023-01-26 02:16:50','1','2024-04-02 22:04:58',_binary ''),(2142,'日志查询','system:mail-log:query',3,1,2141,'','','',NULL,0,_binary '',_binary '',_binary '',0,NULL,'','2023-01-26 02:16:50','','2024-04-02 22:04:58',_binary ''),(2143,'发送测试邮件','system:mail-template:send-mail',3,5,2136,'','','',NULL,0,_binary '',_binary '',_binary '',0,NULL,'1','2023-01-26 23:29:15','1','2024-04-02 22:04:58',_binary ''),(2144,'站内信管理','',1,11,1,'notify','message',NULL,NULL,0,_binary '',_binary '',_binary '',0,NULL,'1','2023-01-28 10:25:18','1','2023-01-28 10:25:46',_binary '\0'),(2145,'模板管理','',2,0,2144,'notify-template','education','system/notify/template/index','SystemNotifyTemplate',0,_binary '',_binary '',_binary '',0,NULL,'','2023-01-28 02:26:42','1','2023-04-08 08:54:39',_binary '\0'),(2146,'站内信模板查询','system:notify-template:query',3,1,2145,'','','',NULL,0,_binary '',_binary '',_binary '',0,NULL,'','2023-01-28 02:26:42','','2023-01-28 02:26:42',_binary '\0'),(2147,'站内信模板创建','system:notify-template:create',3,2,2145,'','','',NULL,0,_binary '',_binary '',_binary '',0,NULL,'','2023-01-28 02:26:42','','2023-01-28 02:26:42',_binary '\0'),(2148,'站内信模板更新','system:notify-template:update',3,3,2145,'','','',NULL,0,_binary '',_binary '',_binary '',0,NULL,'','2023-01-28 02:26:42','','2023-01-28 02:26:42',_binary '\0'),(2149,'站内信模板删除','system:notify-template:delete',3,4,2145,'','','',NULL,0,_binary '',_binary '',_binary '',0,NULL,'','2023-01-28 02:26:42','','2023-01-28 02:26:42',_binary '\0'),(2150,'发送测试站内信','system:notify-template:send-notify',3,5,2145,'','','',NULL,0,_binary '',_binary '',_binary '',0,NULL,'1','2023-01-28 10:54:43','1','2023-01-28 10:54:43',_binary '\0'),(2151,'消息记录','',2,0,2144,'notify-message','edit','system/notify/message/index','SystemNotifyMessage',0,_binary '',_binary '',_binary '',0,NULL,'','2023-01-28 04:28:22','1','2023-04-08 08:54:11',_binary '\0'),(2152,'站内信消息查询','system:notify-message:query',3,1,2151,'','','',NULL,0,_binary '',_binary '',_binary '',0,NULL,'','2023-01-28 04:28:22','','2023-01-28 04:28:22',_binary '\0'),(2159,'开发文档','',1,1,0,'http://www.shengyukj.top','education',NULL,NULL,0,_binary '',_binary '',_binary '',0,NULL,'1','2023-02-10 22:46:28','1','2026-12-20 18:00:36',_binary ''),(2160,'Cloud 开发文档','',1,2,0,'https://cloud.iocoder.cn','documentation',NULL,NULL,0,_binary '',_binary '',_binary '',0,NULL,'1','2023-02-10 22:47:07','1','2024-08-20 23:37:26',_binary ''),(2447,'三方登录','',1,10,1,'social','fa:500px','','',0,_binary '',_binary '',_binary '',0,NULL,'1','2023-11-04 12:12:01','1','2024-05-15 22:16:14',_binary ''),(2448,'三方应用','',2,1,2447,'client','ep:set-up','views/system/social/client/index.vue','SocialClient',0,_binary '',_binary '',_binary '',0,NULL,'1','2023-11-04 12:17:19','1','2024-05-15 22:16:14',_binary ''),(2449,'三方应用查询','system:social-client:query',3,1,2448,'','','','',0,_binary '',_binary '',_binary '',0,NULL,'1','2023-11-04 12:43:12','1','2024-05-15 22:16:14',_binary ''),(2450,'三方应用创建','system:social-client:create',3,2,2448,'','','','',0,_binary '',_binary '',_binary '',0,NULL,'1','2023-11-04 12:43:58','1','2024-05-15 22:16:14',_binary ''),(2451,'三方应用更新','system:social-client:update',3,3,2448,'','','','',0,_binary '',_binary '',_binary '',0,NULL,'1','2023-11-04 12:44:27','1','2024-05-15 22:16:14',_binary ''),(2452,'三方应用删除','system:social-client:delete',3,4,2448,'','','','',0,_binary '',_binary '',_binary '',0,NULL,'1','2023-11-04 12:44:43','1','2024-05-15 22:16:14',_binary ''),(2453,'三方用户','system:social-user:query',2,2,2447,'user','ep:avatar','system/social/user/index.vue','SocialUser',0,_binary '',_binary '',_binary '',0,NULL,'1','2023-11-04 14:01:05','1','2024-05-15 22:16:14',_binary ''),(2600,'AI 模型配置','system:ai-model-config:query',2,20,1,'ai-model-config','setting','system/aiModelConfig/index','SystemAiModelConfig',0,_binary '',_binary '',_binary '\0',0,NULL,'1','2026-12-18 20:53:59','1','2026-12-18 22:27:23',_binary '\0'),(2601,'AI 模型配置更新','system:ai-model-config:update',3,1,2600,'','','','',0,_binary '',_binary '',_binary '\0',0,NULL,'1','2026-12-18 20:53:59','1','2026-12-18 22:27:23',_binary '\0'),(506910000000001,'工作流中心','',1,50,0,'/bpm','ep:connection',NULL,'Bpm',0,_binary '',_binary '',_binary '',0,NULL,'1','2026-12-09 10:28:31','1','2026-12-18 22:27:23',_binary '\0'),(506910000000002,'表单管理','bpm:form:query',2,1,506910000000001,'form','ep:document','bpm/flow/form/index','BpmForm',0,_binary '',_binary '',_binary '\0',0,NULL,'1','2026-12-09 10:28:31','1','2026-12-18 22:27:23',_binary '\0'),(506910000000003,'流程模型','bpm:model:query',2,2,506910000000001,'group','ep:share','bpm/flow/group/index','BpmGroup',0,_binary '',_binary '',_binary '\0',0,NULL,'1','2026-12-09 10:28:31','1','2026-12-18 22:27:23',_binary '\0'),(506910000000004,'流程设计','bpm:model:update',2,3,506910000000001,'create','ep:edit','bpm/flow/create/index','BpmCreate',0,_binary '\0',_binary '\0',_binary '\0',0,NULL,'1','2026-12-09 10:28:31','1','2026-12-18 22:27:23',_binary '\0'),(506910000000010,'流程监控','bpm:monitor:query',2,9,506910000000001,'monitor','ep:monitor','bpm/flow/processMonitor/index','BpmMonitor',0,_binary '',_binary '',_binary '\0',0,NULL,'1','2026-12-09 10:28:31','1','2026-12-18 22:27:23',_binary '\0'),(506910000000011,'转办配置','bpm:transfer:config',2,10,506910000000001,'transfer-configure','ep:switch','bpm/flow/transferConfigure/index','BpmTransferConfigure',0,_binary '',_binary '',_binary '\0',0,NULL,'1','2026-12-09 10:28:31','1','2026-12-18 22:27:23',_binary '\0'),(506910000000012,'流程办理','',2,4,506910000000001,'center','ep:tickets','bpm/approve/center/index','BpmCenter',0,_binary '',_binary '',_binary '',0,NULL,'1','2026-12-12 23:29:50','1','2026-12-18 22:27:23',_binary '\0'),(506910000000013,'套打模板','bpm:print-template:query',2,11,506910000000001,'print-template','ep:printer','bpm/flow/printTemplate/index','BpmPrintTemplate',0,_binary '',_binary '',_binary '\0',0,NULL,'1','2026-12-18 20:53:59','1','2026-12-18 22:27:23',_binary '\0'),(506910000000014,'OpenAPI 应用','bpm:open-app:query',2,12,506910000000001,'open-app','ep:link','bpm/flow/openApp/index','BpmOpenApp',0,_binary '',_binary '',_binary '\0',0,NULL,'1','2026-12-18 20:53:59','1','2026-12-18 22:27:23',_binary '\0'),(506910000000015,'工作日历','bpm:model:query',2,13,506910000000001,'work-calendar','ep:calendar','bpm/flow/workCalendar/index','BpmWorkCalendar',0,_binary '',_binary '',_binary '\0',0,NULL,'1','2026-12-19 10:23:22','1','2026-12-19 10:23:22',_binary '\0'),(506910000000100,'插件应用','',1,45,0,'/plug','ep:goods',NULL,NULL,0,_binary '',_binary '',_binary '',0,NULL,'1','2026-12-20 18:00:36','1','2026-12-20 18:00:36',_binary '\0'),(506910000000101,'应用市场','',2,1,506910000000100,'plug-app','ep:shopping-cart','plug/plugApp/index','PlugApp',0,_binary '',_binary '',_binary '',0,NULL,'1','2026-12-20 18:00:36','1','2026-12-20 18:00:36',_binary '\0'),(506910000000102,'我的插件','plug:tenant:query',2,2,506910000000100,'tenant-app','ep:box','plug/tenantApp/index','TenantApp',0,_binary '',_binary '',_binary '',0,NULL,'1','2026-12-20 18:00:36','1','2026-12-20 18:00:36',_binary '\0'),(506910000000103,'插件订单','plug:order:query',2,3,506910000000100,'plug-order','ep:document','plug/plugOrder/index','PlugOrder',0,_binary '',_binary '',_binary '',0,NULL,'1','2026-12-20 18:00:36','1','2026-12-20 18:00:36',_binary '\0'),(506910000000111,'插件上下架','plug:tenant:update-status',3,1,506910000000102,'','#',NULL,NULL,0,_binary '',_binary '',_binary '',0,NULL,'1','2026-12-20 18:00:36','1','2026-12-20 18:00:36',_binary '\0'),(506910000000112,'插件授权列表','plug:tenant:list',3,2,506910000000102,'','#',NULL,NULL,0,_binary '',_binary '',_binary '',0,NULL,'1','2026-12-20 18:00:36','1','2026-12-20 18:00:36',_binary '\0'),(506910000000121,'订单重新提交','plug:order:commit',3,1,506910000000103,'','#',NULL,NULL,0,_binary '',_binary '',_binary '',0,NULL,'1','2026-12-20 18:00:36','1','2026-12-20 18:00:36',_binary '\0'),(506910000000122,'订单列表查询','plug:order:list',3,2,506910000000103,'','#',NULL,NULL,0,_binary '',_binary '',_binary '',0,NULL,'1','2026-12-20 18:00:36','1','2026-12-20 18:00:36',_binary '\0'),(1900000000000000001,'企业邀请','system:user:create',2,99,1,'tenant-invite','connection','system/tenant-invite/index','TenantInvite',0,_binary '',_binary '',_binary '',0,NULL,'admin','2026-09-18 13:41:50','admin','2026-12-13 11:35:12',_binary '\0');
INSERT INTO `platform_menu` VALUES (1,'系统管理','',1,10,0,'/system','system',NULL,NULL,0,_binary '',_binary '',_binary '','admin','2021-01-05 17:03:48','1','2022-04-20 17:03:10',_binary '\0'),(2,'基础设施','',1,20,0,'/infra','monitor',NULL,NULL,0,_binary '',_binary '',_binary '','admin','2021-01-05 17:03:48','1','2022-04-20 17:03:10',_binary '\0'),(5,'OA 示例','',1,40,1185,'oa','people',NULL,NULL,0,_binary '',_binary '',_binary '','admin','2021-09-20 16:26:19','1','2024-01-13 20:44:14',_binary ''),(100,'用户管理','system:user:list',2,1,1,'user','user','system/user/index','SystemUser',0,_binary '',_binary '',_binary '','admin','2021-01-05 17:03:48','1','2023-04-08 08:31:59',_binary '\0'),(101,'角色管理','',2,2,1,'role','peoples','system/role/index','SystemRole',0,_binary '',_binary '',_binary '','admin','2021-01-05 17:03:48','1','2023-04-08 08:33:59',_binary '\0'),(102,'菜单管理','',2,3,1,'menu','tree-table','system/menu/index','SystemMenu',0,_binary '',_binary '',_binary '','admin','2021-01-05 17:03:48','1','2023-04-08 08:34:32',_binary '\0'),(103,'部门管理','',2,4,1,'dept','tree','system/dept/index','SystemDept',0,_binary '',_binary '',_binary '','admin','2021-01-05 17:03:48','1','2023-04-08 08:35:32',_binary '\0'),(104,'岗位管理','',2,5,1,'post','post','system/post/index','SystemPost',0,_binary '',_binary '',_binary '','admin','2021-01-05 17:03:48','1','2023-04-08 08:36:21',_binary '\0'),(105,'字典管理','',2,6,1,'dict','dict','system/dict/index','SystemDictType',0,_binary '',_binary '',_binary '','admin','2021-01-05 17:03:48','1','2023-04-08 08:36:45',_binary '\0'),(106,'配置管理','',2,6,2,'config','edit','infra/config/index','InfraConfig',0,_binary '',_binary '',_binary '','admin','2021-01-05 17:03:48','1','2023-04-08 10:31:17',_binary '\0'),(107,'通知公告','',2,8,1,'notice','message','system/notice/index','SystemNotice',0,_binary '',_binary '',_binary '','admin','2021-01-05 17:03:48','1','2023-04-08 08:45:06',_binary '\0'),(108,'审计日志','',1,9,1,'log','log','',NULL,0,_binary '',_binary '',_binary '','admin','2021-01-05 17:03:48','1','2022-04-20 17:03:10',_binary '\0'),(109,'令牌管理','',2,2,1261,'token','online','system/oauth2/token/index','SystemTokenClient',0,_binary '',_binary '',_binary '','admin','2021-01-05 17:03:48','1','2023-04-08 08:47:41',_binary '\0'),(110,'定时任务','',2,12,2,'job','job','infra/job/index','InfraJob',0,_binary '',_binary '',_binary '','admin','2021-01-05 17:03:48','1','2023-04-08 10:36:49',_binary '\0'),(111,'MySQL 监控','',2,9,2,'druid','druid','infra/druid/index','InfraDruid',0,_binary '',_binary '',_binary '','admin','2021-01-05 17:03:48','1','2026-12-20 12:29:08',_binary ''),(112,'Java 监控','',2,11,2,'admin-server','server','infra/server/index','InfraAdminServer',0,_binary '',_binary '',_binary '','admin','2021-01-05 17:03:48','1','2026-12-20 12:29:08',_binary ''),(113,'Redis 监控','',2,10,2,'redis','redis','infra/redis/index','InfraRedis',0,_binary '',_binary '',_binary '','admin','2021-01-05 17:03:48','1','2023-04-08 10:33:30',_binary '\0'),(114,'表单构建','infra:build:list',2,2,2,'build','build','infra/build/index','InfraBuild',0,_binary '',_binary '',_binary '','admin','2021-01-05 17:03:48','1','2026-12-20 12:29:08',_binary ''),(115,'代码生成','infra:codegen:query',2,1,2,'codegen','code','infra/codegen/index','InfraCodegen',0,_binary '',_binary '',_binary '','admin','2021-01-05 17:03:48','1','2026-12-20 12:29:08',_binary ''),(116,'系统接口','infra:swagger:list',2,3,2,'swagger','swagger','infra/swagger/index','InfraSwagger',0,_binary '',_binary '',_binary '','admin','2021-01-05 17:03:48','1','2023-04-08 09:11:28',_binary '\0'),(500,'操作日志','',2,1,108,'operate-log','form','system/operatelog/index','SystemOperateLog',0,_binary '',_binary '',_binary '','admin','2021-01-05 17:03:48','1','2023-04-08 08:47:00',_binary '\0'),(501,'登录日志','',2,2,108,'login-log','logininfor','system/loginlog/index','SystemLoginLog',0,_binary '',_binary '',_binary '','admin','2021-01-05 17:03:48','1','2023-04-08 08:46:18',_binary '\0'),(1001,'用户查询','system:user:query',3,1,100,'','#','',NULL,0,_binary '',_binary '',_binary '','admin','2021-01-05 17:03:48','','2022-04-20 17:03:10',_binary '\0'),(1002,'用户新增','system:user:create',3,2,100,'','','',NULL,0,_binary '',_binary '',_binary '','admin','2021-01-05 17:03:48','1','2022-04-20 17:03:10',_binary '\0'),(1003,'用户修改','system:user:update',3,3,100,'','','',NULL,0,_binary '',_binary '',_binary '','admin','2021-01-05 17:03:48','1','2022-04-20 17:03:10',_binary '\0'),(1004,'用户删除','system:user:delete',3,4,100,'','','',NULL,0,_binary '',_binary '',_binary '','admin','2021-01-05 17:03:48','1','2022-04-20 17:03:10',_binary '\0'),(1005,'用户导出','system:user:export',3,5,100,'','#','',NULL,0,_binary '',_binary '',_binary '','admin','2021-01-05 17:03:48','','2022-04-20 17:03:10',_binary '\0'),(1006,'用户导入','system:user:import',3,6,100,'','#','',NULL,0,_binary '',_binary '',_binary '','admin','2021-01-05 17:03:48','','2022-04-20 17:03:10',_binary '\0'),(1007,'重置密码','system:user:update-password',3,7,100,'','','',NULL,0,_binary '',_binary '',_binary '','admin','2021-01-05 17:03:48','1','2022-04-20 17:03:10',_binary '\0'),(1008,'角色查询','system:role:query',3,1,101,'','#','',NULL,0,_binary '',_binary '',_binary '','admin','2021-01-05 17:03:48','','2022-04-20 17:03:10',_binary '\0'),(1009,'角色新增','system:role:create',3,2,101,'','','',NULL,0,_binary '',_binary '',_binary '','admin','2021-01-05 17:03:48','1','2022-04-20 17:03:10',_binary '\0'),(1010,'角色修改','system:role:update',3,3,101,'','','',NULL,0,_binary '',_binary '',_binary '','admin','2021-01-05 17:03:48','1','2022-04-20 17:03:10',_binary '\0'),(1011,'角色删除','system:role:delete',3,4,101,'','','',NULL,0,_binary '',_binary '',_binary '','admin','2021-01-05 17:03:48','1','2022-04-20 17:03:10',_binary '\0'),(1012,'角色导出','system:role:export',3,5,101,'','#','',NULL,0,_binary '',_binary '',_binary '','admin','2021-01-05 17:03:48','','2022-04-20 17:03:10',_binary '\0'),(1013,'菜单查询','system:menu:query',3,1,102,'','#','',NULL,0,_binary '',_binary '',_binary '','admin','2021-01-05 17:03:48','','2022-04-20 17:03:10',_binary '\0'),(1014,'菜单新增','system:menu:create',3,2,102,'','#','',NULL,0,_binary '',_binary '',_binary '','admin','2021-01-05 17:03:48','','2022-04-20 17:03:10',_binary '\0'),(1015,'菜单修改','system:menu:update',3,3,102,'','#','',NULL,0,_binary '',_binary '',_binary '','admin','2021-01-05 17:03:48','','2022-04-20 17:03:10',_binary '\0'),(1016,'菜单删除','system:menu:delete',3,4,102,'','#','',NULL,0,_binary '',_binary '',_binary '','admin','2021-01-05 17:03:48','','2022-04-20 17:03:10',_binary '\0'),(1017,'部门查询','system:dept:query',3,1,103,'','#','',NULL,0,_binary '',_binary '',_binary '','admin','2021-01-05 17:03:48','','2022-04-20 17:03:10',_binary '\0'),(1018,'部门新增','system:dept:create',3,2,103,'','','',NULL,0,_binary '',_binary '',_binary '','admin','2021-01-05 17:03:48','1','2022-04-20 17:03:10',_binary '\0'),(1019,'部门修改','system:dept:update',3,3,103,'','','',NULL,0,_binary '',_binary '',_binary '','admin','2021-01-05 17:03:48','1','2022-04-20 17:03:10',_binary '\0'),(1020,'部门删除','system:dept:delete',3,4,103,'','','',NULL,0,_binary '',_binary '',_binary '','admin','2021-01-05 17:03:48','1','2022-04-20 17:03:10',_binary '\0'),(1021,'岗位查询','system:post:query',3,1,104,'','#','',NULL,0,_binary '',_binary '',_binary '','admin','2021-01-05 17:03:48','','2022-04-20 17:03:10',_binary '\0'),(1022,'岗位新增','system:post:create',3,2,104,'','','',NULL,0,_binary '',_binary '',_binary '','admin','2021-01-05 17:03:48','1','2022-04-20 17:03:10',_binary '\0'),(1023,'岗位修改','system:post:update',3,3,104,'','','',NULL,0,_binary '',_binary '',_binary '','admin','2021-01-05 17:03:48','1','2022-04-20 17:03:10',_binary '\0'),(1024,'岗位删除','system:post:delete',3,4,104,'','','',NULL,0,_binary '',_binary '',_binary '','admin','2021-01-05 17:03:48','1','2022-04-20 17:03:10',_binary '\0'),(1025,'岗位导出','system:post:export',3,5,104,'','#','',NULL,0,_binary '',_binary '',_binary '','admin','2021-01-05 17:03:48','','2022-04-20 17:03:10',_binary '\0'),(1026,'字典查询','system:dict:query',3,1,105,'#','#','',NULL,0,_binary '',_binary '',_binary '','admin','2021-01-05 17:03:48','','2022-04-20 17:03:10',_binary '\0'),(1027,'字典新增','system:dict:create',3,2,105,'','','',NULL,0,_binary '',_binary '',_binary '','admin','2021-01-05 17:03:48','1','2022-04-20 17:03:10',_binary '\0'),(1028,'字典修改','system:dict:update',3,3,105,'','','',NULL,0,_binary '',_binary '',_binary '','admin','2021-01-05 17:03:48','1','2022-04-20 17:03:10',_binary '\0'),(1029,'字典删除','system:dict:delete',3,4,105,'','','',NULL,0,_binary '',_binary '',_binary '','admin','2021-01-05 17:03:48','1','2022-04-20 17:03:10',_binary '\0'),(1030,'字典导出','system:dict:export',3,5,105,'#','#','',NULL,0,_binary '',_binary '',_binary '','admin','2021-01-05 17:03:48','','2022-04-20 17:03:10',_binary '\0'),(1031,'配置查询','infra:config:query',3,1,106,'','','',NULL,0,_binary '',_binary '',_binary '','admin','2021-01-05 17:03:48','','2022-04-20 17:03:10',_binary '\0'),(1032,'配置新增','infra:config:create',3,2,106,'','','',NULL,0,_binary '',_binary '',_binary '','admin','2021-01-05 17:03:48','1','2022-04-20 17:03:10',_binary '\0'),(1033,'配置修改','infra:config:update',3,3,106,'','','',NULL,0,_binary '',_binary '',_binary '','admin','2021-01-05 17:03:48','1','2022-04-20 17:03:10',_binary '\0'),(1034,'配置删除','infra:config:delete',3,4,106,'','','',NULL,0,_binary '',_binary '',_binary '','admin','2021-01-05 17:03:48','1','2022-04-20 17:03:10',_binary '\0'),(1035,'配置导出','infra:config:export',3,5,106,'','','',NULL,0,_binary '',_binary '',_binary '','admin','2021-01-05 17:03:48','','2022-04-20 17:03:10',_binary '\0'),(1036,'公告查询','system:notice:query',3,1,107,'#','#','',NULL,0,_binary '',_binary '',_binary '','admin','2021-01-05 17:03:48','','2022-04-20 17:03:10',_binary '\0'),(1037,'公告新增','system:notice:create',3,2,107,'','','',NULL,0,_binary '',_binary '',_binary '','admin','2021-01-05 17:03:48','1','2022-04-20 17:03:10',_binary '\0'),(1038,'公告修改','system:notice:update',3,3,107,'','','',NULL,0,_binary '',_binary '',_binary '','admin','2021-01-05 17:03:48','1','2022-04-20 17:03:10',_binary '\0'),(1039,'公告删除','system:notice:delete',3,4,107,'','','',NULL,0,_binary '',_binary '',_binary '','admin','2021-01-05 17:03:48','1','2022-04-20 17:03:10',_binary '\0'),(1040,'操作查询','system:operate-log:query',3,1,500,'','','',NULL,0,_binary '',_binary '',_binary '','admin','2021-01-05 17:03:48','','2022-04-20 17:03:10',_binary '\0'),(1042,'日志导出','system:operate-log:export',3,2,500,'','','',NULL,0,_binary '',_binary '',_binary '','admin','2021-01-05 17:03:48','','2022-04-20 17:03:10',_binary '\0'),(1043,'登录查询','system:login-log:query',3,1,501,'#','#','',NULL,0,_binary '',_binary '',_binary '','admin','2021-01-05 17:03:48','','2022-04-20 17:03:10',_binary '\0'),(1045,'日志导出','system:login-log:export',3,3,501,'#','#','',NULL,0,_binary '',_binary '',_binary '','admin','2021-01-05 17:03:48','','2022-04-20 17:03:10',_binary '\0'),(1046,'令牌列表','system:oauth2-token:page',3,1,109,'','','',NULL,0,_binary '',_binary '',_binary '','admin','2021-01-05 17:03:48','1','2022-05-09 23:54:42',_binary '\0'),(1048,'令牌删除','system:oauth2-token:delete',3,2,109,'','','',NULL,0,_binary '',_binary '',_binary '','admin','2021-01-05 17:03:48','1','2022-05-09 23:54:53',_binary '\0'),(1050,'任务新增','infra:job:create',3,2,110,'','','',NULL,0,_binary '',_binary '',_binary '','admin','2021-01-05 17:03:48','','2022-04-20 17:03:10',_binary '\0'),(1051,'任务修改','infra:job:update',3,3,110,'','','',NULL,0,_binary '',_binary '',_binary '','admin','2021-01-05 17:03:48','','2022-04-20 17:03:10',_binary '\0'),(1052,'任务删除','infra:job:delete',3,4,110,'','','',NULL,0,_binary '',_binary '',_binary '','admin','2021-01-05 17:03:48','','2022-04-20 17:03:10',_binary '\0'),(1053,'状态修改','infra:job:update',3,5,110,'','','',NULL,0,_binary '',_binary '',_binary '','admin','2021-01-05 17:03:48','','2022-04-20 17:03:10',_binary '\0'),(1054,'任务导出','infra:job:export',3,7,110,'','','',NULL,0,_binary '',_binary '',_binary '','admin','2021-01-05 17:03:48','','2022-04-20 17:03:10',_binary '\0'),(1056,'生成修改','infra:codegen:update',3,2,115,'','','',NULL,0,_binary '',_binary '',_binary '','admin','2021-01-05 17:03:48','1','2026-12-20 12:29:08',_binary ''),(1057,'生成删除','infra:codegen:delete',3,3,115,'','','',NULL,0,_binary '',_binary '',_binary '','admin','2021-01-05 17:03:48','1','2026-12-20 12:29:08',_binary ''),(1058,'导入代码','infra:codegen:create',3,2,115,'','','',NULL,0,_binary '',_binary '',_binary '','admin','2021-01-05 17:03:48','1','2026-12-20 12:29:08',_binary ''),(1059,'预览代码','infra:codegen:preview',3,4,115,'','','',NULL,0,_binary '',_binary '',_binary '','admin','2021-01-05 17:03:48','1','2026-12-20 12:29:08',_binary ''),(1060,'生成代码','infra:codegen:download',3,5,115,'','','',NULL,0,_binary '',_binary '',_binary '','admin','2021-01-05 17:03:48','1','2026-12-20 12:29:08',_binary ''),(1063,'设置角色菜单权限','system:permission:assign-role-menu',3,6,101,'','','',NULL,0,_binary '',_binary '',_binary '','','2021-01-06 17:53:44','','2022-04-20 17:03:10',_binary '\0'),(1064,'设置角色数据权限','system:permission:assign-role-data-scope',3,7,101,'','','',NULL,0,_binary '',_binary '',_binary '','','2021-01-06 17:56:31','','2022-04-20 17:03:10',_binary '\0'),(1065,'设置用户角色','system:permission:assign-user-role',3,8,101,'','','',NULL,0,_binary '',_binary '',_binary '','','2021-01-07 10:23:28','','2022-04-20 17:03:10',_binary '\0'),(1066,'获得 Redis 监控信息','infra:redis:get-monitor-info',3,1,113,'','','',NULL,0,_binary '',_binary '',_binary '','','2021-01-26 01:02:31','','2022-04-20 17:03:10',_binary '\0'),(1067,'获得 Redis Key 列表','infra:redis:get-key-list',3,2,113,'','','',NULL,0,_binary '',_binary '',_binary '','','2021-01-26 01:02:52','','2022-04-20 17:03:10',_binary '\0'),(1070,'代码生成案例','',1,1,2,'demo','ep:aim','infra/testDemo/index',NULL,0,_binary '',_binary '',_binary '','','2021-02-06 12:42:49','1','2026-12-20 12:29:08',_binary ''),(1075,'任务触发','infra:job:trigger',3,8,110,'','','',NULL,0,_binary '',_binary '',_binary '','','2021-02-07 13:03:10','','2022-04-20 17:03:10',_binary '\0'),(1076,'数据库文档','',2,4,2,'db-doc','table','infra/dbDoc/index','InfraDBDoc',0,_binary '',_binary '',_binary '','','2021-02-08 01:41:47','1','2026-12-20 12:57:11',_binary ''),(1077,'监控平台','',2,13,2,'skywalking','eye-open','infra/skywalking/index','InfraSkyWalking',0,_binary '',_binary '',_binary '','','2021-02-08 20:41:31','1','2026-12-20 12:29:08',_binary ''),(1078,'访问日志','',2,1,1083,'api-access-log','log','infra/apiAccessLog/index','InfraApiAccessLog',0,_binary '',_binary '',_binary '','','2021-02-26 01:32:59','1','2023-04-08 10:31:34',_binary '\0'),(1082,'日志导出','infra:api-access-log:export',3,2,1078,'','','',NULL,0,_binary '',_binary '',_binary '','','2021-02-26 01:32:59','1','2022-04-20 17:03:10',_binary '\0'),(1083,'API 日志','',2,8,2,'log','log',NULL,NULL,0,_binary '',_binary '',_binary '','','2021-02-26 02:18:24','1','2022-04-20 17:03:10',_binary '\0'),(1084,'错误日志','infra:api-error-log:query',2,2,1083,'api-error-log','log','infra/apiErrorLog/index','InfraApiErrorLog',0,_binary '',_binary '',_binary '','','2021-02-26 07:53:20','1','2023-04-08 10:32:25',_binary '\0'),(1085,'日志处理','infra:api-error-log:update-status',3,2,1084,'','','',NULL,0,_binary '',_binary '',_binary '','','2021-02-26 07:53:20','1','2022-04-20 17:03:10',_binary '\0'),(1086,'日志导出','infra:api-error-log:export',3,3,1084,'','','',NULL,0,_binary '',_binary '',_binary '','','2021-02-26 07:53:20','1','2022-04-20 17:03:10',_binary '\0'),(1087,'任务查询','infra:job:query',3,1,110,'','','',NULL,0,_binary '',_binary '',_binary '','1','2021-03-10 01:26:19','1','2022-04-20 17:03:10',_binary '\0'),(1088,'日志查询','infra:api-access-log:query',3,1,1078,'','','',NULL,0,_binary '',_binary '',_binary '','1','2021-03-10 01:28:04','1','2022-04-20 17:03:10',_binary '\0'),(1089,'日志查询','infra:api-error-log:query',3,1,1084,'','','',NULL,0,_binary '',_binary '',_binary '','1','2021-03-10 01:29:09','1','2022-04-20 17:03:10',_binary '\0'),(1090,'文件列表','',2,5,1243,'file','upload','infra/file/index','InfraFile',0,_binary '',_binary '',_binary '','','2021-03-12 20:16:20','1','2023-04-08 09:21:31',_binary '\0'),(1091,'文件查询','infra:file:query',3,1,1090,'','','',NULL,0,_binary '',_binary '',_binary '','','2021-03-12 20:16:20','','2022-04-20 17:03:10',_binary '\0'),(1092,'文件删除','infra:file:delete',3,4,1090,'','','',NULL,0,_binary '',_binary '',_binary '','','2021-03-12 20:16:20','','2022-04-20 17:03:10',_binary '\0'),(1093,'短信管理','',1,11,1,'sms','validCode',NULL,NULL,0,_binary '',_binary '',_binary '','1','2021-04-05 01:10:16','1','2024-04-02 22:03:34',_binary '\0'),(1094,'短信渠道','',2,0,1093,'sms-channel','phone','system/sms/channel/index','SystemSmsChannel',0,_binary '',_binary '',_binary '','','2021-04-01 11:07:15','1','2024-04-02 22:03:34',_binary '\0'),(1095,'短信渠道查询','system:sms-channel:query',3,1,1094,'','','',NULL,0,_binary '',_binary '',_binary '','','2021-04-01 11:07:15','','2024-04-02 22:03:34',_binary '\0'),(1096,'短信渠道创建','system:sms-channel:create',3,2,1094,'','','',NULL,0,_binary '',_binary '',_binary '','','2021-04-01 11:07:15','','2024-04-02 22:03:34',_binary '\0'),(1097,'短信渠道更新','system:sms-channel:update',3,3,1094,'','','',NULL,0,_binary '',_binary '',_binary '','','2021-04-01 11:07:15','','2024-04-02 22:03:34',_binary '\0'),(1098,'短信渠道删除','system:sms-channel:delete',3,4,1094,'','','',NULL,0,_binary '',_binary '',_binary '','','2021-04-01 11:07:15','','2024-04-02 22:03:34',_binary '\0'),(1100,'短信模板','',2,1,1093,'sms-template','phone','system/sms/template/index','SystemSmsTemplate',0,_binary '',_binary '',_binary '','','2021-04-01 17:35:17','1','2024-04-02 22:03:34',_binary '\0'),(1101,'短信模板查询','system:sms-template:query',3,1,1100,'','','',NULL,0,_binary '',_binary '',_binary '','','2021-04-01 17:35:17','','2024-04-02 22:03:34',_binary '\0'),(1102,'短信模板创建','system:sms-template:create',3,2,1100,'','','',NULL,0,_binary '',_binary '',_binary '','','2021-04-01 17:35:17','','2024-04-02 22:03:34',_binary '\0'),(1103,'短信模板更新','system:sms-template:update',3,3,1100,'','','',NULL,0,_binary '',_binary '',_binary '','','2021-04-01 17:35:17','','2024-04-02 22:03:34',_binary '\0'),(1104,'短信模板删除','system:sms-template:delete',3,4,1100,'','','',NULL,0,_binary '',_binary '',_binary '','','2021-04-01 17:35:17','','2024-04-02 22:03:34',_binary '\0'),(1105,'短信模板导出','system:sms-template:export',3,5,1100,'','','',NULL,0,_binary '',_binary '',_binary '','','2021-04-01 17:35:17','','2024-04-02 22:03:34',_binary '\0'),(1106,'发送测试短信','system:sms-template:send-sms',3,6,1100,'','','',NULL,0,_binary '',_binary '',_binary '','1','2021-04-11 00:26:40','1','2024-04-02 22:03:34',_binary '\0'),(1107,'短信日志','',2,2,1093,'sms-log','phone','system/sms/log/index','SystemSmsLog',0,_binary '',_binary '',_binary '','','2021-04-11 08:37:05','1','2024-04-02 22:03:34',_binary '\0'),(1108,'短信日志查询','system:sms-log:query',3,1,1107,'','','',NULL,0,_binary '',_binary '',_binary '','','2021-04-11 08:37:05','','2024-04-02 22:03:34',_binary '\0'),(1109,'短信日志导出','system:sms-log:export',3,5,1107,'','','',NULL,0,_binary '',_binary '',_binary '','','2021-04-11 08:37:05','','2024-04-02 22:03:34',_binary '\0'),(1110,'错误码管理','',2,12,1,'error-code','code','system/errorCode/index','SystemErrorCode',0,_binary '',_binary '',_binary '','','2021-04-13 21:46:42','1','2023-04-08 09:01:15',_binary '\0'),(1111,'错误码查询','system:error-code:query',3,1,1110,'','','',NULL,0,_binary '',_binary '',_binary '','','2021-04-13 21:46:42','','2022-04-20 17:03:10',_binary '\0'),(1112,'错误码创建','system:error-code:create',3,2,1110,'','','',NULL,0,_binary '',_binary '',_binary '','','2021-04-13 21:46:42','','2022-04-20 17:03:10',_binary '\0'),(1113,'错误码更新','system:error-code:update',3,3,1110,'','','',NULL,0,_binary '',_binary '',_binary '','','2021-04-13 21:46:42','','2022-04-20 17:03:10',_binary '\0'),(1114,'错误码删除','system:error-code:delete',3,4,1110,'','','',NULL,0,_binary '',_binary '',_binary '','','2021-04-13 21:46:42','','2022-04-20 17:03:10',_binary '\0'),(1115,'错误码导出','system:error-code:export',3,5,1110,'','','',NULL,0,_binary '',_binary '',_binary '','','2021-04-13 21:46:42','','2022-04-20 17:03:10',_binary '\0'),(1117,'支付管理','',1,30,0,'/pay','money',NULL,NULL,0,_binary '',_binary '',_binary '','1','2021-12-25 16:43:41','1','2024-01-13 18:47:30',_binary ''),(1118,'请假查询','',2,0,5,'leave','user','bpm/oa/leave/index','BpmOALeave',0,_binary '',_binary '',_binary '','','2021-09-20 08:51:03','1','2024-01-13 20:44:10',_binary ''),(1119,'请假申请查询','bpm:oa-leave:query',3,1,1118,'','','',NULL,0,_binary '',_binary '',_binary '','','2021-09-20 08:51:03','1','2024-01-13 20:43:28',_binary ''),(1120,'请假申请创建','bpm:oa-leave:create',3,2,1118,'','','',NULL,0,_binary '',_binary '',_binary '','','2021-09-20 08:51:03','1','2024-01-13 20:43:14',_binary ''),(1126,'应用信息','',2,1,1117,'app','table','pay/app/index','PayApp',0,_binary '',_binary '',_binary '','','2021-11-10 01:13:30','1','2024-01-13 18:47:24',_binary ''),(1127,'支付应用信息查询','pay:app:query',3,1,1126,'','','',NULL,0,_binary '',_binary '',_binary '','','2021-11-10 01:13:31','','2024-01-13 18:47:19',_binary ''),(1128,'支付应用信息创建','pay:app:create',3,2,1126,'','','',NULL,0,_binary '',_binary '',_binary '','','2021-11-10 01:13:31','','2024-01-13 18:47:14',_binary ''),(1129,'支付应用信息更新','pay:app:update',3,3,1126,'','','',NULL,0,_binary '',_binary '',_binary '','','2021-11-10 01:13:31','','2024-01-13 18:47:09',_binary ''),(1130,'支付应用信息删除','pay:app:delete',3,4,1126,'','','',NULL,0,_binary '',_binary '',_binary '','','2021-11-10 01:13:31','','2024-01-13 18:39:11',_binary ''),(1132,'秘钥解析','pay:channel:parsing',3,6,1129,'','','',NULL,0,_binary '',_binary '',_binary '','1','2021-11-08 15:15:47','1','2024-01-13 18:47:03',_binary ''),(1133,'支付商户信息查询','pay:merchant:query',3,1,1132,'','','',NULL,0,_binary '',_binary '',_binary '','','2021-11-10 01:13:41','','2024-01-13 18:40:23',_binary ''),(1134,'支付商户信息创建','pay:merchant:create',3,2,1132,'','','',NULL,0,_binary '',_binary '',_binary '','','2021-11-10 01:13:41','','2024-01-13 18:39:26',_binary ''),(1135,'支付商户信息更新','pay:merchant:update',3,3,1132,'','','',NULL,0,_binary '',_binary '',_binary '','','2021-11-10 01:13:41','','2024-01-13 18:39:22',_binary ''),(1136,'支付商户信息删除','pay:merchant:delete',3,4,1132,'','','',NULL,0,_binary '',_binary '',_binary '','','2021-11-10 01:13:41','','2024-01-13 18:39:19',_binary ''),(1137,'支付商户信息导出','pay:merchant:export',3,5,1132,'','','',NULL,0,_binary '',_binary '',_binary '','','2021-11-10 01:13:41','','2024-01-13 18:39:15',_binary ''),(1138,'租户列表','',2,0,1224,'list','peoples','system/tenant/index','SystemTenant',0,_binary '',_binary '',_binary '','','2021-12-14 12:31:43','1','2023-04-08 08:29:08',_binary '\0'),(1139,'租户查询','system:tenant:query',3,1,1138,'','','',NULL,0,_binary '',_binary '',_binary '','','2021-12-14 12:31:44','','2022-04-20 17:03:10',_binary '\0'),(1140,'租户创建','system:tenant:create',3,2,1138,'','','',NULL,0,_binary '',_binary '',_binary '','','2021-12-14 12:31:44','','2022-04-20 17:03:10',_binary '\0'),(1141,'租户更新','system:tenant:update',3,3,1138,'','','',NULL,0,_binary '',_binary '',_binary '','','2021-12-14 12:31:44','','2022-04-20 17:03:10',_binary '\0'),(1142,'租户删除','system:tenant:delete',3,4,1138,'','','',NULL,0,_binary '',_binary '',_binary '','','2021-12-14 12:31:44','','2022-04-20 17:03:10',_binary '\0'),(1143,'租户导出','system:tenant:export',3,5,1138,'','','',NULL,0,_binary '',_binary '',_binary '','','2021-12-14 12:31:44','','2022-04-20 17:03:10',_binary '\0'),(1150,'秘钥解析','',3,6,1129,'','','',NULL,0,_binary '',_binary '',_binary '','1','2021-11-08 15:15:47','1','2024-01-13 18:38:44',_binary ''),(1161,'退款订单','',2,3,1117,'refund','order','pay/refund/index','PayRefund',0,_binary '',_binary '',_binary '','','2021-12-25 08:29:07','1','2024-01-13 18:37:58',_binary ''),(1162,'退款订单查询','pay:refund:query',3,1,1161,'','','',NULL,0,_binary '',_binary '',_binary '','','2021-12-25 08:29:07','','2024-01-13 18:37:53',_binary ''),(1163,'退款订单创建','pay:refund:create',3,2,1161,'','','',NULL,0,_binary '',_binary '',_binary '','','2021-12-25 08:29:07','','2024-01-13 18:37:48',_binary ''),(1164,'退款订单更新','pay:refund:update',3,3,1161,'','','',NULL,0,_binary '',_binary '',_binary '','','2021-12-25 08:29:07','','2024-01-13 18:37:44',_binary ''),(1165,'退款订单删除','pay:refund:delete',3,4,1161,'','','',NULL,0,_binary '',_binary '',_binary '','','2021-12-25 08:29:07','','2024-01-13 18:37:40',_binary ''),(1166,'退款订单导出','pay:refund:export',3,5,1161,'','','',NULL,0,_binary '',_binary '',_binary '','','2021-12-25 08:29:07','','2024-01-13 18:37:35',_binary ''),(1173,'支付订单','',2,2,1117,'order','pay','pay/order/index','PayOrder',0,_binary '',_binary '',_binary '','','2021-12-25 08:49:43','1','2024-01-13 18:38:33',_binary ''),(1174,'支付订单查询','pay:order:query',3,1,1173,'','','',NULL,0,_binary '',_binary '',_binary '','','2021-12-25 08:49:43','','2024-01-13 18:38:29',_binary ''),(1175,'支付订单创建','pay:order:create',3,2,1173,'','','',NULL,0,_binary '',_binary '',_binary '','','2021-12-25 08:49:43','','2024-01-13 18:38:18',_binary ''),(1176,'支付订单更新','pay:order:update',3,3,1173,'','','',NULL,0,_binary '',_binary '',_binary '','','2021-12-25 08:49:43','','2024-01-13 18:38:14',_binary ''),(1177,'支付订单删除','pay:order:delete',3,4,1173,'','','',NULL,0,_binary '',_binary '',_binary '','','2021-12-25 08:49:43','','2024-01-13 18:38:09',_binary ''),(1178,'支付订单导出','pay:order:export',3,5,1173,'','','',NULL,0,_binary '',_binary '',_binary '','','2021-12-25 08:49:43','','2024-01-13 18:38:06',_binary ''),(1185,'工作流程','',1,50,0,'/bpm','tool',NULL,NULL,0,_binary '',_binary '',_binary '','1','2021-12-30 20:26:36','103','2024-01-13 20:48:44',_binary ''),(1186,'流程管理','',1,10,1185,'manager','nested',NULL,NULL,0,_binary '',_binary '',_binary '','1','2021-12-30 20:28:30','1','2024-01-13 20:48:40',_binary ''),(1187,'流程表单','',2,0,1186,'form','form','bpm/form/index','BpmForm',0,_binary '',_binary '',_binary '','','2021-12-30 12:38:22','1','2024-01-13 20:48:37',_binary ''),(1188,'表单查询','bpm:form:query',3,1,1187,'','','',NULL,0,_binary '',_binary '',_binary '','','2021-12-30 12:38:22','1','2024-01-13 20:48:34',_binary ''),(1189,'表单创建','bpm:form:create',3,2,1187,'','','',NULL,0,_binary '',_binary '',_binary '','','2021-12-30 12:38:22','1','2024-01-13 20:48:17',_binary ''),(1190,'表单更新','bpm:form:update',3,3,1187,'','','',NULL,0,_binary '',_binary '',_binary '','','2021-12-30 12:38:22','1','2024-01-13 20:48:14',_binary ''),(1191,'表单删除','bpm:form:delete',3,4,1187,'','','',NULL,0,_binary '',_binary '',_binary '','','2021-12-30 12:38:22','1','2024-01-13 20:48:11',_binary ''),(1192,'表单导出','bpm:form:export',3,5,1187,'','','',NULL,0,_binary '',_binary '',_binary '','','2021-12-30 12:38:22','1','2024-01-13 20:48:09',_binary ''),(1193,'流程模型','',2,5,1186,'model','guide','bpm/model/index','BpmModel',0,_binary '',_binary '',_binary '','1','2021-12-31 23:24:58','1','2024-01-13 20:47:45',_binary ''),(1194,'模型查询','bpm:model:query',3,1,1193,'','','',NULL,0,_binary '',_binary '',_binary '','1','2022-01-03 19:01:10','1','2024-01-13 20:47:42',_binary ''),(1195,'模型创建','bpm:model:create',3,2,1193,'','','',NULL,0,_binary '',_binary '',_binary '','1','2022-01-03 19:01:24','1','2024-01-13 20:47:39',_binary ''),(1196,'模型导入','bpm:model:import',3,3,1193,'','','',NULL,0,_binary '',_binary '',_binary '','1','2022-01-03 19:01:35','1','2024-01-13 20:47:37',_binary ''),(1197,'模型更新','bpm:model:update',3,4,1193,'','','',NULL,0,_binary '',_binary '',_binary '','1','2022-01-03 19:02:28','1','2024-01-13 20:47:34',_binary ''),(1198,'模型删除','bpm:model:delete',3,5,1193,'','','',NULL,0,_binary '',_binary '',_binary '','1','2022-01-03 19:02:43','1','2024-01-13 20:47:31',_binary ''),(1199,'模型发布','bpm:model:deploy',3,6,1193,'','','',NULL,0,_binary '',_binary '',_binary '','1','2022-01-03 19:03:24','1','2024-01-13 20:47:29',_binary ''),(1200,'任务管理','',1,20,1185,'task','cascader',NULL,NULL,0,_binary '',_binary '',_binary '','1','2022-01-07 23:51:48','1','2024-01-13 20:45:11',_binary ''),(1201,'我的流程','',2,0,1200,'my','people','bpm/processInstance/index','BpmProcessInstance',0,_binary '',_binary '',_binary '','','2022-01-07 15:53:44','1','2024-01-13 20:45:08',_binary ''),(1202,'流程实例的查询','bpm:process-instance:query',3,1,1201,'','','',NULL,0,_binary '',_binary '',_binary '','','2022-01-07 15:53:44','1','2024-01-13 20:45:01',_binary ''),(1207,'待办任务','',2,10,1200,'todo','eye-open','bpm/task/todo/index','BpmTodoTask',0,_binary '',_binary '',_binary '','1','2022-01-08 10:33:37','1','2024-01-13 20:44:45',_binary ''),(1208,'已办任务','',2,20,1200,'done','eye','bpm/task/done/index','BpmDoneTask',0,_binary '',_binary '',_binary '','1','2022-01-08 10:34:13','1','2024-01-13 20:44:21',_binary ''),(1209,'用户分组','',2,2,1186,'user-group','people','bpm/group/index','BpmUserGroup',0,_binary '',_binary '',_binary '','','2022-01-14 02:14:20','1','2024-01-13 20:48:04',_binary ''),(1210,'用户组查询','bpm:user-group:query',3,1,1209,'','','',NULL,0,_binary '',_binary '',_binary '','','2022-01-14 02:14:20','','2024-01-13 20:48:01',_binary ''),(1211,'用户组创建','bpm:user-group:create',3,2,1209,'','','',NULL,0,_binary '',_binary '',_binary '','','2022-01-14 02:14:20','','2024-01-13 20:47:58',_binary ''),(1212,'用户组更新','bpm:user-group:update',3,3,1209,'','','',NULL,0,_binary '',_binary '',_binary '','','2022-01-14 02:14:20','','2024-01-13 20:47:55',_binary ''),(1213,'用户组删除','bpm:user-group:delete',3,4,1209,'','','',NULL,0,_binary '',_binary '',_binary '','','2022-01-14 02:14:20','','2024-01-13 20:47:51',_binary ''),(1215,'流程定义查询','bpm:process-definition:query',3,10,1193,'','','',NULL,0,_binary '',_binary '',_binary '','1','2022-01-23 00:21:43','1','2024-01-13 20:47:26',_binary ''),(1216,'流程任务分配规则查询','bpm:task-assign-rule:query',3,20,1193,'','','',NULL,0,_binary '',_binary '',_binary '','1','2022-01-23 00:26:53','1','2024-01-13 20:47:23',_binary ''),(1217,'流程任务分配规则创建','bpm:task-assign-rule:create',3,21,1193,'','','',NULL,0,_binary '',_binary '',_binary '','1','2022-01-23 00:28:15','1','2024-01-13 20:47:20',_binary ''),(1218,'流程任务分配规则更新','bpm:task-assign-rule:update',3,22,1193,'','','',NULL,0,_binary '',_binary '',_binary '','1','2022-01-23 00:28:41','1','2024-01-13 20:45:23',_binary ''),(1219,'流程实例的创建','bpm:process-instance:create',3,2,1201,'','','',NULL,0,_binary '',_binary '',_binary '','1','2022-01-23 00:36:15','1','2024-01-13 20:44:57',_binary ''),(1220,'流程实例的取消','bpm:process-instance:cancel',3,3,1201,'','','',NULL,0,_binary '',_binary '',_binary '','1','2022-01-23 00:36:33','1','2024-01-13 20:44:51',_binary ''),(1221,'流程任务的查询','bpm:task:query',3,1,1207,'','','',NULL,0,_binary '',_binary '',_binary '','1','2022-01-23 00:38:52','1','2024-01-13 20:44:42',_binary ''),(1222,'流程任务的更新','bpm:task:update',3,2,1207,'','','',NULL,0,_binary '',_binary '',_binary '','1','2022-01-23 00:39:24','1','2024-01-13 20:44:29',_binary ''),(1224,'租户管理','',2,0,1,'tenant','peoples',NULL,NULL,0,_binary '',_binary '',_binary '','1','2022-02-20 01:41:13','1','2022-04-20 17:03:10',_binary '\0'),(1225,'租户套餐','',2,0,1224,'package','eye','system/tenantPackage/index','SystemTenantPackage',0,_binary '',_binary '',_binary '','','2022-02-19 17:44:06','1','2023-04-08 08:17:08',_binary '\0'),(1226,'租户套餐查询','system:tenant-package:query',3,1,1225,'','','',NULL,0,_binary '',_binary '',_binary '','','2022-02-19 17:44:06','','2022-04-20 17:03:10',_binary '\0'),(1227,'租户套餐创建','system:tenant-package:create',3,2,1225,'','','',NULL,0,_binary '',_binary '',_binary '','','2022-02-19 17:44:06','','2022-04-20 17:03:10',_binary '\0'),(1228,'租户套餐更新','system:tenant-package:update',3,3,1225,'','','',NULL,0,_binary '',_binary '',_binary '','','2022-02-19 17:44:06','','2022-04-20 17:03:10',_binary '\0'),(1229,'租户套餐删除','system:tenant-package:delete',3,4,1225,'','','',NULL,0,_binary '',_binary '',_binary '','','2022-02-19 17:44:06','','2022-04-20 17:03:10',_binary '\0'),(1237,'文件配置','',2,0,1243,'file-config','config','infra/fileConfig/index','InfraFileConfig',0,_binary '',_binary '',_binary '','','2022-03-15 14:35:28','1','2023-04-08 09:16:05',_binary '\0'),(1238,'文件配置查询','infra:file-config:query',3,1,1237,'','','',NULL,0,_binary '',_binary '',_binary '','','2022-03-15 14:35:28','','2022-04-20 17:03:10',_binary '\0'),(1239,'文件配置创建','infra:file-config:create',3,2,1237,'','','',NULL,0,_binary '',_binary '',_binary '','','2022-03-15 14:35:28','','2022-04-20 17:03:10',_binary '\0'),(1240,'文件配置更新','infra:file-config:update',3,3,1237,'','','',NULL,0,_binary '',_binary '',_binary '','','2022-03-15 14:35:28','','2022-04-20 17:03:10',_binary '\0'),(1241,'文件配置删除','infra:file-config:delete',3,4,1237,'','','',NULL,0,_binary '',_binary '',_binary '','','2022-03-15 14:35:28','','2022-04-20 17:03:10',_binary '\0'),(1242,'文件配置导出','infra:file-config:export',3,5,1237,'','','',NULL,0,_binary '',_binary '',_binary '','','2022-03-15 14:35:28','','2022-04-20 17:03:10',_binary '\0'),(1243,'文件管理','',2,5,2,'file','download',NULL,'',0,_binary '',_binary '',_binary '','1','2022-03-16 23:47:40','1','2023-02-10 13:47:46',_binary '\0'),(1247,'敏感词管理','',2,13,1,'sensitive-word','education','system/sensitiveWord/index','SystemSensitiveWord',0,_binary '',_binary '',_binary '','','2022-04-07 16:55:03','1','2024-01-13 18:21:58',_binary ''),(1248,'敏感词查询','system:sensitive-word:query',3,1,1247,'','','',NULL,0,_binary '',_binary '',_binary '','','2022-04-07 16:55:03','','2024-01-13 18:21:54',_binary ''),(1249,'敏感词创建','system:sensitive-word:create',3,2,1247,'','','',NULL,0,_binary '',_binary '',_binary '','','2022-04-07 16:55:03','','2024-01-13 18:21:50',_binary ''),(1250,'敏感词更新','system:sensitive-word:update',3,3,1247,'','','',NULL,0,_binary '',_binary '',_binary '','','2022-04-07 16:55:03','','2024-01-13 18:21:46',_binary ''),(1251,'敏感词删除','system:sensitive-word:delete',3,4,1247,'','','',NULL,0,_binary '',_binary '',_binary '','','2022-04-07 16:55:03','','2024-01-13 18:21:42',_binary ''),(1252,'敏感词导出','system:sensitive-word:export',3,5,1247,'','','',NULL,0,_binary '',_binary '',_binary '','','2022-04-07 16:55:03','','2024-01-13 18:21:38',_binary ''),(1254,'作者动态','',1,0,0,'https://gitee.com/jinzheyi/yubb-saas-pro','people',NULL,NULL,0,_binary '',_binary '',_binary '','1','2022-04-23 01:03:15','1','2026-12-20 18:00:36',_binary ''),(1255,'数据源配置','',2,1,2,'data-source-config','rate','infra/dataSourceConfig/index','InfraDataSourceConfig',0,_binary '',_binary '',_binary '','','2022-04-27 14:37:32','1','2026-12-20 12:29:08',_binary ''),(1256,'数据源配置查询','infra:data-source-config:query',3,1,1255,'','','',NULL,0,_binary '',_binary '',_binary '','','2022-04-27 14:37:32','','2026-12-20 12:29:08',_binary ''),(1257,'数据源配置创建','infra:data-source-config:create',3,2,1255,'','','',NULL,0,_binary '',_binary '',_binary '','','2022-04-27 14:37:32','','2026-12-20 12:29:08',_binary ''),(1258,'数据源配置更新','infra:data-source-config:update',3,3,1255,'','','',NULL,0,_binary '',_binary '',_binary '','','2022-04-27 14:37:32','','2026-12-20 12:29:08',_binary ''),(1259,'数据源配置删除','infra:data-source-config:delete',3,4,1255,'','','',NULL,0,_binary '',_binary '',_binary '','','2022-04-27 14:37:32','','2026-12-20 12:29:08',_binary ''),(1260,'数据源配置导出','infra:data-source-config:export',3,5,1255,'','','',NULL,0,_binary '',_binary '',_binary '','','2022-04-27 14:37:32','','2026-12-20 12:29:08',_binary ''),(1261,'OAuth 2.0','',1,10,1,'oauth2','people',NULL,NULL,0,_binary '',_binary '',_binary '','1','2022-05-09 23:38:17','1','2022-05-11 23:51:46',_binary '\0'),(1263,'应用管理','',2,0,1261,'oauth2/application','tool','system/oauth2/client/index','SystemOAuth2Client',0,_binary '',_binary '',_binary '','','2022-05-10 16:26:33','1','2023-04-08 08:47:31',_binary '\0'),(1264,'客户端查询','system:oauth2-client:query',3,1,1263,'','','',NULL,0,_binary '',_binary '',_binary '','','2022-05-10 16:26:33','1','2022-05-11 00:31:06',_binary '\0'),(1265,'客户端创建','system:oauth2-client:create',3,2,1263,'','','',NULL,0,_binary '',_binary '',_binary '','','2022-05-10 16:26:33','1','2022-05-11 00:31:23',_binary '\0'),(1266,'客户端更新','system:oauth2-client:update',3,3,1263,'','','',NULL,0,_binary '',_binary '',_binary '','','2022-05-10 16:26:33','1','2022-05-11 00:31:28',_binary '\0'),(1267,'客户端删除','system:oauth2-client:delete',3,4,1263,'','','',NULL,0,_binary '',_binary '',_binary '','','2022-05-10 16:26:33','1','2022-05-11 00:31:33',_binary '\0'),(1281,'报表管理','',1,40,0,'/report','chart',NULL,NULL,0,_binary '',_binary '',_binary '','1','2022-07-10 20:22:15','1','2024-01-13 20:49:15',_binary ''),(1282,'报表设计器','',2,1,1281,'jimu-report','example','report/jmreport/index','GoView',0,_binary '',_binary '',_binary '','1','2022-07-10 20:26:36','1','2024-01-13 20:49:10',_binary ''),(2000,'商品中心','',1,60,2362,'product','fa:product-hunt',NULL,NULL,0,_binary '',_binary '',_binary '','','2022-07-29 15:53:53','1','2024-01-13 20:37:20',_binary ''),(2002,'商品分类','',2,2,2000,'category','ep:cellphone','mall/product/category/index','ProductCategory',0,_binary '',_binary '',_binary '','','2022-07-29 15:53:53','1','2024-01-13 20:27:49',_binary ''),(2003,'分类查询','product:category:query',3,1,2002,'','','',NULL,0,_binary '',_binary '',_binary '','','2022-07-29 15:53:53','','2024-01-13 20:27:40',_binary ''),(2004,'分类创建','product:category:create',3,2,2002,'','','',NULL,0,_binary '',_binary '',_binary '','','2022-07-29 15:53:53','','2024-01-13 20:27:37',_binary ''),(2005,'分类更新','product:category:update',3,3,2002,'','','',NULL,0,_binary '',_binary '',_binary '','','2022-07-29 15:53:53','','2024-01-13 20:27:34',_binary ''),(2006,'分类删除','product:category:delete',3,4,2002,'','','',NULL,0,_binary '',_binary '',_binary '','','2022-07-29 15:53:53','','2024-01-13 20:27:31',_binary ''),(2008,'商品品牌','',2,3,2000,'brand','ep:chicken','mall/product/brand/index','ProductBrand',0,_binary '',_binary '',_binary '','','2022-07-30 13:52:44','1','2024-01-13 20:27:26',_binary ''),(2009,'品牌查询','product:brand:query',3,1,2008,'','','',NULL,0,_binary '',_binary '',_binary '','','2022-07-30 13:52:44','','2024-01-13 20:27:23',_binary ''),(2010,'品牌创建','product:brand:create',3,2,2008,'','','',NULL,0,_binary '',_binary '',_binary '','','2022-07-30 13:52:44','','2024-01-13 20:27:20',_binary ''),(2011,'品牌更新','product:brand:update',3,3,2008,'','','',NULL,0,_binary '',_binary '',_binary '','','2022-07-30 13:52:44','','2024-01-13 20:27:17',_binary ''),(2012,'品牌删除','product:brand:delete',3,4,2008,'','','',NULL,0,_binary '',_binary '',_binary '','','2022-07-30 13:52:44','','2024-01-13 20:27:13',_binary ''),(2014,'商品列表','',2,1,2000,'spu','ep:apple','mall/product/spu/index','ProductSpu',0,_binary '',_binary '',_binary '','','2022-07-30 14:22:58','1','2024-01-13 20:37:17',_binary ''),(2015,'商品查询','product:spu:query',3,1,2014,'','','',NULL,0,_binary '',_binary '',_binary '','','2022-07-30 14:22:58','','2024-01-13 20:37:14',_binary ''),(2016,'商品创建','product:spu:create',3,2,2014,'','','',NULL,0,_binary '',_binary '',_binary '','','2022-07-30 14:22:58','','2024-01-13 20:37:12',_binary ''),(2017,'商品更新','product:spu:update',3,3,2014,'','','',NULL,0,_binary '',_binary '',_binary '','','2022-07-30 14:22:58','','2024-01-13 20:37:09',_binary ''),(2018,'商品删除','product:spu:delete',3,4,2014,'','','',NULL,0,_binary '',_binary '',_binary '','','2022-07-30 14:22:58','','2024-01-13 20:37:05',_binary ''),(2019,'商品属性','',2,4,2000,'property','ep:cold-drink','mall/product/property/index','ProductProperty',0,_binary '',_binary '',_binary '','','2022-08-01 14:55:35','1','2024-01-13 20:27:06',_binary ''),(2020,'规格查询','product:property:query',3,1,2019,'','','',NULL,0,_binary '',_binary '',_binary '','','2022-08-01 14:55:35','','2024-01-13 20:27:02',_binary ''),(2021,'规格创建','product:property:create',3,2,2019,'','','',NULL,0,_binary '',_binary '',_binary '','','2022-08-01 14:55:35','','2024-01-13 20:27:00',_binary ''),(2022,'规格更新','product:property:update',3,3,2019,'','','',NULL,0,_binary '',_binary '',_binary '','','2022-08-01 14:55:35','','2024-01-13 20:26:57',_binary ''),(2023,'规格删除','product:property:delete',3,4,2019,'','','',NULL,0,_binary '',_binary '',_binary '','','2022-08-01 14:55:35','','2024-01-13 20:26:54',_binary ''),(2025,'Banner','',2,100,2387,'banner','fa:bandcamp','mall/promotion/banner/index',NULL,0,_binary '',_binary '',_binary '','','2022-08-01 14:56:14','1','2024-01-13 20:21:34',_binary ''),(2026,'Banner查询','promotion:banner:query',3,1,2025,'','','','',0,_binary '',_binary '',_binary '','','2022-08-01 14:56:14','1','2024-01-13 20:21:30',_binary ''),(2027,'Banner创建','promotion:banner:create',3,2,2025,'','','','',0,_binary '',_binary '',_binary '','','2022-08-01 14:56:14','1','2024-01-13 20:21:26',_binary ''),(2028,'Banner更新','promotion:banner:update',3,3,2025,'','','','',0,_binary '',_binary '',_binary '','','2022-08-01 14:56:14','1','2024-01-13 20:21:23',_binary ''),(2029,'Banner删除','promotion:banner:delete',3,4,2025,'','','','',0,_binary '',_binary '',_binary '','','2022-08-01 14:56:14','1','2024-01-13 20:21:20',_binary ''),(2030,'营销中心','',1,70,2362,'promotion','ep:present',NULL,NULL,0,_binary '',_binary '',_binary '','1','2022-10-31 21:25:09','1','2024-01-13 20:22:23',_binary ''),(2032,'优惠劵列表','',2,1,2365,'template','ep:discount','mall/promotion/coupon/template/index','PromotionCouponTemplate',0,_binary '',_binary '',_binary '','','2022-10-31 22:27:14','1','2024-01-13 20:21:08',_binary ''),(2033,'优惠劵模板查询','promotion:coupon-template:query',3,1,2032,'','','',NULL,0,_binary '',_binary '',_binary '','','2022-10-31 22:27:14','','2024-01-13 20:21:05',_binary ''),(2034,'优惠劵模板创建','promotion:coupon-template:create',3,2,2032,'','','',NULL,0,_binary '',_binary '',_binary '','','2022-10-31 22:27:14','','2024-01-13 20:21:01',_binary ''),(2035,'优惠劵模板更新','promotion:coupon-template:update',3,3,2032,'','','',NULL,0,_binary '',_binary '',_binary '','','2022-10-31 22:27:14','','2024-01-13 20:20:58',_binary ''),(2036,'优惠劵模板删除','promotion:coupon-template:delete',3,4,2032,'','','',NULL,0,_binary '',_binary '',_binary '','','2022-10-31 22:27:14','','2024-01-13 20:20:54',_binary ''),(2038,'领取记录','',2,2,2365,'list','ep:collection-tag','mall/promotion/coupon/index','PromotionCoupon',0,_binary '',_binary '',_binary '','','2022-11-03 23:21:31','1','2024-01-13 20:20:43',_binary ''),(2039,'优惠劵查询','promotion:coupon:query',3,1,2038,'','','',NULL,0,_binary '',_binary '',_binary '','','2022-11-03 23:21:31','','2024-01-13 20:20:38',_binary ''),(2040,'优惠劵删除','promotion:coupon:delete',3,4,2038,'','','',NULL,0,_binary '',_binary '',_binary '','','2022-11-03 23:21:31','','2024-01-13 20:20:30',_binary ''),(2041,'满减送','',2,10,2390,'reward-activity','ep:goblet-square-full','mall/promotion/rewardActivity/index','PromotionRewardActivity',0,_binary '',_binary '',_binary '','','2022-11-04 23:47:49','1','2024-01-13 20:13:49',_binary ''),(2042,'满减送活动查询','promotion:reward-activity:query',3,1,2041,'','','',NULL,0,_binary '',_binary '',_binary '','','2022-11-04 23:47:49','','2024-01-13 20:13:44',_binary ''),(2043,'满减送活动创建','promotion:reward-activity:create',3,2,2041,'','','',NULL,0,_binary '',_binary '',_binary '','','2022-11-04 23:47:49','','2024-01-13 20:13:40',_binary ''),(2044,'满减送活动更新','promotion:reward-activity:update',3,3,2041,'','','',NULL,0,_binary '',_binary '',_binary '','','2022-11-04 23:47:50','','2024-01-13 20:13:21',_binary ''),(2045,'满减送活动删除','promotion:reward-activity:delete',3,4,2041,'','','',NULL,0,_binary '',_binary '',_binary '','','2022-11-04 23:47:50','','2024-01-13 20:13:17',_binary ''),(2046,'满减送活动关闭','promotion:reward-activity:close',3,5,2041,'','','',NULL,0,_binary '',_binary '',_binary '','1','2022-11-05 10:42:53','1','2024-01-13 20:13:14',_binary ''),(2047,'限时折扣','',2,7,2390,'discount-activity','ep:timer','mall/promotion/discountActivity/index','PromotionDiscountActivity',0,_binary '',_binary '',_binary '','','2022-11-05 17:12:15','1','2024-01-13 20:14:12',_binary ''),(2048,'限时折扣活动查询','promotion:discount-activity:query',3,1,2047,'','','',NULL,0,_binary '',_binary '',_binary '','','2022-11-05 17:12:15','','2024-01-13 20:14:07',_binary ''),(2049,'限时折扣活动创建','promotion:discount-activity:create',3,2,2047,'','','',NULL,0,_binary '',_binary '',_binary '','','2022-11-05 17:12:15','','2024-01-13 20:14:03',_binary ''),(2050,'限时折扣活动更新','promotion:discount-activity:update',3,3,2047,'','','',NULL,0,_binary '',_binary '',_binary '','','2022-11-05 17:12:16','','2024-01-13 20:14:00',_binary ''),(2051,'限时折扣活动删除','promotion:discount-activity:delete',3,4,2047,'','','',NULL,0,_binary '',_binary '',_binary '','','2022-11-05 17:12:16','','2024-01-13 20:13:56',_binary ''),(2052,'限时折扣活动关闭','promotion:discount-activity:close',3,5,2047,'','','',NULL,0,_binary '',_binary '',_binary '','','2022-11-05 17:12:16','','2024-01-13 20:13:52',_binary ''),(2059,'秒杀商品','',2,2,2209,'activity','ep:basketball','mall/promotion/seckill/activity/index','PromotionSeckillActivity',0,_binary '',_binary '',_binary '','','2022-11-06 22:24:49','1','2024-01-13 20:19:31',_binary ''),(2060,'秒杀活动查询','promotion:seckill-activity:query',3,1,2059,'','','',NULL,0,_binary '',_binary '',_binary '','','2022-11-06 22:24:49','','2024-01-13 20:19:22',_binary ''),(2061,'秒杀活动创建','promotion:seckill-activity:create',3,2,2059,'','','',NULL,0,_binary '',_binary '',_binary '','','2022-11-06 22:24:49','','2024-01-13 20:19:19',_binary ''),(2062,'秒杀活动更新','promotion:seckill-activity:update',3,3,2059,'','','',NULL,0,_binary '',_binary '',_binary '','','2022-11-06 22:24:49','','2024-01-13 20:19:16',_binary ''),(2063,'秒杀活动删除','promotion:seckill-activity:delete',3,4,2059,'','','',NULL,0,_binary '',_binary '',_binary '','','2022-11-06 22:24:49','','2024-01-13 20:19:13',_binary ''),(2066,'秒杀时段','',2,1,2209,'config','ep:baseball','mall/promotion/seckill/config/index','PromotionSeckillConfig',0,_binary '',_binary '',_binary '','','2022-11-15 19:46:50','1','2024-01-13 20:19:58',_binary ''),(2067,'秒杀时段查询','promotion:seckill-config:query',3,1,2066,'','','','',0,_binary '',_binary '',_binary '','','2022-11-15 19:46:51','1','2024-01-13 20:19:54',_binary ''),(2068,'秒杀时段创建','promotion:seckill-config:create',3,2,2066,'','','','',0,_binary '',_binary '',_binary '','','2022-11-15 19:46:51','1','2024-01-13 20:19:51',_binary ''),(2069,'秒杀时段更新','promotion:seckill-config:update',3,3,2066,'','','','',0,_binary '',_binary '',_binary '','','2022-11-15 19:46:51','1','2024-01-13 20:19:37',_binary ''),(2070,'秒杀时段删除','promotion:seckill-config:delete',3,4,2066,'','','','',0,_binary '',_binary '',_binary '','','2022-11-15 19:46:51','1','2024-01-13 20:19:34',_binary ''),(2072,'订单中心','',1,65,2362,'trade','ep:eleme',NULL,NULL,0,_binary '',_binary '',_binary '','1','2022-11-19 18:57:19','1','2024-01-13 20:26:23',_binary ''),(2073,'售后退款','',2,2,2072,'after-sale','ep:refrigerator','mall/trade/afterSale/index','TradeAfterSale',0,_binary '',_binary '',_binary '','','2022-11-19 20:15:32','1','2024-01-13 20:25:52',_binary ''),(2074,'售后查询','trade:after-sale:query',3,1,2073,'','','',NULL,0,_binary '',_binary '',_binary '','','2022-11-19 20:15:33','1','2024-01-13 20:25:49',_binary ''),(2075,'秒杀活动关闭','promotion:seckill-activity:close',3,5,2059,'','','','',0,_binary '',_binary '',_binary '','1','2022-11-28 20:20:15','1','2024-01-13 20:19:01',_binary ''),(2076,'订单列表','',2,1,2072,'order','ep:list','mall/trade/order/index','TradeOrder',0,_binary '',_binary '',_binary '','1','2022-12-10 21:05:44','1','2024-01-13 20:26:05',_binary ''),(2083,'地区管理','',2,14,1,'area','row','system/area/index','SystemArea',0,_binary '',_binary '',_binary '','1','2022-12-23 17:35:05','1','2024-01-13 18:22:06',_binary ''),(2084,'公众号管理','',1,100,0,'/mp','wechat',NULL,NULL,0,_binary '',_binary '',_binary '','1','2023-01-01 20:11:04','1','2024-01-13 20:12:25',_binary ''),(2085,'账号管理','',2,1,2084,'account','phone','mp/account/index','MpAccount',0,_binary '',_binary '',_binary '','1','2023-01-01 20:13:31','1','2024-01-13 20:12:21',_binary ''),(2086,'新增账号','mp:account:create',3,1,2085,'','','',NULL,0,_binary '',_binary '',_binary '','1','2023-01-01 20:21:40','1','2024-01-13 20:12:14',_binary ''),(2087,'修改账号','mp:account:update',3,2,2085,'','','',NULL,0,_binary '',_binary '',_binary '','1','2023-01-07 17:32:46','1','2024-01-13 20:12:11',_binary ''),(2088,'查询账号','mp:account:query',3,0,2085,'','','',NULL,0,_binary '',_binary '',_binary '','1','2023-01-07 17:33:07','1','2024-01-13 20:12:17',_binary ''),(2089,'删除账号','mp:account:delete',3,3,2085,'','','',NULL,0,_binary '',_binary '',_binary '','1','2023-01-07 17:33:21','1','2024-01-13 20:12:07',_binary ''),(2090,'生成二维码','mp:account:qr-code',3,4,2085,'','','',NULL,0,_binary '',_binary '',_binary '','1','2023-01-07 17:33:58','1','2024-01-13 20:12:04',_binary ''),(2091,'清空 API 配额','mp:account:clear-quota',3,5,2085,'','','',NULL,0,_binary '',_binary '',_binary '','1','2023-01-07 18:20:32','1','2024-01-13 20:12:00',_binary ''),(2092,'数据统计','mp:statistics:query',2,2,2084,'statistics','chart','mp/statistics/index','MpStatistics',0,_binary '',_binary '',_binary '','1','2023-01-07 20:17:36','1','2024-01-13 20:11:48',_binary ''),(2093,'标签管理','',2,3,2084,'tag','rate','mp/tag/index','MpTag',0,_binary '',_binary '',_binary '','1','2023-01-08 11:37:32','1','2024-01-13 20:11:45',_binary ''),(2094,'查询标签','mp:tag:query',3,0,2093,'','','',NULL,0,_binary '',_binary '',_binary '','1','2023-01-08 11:59:03','1','2024-01-13 20:11:42',_binary ''),(2095,'新增标签','mp:tag:create',3,1,2093,'','','',NULL,0,_binary '',_binary '',_binary '','1','2023-01-08 11:59:23','1','2024-01-13 20:11:38',_binary ''),(2096,'修改标签','mp:tag:update',3,2,2093,'','','',NULL,0,_binary '',_binary '',_binary '','1','2023-01-08 11:59:41','1','2024-01-13 20:11:34',_binary ''),(2097,'删除标签','mp:tag:delete',3,3,2093,'','','',NULL,0,_binary '',_binary '',_binary '','1','2023-01-08 12:00:04','1','2024-01-13 20:11:29',_binary ''),(2098,'同步标签','mp:tag:sync',3,4,2093,'','','',NULL,0,_binary '',_binary '',_binary '','1','2023-01-08 12:00:29','1','2024-01-13 20:11:26',_binary ''),(2099,'粉丝管理','',2,4,2084,'user','people','mp/user/index','MpUser',0,_binary '',_binary '',_binary '','1','2023-01-08 16:51:20','1','2024-01-13 20:11:19',_binary ''),(2100,'查询粉丝','mp:user:query',3,0,2099,'','','',NULL,0,_binary '',_binary '',_binary '','1','2023-01-08 17:16:59','1','2024-01-13 20:11:15',_binary ''),(2101,'修改粉丝','mp:user:update',3,1,2099,'','','',NULL,0,_binary '',_binary '',_binary '','1','2023-01-08 17:17:11','1','2024-01-13 20:11:12',_binary ''),(2102,'同步粉丝','mp:user:sync',3,2,2099,'','','',NULL,0,_binary '',_binary '',_binary '','1','2023-01-08 17:17:40','1','2024-01-13 18:59:09',_binary ''),(2103,'消息管理','',2,5,2084,'message','email','mp/message/index','MpMessage',0,_binary '',_binary '',_binary '','1','2023-01-08 18:44:19','1','2024-01-13 18:59:04',_binary ''),(2104,'图文发表记录','',2,10,2084,'free-publish','education','mp/freePublish/index','MpFreePublish',0,_binary '',_binary '',_binary '','1','2023-01-13 00:30:50','1','2024-01-13 18:57:27',_binary ''),(2105,'查询发布列表','mp:free-publish:query',3,1,2104,'','','',NULL,0,_binary '',_binary '',_binary '','1','2023-01-13 07:19:17','1','2024-01-13 18:57:24',_binary ''),(2106,'发布草稿','mp:free-publish:submit',3,2,2104,'','','',NULL,0,_binary '',_binary '',_binary '','1','2023-01-13 07:19:46','1','2024-01-13 18:57:21',_binary ''),(2107,'删除发布记录','mp:free-publish:delete',3,3,2104,'','','',NULL,0,_binary '',_binary '',_binary '','1','2023-01-13 07:20:01','1','2024-01-13 18:57:18',_binary ''),(2108,'图文草稿箱','',2,9,2084,'draft','edit','mp/draft/index','MpDraft',0,_binary '',_binary '',_binary '','1','2023-01-13 07:40:21','1','2024-01-13 18:57:48',_binary ''),(2109,'新建草稿','mp:draft:create',3,1,2108,'','','',NULL,0,_binary '',_binary '',_binary '','1','2023-01-13 23:15:30','1','2024-01-13 18:57:41',_binary ''),(2110,'修改草稿','mp:draft:update',3,2,2108,'','','',NULL,0,_binary '',_binary '',_binary '','1','2023-01-14 10:08:47','1','2024-01-13 18:57:38',_binary ''),(2111,'查询草稿','mp:draft:query',3,0,2108,'','','',NULL,0,_binary '',_binary '',_binary '','1','2023-01-14 10:09:01','1','2024-01-13 18:57:44',_binary ''),(2112,'删除草稿','mp:draft:delete',3,3,2108,'','','',NULL,0,_binary '',_binary '',_binary '','1','2023-01-14 10:09:19','1','2024-01-13 18:57:34',_binary ''),(2113,'素材管理','',2,8,2084,'material','skill','mp/material/index','MpMaterial',0,_binary '',_binary '',_binary '','1','2023-01-14 14:12:07','1','2024-01-13 18:58:10',_binary ''),(2114,'上传临时素材','mp:material:upload-temporary',3,1,2113,'','','',NULL,0,_binary '',_binary '',_binary '','1','2023-01-14 15:33:55','1','2024-01-13 18:58:06',_binary ''),(2115,'上传永久素材','mp:material:upload-permanent',3,2,2113,'','','',NULL,0,_binary '',_binary '',_binary '','1','2023-01-14 15:34:14','1','2024-01-13 18:58:03',_binary ''),(2116,'删除素材','mp:material:delete',3,3,2113,'','','',NULL,0,_binary '',_binary '',_binary '','1','2023-01-14 15:35:37','1','2024-01-13 18:58:00',_binary ''),(2117,'上传图文图片','mp:material:upload-news-image',3,4,2113,'','','',NULL,0,_binary '',_binary '',_binary '','1','2023-01-14 15:36:31','1','2024-01-13 18:57:57',_binary ''),(2118,'查询素材','mp:material:query',3,5,2113,'','','',NULL,0,_binary '',_binary '',_binary '','1','2023-01-14 15:39:22','1','2024-01-13 18:57:54',_binary ''),(2119,'菜单管理','',2,6,2084,'menu','button','mp/menu/index','MpMenu',0,_binary '',_binary '',_binary '','1','2023-01-14 17:43:54','1','2024-01-13 18:58:50',_binary ''),(2120,'自动回复','',2,7,2084,'auto-reply','eye','mp/autoReply/index','MpAutoReply',0,_binary '',_binary '',_binary '','1','2023-01-15 22:13:09','1','2024-01-13 18:58:27',_binary ''),(2121,'查询回复','mp:auto-reply:query',3,0,2120,'','','',NULL,0,_binary '',_binary '',_binary '','1','2023-01-16 22:28:41','1','2024-01-13 18:58:24',_binary ''),(2122,'新增回复','mp:auto-reply:create',3,1,2120,'','','',NULL,0,_binary '',_binary '',_binary '','1','2023-01-16 22:28:54','1','2024-01-13 18:58:21',_binary ''),(2123,'修改回复','mp:auto-reply:update',3,2,2120,'','','',NULL,0,_binary '',_binary '',_binary '','1','2023-01-16 22:29:05','1','2024-01-13 18:58:18',_binary ''),(2124,'删除回复','mp:auto-reply:delete',3,3,2120,'','','',NULL,0,_binary '',_binary '',_binary '','1','2023-01-16 22:29:34','1','2024-01-13 18:58:15',_binary ''),(2125,'查询菜单','mp:menu:query',3,0,2119,'','','',NULL,0,_binary '',_binary '',_binary '','1','2023-01-17 23:05:41','1','2024-01-13 18:58:41',_binary ''),(2126,'保存菜单','mp:menu:save',3,1,2119,'','','',NULL,0,_binary '',_binary '',_binary '','1','2023-01-17 23:06:01','1','2024-01-13 18:58:38',_binary ''),(2127,'删除菜单','mp:menu:delete',3,2,2119,'','','',NULL,0,_binary '',_binary '',_binary '','1','2023-01-17 23:06:16','1','2024-01-13 18:58:34',_binary ''),(2128,'查询消息','mp:message:query',3,0,2103,'','','',NULL,0,_binary '',_binary '',_binary '','1','2023-01-17 23:07:14','1','2024-01-13 18:59:00',_binary ''),(2129,'发送消息','mp:message:send',3,1,2103,'','','',NULL,0,_binary '',_binary '',_binary '','1','2023-01-17 23:07:26','1','2024-01-13 18:58:57',_binary ''),(2130,'邮箱管理','',2,11,1,'mail','email',NULL,NULL,0,_binary '',_binary '',_binary '','1','2023-01-25 17:27:44','1','2024-04-02 22:01:49',_binary '\0'),(2131,'邮箱账号','',2,0,2130,'mail-account','user','system/mail/account/index','SystemMailAccount',0,_binary '',_binary '',_binary '','','2023-01-25 09:33:48','1','2024-04-02 22:01:49',_binary '\0'),(2132,'账号查询','system:mail-account:query',3,1,2131,'','','',NULL,0,_binary '',_binary '',_binary '','','2023-01-25 09:33:48','','2024-04-02 22:01:49',_binary '\0'),(2133,'账号创建','system:mail-account:create',3,2,2131,'','','',NULL,0,_binary '',_binary '',_binary '','','2023-01-25 09:33:48','','2024-04-02 22:01:49',_binary '\0'),(2134,'账号更新','system:mail-account:update',3,3,2131,'','','',NULL,0,_binary '',_binary '',_binary '','','2023-01-25 09:33:48','','2024-04-02 22:01:49',_binary '\0'),(2135,'账号删除','system:mail-account:delete',3,4,2131,'','','',NULL,0,_binary '',_binary '',_binary '','','2023-01-25 09:33:48','','2024-04-02 22:01:49',_binary '\0'),(2136,'邮件模版','',2,0,2130,'mail-template','education','system/mail/template/index','SystemMailTemplate',0,_binary '',_binary '',_binary '','','2023-01-25 12:05:31','1','2024-04-02 22:01:49',_binary '\0'),(2137,'模版查询','system:mail-template:query',3,1,2136,'','','',NULL,0,_binary '',_binary '',_binary '','','2023-01-25 12:05:31','','2024-04-02 22:01:49',_binary '\0'),(2138,'模版创建','system:mail-template:create',3,2,2136,'','','',NULL,0,_binary '',_binary '',_binary '','','2023-01-25 12:05:31','','2024-04-02 22:01:49',_binary '\0'),(2139,'模版更新','system:mail-template:update',3,3,2136,'','','',NULL,0,_binary '',_binary '',_binary '','','2023-01-25 12:05:31','','2024-04-02 22:01:49',_binary '\0'),(2140,'模版删除','system:mail-template:delete',3,4,2136,'','','',NULL,0,_binary '',_binary '',_binary '','','2023-01-25 12:05:31','','2024-04-02 22:01:49',_binary '\0'),(2141,'邮件记录','',2,0,2130,'mail-log','log','system/mail/log/index','SystemMailLog',0,_binary '',_binary '',_binary '','','2023-01-26 02:16:50','1','2024-04-02 22:01:49',_binary '\0'),(2142,'日志查询','system:mail-log:query',3,1,2141,'','','',NULL,0,_binary '',_binary '',_binary '','','2023-01-26 02:16:50','','2024-04-02 22:01:49',_binary '\0'),(2143,'发送测试邮件','system:mail-template:send-mail',3,5,2136,'','','',NULL,0,_binary '',_binary '',_binary '','1','2023-01-26 23:29:15','1','2024-04-02 22:01:49',_binary '\0'),(2144,'站内信管理','',1,11,1,'notify','message',NULL,NULL,0,_binary '',_binary '',_binary '','1','2023-01-28 10:25:18','1','2024-01-13 18:21:18',_binary ''),(2145,'模板管理','',2,0,2144,'notify-template','education','system/notify/template/index','SystemNotifyTemplate',0,_binary '',_binary '',_binary '','','2023-01-28 02:26:42','1','2024-01-13 18:19:22',_binary ''),(2146,'站内信模板查询','system:notify-template:query',3,1,2145,'','','',NULL,0,_binary '',_binary '',_binary '','','2023-01-28 02:26:42','','2024-01-13 18:19:13',_binary ''),(2147,'站内信模板创建','system:notify-template:create',3,2,2145,'','','',NULL,0,_binary '',_binary '',_binary '','','2023-01-28 02:26:42','','2024-01-13 18:19:09',_binary ''),(2148,'站内信模板更新','system:notify-template:update',3,3,2145,'','','',NULL,0,_binary '',_binary '',_binary '','','2023-01-28 02:26:42','','2024-01-13 18:19:05',_binary ''),(2149,'站内信模板删除','system:notify-template:delete',3,4,2145,'','','',NULL,0,_binary '',_binary '',_binary '','','2023-01-28 02:26:42','','2024-01-13 18:19:01',_binary ''),(2150,'发送测试站内信','system:notify-template:send-notify',3,5,2145,'','','',NULL,0,_binary '',_binary '',_binary '','1','2023-01-28 10:54:43','1','2024-01-13 18:18:57',_binary ''),(2151,'消息记录','',2,0,2144,'notify-message','edit','system/notify/message/index','SystemNotifyMessage',0,_binary '',_binary '',_binary '','','2023-01-28 04:28:22','1','2024-01-13 18:19:18',_binary ''),(2152,'站内信消息查询','system:notify-message:query',3,1,2151,'','','',NULL,0,_binary '',_binary '',_binary '','','2023-01-28 04:28:22','','2024-01-13 18:18:31',_binary ''),(2153,'大屏设计器','',2,2,1281,'go-view','dashboard','report/goview/index','JimuReport',0,_binary '',_binary '',_binary '','1','2023-02-07 00:03:19','1','2024-01-13 20:49:07',_binary ''),(2154,'创建项目','report:go-view-project:create',3,1,2153,'','','',NULL,0,_binary '',_binary '',_binary '','1','2023-02-07 19:25:14','1','2024-01-13 20:49:01',_binary ''),(2155,'更新项目','report:go-view-project:delete',3,2,2153,'','','',NULL,0,_binary '',_binary '',_binary '','1','2023-02-07 19:25:34','1','2024-01-13 20:48:58',_binary ''),(2156,'查询项目','report:go-view-project:query',3,0,2153,'','','',NULL,0,_binary '',_binary '',_binary '','1','2023-02-07 19:25:53','1','2024-01-13 20:49:04',_binary ''),(2157,'使用 SQL 查询数据','report:go-view-data:get-by-sql',3,3,2153,'','','',NULL,0,_binary '',_binary '',_binary '','1','2023-02-07 19:26:15','1','2024-01-13 20:48:54',_binary ''),(2158,'使用 HTTP 查询数据','report:go-view-data:get-by-http',3,4,2153,'','','',NULL,0,_binary '',_binary '',_binary '','1','2023-02-07 19:26:35','1','2024-01-13 20:48:51',_binary ''),(2159,'开发文档','',1,1,0,'http://www.shengyukj.top','education',NULL,NULL,0,_binary '',_binary '',_binary '','1','2023-02-10 22:46:28','1','2026-12-20 18:00:36',_binary ''),(2160,'Cloud 开发文档','',1,2,0,'https://cloud.iocoder.cn','documentation',NULL,NULL,0,_binary '',_binary '',_binary '','1','2023-02-10 22:47:07','1','2024-08-20 23:29:44',_binary ''),(2161,'接入示例','',2,99,1117,'demo-order','drag','pay/demo/index',NULL,0,_binary '',_binary '',_binary '','','2023-02-11 14:21:42','1','2024-01-13 18:36:31',_binary ''),(2162,'商品导出','product:spu:export',3,5,2014,'','','',NULL,0,_binary '',_binary '',_binary '','','2022-07-30 14:22:58','','2024-01-13 20:37:02',_binary ''),(2164,'配送管理','',1,3,2072,'delivery','ep:shopping-cart','','',0,_binary '',_binary '',_binary '','1','2023-05-18 09:18:02','1','2024-01-13 20:25:42',_binary ''),(2165,'快递发货','',1,0,2164,'express','ep:bicycle','','',0,_binary '',_binary '',_binary '','1','2023-05-18 09:22:06','1','2024-01-13 20:25:37',_binary ''),(2166,'门店自提','',1,1,2164,'pick-up-store','ep:add-location','','',0,_binary '',_binary '',_binary '','1','2023-05-18 09:23:14','1','2024-01-13 20:24:41',_binary ''),(2167,'快递公司','',2,0,2165,'express','ep:compass','mall/trade/delivery/express/index','Express',0,_binary '',_binary '',_binary '','1','2023-05-18 09:27:21','1','2024-01-13 20:25:34',_binary ''),(2168,'快递公司查询','trade:delivery:express:query',3,1,2167,'','','',NULL,0,_binary '',_binary '',_binary '','','2023-05-18 09:37:53','','2024-01-13 20:25:29',_binary ''),(2169,'快递公司创建','trade:delivery:express:create',3,2,2167,'','','',NULL,0,_binary '',_binary '',_binary '','','2023-05-18 09:37:53','','2024-01-13 20:25:25',_binary ''),(2170,'快递公司更新','trade:delivery:express:update',3,3,2167,'','','',NULL,0,_binary '',_binary '',_binary '','','2023-05-18 09:37:53','','2024-01-13 20:25:22',_binary ''),(2171,'快递公司删除','trade:delivery:express:delete',3,4,2167,'','','',NULL,0,_binary '',_binary '',_binary '','','2023-05-18 09:37:53','','2024-01-13 20:25:18',_binary ''),(2172,'快递公司导出','trade:delivery:express:export',3,5,2167,'','','',NULL,0,_binary '',_binary '',_binary '','','2023-05-18 09:37:53','','2024-01-13 20:25:14',_binary ''),(2173,'运费模版','trade:delivery:express-template:query',2,1,2165,'express-template','ep:coordinate','mall/trade/delivery/expressTemplate/index','ExpressTemplate',0,_binary '',_binary '',_binary '','1','2023-05-20 06:48:10','1','2024-01-13 20:25:08',_binary ''),(2174,'快递运费模板查询','trade:delivery:express-template:query',3,1,2173,'','','',NULL,0,_binary '',_binary '',_binary '','','2023-05-20 06:49:53','','2024-01-13 20:25:05',_binary ''),(2175,'快递运费模板创建','trade:delivery:express-template:create',3,2,2173,'','','',NULL,0,_binary '',_binary '',_binary '','','2023-05-20 06:49:53','','2024-01-13 20:25:02',_binary ''),(2176,'快递运费模板更新','trade:delivery:express-template:update',3,3,2173,'','','',NULL,0,_binary '',_binary '',_binary '','','2023-05-20 06:49:53','','2024-01-13 20:24:59',_binary ''),(2177,'快递运费模板删除','trade:delivery:express-template:delete',3,4,2173,'','','',NULL,0,_binary '',_binary '',_binary '','','2023-05-20 06:49:53','','2024-01-13 20:24:56',_binary ''),(2178,'快递运费模板导出','trade:delivery:express-template:export',3,5,2173,'','','',NULL,0,_binary '',_binary '',_binary '','','2023-05-20 06:49:53','','2024-01-13 20:24:53',_binary ''),(2179,'门店管理','',2,1,2166,'pick-up-store','ep:basketball','mall/trade/delivery/pickUpStore/index','PickUpStore',0,_binary '',_binary '',_binary '','1','2023-05-25 10:50:00','1','2024-01-13 20:24:37',_binary ''),(2180,'自提门店查询','trade:delivery:pick-up-store:query',3,1,2179,'','','',NULL,0,_binary '',_binary '',_binary '','','2023-05-25 10:53:29','','2024-01-13 20:24:33',_binary ''),(2181,'自提门店创建','trade:delivery:pick-up-store:create',3,2,2179,'','','',NULL,0,_binary '',_binary '',_binary '','','2023-05-25 10:53:29','','2024-01-13 20:24:30',_binary ''),(2182,'自提门店更新','trade:delivery:pick-up-store:update',3,3,2179,'','','',NULL,0,_binary '',_binary '',_binary '','','2023-05-25 10:53:29','','2024-01-13 20:24:27',_binary ''),(2183,'自提门店删除','trade:delivery:pick-up-store:delete',3,4,2179,'','','',NULL,0,_binary '',_binary '',_binary '','','2023-05-25 10:53:29','','2024-01-13 20:23:58',_binary ''),(2184,'自提门店导出','trade:delivery:pick-up-store:export',3,5,2179,'','','',NULL,0,_binary '',_binary '',_binary '','','2023-05-25 10:53:29','','2024-01-13 20:23:55',_binary ''),(2209,'秒杀活动','',2,3,2030,'seckill','ep:place','','',0,_binary '',_binary '',_binary '','1','2023-06-24 17:39:13','1','2024-01-13 20:20:01',_binary ''),(2262,'会员中心','',1,55,0,'/member','ep:bicycle',NULL,NULL,0,_binary '',_binary '',_binary '','1','2023-06-10 00:42:03','1','2024-01-13 20:43:02',_binary ''),(2275,'会员配置','',2,0,2262,'config','fa:archive','member/config/index','MemberConfig',0,_binary '',_binary '',_binary '','','2023-06-10 02:07:44','1','2024-01-13 20:41:09',_binary ''),(2276,'积分设置查询','point:config:query',3,1,2275,'','','',NULL,0,_binary '',_binary '',_binary '','','2023-06-10 02:07:44','','2024-01-13 20:41:05',_binary ''),(2277,'积分设置创建','point:config:save',3,2,2275,'','','','',0,_binary '',_binary '',_binary '','','2023-06-10 02:07:44','1','2024-01-13 20:41:02',_binary ''),(2281,'签到配置','',2,2,2300,'config','ep:calendar','member/signin/config/index','SignInConfig',0,_binary '',_binary '',_binary '','','2023-06-10 03:26:12','1','2024-01-13 20:38:12',_binary ''),(2282,'积分签到规则查询','point:sign-in-config:query',3,1,2281,'','','',NULL,0,_binary '',_binary '',_binary '','','2023-06-10 03:26:12','','2024-01-13 20:38:09',_binary ''),(2283,'积分签到规则创建','point:sign-in-config:create',3,2,2281,'','','',NULL,0,_binary '',_binary '',_binary '','','2023-06-10 03:26:12','','2024-01-13 20:38:06',_binary ''),(2284,'积分签到规则更新','point:sign-in-config:update',3,3,2281,'','','',NULL,0,_binary '',_binary '',_binary '','','2023-06-10 03:26:12','','2024-01-13 20:38:02',_binary ''),(2285,'积分签到规则删除','point:sign-in-config:delete',3,4,2281,'','','',NULL,0,_binary '',_binary '',_binary '','','2023-06-10 03:26:12','','2024-01-13 20:37:59',_binary ''),(2287,'会员积分','',2,10,2262,'record','fa:asterisk','member/point/record/index','PointRecord',0,_binary '',_binary '',_binary '','','2023-06-10 04:18:50','1','2024-01-13 20:38:28',_binary ''),(2288,'用户积分记录查询','point:record:query',3,1,2287,'','','',NULL,0,_binary '',_binary '',_binary '','','2023-06-10 04:18:50','','2024-01-13 20:38:25',_binary ''),(2293,'签到记录','',2,3,2300,'record','ep:chicken','member/signin/record/index','SignInRecord',0,_binary '',_binary '',_binary '','','2023-06-10 04:48:22','1','2024-01-13 20:37:56',_binary ''),(2294,'用户签到积分查询','point:sign-in-record:query',3,1,2293,'','','',NULL,0,_binary '',_binary '',_binary '','','2023-06-10 04:48:22','','2024-01-13 20:37:52',_binary ''),(2297,'用户签到积分删除','point:sign-in-record:delete',3,4,2293,'','','',NULL,0,_binary '',_binary '',_binary '','','2023-06-10 04:48:22','','2024-01-13 20:37:41',_binary ''),(2300,'会员签到','',1,11,2262,'signin','ep:alarm-clock','','',0,_binary '',_binary '',_binary '','1','2023-06-27 22:49:53','1','2024-01-13 20:38:15',_binary ''),(2301,'回调通知','',2,4,1117,'notify','example','pay/notify/index','PayNotify',0,_binary '',_binary '',_binary '','','2023-07-20 04:41:32','1','2024-01-13 18:37:24',_binary ''),(2302,'支付通知查询','pay:notify:query',3,1,2301,'','','',NULL,0,_binary '',_binary '',_binary '','','2023-07-20 04:41:32','','2024-01-13 18:36:59',_binary ''),(2303,'拼团活动','',2,3,2030,'combination','fa:group','','',0,_binary '',_binary '',_binary '','1','2023-08-12 17:19:54','1','2024-01-13 20:18:50',_binary ''),(2304,'拼团商品','',2,1,2303,'acitivity','ep:apple','mall/promotion/combination/activity/index','PromotionCombinationActivity',0,_binary '',_binary '',_binary '','1','2023-08-12 17:22:03','1','2024-01-13 20:18:47',_binary ''),(2305,'拼团活动查询','promotion:combination-activity:query',3,1,2304,'','','','',0,_binary '',_binary '',_binary '','1','2023-08-12 17:54:32','1','2024-01-13 20:18:43',_binary ''),(2306,'拼团活动创建','promotion:combination-activity:create',3,2,2304,'','','','',0,_binary '',_binary '',_binary '','1','2023-08-12 17:54:49','1','2024-01-13 20:18:40',_binary ''),(2307,'拼团活动更新','promotion:combination-activity:update',3,3,2304,'','','','',0,_binary '',_binary '',_binary '','1','2023-08-12 17:55:04','1','2024-01-13 20:18:36',_binary ''),(2308,'拼团活动删除','promotion:combination-activity:delete',3,4,2304,'','','','',0,_binary '',_binary '',_binary '','1','2023-08-12 17:55:23','1','2024-01-13 20:18:12',_binary ''),(2309,'拼团活动关闭','promotion:combination-activity:close',3,5,2304,'','','','',0,_binary '',_binary '',_binary '','1','2023-08-12 17:55:37','1','2024-01-13 20:18:09',_binary ''),(2310,'砍价活动','',2,4,2030,'bargain','ep:box','','',0,_binary '',_binary '',_binary '','1','2023-08-13 00:27:25','1','2024-01-13 20:17:57',_binary ''),(2311,'砍价商品','',2,1,2310,'activity','ep:burger','mall/promotion/bargain/activity/index','PromotionBargainActivity',0,_binary '',_binary '',_binary '','1','2023-08-13 00:28:49','1','2024-01-13 20:17:52',_binary ''),(2312,'砍价活动查询','promotion:bargain-activity:query',3,1,2311,'','','','',0,_binary '',_binary '',_binary '','1','2023-08-13 00:32:30','1','2024-01-13 20:17:48',_binary ''),(2313,'砍价活动创建','promotion:bargain-activity:create',3,2,2311,'','','','',0,_binary '',_binary '',_binary '','1','2023-08-13 00:32:44','1','2024-01-13 20:17:45',_binary ''),(2314,'砍价活动更新','promotion:bargain-activity:update',3,3,2311,'','','','',0,_binary '',_binary '',_binary '','1','2023-08-13 00:32:55','1','2024-01-13 20:17:41',_binary ''),(2315,'砍价活动删除','promotion:bargain-activity:delete',3,4,2311,'','','','',0,_binary '',_binary '',_binary '','1','2023-08-13 00:34:50','1','2024-01-13 20:17:37',_binary ''),(2316,'砍价活动关闭','promotion:bargain-activity:close',3,5,2311,'','','','',0,_binary '',_binary '',_binary '','1','2023-08-13 00:35:02','1','2024-01-13 20:17:32',_binary ''),(2317,'会员管理','',2,0,2262,'user','ep:avatar','member/user/index','MemberUser',0,_binary '',_binary '',_binary '','','2023-08-19 04:12:15','1','2024-01-13 20:40:51',_binary ''),(2318,'会员用户查询','member:user:query',3,1,2317,'','','',NULL,0,_binary '',_binary '',_binary '','','2023-08-19 04:12:15','','2024-01-13 20:40:48',_binary ''),(2319,'会员用户更新','member:user:update',3,3,2317,'','','',NULL,0,_binary '',_binary '',_binary '','','2023-08-19 04:12:15','','2024-01-13 20:40:45',_binary ''),(2320,'会员标签','',2,1,2262,'tag','ep:collection-tag','member/tag/index','MemberTag',0,_binary '',_binary '',_binary '','','2023-08-20 01:03:08','1','2024-01-13 20:40:24',_binary ''),(2321,'会员标签查询','member:tag:query',3,1,2320,'','','',NULL,0,_binary '',_binary '',_binary '','','2023-08-20 01:03:08','','2024-01-13 20:40:20',_binary ''),(2322,'会员标签创建','member:tag:create',3,2,2320,'','','',NULL,0,_binary '',_binary '',_binary '','','2023-08-20 01:03:08','','2024-01-13 20:40:17',_binary ''),(2323,'会员标签更新','member:tag:update',3,3,2320,'','','',NULL,0,_binary '',_binary '',_binary '','','2023-08-20 01:03:08','','2024-01-13 20:40:13',_binary ''),(2324,'会员标签删除','member:tag:delete',3,4,2320,'','','',NULL,0,_binary '',_binary '',_binary '','','2023-08-20 01:03:08','','2024-01-13 20:40:02',_binary ''),(2325,'会员等级','',2,2,2262,'level','fa:level-up','member/level/index','MemberLevel',0,_binary '',_binary '',_binary '','','2023-08-22 12:41:01','1','2024-01-13 20:39:58',_binary ''),(2326,'会员等级查询','member:level:query',3,1,2325,'','','',NULL,0,_binary '',_binary '',_binary '','','2023-08-22 12:41:02','','2024-01-13 20:39:54',_binary ''),(2327,'会员等级创建','member:level:create',3,2,2325,'','','',NULL,0,_binary '',_binary '',_binary '','','2023-08-22 12:41:02','','2024-01-13 20:39:50',_binary ''),(2328,'会员等级更新','member:level:update',3,3,2325,'','','',NULL,0,_binary '',_binary '',_binary '','','2023-08-22 12:41:02','','2024-01-13 20:38:58',_binary ''),(2329,'会员等级删除','member:level:delete',3,4,2325,'','','',NULL,0,_binary '',_binary '',_binary '','','2023-08-22 12:41:02','','2024-01-13 20:38:55',_binary ''),(2330,'会员分组','',2,3,2262,'group','fa:group','member/group/index','MemberGroup',0,_binary '',_binary '',_binary '','','2023-08-22 13:50:06','1','2024-01-13 20:38:48',_binary ''),(2331,'用户分组查询','member:group:query',3,1,2330,'','','',NULL,0,_binary '',_binary '',_binary '','','2023-08-22 13:50:06','','2024-01-13 20:38:45',_binary ''),(2332,'用户分组创建','member:group:create',3,2,2330,'','','',NULL,0,_binary '',_binary '',_binary '','','2023-08-22 13:50:06','','2024-01-13 20:38:41',_binary ''),(2333,'用户分组更新','member:group:update',3,3,2330,'','','',NULL,0,_binary '',_binary '',_binary '','','2023-08-22 13:50:06','','2024-01-13 20:38:38',_binary ''),(2334,'用户分组删除','member:group:delete',3,4,2330,'','','',NULL,0,_binary '',_binary '',_binary '','','2023-08-22 13:50:06','','2024-01-13 20:38:34',_binary ''),(2335,'用户等级修改','member:user:update-level',3,5,2317,'','','',NULL,0,_binary '',_binary '',_binary '','','2023-08-23 16:49:05','','2024-01-13 20:40:42',_binary ''),(2336,'商品评论','',2,5,2000,'comment','ep:comment','mall/product/comment/index','ProductComment',0,_binary '',_binary '',_binary '','1','2023-08-26 11:03:00','1','2024-01-13 20:26:47',_binary ''),(2337,'评论查询','product:comment:query',3,1,2336,'','','','',0,_binary '',_binary '',_binary '','1','2023-08-26 11:04:01','1','2024-01-13 20:26:44',_binary ''),(2338,'添加自评','product:comment:create',3,2,2336,'','','','',0,_binary '',_binary '',_binary '','1','2023-08-26 11:04:23','1','2024-01-13 20:26:41',_binary ''),(2339,'商家回复','product:comment:update',3,3,2336,'','','','',0,_binary '',_binary '',_binary '','1','2023-08-26 11:04:37','1','2024-01-13 20:26:38',_binary ''),(2340,'显隐评论','product:comment:update',3,4,2336,'','','','',0,_binary '',_binary '',_binary '','1','2023-08-26 11:04:55','1','2024-01-13 20:26:34',_binary ''),(2341,'优惠劵发送','promotion:coupon:send',3,2,2038,'','','','',0,_binary '',_binary '',_binary '','1','2023-09-02 00:03:14','1','2024-01-13 20:20:34',_binary ''),(2342,'交易配置','',2,0,2072,'config','ep:setting','trade/config/index','TradeConfig',0,_binary '',_binary '',_binary '','','2023-09-28 02:46:22','1','2024-01-13 20:26:19',_binary ''),(2343,'交易中心配置查询','trade:config:query',3,1,2342,'','','',NULL,0,_binary '',_binary '',_binary '','','2023-09-28 02:46:22','','2024-01-13 20:26:16',_binary ''),(2344,'交易中心配置保存','trade:config:save',3,2,2342,'','','',NULL,0,_binary '',_binary '',_binary '','','2023-09-28 02:46:22','','2024-01-13 20:26:12',_binary ''),(2345,'分销管理','',1,4,2072,'brokerage','fa-solid:project-diagram','','',0,_binary '',_binary '',_binary '','','2023-09-28 02:46:22','1','2024-01-13 20:23:16',_binary ''),(2346,'分销用户','',2,0,2345,'brokerage-user','fa-solid:user-tie','trade/brokerage/user/index','TradeBrokerageUser',0,_binary '',_binary '',_binary '','','2023-09-28 02:46:22','','2024-01-13 20:23:12',_binary ''),(2347,'分销用户查询','trade:brokerage-user:query',3,1,2346,'','','',NULL,0,_binary '',_binary '',_binary '','','2023-09-28 02:46:22','','2024-01-13 20:23:09',_binary ''),(2348,'分销用户推广人查询','trade:brokerage-user:user-query',3,2,2346,'','','',NULL,0,_binary '',_binary '',_binary '','','2023-09-28 02:46:22','','2024-01-13 20:23:06',_binary ''),(2349,'分销用户推广订单查询','trade:brokerage-user:order-query',3,3,2346,'','','',NULL,0,_binary '',_binary '',_binary '','','2023-09-28 02:46:22','','2024-01-13 20:23:03',_binary ''),(2350,'分销用户修改推广资格','trade:brokerage-user:update-brokerage-enable',3,4,2346,'','','',NULL,0,_binary '',_binary '',_binary '','','2023-09-28 02:46:22','','2024-01-13 20:23:00',_binary ''),(2351,'分销用户修改推广员','trade:brokerage-user:update-bind-user',3,5,2346,'','','',NULL,0,_binary '',_binary '',_binary '','','2023-09-28 02:46:22','','2024-01-13 20:22:58',_binary ''),(2352,'分销用户清除推广员','trade:brokerage-user:clear-bind-user',3,6,2346,'','','',NULL,0,_binary '',_binary '',_binary '','','2023-09-28 02:46:22','','2024-01-13 20:22:55',_binary ''),(2353,'佣金记录','',2,1,2345,'brokerage-record','fa:money','trade/brokerage/record/index','TradeBrokerageRecord',0,_binary '',_binary '',_binary '','','2023-09-28 02:46:22','','2024-01-13 20:22:50',_binary ''),(2354,'佣金记录查询','trade:brokerage-record:query',3,1,2353,'','','',NULL,0,_binary '',_binary '',_binary '','','2023-09-28 02:46:22','','2024-01-13 20:22:47',_binary ''),(2355,'佣金提现','',2,2,2345,'brokerage-withdraw','fa:credit-card','trade/brokerage/withdraw/index','TradeBrokerageWithdraw',0,_binary '',_binary '',_binary '','','2023-09-28 02:46:22','','2024-01-13 20:22:41',_binary ''),(2356,'佣金提现查询','trade:brokerage-withdraw:query',3,1,2355,'','','',NULL,0,_binary '',_binary '',_binary '','','2023-09-28 02:46:22','','2024-01-13 20:22:38',_binary ''),(2357,'佣金提现审核','trade:brokerage-withdraw:audit',3,2,2355,'','','',NULL,0,_binary '',_binary '',_binary '','','2023-09-28 02:46:22','','2024-01-13 20:22:34',_binary ''),(2358,'统计中心','',1,75,2362,'statistics','ep:data-line','','',0,_binary '',_binary '',_binary '','','2023-09-30 03:22:40','1','2024-01-13 20:12:59',_binary ''),(2359,'交易统计','',2,4,2358,'trade','fa-solid:credit-card','statistics/trade/index','TradeStatistics',0,_binary '',_binary '',_binary '','','2023-09-30 03:22:40','','2024-01-13 20:12:48',_binary ''),(2360,'交易统计查询','statistics:trade:query',3,1,2359,'','','',NULL,0,_binary '',_binary '',_binary '','','2023-09-30 03:22:40','','2024-01-13 20:12:44',_binary ''),(2361,'交易统计导出','statistics:trade:export',3,2,2359,'','','',NULL,0,_binary '',_binary '',_binary '','','2023-09-30 03:22:40','','2024-01-13 20:12:40',_binary ''),(2362,'商城系统','',1,59,0,'/mall','ep:shop','','',0,_binary '',_binary '',_binary '','1','2023-09-30 11:52:02','1','2024-01-13 20:37:28',_binary ''),(2363,'用户积分修改','member:user:update-point',3,6,2317,'','','',NULL,0,_binary '',_binary '',_binary '','','2023-10-01 14:39:43','','2024-01-13 20:40:39',_binary ''),(2364,'用户余额修改','member:user:update-balance',3,7,2317,'','','','',0,_binary '',_binary '',_binary '','','2023-10-01 14:39:43','1','2024-01-13 20:40:32',_binary ''),(2365,'优惠劵','',1,2,2030,'coupon','fa-solid:disease','','',0,_binary '',_binary '',_binary '','1','2023-10-03 12:39:15','1','2024-01-13 20:21:12',_binary ''),(2366,'砍价记录','',2,2,2310,'record','ep:list','mall/promotion/bargain/record/index','PromotionBargainRecord',0,_binary '',_binary '',_binary '','','2023-10-05 02:49:06','1','2024-01-13 20:17:15',_binary ''),(2367,'砍价记录查询','promotion:bargain-record:query',3,1,2366,'','','',NULL,0,_binary '',_binary '',_binary '','','2023-10-05 02:49:06','','2024-01-13 20:17:11',_binary ''),(2368,'助力记录查询','promotion:bargain-help:query',3,2,2366,'','','','',0,_binary '',_binary '',_binary '','1','2023-10-05 12:27:49','1','2024-01-13 20:17:08',_binary ''),(2369,'拼团记录','promotion:combination-record:query',2,2,2303,'record','ep:avatar','mall/promotion/combination/record/index.vue','PromotionCombinationRecord',0,_binary '',_binary '',_binary '','1','2023-10-08 07:10:22','1','2024-01-13 20:18:05',_binary ''),(2374,'会员统计','',2,2,2358,'member','ep:avatar','statistics/member/index','MemberStatistics',0,_binary '',_binary '',_binary '','','2023-10-11 04:39:24','1','2024-01-13 20:12:56',_binary ''),(2375,'会员统计查询','statistics:member:query',3,1,2374,'','','',NULL,0,_binary '',_binary '',_binary '','','2023-10-11 04:39:24','','2024-01-13 20:12:52',_binary ''),(2376,'订单核销','trade:order:pick-up',3,10,2076,'','','','',0,_binary '',_binary '',_binary '','1','2023-10-14 17:11:58','1','2024-01-13 20:26:01',_binary ''),(2377,'文章分类','',2,0,2387,'article/category','fa:certificate','mall/promotion/article/category/index','ArticleCategory',0,_binary '',_binary '',_binary '','','2023-10-16 01:26:18','1','2024-01-13 20:22:11',_binary ''),(2378,'分类查询','promotion:article-category:query',3,1,2377,'','','',NULL,0,_binary '',_binary '',_binary '','','2023-10-16 01:26:18','','2024-01-13 20:22:07',_binary ''),(2379,'分类创建','promotion:article-category:create',3,2,2377,'','','',NULL,0,_binary '',_binary '',_binary '','','2023-10-16 01:26:18','','2024-01-13 20:22:04',_binary ''),(2380,'分类更新','promotion:article-category:update',3,3,2377,'','','',NULL,0,_binary '',_binary '',_binary '','','2023-10-16 01:26:18','','2024-01-13 20:22:01',_binary ''),(2381,'分类删除','promotion:article-category:delete',3,4,2377,'','','',NULL,0,_binary '',_binary '',_binary '','','2023-10-16 01:26:18','','2024-01-13 20:21:58',_binary ''),(2382,'文章列表','',2,2,2387,'article','ep:connection','mall/promotion/article/index','Article',0,_binary '',_binary '',_binary '','','2023-10-16 01:26:18','1','2024-01-13 20:21:52',_binary ''),(2383,'文章管理查询','promotion:article:query',3,1,2382,'','','',NULL,0,_binary '',_binary '',_binary '','','2023-10-16 01:26:18','','2024-01-13 20:21:48',_binary ''),(2384,'文章管理创建','promotion:article:create',3,2,2382,'','','',NULL,0,_binary '',_binary '',_binary '','','2023-10-16 01:26:18','','2024-01-13 20:21:45',_binary ''),(2385,'文章管理更新','promotion:article:update',3,3,2382,'','','',NULL,0,_binary '',_binary '',_binary '','','2023-10-16 01:26:18','','2024-01-13 20:21:42',_binary ''),(2386,'文章管理删除','promotion:article:delete',3,4,2382,'','','',NULL,0,_binary '',_binary '',_binary '','','2023-10-16 01:26:18','','2024-01-13 20:21:39',_binary ''),(2387,'内容管理','',1,1,2030,'content','ep:collection','','',0,_binary '',_binary '',_binary '','1','2023-10-16 09:37:31','1','2024-01-13 20:22:15',_binary ''),(2388,'商城首页','',2,1,2362,'home','ep:home-filled','mall/home/index','MallHome',0,_binary '',_binary '',_binary '','','2023-10-16 12:10:33','','2024-01-13 20:37:24',_binary ''),(2389,'核销订单','',2,2,2166,'pick-up-order','ep:list','mall/trade/delivery/pickUpOrder/index','PickUpOrder',0,_binary '',_binary '',_binary '','','2023-10-19 16:09:51','','2024-01-13 20:23:46',_binary ''),(2390,'优惠活动','',1,99,2030,'youhui','ep:aim','','',0,_binary '',_binary '',_binary '','1','2023-10-21 19:23:49','1','2024-01-13 20:14:16',_binary ''),(2391,'客户管理','',2,0,2397,'customer','fa:address-book-o','crm/customer/index','CrmCustomer',0,_binary '',_binary '',_binary '','','2023-10-29 09:04:21','1','2024-01-13 18:57:04',_binary ''),(2392,'客户查询','crm:customer:query',3,1,2391,'','','',NULL,0,_binary '',_binary '',_binary '','','2023-10-29 09:04:21','','2024-01-13 18:56:04',_binary ''),(2393,'客户创建','crm:customer:create',3,2,2391,'','','',NULL,0,_binary '',_binary '',_binary '','','2023-10-29 09:04:21','','2024-01-13 18:56:02',_binary ''),(2394,'客户更新','crm:customer:update',3,3,2391,'','','',NULL,0,_binary '',_binary '',_binary '','','2023-10-29 09:04:21','','2024-01-13 18:55:59',_binary ''),(2395,'客户删除','crm:customer:delete',3,4,2391,'','','',NULL,0,_binary '',_binary '',_binary '','','2023-10-29 09:04:21','','2024-01-13 18:55:55',_binary ''),(2396,'客户导出','crm:customer:export',3,5,2391,'','','',NULL,0,_binary '',_binary '',_binary '','','2023-10-29 09:04:21','','2024-01-13 18:55:52',_binary ''),(2397,'客户管理系统','',1,200,0,'/crm','ep:avatar','','',0,_binary '',_binary '',_binary '','1','2023-10-29 17:08:30','1','2024-01-13 18:57:08',_binary ''),(2398,'合同管理','',2,1,2397,'contract','ep:notebook','crm/contract/index','CrmContract',0,_binary '',_binary '',_binary '','','2023-10-29 10:50:41','1','2024-01-13 18:52:43',_binary ''),(2399,'合同查询','crm:contract:query',3,1,2398,'','','',NULL,0,_binary '',_binary '',_binary '','','2023-10-29 10:50:41','','2024-01-13 18:52:39',_binary ''),(2400,'合同创建','crm:contract:create',3,2,2398,'','','',NULL,0,_binary '',_binary '',_binary '','','2023-10-29 10:50:41','','2024-01-13 18:52:36',_binary ''),(2401,'合同更新','crm:contract:update',3,3,2398,'','','',NULL,0,_binary '',_binary '',_binary '','','2023-10-29 10:50:41','','2024-01-13 18:52:33',_binary ''),(2402,'合同删除','crm:contract:delete',3,4,2398,'','','',NULL,0,_binary '',_binary '',_binary '','','2023-10-29 10:50:41','','2024-01-13 18:52:30',_binary ''),(2403,'合同导出','crm:contract:export',3,5,2398,'','','',NULL,0,_binary '',_binary '',_binary '','','2023-10-29 10:50:41','','2024-01-13 18:52:27',_binary ''),(2404,'线索管理','',2,0,2397,'clue','fa:pagelines','crm/clue/index','CrmClue',0,_binary '',_binary '',_binary '','','2023-10-29 11:06:29','1','2024-01-13 18:55:41',_binary ''),(2405,'线索查询','crm:clue:query',3,1,2404,'','','',NULL,0,_binary '',_binary '',_binary '','','2023-10-29 11:06:29','','2024-01-13 18:55:36',_binary ''),(2406,'线索创建','crm:clue:create',3,2,2404,'','','',NULL,0,_binary '',_binary '',_binary '','','2023-10-29 11:06:29','','2024-01-13 18:55:33',_binary ''),(2407,'线索更新','crm:clue:update',3,3,2404,'','','',NULL,0,_binary '',_binary '',_binary '','','2023-10-29 11:06:29','','2024-01-13 18:55:30',_binary ''),(2408,'线索删除','crm:clue:delete',3,4,2404,'','','',NULL,0,_binary '',_binary '',_binary '','','2023-10-29 11:06:29','','2024-01-13 18:55:28',_binary ''),(2409,'线索导出','crm:clue:export',3,5,2404,'','','',NULL,0,_binary '',_binary '',_binary '','','2023-10-29 11:06:29','','2024-01-13 18:55:24',_binary ''),(2410,'商机管理','',2,0,2397,'business','fa:bus','crm/business/index','CrmBusiness',0,_binary '',_binary '',_binary '','','2023-10-29 11:12:35','1','2024-01-13 18:55:18',_binary ''),(2411,'商机查询','crm:business:query',3,1,2410,'','','',NULL,0,_binary '',_binary '',_binary '','','2023-10-29 11:12:35','','2024-01-13 18:55:15',_binary ''),(2412,'商机创建','crm:business:create',3,2,2410,'','','',NULL,0,_binary '',_binary '',_binary '','','2023-10-29 11:12:35','','2024-01-13 18:55:10',_binary ''),(2413,'商机更新','crm:business:update',3,3,2410,'','','',NULL,0,_binary '',_binary '',_binary '','','2023-10-29 11:12:35','','2024-01-13 18:55:07',_binary ''),(2414,'商机删除','crm:business:delete',3,4,2410,'','','',NULL,0,_binary '',_binary '',_binary '','','2023-10-29 11:12:35','','2024-01-13 18:55:04',_binary ''),(2415,'商机导出','crm:business:export',3,5,2410,'','','',NULL,0,_binary '',_binary '',_binary '','','2023-10-29 11:12:35','','2024-01-13 18:55:00',_binary ''),(2416,'联系人管理','',2,0,2397,'contact','fa:address-book-o','crm/contact/index','Contact',0,_binary '',_binary '',_binary '','','2023-10-29 11:14:56','1','2024-01-13 18:54:47',_binary ''),(2417,'联系人查询','crm:contact:query',3,1,2416,'','','',NULL,0,_binary '',_binary '',_binary '','','2023-10-29 11:14:56','','2024-01-13 18:54:44',_binary ''),(2418,'联系人创建','crm:contact:create',3,2,2416,'','','',NULL,0,_binary '',_binary '',_binary '','','2023-10-29 11:14:56','','2024-01-13 18:54:42',_binary ''),(2419,'联系人更新','crm:contact:update',3,3,2416,'','','',NULL,0,_binary '',_binary '',_binary '','','2023-10-29 11:14:56','','2024-01-13 18:54:39',_binary ''),(2420,'联系人删除','crm:contact:delete',3,4,2416,'','','',NULL,0,_binary '',_binary '',_binary '','','2023-10-29 11:14:56','','2024-01-13 18:54:36',_binary ''),(2421,'联系人导出','crm:contact:export',3,5,2416,'','','',NULL,0,_binary '',_binary '',_binary '','','2023-10-29 11:14:56','','2024-01-13 18:54:33',_binary ''),(2422,'回款管理','',2,0,2397,'receivable','ep:money','crm/receivable/index','CrmReceivable',0,_binary '',_binary '',_binary '','','2023-10-29 11:18:09','1','2024-01-13 18:53:35',_binary ''),(2423,'回款管理查询','crm:receivable:query',3,1,2422,'','','',NULL,0,_binary '',_binary '',_binary '','','2023-10-29 11:18:09','','2024-01-13 18:53:31',_binary ''),(2424,'回款管理创建','crm:receivable:create',3,2,2422,'','','',NULL,0,_binary '',_binary '',_binary '','','2023-10-29 11:18:09','','2024-01-13 18:53:28',_binary ''),(2425,'回款管理更新','crm:receivable:update',3,3,2422,'','','',NULL,0,_binary '',_binary '',_binary '','','2023-10-29 11:18:09','','2024-01-13 18:53:24',_binary ''),(2426,'回款管理删除','crm:receivable:delete',3,4,2422,'','','',NULL,0,_binary '',_binary '',_binary '','','2023-10-29 11:18:09','','2024-01-13 18:53:20',_binary ''),(2427,'回款管理导出','crm:receivable:export',3,5,2422,'','','',NULL,0,_binary '',_binary '',_binary '','','2023-10-29 11:18:09','','2024-01-13 18:53:17',_binary ''),(2428,'回款计划管理','',2,0,2397,'receivable-plan','fa:money','crm/receivablePlan/index','CrmReceivablePlan',0,_binary '',_binary '',_binary '','','2023-10-29 11:18:09','1','2024-01-13 18:53:07',_binary ''),(2429,'回款计划查询','crm:receivable-plan:query',3,1,2428,'','','',NULL,0,_binary '',_binary '',_binary '','','2023-10-29 11:18:09','','2024-01-13 18:53:03',_binary ''),(2430,'回款计划创建','crm:receivable-plan:create',3,2,2428,'','','',NULL,0,_binary '',_binary '',_binary '','','2023-10-29 11:18:09','','2024-01-13 18:53:00',_binary ''),(2431,'回款计划更新','crm:receivable-plan:update',3,3,2428,'','','',NULL,0,_binary '',_binary '',_binary '','','2023-10-29 11:18:09','','2024-01-13 18:52:58',_binary ''),(2432,'回款计划删除','crm:receivable-plan:delete',3,4,2428,'','','',NULL,0,_binary '',_binary '',_binary '','','2023-10-29 11:18:09','','2024-01-13 18:52:54',_binary ''),(2433,'回款计划导出','crm:receivable-plan:export',3,5,2428,'','','',NULL,0,_binary '',_binary '',_binary '','','2023-10-29 11:18:09','','2024-01-13 18:52:50',_binary ''),(2434,'核销订单','',2,2,2166,'pick-up-order','ep:list','mall/trade/delivery/pickUpOrder/index','PickUpOrder',0,_binary '',_binary '',_binary '','','2023-10-29 14:19:25','','2024-01-13 20:23:43',_binary ''),(2435,'商城装修','',2,20,2030,'diy-template','fa6-solid:brush','mall/promotion/diy/template/index','DiyTemplate',0,_binary '',_binary '',_binary '','','2023-10-29 14:19:25','','2024-01-13 20:16:58',_binary ''),(2436,'装修模板','',2,1,2435,'diy-template','fa6-solid:brush','mall/promotion/diy/template/index','DiyTemplate',0,_binary '',_binary '',_binary '','','2023-10-29 14:19:25','','2024-01-13 20:16:54',_binary ''),(2437,'装修模板查询','promotion:diy-template:query',3,1,2436,'','','',NULL,0,_binary '',_binary '',_binary '','','2023-10-29 14:19:25','','2024-01-13 20:16:50',_binary ''),(2438,'装修模板创建','promotion:diy-template:create',3,2,2436,'','','',NULL,0,_binary '',_binary '',_binary '','','2023-10-29 14:19:25','','2024-01-13 20:16:47',_binary ''),(2439,'装修模板更新','promotion:diy-template:update',3,3,2436,'','','',NULL,0,_binary '',_binary '',_binary '','','2023-10-29 14:19:25','','2024-01-13 20:16:43',_binary ''),(2440,'装修模板删除','promotion:diy-template:delete',3,4,2436,'','','',NULL,0,_binary '',_binary '',_binary '','','2023-10-29 14:19:25','','2024-01-13 20:16:40',_binary ''),(2441,'装修模板使用','promotion:diy-template:use',3,5,2436,'','','',NULL,0,_binary '',_binary '',_binary '','','2023-10-29 14:19:25','','2024-01-13 20:16:37',_binary ''),(2442,'装修页面','',2,2,2435,'diy-page','foundation:page-edit','mall/promotion/diy/page/index','DiyPage',0,_binary '',_binary '',_binary '','','2023-10-29 14:19:25','','2024-01-13 20:14:46',_binary ''),(2443,'装修页面查询','promotion:diy-page:query',3,1,2442,'','','',NULL,0,_binary '',_binary '',_binary '','','2023-10-29 14:19:25','','2024-01-13 20:14:40',_binary ''),(2444,'装修页面创建','promotion:diy-page:create',3,2,2442,'','','',NULL,0,_binary '',_binary '',_binary '','','2023-10-29 14:19:26','','2024-01-13 20:14:35',_binary ''),(2445,'装修页面更新','promotion:diy-page:update',3,3,2442,'','','',NULL,0,_binary '',_binary '',_binary '','','2023-10-29 14:19:26','','2024-01-13 20:14:32',_binary ''),(2446,'装修页面删除','promotion:diy-page:delete',3,4,2442,'','','',NULL,0,_binary '',_binary '',_binary '','','2023-10-29 14:19:26','','2024-01-13 20:14:28',_binary ''),(2447,'三方登录','',1,10,1,'social','fa:500px','','',0,_binary '',_binary '',_binary '','1','2023-11-04 12:12:01','1','2024-05-15 22:21:20',_binary '\0'),(2448,'三方应用','',2,1,2447,'client','ep:set-up','views/system/social/client/index.vue','SocialClient',0,_binary '',_binary '',_binary '','1','2023-11-04 12:17:19','1','2024-05-15 22:21:20',_binary '\0'),(2449,'三方应用查询','system:social-client:query',3,1,2448,'','','','',0,_binary '',_binary '',_binary '','1','2023-11-04 12:43:12','1','2024-05-15 22:21:20',_binary '\0'),(2450,'三方应用创建','system:social-client:create',3,2,2448,'','','','',0,_binary '',_binary '',_binary '','1','2023-11-04 12:43:58','1','2024-05-15 22:21:20',_binary '\0'),(2451,'三方应用更新','system:social-client:update',3,3,2448,'','','','',0,_binary '',_binary '',_binary '','1','2023-11-04 12:44:27','1','2024-05-15 22:21:20',_binary '\0'),(2452,'三方应用删除','system:social-client:delete',3,4,2448,'','','','',0,_binary '',_binary '',_binary '','1','2023-11-04 12:44:43','1','2024-05-15 22:21:20',_binary '\0'),(2453,'三方用户','system:social-user:query',2,2,2447,'user','ep:avatar','system/social/user/index.vue','SocialUser',0,_binary '',_binary '',_binary '','1','2023-11-04 14:01:05','1','2024-05-15 22:21:20',_binary '\0'),(2472,'主子表（内嵌）','',2,12,1070,'demo03-inner','fa:power-off','infra/demo/demo03/inner/index','Demo03StudentInner',0,_binary '',_binary '',_binary '','','2023-11-13 04:39:51','1','2026-12-20 12:29:08',_binary ''),(2478,'单表（增删改查）','',2,1,1070,'demo01-contact','ep:bicycle','infra/demo/demo01/index','Demo01Contact',0,_binary '',_binary '',_binary '','','2023-11-15 14:42:30','1','2026-12-20 12:29:08',_binary ''),(2479,'示例联系人查询','infra:demo01-contact:query',3,1,2478,'','','',NULL,0,_binary '',_binary '',_binary '','','2023-11-15 14:42:30','','2026-12-20 12:29:08',_binary ''),(2480,'示例联系人创建','infra:demo01-contact:create',3,2,2478,'','','',NULL,0,_binary '',_binary '',_binary '','','2023-11-15 14:42:30','','2026-12-20 12:29:08',_binary ''),(2481,'示例联系人更新','infra:demo01-contact:update',3,3,2478,'','','',NULL,0,_binary '',_binary '',_binary '','','2023-11-15 14:42:30','','2026-12-20 12:29:08',_binary ''),(2482,'示例联系人删除','infra:demo01-contact:delete',3,4,2478,'','','',NULL,0,_binary '',_binary '',_binary '','','2023-11-15 14:42:30','','2026-12-20 12:29:08',_binary ''),(2483,'示例联系人导出','infra:demo01-contact:export',3,5,2478,'','','',NULL,0,_binary '',_binary '',_binary '','','2023-11-15 14:42:30','','2026-12-20 12:29:08',_binary ''),(2484,'树表（增删改查）','',2,2,1070,'demo02-category','fa:tree','infra/demo/demo02/index','Demo02Category',0,_binary '',_binary '',_binary '','','2023-11-16 12:18:27','1','2026-12-20 12:29:08',_binary ''),(2485,'示例分类查询','infra:demo02-category:query',3,1,2484,'','','',NULL,0,_binary '',_binary '',_binary '','','2023-11-16 12:18:27','','2026-12-20 12:29:08',_binary ''),(2486,'示例分类创建','infra:demo02-category:create',3,2,2484,'','','',NULL,0,_binary '',_binary '',_binary '','','2023-11-16 12:18:27','','2026-12-20 12:29:08',_binary ''),(2487,'示例分类更新','infra:demo02-category:update',3,3,2484,'','','',NULL,0,_binary '',_binary '',_binary '','','2023-11-16 12:18:27','','2026-12-20 12:29:08',_binary ''),(2488,'示例分类删除','infra:demo02-category:delete',3,4,2484,'','','',NULL,0,_binary '',_binary '',_binary '','','2023-11-16 12:18:27','','2026-12-20 12:29:08',_binary ''),(2489,'示例分类导出','infra:demo02-category:export',3,5,2484,'','','',NULL,0,_binary '',_binary '',_binary '','','2023-11-16 12:18:27','','2026-12-20 12:29:08',_binary ''),(2490,'主子表（标准）','',2,10,1070,'demo03-normal','fa:battery-3','infra/demo/demo03/normal/index','Demo03StudentNormal',0,_binary '',_binary '',_binary '','','2023-11-16 12:53:37','1','2026-12-20 12:29:08',_binary ''),(2491,'学生查询','infra:demo03-student:query',3,1,2490,'','','',NULL,0,_binary '',_binary '',_binary '','','2023-11-16 12:53:37','','2026-12-20 12:29:08',_binary ''),(2492,'学生创建','infra:demo03-student:create',3,2,2490,'','','',NULL,0,_binary '',_binary '',_binary '','','2023-11-16 12:53:37','','2026-12-20 12:29:08',_binary ''),(2493,'学生更新','infra:demo03-student:update',3,3,2490,'','','',NULL,0,_binary '',_binary '',_binary '','','2023-11-16 12:53:37','','2026-12-20 12:29:08',_binary ''),(2494,'学生删除','infra:demo03-student:delete',3,4,2490,'','','',NULL,0,_binary '',_binary '',_binary '','','2023-11-16 12:53:37','','2026-12-20 12:29:08',_binary ''),(2495,'学生导出','infra:demo03-student:export',3,5,2490,'','','',NULL,0,_binary '',_binary '',_binary '','','2023-11-16 12:53:37','','2026-12-20 12:29:08',_binary ''),(2497,'主子表（ERP）','',2,11,1070,'demo03-erp','ep:calendar','infra/demo/demo03/erp/index','Demo03StudentERP',0,_binary '',_binary '',_binary '','','2023-11-16 15:50:59','1','2026-12-20 12:29:08',_binary ''),(2516,'客户公海配置','',2,0,2524,'customer-pool-config','ep:data-analysis','crm/config/customerPoolConfig/index','CrmCustomerPoolConfig',0,_binary '',_binary '',_binary '','','2023-11-18 13:33:31','1','2024-01-13 18:48:43',_binary ''),(2517,'客户公海配置保存','crm:customer-pool-config:update',3,1,2516,'','','',NULL,0,_binary '',_binary '',_binary '','','2023-11-18 13:33:31','','2024-01-13 18:48:38',_binary ''),(2518,'客户限制配置','',2,0,2524,'customer-limit-config','ep:avatar','crm/config/customerLimitConfig/index','CrmCustomerLimitConfig',0,_binary '',_binary '',_binary '','','2023-11-18 13:33:53','1','2024-01-13 18:48:28',_binary ''),(2519,'客户限制配置查询','crm:customer-limit-config:query',3,1,2518,'','','',NULL,0,_binary '',_binary '',_binary '','','2023-11-18 13:33:53','','2024-01-13 18:48:23',_binary ''),(2520,'客户限制配置创建','crm:customer-limit-config:create',3,2,2518,'','','',NULL,0,_binary '',_binary '',_binary '','','2023-11-18 13:33:53','','2024-01-13 18:48:20',_binary ''),(2521,'客户限制配置更新','crm:customer-limit-config:update',3,3,2518,'','','',NULL,0,_binary '',_binary '',_binary '','','2023-11-18 13:33:53','','2024-01-13 18:48:17',_binary ''),(2522,'客户限制配置删除','crm:customer-limit-config:delete',3,4,2518,'','','',NULL,0,_binary '',_binary '',_binary '','','2023-11-18 13:33:53','','2024-01-13 18:48:13',_binary ''),(2523,'客户限制配置导出','crm:customer-limit-config:export',3,5,2518,'','','',NULL,0,_binary '',_binary '',_binary '','','2023-11-18 13:33:53','','2024-01-13 18:48:09',_binary ''),(2524,'系统配置','',1,99,2397,'config','ep:connection','','',0,_binary '',_binary '',_binary '','1','2023-11-18 21:58:00','1','2024-01-13 18:48:46',_binary ''),(2525,'WebSocket 测试','',2,7,2,'websocket','ep:connection','infra/webSocket/index','InfraWebSocket',0,_binary '',_binary '',_binary '','1','2023-11-23 19:41:55','1','2026-12-20 12:29:08',_binary ''),(2600,'AI 模型配置','system:ai-model-config:query',2,20,1,'ai-model-config','setting','system/aiModelConfig/index','SystemAiModelConfig',0,_binary '',_binary '',_binary '','admin','2026-12-18 18:00:00','1','2026-12-18 23:27:54',_binary ''),(2601,'AI 模型配置更新','system:ai-model-config:update',3,1,2600,'','','','',0,_binary '',_binary '',_binary '','admin','2026-12-18 18:00:00','1','2026-12-18 23:27:54',_binary ''),(503880382472261,'租户菜单','',2,0,1224,'menu','ep:box','system/tenantMenu/index','SystemTenantMenu',0,_binary '',_binary '',_binary '','1','2024-01-13 21:54:34','1','2024-01-13 21:54:34',_binary '\0'),(503880696234053,'租户菜单查询','system:tenant-menu:query',3,0,503880382472261,'','','','',0,_binary '',_binary '',_binary '','1','2024-01-13 21:55:50','1','2024-01-13 21:55:50',_binary '\0'),(503881088811077,'租户菜单创建','system:tenant-menu:create',3,0,503880382472261,'','','','',0,_binary '',_binary '',_binary '','1','2024-01-13 21:57:26','1','2024-01-13 21:57:26',_binary '\0'),(503881169776709,'租户菜单更新','system:tenant-menu:update',3,0,503880382472261,'','','','',0,_binary '',_binary '',_binary '','1','2024-01-13 21:57:46','1','2024-01-13 21:57:46',_binary '\0'),(503881258569797,'租户菜单删除','system:tenant-menu:delete',3,0,503880382472261,'','','','',0,_binary '',_binary '',_binary '','1','2024-01-13 21:58:07','1','2024-01-13 21:58:07',_binary '\0'),(503881708249157,'应用市场','',1,11,0,'/plug','ep:apple','','',0,_binary '',_binary '',_binary '','1','2024-01-13 21:59:57','1','2024-01-13 21:59:57',_binary '\0'),(503882569039941,'应用管理','',2,0,503881708249157,'plugApp','ep:briefcase','plug/plugApp/index','PlugApp',0,_binary '',_binary '',_binary '','1','2024-01-13 22:03:27','1','2024-01-13 22:03:27',_binary '\0'),(503882748592197,'应用管理查询','plug:plug-app:query',3,0,503882569039941,'','','','',0,_binary '',_binary '',_binary '','1','2024-01-13 22:04:11','1','2024-01-13 22:04:11',_binary '\0'),(503882860208197,'应用管理创建','plug:plug-app:create',3,0,503882569039941,'','','','',0,_binary '',_binary '',_binary '','1','2024-01-13 22:04:38','1','2024-01-13 22:04:38',_binary '\0'),(503882981924933,'应用管理更新','plug:plug-app:update',3,0,503882569039941,'','','','',0,_binary '',_binary '',_binary '','1','2024-01-13 22:05:08','1','2024-01-13 22:05:08',_binary '\0'),(503883149041733,'应用管理导出','plug:plug-app:export',3,0,503882569039941,'','','','',0,_binary '',_binary '',_binary '','1','2024-01-13 22:05:49','1','2024-01-13 22:05:49',_binary '\0'),(503883679580229,'应用订单','',2,0,503881708249157,'plugOrder','ep:cellphone','plug/plugOrder/index','PlugOrder',0,_binary '',_binary '',_binary '','1','2024-01-13 22:07:58','1','2024-01-13 22:07:58',_binary '\0'),(503883828191301,'应用订单查询','plug:plug-order:query',3,0,503883679580229,'','','','',0,_binary '',_binary '',_binary '','1','2024-01-13 22:08:35','1','2024-01-13 22:08:35',_binary '\0'),(503883964813381,'应用订单审核','plug:plug-order:audit',3,0,503883679580229,'','','','',0,_binary '',_binary '',_binary '','1','2024-01-13 22:09:08','1','2024-01-13 22:09:08',_binary '\0'),(505303413260357,'应用管理菜单','plug:plug-app:menu',3,0,503882569039941,'','','','',0,_binary '',_binary '',_binary '','1','2024-01-17 22:24:53','1','2024-01-17 22:24:53',_binary '\0'),(506900000000001,'应用版本','',2,9,1,'app-release','ep:cellphone','system/appRelease/index','SystemAppRelease',0,_binary '',_binary '',_binary '','1','2026-09-18 13:41:50','1','2026-09-19 13:28:14',_binary '\0'),(506900000000002,'应用版本查询','system:app-release:query',3,1,506900000000001,'','','',NULL,0,_binary '',_binary '',_binary '','1','2026-09-18 13:41:50','1','2026-12-18 22:27:23',_binary '\0'),(506900000000003,'应用版本创建','system:app-release:create',3,2,506900000000001,'','','',NULL,0,_binary '',_binary '',_binary '','1','2026-09-18 13:41:50','1','2026-12-18 22:27:23',_binary '\0'),(506900000000004,'应用版本更新','system:app-release:update',3,3,506900000000001,'','','',NULL,0,_binary '',_binary '',_binary '','1','2026-09-18 13:41:50','1','2026-12-18 22:27:23',_binary '\0'),(506900000000005,'应用版本删除','system:app-release:delete',3,4,506900000000001,'','','',NULL,0,_binary '',_binary '',_binary '','1','2026-09-18 13:41:50','1','2026-12-18 22:27:23',_binary '\0'),(506900000000006,'应用版本发布','system:app-release:publish',3,5,506900000000001,'','','',NULL,0,_binary '',_binary '',_binary '','1','2026-09-18 13:41:50','1','2026-12-18 22:27:23',_binary '\0'),(506900000000007,'应用版本暂停','system:app-release:pause',3,6,506900000000001,'','','',NULL,0,_binary '',_binary '',_binary '','1','2026-09-18 13:41:50','1','2026-12-18 22:27:23',_binary '\0'),(506900000000010,'斗图表情','',2,10,506930000000001,'im-meme','ep:picture-filled','system/imMeme/index','SystemImMeme',0,_binary '',_binary '',_binary '','1','2026-12-01 22:35:58','1','2026-12-20 22:30:58',_binary '\0'),(506900000000011,'斗图表情查询','system:im-meme:query',3,1,506900000000010,'','','','',0,_binary '',_binary '',_binary '','1','2026-12-01 22:35:58','1','2026-12-01 22:35:58',_binary '\0'),(506900000000012,'斗图表情创建','system:im-meme:create',3,2,506900000000010,'','','','',0,_binary '',_binary '',_binary '','1','2026-12-01 22:35:58','1','2026-12-01 22:35:58',_binary '\0'),(506900000000013,'斗图表情更新','system:im-meme:update',3,3,506900000000010,'','','','',0,_binary '',_binary '',_binary '','1','2026-12-01 22:35:58','1','2026-12-01 22:35:58',_binary '\0'),(506900000000014,'斗图表情删除','system:im-meme:delete',3,4,506900000000010,'','','','',0,_binary '',_binary '',_binary '','1','2026-12-01 22:35:58','1','2026-12-01 22:35:58',_binary '\0'),(506900000000015,'斗图初始化导入','system:im-meme:import',3,5,506900000000010,'','','','',0,_binary '',_binary '',_binary '','1','2026-12-01 22:35:58','1','2026-12-01 22:35:58',_binary '\0'),(506910000000001,'工作流中心','',1,50,0,'/bpm','ep:connection',NULL,'Bpm',0,_binary '',_binary '',_binary '','1','2026-12-18 20:57:17','1','2026-12-18 23:26:32',_binary ''),(506910000000002,'表单管理','bpm:form:query',2,1,506910000000001,'form','ep:document','bpm/flow/form/index','BpmForm',0,_binary '',_binary '',_binary '\0','1','2026-12-18 20:57:17','1','2026-12-18 23:26:32',_binary ''),(506910000000003,'流程模型','bpm:model:query',2,2,506910000000001,'group','ep:share','bpm/flow/group/index','BpmGroup',0,_binary '',_binary '',_binary '\0','1','2026-12-18 20:57:17','1','2026-12-18 23:26:32',_binary ''),(506910000000004,'流程设计','bpm:model:update',2,3,506910000000001,'create','ep:edit','bpm/flow/create/index','BpmCreate',0,_binary '\0',_binary '\0',_binary '\0','1','2026-12-18 20:57:17','1','2026-12-18 23:26:32',_binary ''),(506910000000010,'流程监控','bpm:monitor:query',2,9,506910000000001,'monitor','ep:monitor','bpm/flow/processMonitor/index','BpmMonitor',0,_binary '',_binary '',_binary '\0','1','2026-12-18 20:57:17','1','2026-12-18 23:26:32',_binary ''),(506910000000011,'转办配置','bpm:transfer:config',2,10,506910000000001,'transfer-configure','ep:switch','bpm/flow/transferConfigure/index','BpmTransferConfigure',0,_binary '',_binary '',_binary '\0','1','2026-12-18 20:57:17','1','2026-12-18 23:26:32',_binary ''),(506910000000012,'流程办理','',2,4,506910000000001,'center','ep:tickets','bpm/approve/center/index','BpmCenter',0,_binary '',_binary '',_binary '','1','2026-12-18 20:57:17','1','2026-12-18 23:26:32',_binary ''),(506910000000013,'套打模板','bpm:print-template:query',2,11,506910000000001,'print-template','ep:printer','bpm/flow/printTemplate/index','BpmPrintTemplate',0,_binary '',_binary '',_binary '\0','1','2026-12-18 20:53:58','1','2026-12-18 23:26:32',_binary ''),(506910000000014,'OpenAPI 应用','bpm:open-app:query',2,12,506910000000001,'open-app','ep:link','bpm/flow/openApp/index','BpmOpenApp',0,_binary '',_binary '',_binary '\0','1','2026-12-18 20:53:58','1','2026-12-18 23:26:32',_binary ''),(506920000000001,'地区管理','',2,15,1,'area','ep:map-location','system/area/index','SystemArea',0,_binary '',_binary '',_binary '','1','2026-12-20 21:12:42','1','2026-12-20 21:12:42',_binary '\0'),(506920000000002,'敏感词管理','system:sensitive-word:query',2,13,1,'sensitive-word','ep:key','system/sensitiveWord/index','SystemSensitiveWord',0,_binary '',_binary '',_binary '','1','2026-12-20 21:12:42','1','2026-12-20 21:12:42',_binary '\0'),(506920000000003,'敏感词新增','system:sensitive-word:create',3,1,506920000000002,'','#',NULL,NULL,0,_binary '',_binary '',_binary '','1','2026-12-20 21:12:42','1','2026-12-20 21:12:42',_binary '\0'),(506920000000004,'敏感词修改','system:sensitive-word:update',3,2,506920000000002,'','#',NULL,NULL,0,_binary '',_binary '',_binary '','1','2026-12-20 21:12:42','1','2026-12-20 21:12:42',_binary '\0'),(506920000000005,'敏感词删除','system:sensitive-word:delete',3,3,506920000000002,'','#',NULL,NULL,0,_binary '',_binary '',_binary '','1','2026-12-20 21:12:42','1','2026-12-20 21:12:42',_binary '\0'),(506920000000006,'敏感词同步','system:sensitive-word:sync',3,4,506920000000002,'','#',NULL,NULL,0,_binary '',_binary '',_binary '','1','2026-12-20 21:12:42','1','2026-12-20 21:12:42',_binary '\0'),(506920000000101,'地区查询','system:area:query',3,1,506920000000001,'','','',NULL,0,_binary '',_binary '',_binary '','1','2026-12-20 23:10:10','1','2026-12-20 23:10:10',_binary '\0'),(506920000000102,'地区新增','system:area:create',3,2,506920000000001,'','','',NULL,0,_binary '',_binary '',_binary '','1','2026-12-20 23:10:10','1','2026-12-20 23:10:10',_binary '\0'),(506920000000103,'地区修改','system:area:update',3,3,506920000000001,'','','',NULL,0,_binary '',_binary '',_binary '','1','2026-12-20 23:10:10','1','2026-12-20 23:10:10',_binary '\0'),(506920000000104,'地区删除','system:area:delete',3,4,506920000000001,'','','',NULL,0,_binary '',_binary '',_binary '','1','2026-12-20 23:10:10','1','2026-12-20 23:10:10',_binary '\0'),(506930000000001,'IM 管理','',1,15,0,'/im','ep:message',NULL,NULL,0,_binary '',_binary '',_binary '','1','2026-12-20 22:30:58','1','2026-12-20 22:30:58',_binary '\0');
