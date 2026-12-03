package com.shengyu.module.system.service.im;

import com.shengyu.framework.common.pojo.PageResult;
import com.shengyu.module.system.controller.app.im.vo.message.AppImChatMediaPageReqVO;
import com.shengyu.module.system.controller.app.im.vo.message.AppImChatMediaRespVO;
import com.shengyu.module.system.controller.app.im.vo.message.AppImMessageHistoryReqVO;
import com.shengyu.module.system.controller.app.im.vo.message.AppImMessageHistoryRespVO;
import com.shengyu.module.system.controller.app.im.vo.message.AppImMessagePageReqVO;
import com.shengyu.module.system.controller.app.im.vo.message.AppImMessagePullReqVO;
import com.shengyu.module.system.controller.app.im.vo.message.AppImMessageRespVO;
import com.shengyu.module.system.controller.app.im.vo.message.AppImMessageSearchReqVO;
import com.shengyu.module.system.controller.app.im.vo.message.AppImMessageSendReqVO;
import com.shengyu.module.system.controller.app.im.vo.message.AppImMessageWindowReqVO;
import com.shengyu.module.system.controller.app.im.vo.message.AppImMessageWindowRespVO;

import com.shengyu.module.system.controller.app.im.vo.message.AppImMessageForwardReqVO;
import com.shengyu.module.system.controller.app.im.vo.message.AppImMessageRecallConfigRespVO;

import java.util.List;

/**
 * IM 消息 Service 接口
 *
 * @author 圣钰科技
 */
public interface ImMessageService {

    /**
     * 发送消息(通过REST API)
     * 
     * 注意: 实际消息发送应该通过WebSocket,此接口主要用于离线消息发送或系统消息
     *
     * @param userId 发送者ID
     * @param sendReqVO 发送请求
     * @return 消息ID
     */
    Long sendMessage(Long userId, AppImMessageSendReqVO sendReqVO);

    /**
     * 分页查询会话消息列表
     *
     * @param userId 用户ID
     * @param pageReqVO 分页请求
     * @return 消息分页结果
     */
    PageResult<AppImMessageRespVO> getMessagePage(Long userId, AppImMessagePageReqVO pageReqVO);

    /**
     * 查询聊天页消息窗口（latest / anchor）
     *
     * @param userId 用户ID
     * @param windowReqVO 窗口请求
     * @return 消息窗口
     */
    AppImMessageWindowRespVO getMessageWindow(Long userId, AppImMessageWindowReqVO windowReqVO);

    /**
     * 查询更早历史消息
     *
     * @param userId 用户ID
     * @param historyReqVO 历史请求
     * @return 历史窗口
     */
    AppImMessageHistoryRespVO getMessageHistory(Long userId, AppImMessageHistoryReqVO historyReqVO);

    /**
     * 撤回消息
     *
     * @param userId 用户ID
     * @param messageId 消息ID
     */
    void recallMessage(Long userId, Long messageId);

    /**
     * 删除消息
     *
     * @param userId 用户ID
     * @param messageId 消息ID
     */
    void deleteMessage(Long userId, Long messageId);

    /**
     * 批量删除消息（对我删除，单事务幂等）
     *
     * @param userId     用户ID
     * @param messageIds 消息ID列表
     * @return 实际处理的消息数
     */
    int deleteMessagesBatch(Long userId, List<Long> messageIds);

    /**
     * 清空会话消息（对我清空，跨端一致）
     *
     * @param userId 用户ID
     * @param chatId ChatID
     */
    void clearConversationMessages(Long userId, Long chatId);

    /**
     * 搜索聊天记录
     *
     * @param userId 用户ID
     * @param searchReqVO 搜索请求
     * @return 消息分页结果
     */
    PageResult<AppImMessageRespVO> searchMessages(Long userId, AppImMessageSearchReqVO searchReqVO);

    /**
     * 分页查询会话媒体文件
     *
     * @param userId 用户ID
     * @param pageReqVO 媒体分页请求
     * @return 媒体文件分页结果
     */
    PageResult<AppImChatMediaRespVO> getChatMediaPage(Long userId, AppImChatMediaPageReqVO pageReqVO);

    /**
     * 增量拉取消息（断线补偿）：按 sequence 水位拉取 sequence > lastSequence 的消息
     */
    java.util.List<AppImMessageRespVO> pullMessages(Long userId, AppImMessagePullReqVO pullReqVO);

    /**
     * 查询会话的消息列表（按时间倒序，支持分页加载）
     *
     * @param userId 用户ID
     * @param chatId ChatID
     * @param lastMessageId 最后一条消息ID（用于分页，首次查询传null）
     * @param pageSize 每页大小
     * @return 消息列表
     */
    java.util.List<AppImMessageRespVO> getConversationMessages(Long userId, Long chatId, Long lastMessageId, Integer pageSize);

    /**
     * 获取消息详情
     *
     * @param userId 用户ID
     * @param messageId 消息ID
     * @return 消息详情
     */
    AppImMessageRespVO getMessageDetail(Long userId, Long messageId);

    /**
     * 更新消息状态
     *
     * @param userId 用户ID
     * @param messageId 消息ID
     * @param status 新状态
     */
    void updateMessageStatus(Long userId, Long messageId, Integer status);

    /**
     * 批量更新消息状态
     *
     * @param userId 用户ID
     * @param messageIds 消息ID列表
     * @param status 新状态
     */
    void batchUpdateMessageStatus(Long userId, java.util.List<Long> messageIds, Integer status);

    /**
     * 批量标记消息已读（含权限校验）
     * 
     * 企业级设计：
     * 1. 批量查询 chatId，避免循环内 DB 查询
     * 2. 一次查出所有 chatUser 记录，用 Map 做权限校验
     * 3. 仅标记当前用户可见的会话中的消息
     *
     * @param userId 用户ID
     * @param messageIds 消息ID列表
     */
    void batchMarkMessagesRead(Long userId, java.util.List<Long> messageIds);

    /**
     * 标记语音消息已播放（多端同步未听点）
     *
     * @param userId 用户ID
     * @param messageId 消息ID
     */
    void markVoicePlayed(Long userId, Long messageId);

    /**
     * 批量标记语音消息已播放（端侧聚合上报）
     *
     * @param userId 用户ID
     * @param messageIds 消息ID列表
     */
    void batchMarkVoicePlayed(Long userId, java.util.List<Long> messageIds);

    /**
     * 查询当前用户在会话内的语音播放状态（推送丢失补偿）
     *
     * @param userId 用户ID
     * @param chatId 会话ID
     * @param messageIds 消息ID列表
     * @return 已播放的消息ID列表
     */
    java.util.List<Long> getVoicePlayedMessageIds(Long userId, Long chatId, java.util.List<Long> messageIds);

    /**
     * 转发消息（逐条转发）
     *
     * @param userId 用户ID
     * @param messageId 消息ID
     * @param targetChatId 目标 ChatID
     * @return 新消息ID
     */
    Long forwardMessage(Long userId, Long messageId, Long targetChatId);

    /**
     * 批量转发消息（支持逐条转发和合并转发）
     * 
     * 企业级设计考量：
     * 1. 权限校验：仅可转发自己可见的消息（tombstone过滤、撤回过滤）
     * 2. 隐私保护：转发显示原发送者，不暴露原会话成员
     * 3. 幂等保证：转发生成新messageId，支持重试
     * 4. 多端同步：转发后分配cursorVersion并广播
     *
     * @param userId 用户ID
     * @param forwardReqVO 转发请求
     * @return 新消息ID列表（逐条转发返回多条，合并转发返回一条）
     */
    java.util.List<Long> forwardMessages(Long userId, AppImMessageForwardReqVO forwardReqVO);

    AppImMessageRecallConfigRespVO getRecallConfig(Long userId);

}
