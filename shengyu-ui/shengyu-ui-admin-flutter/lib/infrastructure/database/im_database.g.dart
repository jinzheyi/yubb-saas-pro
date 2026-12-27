// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'im_database.dart';

// ignore_for_file: type=lint
class $MessagesTable extends Messages with TableInfo<$MessagesTable, Message> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $MessagesTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _messageIdMeta = const VerificationMeta(
    'messageId',
  );
  @override
  late final GeneratedColumn<String> messageId = GeneratedColumn<String>(
    'message_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _clientMessageIdMeta = const VerificationMeta(
    'clientMessageId',
  );
  @override
  late final GeneratedColumn<String> clientMessageId = GeneratedColumn<String>(
    'client_message_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _chatIdMeta = const VerificationMeta('chatId');
  @override
  late final GeneratedColumn<String> chatId = GeneratedColumn<String>(
    'chat_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  @override
  late final GeneratedColumnWithTypeConverter<MessageTypeDb, int> type =
      GeneratedColumn<int>(
        'type',
        aliasedName,
        false,
        type: DriftSqlType.int,
        requiredDuringInsert: true,
      ).withConverter<MessageTypeDb>($MessagesTable.$convertertype);
  @override
  late final GeneratedColumnWithTypeConverter<MessageStatusDb, int> status =
      GeneratedColumn<int>(
        'status',
        aliasedName,
        false,
        type: DriftSqlType.int,
        requiredDuringInsert: true,
      ).withConverter<MessageStatusDb>($MessagesTable.$converterstatus);
  static const VerificationMeta _contentMeta = const VerificationMeta(
    'content',
  );
  @override
  late final GeneratedColumn<String> content = GeneratedColumn<String>(
    'content',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _senderIdMeta = const VerificationMeta(
    'senderId',
  );
  @override
  late final GeneratedColumn<String> senderId = GeneratedColumn<String>(
    'sender_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _senderNameMeta = const VerificationMeta(
    'senderName',
  );
  @override
  late final GeneratedColumn<String> senderName = GeneratedColumn<String>(
    'sender_name',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _senderAvatarMeta = const VerificationMeta(
    'senderAvatar',
  );
  @override
  late final GeneratedColumn<String> senderAvatar = GeneratedColumn<String>(
    'sender_avatar',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _sentAtMeta = const VerificationMeta('sentAt');
  @override
  late final GeneratedColumn<DateTime> sentAt = GeneratedColumn<DateTime>(
    'sent_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _sequenceMeta = const VerificationMeta(
    'sequence',
  );
  @override
  late final GeneratedColumn<String> sequence = GeneratedColumn<String>(
    'sequence',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _isOutgoingMeta = const VerificationMeta(
    'isOutgoing',
  );
  @override
  late final GeneratedColumn<bool> isOutgoing = GeneratedColumn<bool>(
    'is_outgoing',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("is_outgoing" IN (0, 1))',
    ),
  );
  static const VerificationMeta _extraJsonMeta = const VerificationMeta(
    'extraJson',
  );
  @override
  late final GeneratedColumn<String> extraJson = GeneratedColumn<String>(
    'extra_json',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _quoteInfoJsonMeta = const VerificationMeta(
    'quoteInfoJson',
  );
  @override
  late final GeneratedColumn<String> quoteInfoJson = GeneratedColumn<String>(
    'quote_info_json',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _createdAtMeta = const VerificationMeta(
    'createdAt',
  );
  @override
  late final GeneratedColumn<DateTime> createdAt = GeneratedColumn<DateTime>(
    'created_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _tenantIdMeta = const VerificationMeta(
    'tenantId',
  );
  @override
  late final GeneratedColumn<String> tenantId = GeneratedColumn<String>(
    'tenant_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant(''),
  );
  static const VerificationMeta _userIdMeta = const VerificationMeta('userId');
  @override
  late final GeneratedColumn<String> userId = GeneratedColumn<String>(
    'user_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant(''),
  );
  static const VerificationMeta _cachedAtMeta = const VerificationMeta(
    'cachedAt',
  );
  @override
  late final GeneratedColumn<int> cachedAt = GeneratedColumn<int>(
    'cached_at',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [
    messageId,
    clientMessageId,
    chatId,
    type,
    status,
    content,
    senderId,
    senderName,
    senderAvatar,
    sentAt,
    sequence,
    isOutgoing,
    extraJson,
    quoteInfoJson,
    createdAt,
    tenantId,
    userId,
    cachedAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'messages';
  @override
  VerificationContext validateIntegrity(
    Insertable<Message> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('message_id')) {
      context.handle(
        _messageIdMeta,
        messageId.isAcceptableOrUnknown(data['message_id']!, _messageIdMeta),
      );
    } else if (isInserting) {
      context.missing(_messageIdMeta);
    }
    if (data.containsKey('client_message_id')) {
      context.handle(
        _clientMessageIdMeta,
        clientMessageId.isAcceptableOrUnknown(
          data['client_message_id']!,
          _clientMessageIdMeta,
        ),
      );
    }
    if (data.containsKey('chat_id')) {
      context.handle(
        _chatIdMeta,
        chatId.isAcceptableOrUnknown(data['chat_id']!, _chatIdMeta),
      );
    } else if (isInserting) {
      context.missing(_chatIdMeta);
    }
    if (data.containsKey('content')) {
      context.handle(
        _contentMeta,
        content.isAcceptableOrUnknown(data['content']!, _contentMeta),
      );
    } else if (isInserting) {
      context.missing(_contentMeta);
    }
    if (data.containsKey('sender_id')) {
      context.handle(
        _senderIdMeta,
        senderId.isAcceptableOrUnknown(data['sender_id']!, _senderIdMeta),
      );
    } else if (isInserting) {
      context.missing(_senderIdMeta);
    }
    if (data.containsKey('sender_name')) {
      context.handle(
        _senderNameMeta,
        senderName.isAcceptableOrUnknown(data['sender_name']!, _senderNameMeta),
      );
    } else if (isInserting) {
      context.missing(_senderNameMeta);
    }
    if (data.containsKey('sender_avatar')) {
      context.handle(
        _senderAvatarMeta,
        senderAvatar.isAcceptableOrUnknown(
          data['sender_avatar']!,
          _senderAvatarMeta,
        ),
      );
    }
    if (data.containsKey('sent_at')) {
      context.handle(
        _sentAtMeta,
        sentAt.isAcceptableOrUnknown(data['sent_at']!, _sentAtMeta),
      );
    } else if (isInserting) {
      context.missing(_sentAtMeta);
    }
    if (data.containsKey('sequence')) {
      context.handle(
        _sequenceMeta,
        sequence.isAcceptableOrUnknown(data['sequence']!, _sequenceMeta),
      );
    }
    if (data.containsKey('is_outgoing')) {
      context.handle(
        _isOutgoingMeta,
        isOutgoing.isAcceptableOrUnknown(data['is_outgoing']!, _isOutgoingMeta),
      );
    } else if (isInserting) {
      context.missing(_isOutgoingMeta);
    }
    if (data.containsKey('extra_json')) {
      context.handle(
        _extraJsonMeta,
        extraJson.isAcceptableOrUnknown(data['extra_json']!, _extraJsonMeta),
      );
    }
    if (data.containsKey('quote_info_json')) {
      context.handle(
        _quoteInfoJsonMeta,
        quoteInfoJson.isAcceptableOrUnknown(
          data['quote_info_json']!,
          _quoteInfoJsonMeta,
        ),
      );
    }
    if (data.containsKey('created_at')) {
      context.handle(
        _createdAtMeta,
        createdAt.isAcceptableOrUnknown(data['created_at']!, _createdAtMeta),
      );
    } else if (isInserting) {
      context.missing(_createdAtMeta);
    }
    if (data.containsKey('tenant_id')) {
      context.handle(
        _tenantIdMeta,
        tenantId.isAcceptableOrUnknown(data['tenant_id']!, _tenantIdMeta),
      );
    }
    if (data.containsKey('user_id')) {
      context.handle(
        _userIdMeta,
        userId.isAcceptableOrUnknown(data['user_id']!, _userIdMeta),
      );
    }
    if (data.containsKey('cached_at')) {
      context.handle(
        _cachedAtMeta,
        cachedAt.isAcceptableOrUnknown(data['cached_at']!, _cachedAtMeta),
      );
    } else if (isInserting) {
      context.missing(_cachedAtMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {tenantId, userId, messageId};
  @override
  Message map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return Message(
      messageId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}message_id'],
      )!,
      clientMessageId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}client_message_id'],
      ),
      chatId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}chat_id'],
      )!,
      type: $MessagesTable.$convertertype.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.int,
          data['${effectivePrefix}type'],
        )!,
      ),
      status: $MessagesTable.$converterstatus.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.int,
          data['${effectivePrefix}status'],
        )!,
      ),
      content: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}content'],
      )!,
      senderId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}sender_id'],
      )!,
      senderName: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}sender_name'],
      )!,
      senderAvatar: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}sender_avatar'],
      ),
      sentAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}sent_at'],
      )!,
      sequence: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}sequence'],
      ),
      isOutgoing: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}is_outgoing'],
      )!,
      extraJson: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}extra_json'],
      ),
      quoteInfoJson: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}quote_info_json'],
      ),
      createdAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}created_at'],
      )!,
      tenantId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}tenant_id'],
      )!,
      userId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}user_id'],
      )!,
      cachedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}cached_at'],
      )!,
    );
  }

  @override
  $MessagesTable createAlias(String alias) {
    return $MessagesTable(attachedDatabase, alias);
  }

  static JsonTypeConverter2<MessageTypeDb, int, int> $convertertype =
      const EnumIndexConverter<MessageTypeDb>(MessageTypeDb.values);
  static JsonTypeConverter2<MessageStatusDb, int, int> $converterstatus =
      const EnumIndexConverter<MessageStatusDb>(MessageStatusDb.values);
}

class Message extends DataClass implements Insertable<Message> {
  /// 主键，消息ID（服务器生成）
  final String messageId;

  /// 客户端消息ID（用于去重）
  final String? clientMessageId;

  /// 会话ID（索引，用于查询特定聊天的消息）
  final String chatId;

  /// 消息类型
  final MessageTypeDb type;

  /// 消息状态
  final MessageStatusDb status;

  /// 消息内容（文本或JSON序列化数据）
  final String content;

  /// 发送者ID
  final String senderId;

  /// 发送者名称
  final String senderName;

  /// 发送者头像URL（可选）
  final String? senderAvatar;

  /// 发送时间
  final DateTime sentAt;

  /// 服务器序列号（可选）
  final String? sequence;

  /// 是否是自己发送的
  final bool isOutgoing;

  /// MessageExtra序列化JSON
  final String? extraJson;

  /// 引用信息JSON（对应 QuoteInfo）
  final String? quoteInfoJson;

  /// 本地创建时间戳
  final DateTime createdAt;

  /// === 用户与租户隔离 ===
  final String tenantId;
  final String userId;

  /// === 缓存时间戳（毫秒级） ===
  /// 注意：此字段由 Mapper 显式设置，不使用默认值以避免类加载时固定时间戳
  final int cachedAt;
  const Message({
    required this.messageId,
    this.clientMessageId,
    required this.chatId,
    required this.type,
    required this.status,
    required this.content,
    required this.senderId,
    required this.senderName,
    this.senderAvatar,
    required this.sentAt,
    this.sequence,
    required this.isOutgoing,
    this.extraJson,
    this.quoteInfoJson,
    required this.createdAt,
    required this.tenantId,
    required this.userId,
    required this.cachedAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['message_id'] = Variable<String>(messageId);
    if (!nullToAbsent || clientMessageId != null) {
      map['client_message_id'] = Variable<String>(clientMessageId);
    }
    map['chat_id'] = Variable<String>(chatId);
    {
      map['type'] = Variable<int>($MessagesTable.$convertertype.toSql(type));
    }
    {
      map['status'] = Variable<int>(
        $MessagesTable.$converterstatus.toSql(status),
      );
    }
    map['content'] = Variable<String>(content);
    map['sender_id'] = Variable<String>(senderId);
    map['sender_name'] = Variable<String>(senderName);
    if (!nullToAbsent || senderAvatar != null) {
      map['sender_avatar'] = Variable<String>(senderAvatar);
    }
    map['sent_at'] = Variable<DateTime>(sentAt);
    if (!nullToAbsent || sequence != null) {
      map['sequence'] = Variable<String>(sequence);
    }
    map['is_outgoing'] = Variable<bool>(isOutgoing);
    if (!nullToAbsent || extraJson != null) {
      map['extra_json'] = Variable<String>(extraJson);
    }
    if (!nullToAbsent || quoteInfoJson != null) {
      map['quote_info_json'] = Variable<String>(quoteInfoJson);
    }
    map['created_at'] = Variable<DateTime>(createdAt);
    map['tenant_id'] = Variable<String>(tenantId);
    map['user_id'] = Variable<String>(userId);
    map['cached_at'] = Variable<int>(cachedAt);
    return map;
  }

  MessagesCompanion toCompanion(bool nullToAbsent) {
    return MessagesCompanion(
      messageId: Value(messageId),
      clientMessageId: clientMessageId == null && nullToAbsent
          ? const Value.absent()
          : Value(clientMessageId),
      chatId: Value(chatId),
      type: Value(type),
      status: Value(status),
      content: Value(content),
      senderId: Value(senderId),
      senderName: Value(senderName),
      senderAvatar: senderAvatar == null && nullToAbsent
          ? const Value.absent()
          : Value(senderAvatar),
      sentAt: Value(sentAt),
      sequence: sequence == null && nullToAbsent
          ? const Value.absent()
          : Value(sequence),
      isOutgoing: Value(isOutgoing),
      extraJson: extraJson == null && nullToAbsent
          ? const Value.absent()
          : Value(extraJson),
      quoteInfoJson: quoteInfoJson == null && nullToAbsent
          ? const Value.absent()
          : Value(quoteInfoJson),
      createdAt: Value(createdAt),
      tenantId: Value(tenantId),
      userId: Value(userId),
      cachedAt: Value(cachedAt),
    );
  }

  factory Message.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return Message(
      messageId: serializer.fromJson<String>(json['messageId']),
      clientMessageId: serializer.fromJson<String?>(json['clientMessageId']),
      chatId: serializer.fromJson<String>(json['chatId']),
      type: $MessagesTable.$convertertype.fromJson(
        serializer.fromJson<int>(json['type']),
      ),
      status: $MessagesTable.$converterstatus.fromJson(
        serializer.fromJson<int>(json['status']),
      ),
      content: serializer.fromJson<String>(json['content']),
      senderId: serializer.fromJson<String>(json['senderId']),
      senderName: serializer.fromJson<String>(json['senderName']),
      senderAvatar: serializer.fromJson<String?>(json['senderAvatar']),
      sentAt: serializer.fromJson<DateTime>(json['sentAt']),
      sequence: serializer.fromJson<String?>(json['sequence']),
      isOutgoing: serializer.fromJson<bool>(json['isOutgoing']),
      extraJson: serializer.fromJson<String?>(json['extraJson']),
      quoteInfoJson: serializer.fromJson<String?>(json['quoteInfoJson']),
      createdAt: serializer.fromJson<DateTime>(json['createdAt']),
      tenantId: serializer.fromJson<String>(json['tenantId']),
      userId: serializer.fromJson<String>(json['userId']),
      cachedAt: serializer.fromJson<int>(json['cachedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'messageId': serializer.toJson<String>(messageId),
      'clientMessageId': serializer.toJson<String?>(clientMessageId),
      'chatId': serializer.toJson<String>(chatId),
      'type': serializer.toJson<int>(
        $MessagesTable.$convertertype.toJson(type),
      ),
      'status': serializer.toJson<int>(
        $MessagesTable.$converterstatus.toJson(status),
      ),
      'content': serializer.toJson<String>(content),
      'senderId': serializer.toJson<String>(senderId),
      'senderName': serializer.toJson<String>(senderName),
      'senderAvatar': serializer.toJson<String?>(senderAvatar),
      'sentAt': serializer.toJson<DateTime>(sentAt),
      'sequence': serializer.toJson<String?>(sequence),
      'isOutgoing': serializer.toJson<bool>(isOutgoing),
      'extraJson': serializer.toJson<String?>(extraJson),
      'quoteInfoJson': serializer.toJson<String?>(quoteInfoJson),
      'createdAt': serializer.toJson<DateTime>(createdAt),
      'tenantId': serializer.toJson<String>(tenantId),
      'userId': serializer.toJson<String>(userId),
      'cachedAt': serializer.toJson<int>(cachedAt),
    };
  }

  Message copyWith({
    String? messageId,
    Value<String?> clientMessageId = const Value.absent(),
    String? chatId,
    MessageTypeDb? type,
    MessageStatusDb? status,
    String? content,
    String? senderId,
    String? senderName,
    Value<String?> senderAvatar = const Value.absent(),
    DateTime? sentAt,
    Value<String?> sequence = const Value.absent(),
    bool? isOutgoing,
    Value<String?> extraJson = const Value.absent(),
    Value<String?> quoteInfoJson = const Value.absent(),
    DateTime? createdAt,
    String? tenantId,
    String? userId,
    int? cachedAt,
  }) => Message(
    messageId: messageId ?? this.messageId,
    clientMessageId: clientMessageId.present
        ? clientMessageId.value
        : this.clientMessageId,
    chatId: chatId ?? this.chatId,
    type: type ?? this.type,
    status: status ?? this.status,
    content: content ?? this.content,
    senderId: senderId ?? this.senderId,
    senderName: senderName ?? this.senderName,
    senderAvatar: senderAvatar.present ? senderAvatar.value : this.senderAvatar,
    sentAt: sentAt ?? this.sentAt,
    sequence: sequence.present ? sequence.value : this.sequence,
    isOutgoing: isOutgoing ?? this.isOutgoing,
    extraJson: extraJson.present ? extraJson.value : this.extraJson,
    quoteInfoJson: quoteInfoJson.present
        ? quoteInfoJson.value
        : this.quoteInfoJson,
    createdAt: createdAt ?? this.createdAt,
    tenantId: tenantId ?? this.tenantId,
    userId: userId ?? this.userId,
    cachedAt: cachedAt ?? this.cachedAt,
  );
  Message copyWithCompanion(MessagesCompanion data) {
    return Message(
      messageId: data.messageId.present ? data.messageId.value : this.messageId,
      clientMessageId: data.clientMessageId.present
          ? data.clientMessageId.value
          : this.clientMessageId,
      chatId: data.chatId.present ? data.chatId.value : this.chatId,
      type: data.type.present ? data.type.value : this.type,
      status: data.status.present ? data.status.value : this.status,
      content: data.content.present ? data.content.value : this.content,
      senderId: data.senderId.present ? data.senderId.value : this.senderId,
      senderName: data.senderName.present
          ? data.senderName.value
          : this.senderName,
      senderAvatar: data.senderAvatar.present
          ? data.senderAvatar.value
          : this.senderAvatar,
      sentAt: data.sentAt.present ? data.sentAt.value : this.sentAt,
      sequence: data.sequence.present ? data.sequence.value : this.sequence,
      isOutgoing: data.isOutgoing.present
          ? data.isOutgoing.value
          : this.isOutgoing,
      extraJson: data.extraJson.present ? data.extraJson.value : this.extraJson,
      quoteInfoJson: data.quoteInfoJson.present
          ? data.quoteInfoJson.value
          : this.quoteInfoJson,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
      tenantId: data.tenantId.present ? data.tenantId.value : this.tenantId,
      userId: data.userId.present ? data.userId.value : this.userId,
      cachedAt: data.cachedAt.present ? data.cachedAt.value : this.cachedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('Message(')
          ..write('messageId: $messageId, ')
          ..write('clientMessageId: $clientMessageId, ')
          ..write('chatId: $chatId, ')
          ..write('type: $type, ')
          ..write('status: $status, ')
          ..write('content: $content, ')
          ..write('senderId: $senderId, ')
          ..write('senderName: $senderName, ')
          ..write('senderAvatar: $senderAvatar, ')
          ..write('sentAt: $sentAt, ')
          ..write('sequence: $sequence, ')
          ..write('isOutgoing: $isOutgoing, ')
          ..write('extraJson: $extraJson, ')
          ..write('quoteInfoJson: $quoteInfoJson, ')
          ..write('createdAt: $createdAt, ')
          ..write('tenantId: $tenantId, ')
          ..write('userId: $userId, ')
          ..write('cachedAt: $cachedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    messageId,
    clientMessageId,
    chatId,
    type,
    status,
    content,
    senderId,
    senderName,
    senderAvatar,
    sentAt,
    sequence,
    isOutgoing,
    extraJson,
    quoteInfoJson,
    createdAt,
    tenantId,
    userId,
    cachedAt,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is Message &&
          other.messageId == this.messageId &&
          other.clientMessageId == this.clientMessageId &&
          other.chatId == this.chatId &&
          other.type == this.type &&
          other.status == this.status &&
          other.content == this.content &&
          other.senderId == this.senderId &&
          other.senderName == this.senderName &&
          other.senderAvatar == this.senderAvatar &&
          other.sentAt == this.sentAt &&
          other.sequence == this.sequence &&
          other.isOutgoing == this.isOutgoing &&
          other.extraJson == this.extraJson &&
          other.quoteInfoJson == this.quoteInfoJson &&
          other.createdAt == this.createdAt &&
          other.tenantId == this.tenantId &&
          other.userId == this.userId &&
          other.cachedAt == this.cachedAt);
}

class MessagesCompanion extends UpdateCompanion<Message> {
  final Value<String> messageId;
  final Value<String?> clientMessageId;
  final Value<String> chatId;
  final Value<MessageTypeDb> type;
  final Value<MessageStatusDb> status;
  final Value<String> content;
  final Value<String> senderId;
  final Value<String> senderName;
  final Value<String?> senderAvatar;
  final Value<DateTime> sentAt;
  final Value<String?> sequence;
  final Value<bool> isOutgoing;
  final Value<String?> extraJson;
  final Value<String?> quoteInfoJson;
  final Value<DateTime> createdAt;
  final Value<String> tenantId;
  final Value<String> userId;
  final Value<int> cachedAt;
  final Value<int> rowid;
  const MessagesCompanion({
    this.messageId = const Value.absent(),
    this.clientMessageId = const Value.absent(),
    this.chatId = const Value.absent(),
    this.type = const Value.absent(),
    this.status = const Value.absent(),
    this.content = const Value.absent(),
    this.senderId = const Value.absent(),
    this.senderName = const Value.absent(),
    this.senderAvatar = const Value.absent(),
    this.sentAt = const Value.absent(),
    this.sequence = const Value.absent(),
    this.isOutgoing = const Value.absent(),
    this.extraJson = const Value.absent(),
    this.quoteInfoJson = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.tenantId = const Value.absent(),
    this.userId = const Value.absent(),
    this.cachedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  MessagesCompanion.insert({
    required String messageId,
    this.clientMessageId = const Value.absent(),
    required String chatId,
    required MessageTypeDb type,
    required MessageStatusDb status,
    required String content,
    required String senderId,
    required String senderName,
    this.senderAvatar = const Value.absent(),
    required DateTime sentAt,
    this.sequence = const Value.absent(),
    required bool isOutgoing,
    this.extraJson = const Value.absent(),
    this.quoteInfoJson = const Value.absent(),
    required DateTime createdAt,
    this.tenantId = const Value.absent(),
    this.userId = const Value.absent(),
    required int cachedAt,
    this.rowid = const Value.absent(),
  }) : messageId = Value(messageId),
       chatId = Value(chatId),
       type = Value(type),
       status = Value(status),
       content = Value(content),
       senderId = Value(senderId),
       senderName = Value(senderName),
       sentAt = Value(sentAt),
       isOutgoing = Value(isOutgoing),
       createdAt = Value(createdAt),
       cachedAt = Value(cachedAt);
  static Insertable<Message> custom({
    Expression<String>? messageId,
    Expression<String>? clientMessageId,
    Expression<String>? chatId,
    Expression<int>? type,
    Expression<int>? status,
    Expression<String>? content,
    Expression<String>? senderId,
    Expression<String>? senderName,
    Expression<String>? senderAvatar,
    Expression<DateTime>? sentAt,
    Expression<String>? sequence,
    Expression<bool>? isOutgoing,
    Expression<String>? extraJson,
    Expression<String>? quoteInfoJson,
    Expression<DateTime>? createdAt,
    Expression<String>? tenantId,
    Expression<String>? userId,
    Expression<int>? cachedAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (messageId != null) 'message_id': messageId,
      if (clientMessageId != null) 'client_message_id': clientMessageId,
      if (chatId != null) 'chat_id': chatId,
      if (type != null) 'type': type,
      if (status != null) 'status': status,
      if (content != null) 'content': content,
      if (senderId != null) 'sender_id': senderId,
      if (senderName != null) 'sender_name': senderName,
      if (senderAvatar != null) 'sender_avatar': senderAvatar,
      if (sentAt != null) 'sent_at': sentAt,
      if (sequence != null) 'sequence': sequence,
      if (isOutgoing != null) 'is_outgoing': isOutgoing,
      if (extraJson != null) 'extra_json': extraJson,
      if (quoteInfoJson != null) 'quote_info_json': quoteInfoJson,
      if (createdAt != null) 'created_at': createdAt,
      if (tenantId != null) 'tenant_id': tenantId,
      if (userId != null) 'user_id': userId,
      if (cachedAt != null) 'cached_at': cachedAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  MessagesCompanion copyWith({
    Value<String>? messageId,
    Value<String?>? clientMessageId,
    Value<String>? chatId,
    Value<MessageTypeDb>? type,
    Value<MessageStatusDb>? status,
    Value<String>? content,
    Value<String>? senderId,
    Value<String>? senderName,
    Value<String?>? senderAvatar,
    Value<DateTime>? sentAt,
    Value<String?>? sequence,
    Value<bool>? isOutgoing,
    Value<String?>? extraJson,
    Value<String?>? quoteInfoJson,
    Value<DateTime>? createdAt,
    Value<String>? tenantId,
    Value<String>? userId,
    Value<int>? cachedAt,
    Value<int>? rowid,
  }) {
    return MessagesCompanion(
      messageId: messageId ?? this.messageId,
      clientMessageId: clientMessageId ?? this.clientMessageId,
      chatId: chatId ?? this.chatId,
      type: type ?? this.type,
      status: status ?? this.status,
      content: content ?? this.content,
      senderId: senderId ?? this.senderId,
      senderName: senderName ?? this.senderName,
      senderAvatar: senderAvatar ?? this.senderAvatar,
      sentAt: sentAt ?? this.sentAt,
      sequence: sequence ?? this.sequence,
      isOutgoing: isOutgoing ?? this.isOutgoing,
      extraJson: extraJson ?? this.extraJson,
      quoteInfoJson: quoteInfoJson ?? this.quoteInfoJson,
      createdAt: createdAt ?? this.createdAt,
      tenantId: tenantId ?? this.tenantId,
      userId: userId ?? this.userId,
      cachedAt: cachedAt ?? this.cachedAt,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (messageId.present) {
      map['message_id'] = Variable<String>(messageId.value);
    }
    if (clientMessageId.present) {
      map['client_message_id'] = Variable<String>(clientMessageId.value);
    }
    if (chatId.present) {
      map['chat_id'] = Variable<String>(chatId.value);
    }
    if (type.present) {
      map['type'] = Variable<int>(
        $MessagesTable.$convertertype.toSql(type.value),
      );
    }
    if (status.present) {
      map['status'] = Variable<int>(
        $MessagesTable.$converterstatus.toSql(status.value),
      );
    }
    if (content.present) {
      map['content'] = Variable<String>(content.value);
    }
    if (senderId.present) {
      map['sender_id'] = Variable<String>(senderId.value);
    }
    if (senderName.present) {
      map['sender_name'] = Variable<String>(senderName.value);
    }
    if (senderAvatar.present) {
      map['sender_avatar'] = Variable<String>(senderAvatar.value);
    }
    if (sentAt.present) {
      map['sent_at'] = Variable<DateTime>(sentAt.value);
    }
    if (sequence.present) {
      map['sequence'] = Variable<String>(sequence.value);
    }
    if (isOutgoing.present) {
      map['is_outgoing'] = Variable<bool>(isOutgoing.value);
    }
    if (extraJson.present) {
      map['extra_json'] = Variable<String>(extraJson.value);
    }
    if (quoteInfoJson.present) {
      map['quote_info_json'] = Variable<String>(quoteInfoJson.value);
    }
    if (createdAt.present) {
      map['created_at'] = Variable<DateTime>(createdAt.value);
    }
    if (tenantId.present) {
      map['tenant_id'] = Variable<String>(tenantId.value);
    }
    if (userId.present) {
      map['user_id'] = Variable<String>(userId.value);
    }
    if (cachedAt.present) {
      map['cached_at'] = Variable<int>(cachedAt.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('MessagesCompanion(')
          ..write('messageId: $messageId, ')
          ..write('clientMessageId: $clientMessageId, ')
          ..write('chatId: $chatId, ')
          ..write('type: $type, ')
          ..write('status: $status, ')
          ..write('content: $content, ')
          ..write('senderId: $senderId, ')
          ..write('senderName: $senderName, ')
          ..write('senderAvatar: $senderAvatar, ')
          ..write('sentAt: $sentAt, ')
          ..write('sequence: $sequence, ')
          ..write('isOutgoing: $isOutgoing, ')
          ..write('extraJson: $extraJson, ')
          ..write('quoteInfoJson: $quoteInfoJson, ')
          ..write('createdAt: $createdAt, ')
          ..write('tenantId: $tenantId, ')
          ..write('userId: $userId, ')
          ..write('cachedAt: $cachedAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $ConversationsTable extends Conversations
    with TableInfo<$ConversationsTable, Conversation> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $ConversationsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _chatIdMeta = const VerificationMeta('chatId');
  @override
  late final GeneratedColumn<String> chatId = GeneratedColumn<String>(
    'chat_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  @override
  late final GeneratedColumnWithTypeConverter<ConversationTypeDb, int> type =
      GeneratedColumn<int>(
        'type',
        aliasedName,
        false,
        type: DriftSqlType.int,
        requiredDuringInsert: true,
      ).withConverter<ConversationTypeDb>($ConversationsTable.$convertertype);
  static const VerificationMeta _targetNameMeta = const VerificationMeta(
    'targetName',
  );
  @override
  late final GeneratedColumn<String> targetName = GeneratedColumn<String>(
    'target_name',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _targetAvatarMeta = const VerificationMeta(
    'targetAvatar',
  );
  @override
  late final GeneratedColumn<String> targetAvatar = GeneratedColumn<String>(
    'target_avatar',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _targetIdMeta = const VerificationMeta(
    'targetId',
  );
  @override
  late final GeneratedColumn<String> targetId = GeneratedColumn<String>(
    'target_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _lastMessageIdMeta = const VerificationMeta(
    'lastMessageId',
  );
  @override
  late final GeneratedColumn<String> lastMessageId = GeneratedColumn<String>(
    'last_message_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _lastMessageSequenceMeta =
      const VerificationMeta('lastMessageSequence');
  @override
  late final GeneratedColumn<String> lastMessageSequence =
      GeneratedColumn<String>(
        'last_message_sequence',
        aliasedName,
        true,
        type: DriftSqlType.string,
        requiredDuringInsert: false,
      );
  static const VerificationMeta _lastReadSequenceMeta = const VerificationMeta(
    'lastReadSequence',
  );
  @override
  late final GeneratedColumn<String> lastReadSequence = GeneratedColumn<String>(
    'last_read_sequence',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _lastMessagePreviewMeta =
      const VerificationMeta('lastMessagePreview');
  @override
  late final GeneratedColumn<String> lastMessagePreview =
      GeneratedColumn<String>(
        'last_message_preview',
        aliasedName,
        false,
        type: DriftSqlType.string,
        requiredDuringInsert: true,
      );
  static const VerificationMeta _lastMessageTypeMeta = const VerificationMeta(
    'lastMessageType',
  );
  @override
  late final GeneratedColumn<String> lastMessageType = GeneratedColumn<String>(
    'last_message_type',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _lastMessageSenderNameMeta =
      const VerificationMeta('lastMessageSenderName');
  @override
  late final GeneratedColumn<String> lastMessageSenderName =
      GeneratedColumn<String>(
        'last_message_sender_name',
        aliasedName,
        true,
        type: DriftSqlType.string,
        requiredDuringInsert: false,
      );
  static const VerificationMeta _lastMessageIsSelfMeta = const VerificationMeta(
    'lastMessageIsSelf',
  );
  @override
  late final GeneratedColumn<bool> lastMessageIsSelf = GeneratedColumn<bool>(
    'last_message_is_self',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("last_message_is_self" IN (0, 1))',
    ),
    defaultValue: const Constant(false),
  );
  static const VerificationMeta _lastMessageStatusMeta = const VerificationMeta(
    'lastMessageStatus',
  );
  @override
  late final GeneratedColumn<String> lastMessageStatus =
      GeneratedColumn<String>(
        'last_message_status',
        aliasedName,
        false,
        type: DriftSqlType.string,
        requiredDuringInsert: false,
        defaultValue: const Constant('sent'),
      );
  static const VerificationMeta _lastMessageHasAtMeMeta =
      const VerificationMeta('lastMessageHasAtMe');
  @override
  late final GeneratedColumn<bool> lastMessageHasAtMe = GeneratedColumn<bool>(
    'last_message_has_at_me',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("last_message_has_at_me" IN (0, 1))',
    ),
    defaultValue: const Constant(false),
  );
  static const VerificationMeta _lastMessageTimeMeta = const VerificationMeta(
    'lastMessageTime',
  );
  @override
  late final GeneratedColumn<DateTime> lastMessageTime =
      GeneratedColumn<DateTime>(
        'last_message_time',
        aliasedName,
        false,
        type: DriftSqlType.dateTime,
        requiredDuringInsert: true,
      );
  static const VerificationMeta _unreadCountMeta = const VerificationMeta(
    'unreadCount',
  );
  @override
  late final GeneratedColumn<int> unreadCount = GeneratedColumn<int>(
    'unread_count',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  static const VerificationMeta _isPinnedMeta = const VerificationMeta(
    'isPinned',
  );
  @override
  late final GeneratedColumn<bool> isPinned = GeneratedColumn<bool>(
    'is_pinned',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("is_pinned" IN (0, 1))',
    ),
    defaultValue: const Constant(false),
  );
  static const VerificationMeta _isMutedMeta = const VerificationMeta(
    'isMuted',
  );
  @override
  late final GeneratedColumn<bool> isMuted = GeneratedColumn<bool>(
    'is_muted',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("is_muted" IN (0, 1))',
    ),
    defaultValue: const Constant(false),
  );
  static const VerificationMeta _updatedAtMeta = const VerificationMeta(
    'updatedAt',
  );
  @override
  late final GeneratedColumn<DateTime> updatedAt = GeneratedColumn<DateTime>(
    'updated_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _tenantIdMeta = const VerificationMeta(
    'tenantId',
  );
  @override
  late final GeneratedColumn<String> tenantId = GeneratedColumn<String>(
    'tenant_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant(''),
  );
  static const VerificationMeta _userIdMeta = const VerificationMeta('userId');
  @override
  late final GeneratedColumn<String> userId = GeneratedColumn<String>(
    'user_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant(''),
  );
  static const VerificationMeta _cachedAtMeta = const VerificationMeta(
    'cachedAt',
  );
  @override
  late final GeneratedColumn<int> cachedAt = GeneratedColumn<int>(
    'cached_at',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _groupMemberCountMeta = const VerificationMeta(
    'groupMemberCount',
  );
  @override
  late final GeneratedColumn<int> groupMemberCount = GeneratedColumn<int>(
    'group_member_count',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  static const VerificationMeta _groupMemberStatusMeta = const VerificationMeta(
    'groupMemberStatus',
  );
  @override
  late final GeneratedColumn<int> groupMemberStatus = GeneratedColumn<int>(
    'group_member_status',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _groupMemberAvatarsJsonMeta =
      const VerificationMeta('groupMemberAvatarsJson');
  @override
  late final GeneratedColumn<String> groupMemberAvatarsJson =
      GeneratedColumn<String>(
        'group_member_avatars_json',
        aliasedName,
        true,
        type: DriftSqlType.string,
        requiredDuringInsert: false,
      );
  static const VerificationMeta _groupMemberItemsJsonMeta =
      const VerificationMeta('groupMemberItemsJson');
  @override
  late final GeneratedColumn<String> groupMemberItemsJson =
      GeneratedColumn<String>(
        'group_member_items_json',
        aliasedName,
        true,
        type: DriftSqlType.string,
        requiredDuringInsert: false,
      );
  @override
  List<GeneratedColumn> get $columns => [
    chatId,
    type,
    targetName,
    targetAvatar,
    targetId,
    lastMessageId,
    lastMessageSequence,
    lastReadSequence,
    lastMessagePreview,
    lastMessageType,
    lastMessageSenderName,
    lastMessageIsSelf,
    lastMessageStatus,
    lastMessageHasAtMe,
    lastMessageTime,
    unreadCount,
    isPinned,
    isMuted,
    updatedAt,
    tenantId,
    userId,
    cachedAt,
    groupMemberCount,
    groupMemberStatus,
    groupMemberAvatarsJson,
    groupMemberItemsJson,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'conversations';
  @override
  VerificationContext validateIntegrity(
    Insertable<Conversation> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('chat_id')) {
      context.handle(
        _chatIdMeta,
        chatId.isAcceptableOrUnknown(data['chat_id']!, _chatIdMeta),
      );
    } else if (isInserting) {
      context.missing(_chatIdMeta);
    }
    if (data.containsKey('target_name')) {
      context.handle(
        _targetNameMeta,
        targetName.isAcceptableOrUnknown(data['target_name']!, _targetNameMeta),
      );
    } else if (isInserting) {
      context.missing(_targetNameMeta);
    }
    if (data.containsKey('target_avatar')) {
      context.handle(
        _targetAvatarMeta,
        targetAvatar.isAcceptableOrUnknown(
          data['target_avatar']!,
          _targetAvatarMeta,
        ),
      );
    }
    if (data.containsKey('target_id')) {
      context.handle(
        _targetIdMeta,
        targetId.isAcceptableOrUnknown(data['target_id']!, _targetIdMeta),
      );
    }
    if (data.containsKey('last_message_id')) {
      context.handle(
        _lastMessageIdMeta,
        lastMessageId.isAcceptableOrUnknown(
          data['last_message_id']!,
          _lastMessageIdMeta,
        ),
      );
    }
    if (data.containsKey('last_message_sequence')) {
      context.handle(
        _lastMessageSequenceMeta,
        lastMessageSequence.isAcceptableOrUnknown(
          data['last_message_sequence']!,
          _lastMessageSequenceMeta,
        ),
      );
    }
    if (data.containsKey('last_read_sequence')) {
      context.handle(
        _lastReadSequenceMeta,
        lastReadSequence.isAcceptableOrUnknown(
          data['last_read_sequence']!,
          _lastReadSequenceMeta,
        ),
      );
    }
    if (data.containsKey('last_message_preview')) {
      context.handle(
        _lastMessagePreviewMeta,
        lastMessagePreview.isAcceptableOrUnknown(
          data['last_message_preview']!,
          _lastMessagePreviewMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_lastMessagePreviewMeta);
    }
    if (data.containsKey('last_message_type')) {
      context.handle(
        _lastMessageTypeMeta,
        lastMessageType.isAcceptableOrUnknown(
          data['last_message_type']!,
          _lastMessageTypeMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_lastMessageTypeMeta);
    }
    if (data.containsKey('last_message_sender_name')) {
      context.handle(
        _lastMessageSenderNameMeta,
        lastMessageSenderName.isAcceptableOrUnknown(
          data['last_message_sender_name']!,
          _lastMessageSenderNameMeta,
        ),
      );
    }
    if (data.containsKey('last_message_is_self')) {
      context.handle(
        _lastMessageIsSelfMeta,
        lastMessageIsSelf.isAcceptableOrUnknown(
          data['last_message_is_self']!,
          _lastMessageIsSelfMeta,
        ),
      );
    }
    if (data.containsKey('last_message_status')) {
      context.handle(
        _lastMessageStatusMeta,
        lastMessageStatus.isAcceptableOrUnknown(
          data['last_message_status']!,
          _lastMessageStatusMeta,
        ),
      );
    }
    if (data.containsKey('last_message_has_at_me')) {
      context.handle(
        _lastMessageHasAtMeMeta,
        lastMessageHasAtMe.isAcceptableOrUnknown(
          data['last_message_has_at_me']!,
          _lastMessageHasAtMeMeta,
        ),
      );
    }
    if (data.containsKey('last_message_time')) {
      context.handle(
        _lastMessageTimeMeta,
        lastMessageTime.isAcceptableOrUnknown(
          data['last_message_time']!,
          _lastMessageTimeMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_lastMessageTimeMeta);
    }
    if (data.containsKey('unread_count')) {
      context.handle(
        _unreadCountMeta,
        unreadCount.isAcceptableOrUnknown(
          data['unread_count']!,
          _unreadCountMeta,
        ),
      );
    }
    if (data.containsKey('is_pinned')) {
      context.handle(
        _isPinnedMeta,
        isPinned.isAcceptableOrUnknown(data['is_pinned']!, _isPinnedMeta),
      );
    }
    if (data.containsKey('is_muted')) {
      context.handle(
        _isMutedMeta,
        isMuted.isAcceptableOrUnknown(data['is_muted']!, _isMutedMeta),
      );
    }
    if (data.containsKey('updated_at')) {
      context.handle(
        _updatedAtMeta,
        updatedAt.isAcceptableOrUnknown(data['updated_at']!, _updatedAtMeta),
      );
    } else if (isInserting) {
      context.missing(_updatedAtMeta);
    }
    if (data.containsKey('tenant_id')) {
      context.handle(
        _tenantIdMeta,
        tenantId.isAcceptableOrUnknown(data['tenant_id']!, _tenantIdMeta),
      );
    }
    if (data.containsKey('user_id')) {
      context.handle(
        _userIdMeta,
        userId.isAcceptableOrUnknown(data['user_id']!, _userIdMeta),
      );
    }
    if (data.containsKey('cached_at')) {
      context.handle(
        _cachedAtMeta,
        cachedAt.isAcceptableOrUnknown(data['cached_at']!, _cachedAtMeta),
      );
    } else if (isInserting) {
      context.missing(_cachedAtMeta);
    }
    if (data.containsKey('group_member_count')) {
      context.handle(
        _groupMemberCountMeta,
        groupMemberCount.isAcceptableOrUnknown(
          data['group_member_count']!,
          _groupMemberCountMeta,
        ),
      );
    }
    if (data.containsKey('group_member_status')) {
      context.handle(
        _groupMemberStatusMeta,
        groupMemberStatus.isAcceptableOrUnknown(
          data['group_member_status']!,
          _groupMemberStatusMeta,
        ),
      );
    }
    if (data.containsKey('group_member_avatars_json')) {
      context.handle(
        _groupMemberAvatarsJsonMeta,
        groupMemberAvatarsJson.isAcceptableOrUnknown(
          data['group_member_avatars_json']!,
          _groupMemberAvatarsJsonMeta,
        ),
      );
    }
    if (data.containsKey('group_member_items_json')) {
      context.handle(
        _groupMemberItemsJsonMeta,
        groupMemberItemsJson.isAcceptableOrUnknown(
          data['group_member_items_json']!,
          _groupMemberItemsJsonMeta,
        ),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {tenantId, userId, chatId};
  @override
  Conversation map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return Conversation(
      chatId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}chat_id'],
      )!,
      type: $ConversationsTable.$convertertype.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.int,
          data['${effectivePrefix}type'],
        )!,
      ),
      targetName: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}target_name'],
      )!,
      targetAvatar: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}target_avatar'],
      ),
      targetId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}target_id'],
      ),
      lastMessageId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}last_message_id'],
      ),
      lastMessageSequence: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}last_message_sequence'],
      ),
      lastReadSequence: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}last_read_sequence'],
      ),
      lastMessagePreview: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}last_message_preview'],
      )!,
      lastMessageType: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}last_message_type'],
      )!,
      lastMessageSenderName: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}last_message_sender_name'],
      ),
      lastMessageIsSelf: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}last_message_is_self'],
      )!,
      lastMessageStatus: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}last_message_status'],
      )!,
      lastMessageHasAtMe: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}last_message_has_at_me'],
      )!,
      lastMessageTime: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}last_message_time'],
      )!,
      unreadCount: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}unread_count'],
      )!,
      isPinned: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}is_pinned'],
      )!,
      isMuted: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}is_muted'],
      )!,
      updatedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}updated_at'],
      )!,
      tenantId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}tenant_id'],
      )!,
      userId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}user_id'],
      )!,
      cachedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}cached_at'],
      )!,
      groupMemberCount: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}group_member_count'],
      )!,
      groupMemberStatus: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}group_member_status'],
      ),
      groupMemberAvatarsJson: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}group_member_avatars_json'],
      ),
      groupMemberItemsJson: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}group_member_items_json'],
      ),
    );
  }

  @override
  $ConversationsTable createAlias(String alias) {
    return $ConversationsTable(attachedDatabase, alias);
  }

  static JsonTypeConverter2<ConversationTypeDb, int, int> $convertertype =
      const EnumIndexConverter<ConversationTypeDb>(ConversationTypeDb.values);
}

class Conversation extends DataClass implements Insertable<Conversation> {
  /// 主键，会话ID
  final String chatId;

  /// 会话类型
  final ConversationTypeDb type;

  /// 会话名称
  final String targetName;

  /// 会话头像URL
  final String? targetAvatar;

  /// 对方用户ID（单聊时的 targetId）
  final String? targetId;

  /// 最后一条消息ID
  final String? lastMessageId;

  /// 最后一条消息序列号
  final String? lastMessageSequence;

  /// 最后已读序列号
  final String? lastReadSequence;

  /// 最后一条消息预览文本
  final String lastMessagePreview;

  /// 最后一条消息类型（存储为字符串名称）
  final String lastMessageType;

  /// 最后一条消息发送者名称
  final String? lastMessageSenderName;

  /// 最后一条消息是否自己发送
  final bool lastMessageIsSelf;

  /// 最后一条消息状态（存储为字符串名称）
  final String lastMessageStatus;

  /// 是否有 @我
  final bool lastMessageHasAtMe;

  /// 最后一条消息时间
  final DateTime lastMessageTime;

  /// 未读数
  final int unreadCount;

  /// 是否置顶
  final bool isPinned;

  /// 是否免打扰
  final bool isMuted;

  /// 更新时间
  final DateTime updatedAt;

  /// === 用户与租户隔离 ===
  final String tenantId;
  final String userId;

  /// === 缓存时间戳（毫秒级） ===
  /// 注意：此字段由 Mapper 显式设置，不使用默认值以避免类加载时固定时间戳
  final int cachedAt;

  /// === 群成员数量 ===
  final int groupMemberCount;

  /// === 群成员状态（1=已退出, 2=已被踢, 3=已解散） ===
  final int? groupMemberStatus;

  /// 用于组合群头像的成员头像列表 JSON。
  ///
  /// 冷启动时会话列表直接从本地缓存恢复；若不持久化这些资料，群头像会
  /// 退化为首字母占位符。
  final String? groupMemberAvatarsJson;

  /// 用于组合群头像的成员信息 JSON（最多只在 UI 使用前几个成员）。
  final String? groupMemberItemsJson;
  const Conversation({
    required this.chatId,
    required this.type,
    required this.targetName,
    this.targetAvatar,
    this.targetId,
    this.lastMessageId,
    this.lastMessageSequence,
    this.lastReadSequence,
    required this.lastMessagePreview,
    required this.lastMessageType,
    this.lastMessageSenderName,
    required this.lastMessageIsSelf,
    required this.lastMessageStatus,
    required this.lastMessageHasAtMe,
    required this.lastMessageTime,
    required this.unreadCount,
    required this.isPinned,
    required this.isMuted,
    required this.updatedAt,
    required this.tenantId,
    required this.userId,
    required this.cachedAt,
    required this.groupMemberCount,
    this.groupMemberStatus,
    this.groupMemberAvatarsJson,
    this.groupMemberItemsJson,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['chat_id'] = Variable<String>(chatId);
    {
      map['type'] = Variable<int>(
        $ConversationsTable.$convertertype.toSql(type),
      );
    }
    map['target_name'] = Variable<String>(targetName);
    if (!nullToAbsent || targetAvatar != null) {
      map['target_avatar'] = Variable<String>(targetAvatar);
    }
    if (!nullToAbsent || targetId != null) {
      map['target_id'] = Variable<String>(targetId);
    }
    if (!nullToAbsent || lastMessageId != null) {
      map['last_message_id'] = Variable<String>(lastMessageId);
    }
    if (!nullToAbsent || lastMessageSequence != null) {
      map['last_message_sequence'] = Variable<String>(lastMessageSequence);
    }
    if (!nullToAbsent || lastReadSequence != null) {
      map['last_read_sequence'] = Variable<String>(lastReadSequence);
    }
    map['last_message_preview'] = Variable<String>(lastMessagePreview);
    map['last_message_type'] = Variable<String>(lastMessageType);
    if (!nullToAbsent || lastMessageSenderName != null) {
      map['last_message_sender_name'] = Variable<String>(lastMessageSenderName);
    }
    map['last_message_is_self'] = Variable<bool>(lastMessageIsSelf);
    map['last_message_status'] = Variable<String>(lastMessageStatus);
    map['last_message_has_at_me'] = Variable<bool>(lastMessageHasAtMe);
    map['last_message_time'] = Variable<DateTime>(lastMessageTime);
    map['unread_count'] = Variable<int>(unreadCount);
    map['is_pinned'] = Variable<bool>(isPinned);
    map['is_muted'] = Variable<bool>(isMuted);
    map['updated_at'] = Variable<DateTime>(updatedAt);
    map['tenant_id'] = Variable<String>(tenantId);
    map['user_id'] = Variable<String>(userId);
    map['cached_at'] = Variable<int>(cachedAt);
    map['group_member_count'] = Variable<int>(groupMemberCount);
    if (!nullToAbsent || groupMemberStatus != null) {
      map['group_member_status'] = Variable<int>(groupMemberStatus);
    }
    if (!nullToAbsent || groupMemberAvatarsJson != null) {
      map['group_member_avatars_json'] = Variable<String>(
        groupMemberAvatarsJson,
      );
    }
    if (!nullToAbsent || groupMemberItemsJson != null) {
      map['group_member_items_json'] = Variable<String>(groupMemberItemsJson);
    }
    return map;
  }

  ConversationsCompanion toCompanion(bool nullToAbsent) {
    return ConversationsCompanion(
      chatId: Value(chatId),
      type: Value(type),
      targetName: Value(targetName),
      targetAvatar: targetAvatar == null && nullToAbsent
          ? const Value.absent()
          : Value(targetAvatar),
      targetId: targetId == null && nullToAbsent
          ? const Value.absent()
          : Value(targetId),
      lastMessageId: lastMessageId == null && nullToAbsent
          ? const Value.absent()
          : Value(lastMessageId),
      lastMessageSequence: lastMessageSequence == null && nullToAbsent
          ? const Value.absent()
          : Value(lastMessageSequence),
      lastReadSequence: lastReadSequence == null && nullToAbsent
          ? const Value.absent()
          : Value(lastReadSequence),
      lastMessagePreview: Value(lastMessagePreview),
      lastMessageType: Value(lastMessageType),
      lastMessageSenderName: lastMessageSenderName == null && nullToAbsent
          ? const Value.absent()
          : Value(lastMessageSenderName),
      lastMessageIsSelf: Value(lastMessageIsSelf),
      lastMessageStatus: Value(lastMessageStatus),
      lastMessageHasAtMe: Value(lastMessageHasAtMe),
      lastMessageTime: Value(lastMessageTime),
      unreadCount: Value(unreadCount),
      isPinned: Value(isPinned),
      isMuted: Value(isMuted),
      updatedAt: Value(updatedAt),
      tenantId: Value(tenantId),
      userId: Value(userId),
      cachedAt: Value(cachedAt),
      groupMemberCount: Value(groupMemberCount),
      groupMemberStatus: groupMemberStatus == null && nullToAbsent
          ? const Value.absent()
          : Value(groupMemberStatus),
      groupMemberAvatarsJson: groupMemberAvatarsJson == null && nullToAbsent
          ? const Value.absent()
          : Value(groupMemberAvatarsJson),
      groupMemberItemsJson: groupMemberItemsJson == null && nullToAbsent
          ? const Value.absent()
          : Value(groupMemberItemsJson),
    );
  }

  factory Conversation.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return Conversation(
      chatId: serializer.fromJson<String>(json['chatId']),
      type: $ConversationsTable.$convertertype.fromJson(
        serializer.fromJson<int>(json['type']),
      ),
      targetName: serializer.fromJson<String>(json['targetName']),
      targetAvatar: serializer.fromJson<String?>(json['targetAvatar']),
      targetId: serializer.fromJson<String?>(json['targetId']),
      lastMessageId: serializer.fromJson<String?>(json['lastMessageId']),
      lastMessageSequence: serializer.fromJson<String?>(
        json['lastMessageSequence'],
      ),
      lastReadSequence: serializer.fromJson<String?>(json['lastReadSequence']),
      lastMessagePreview: serializer.fromJson<String>(
        json['lastMessagePreview'],
      ),
      lastMessageType: serializer.fromJson<String>(json['lastMessageType']),
      lastMessageSenderName: serializer.fromJson<String?>(
        json['lastMessageSenderName'],
      ),
      lastMessageIsSelf: serializer.fromJson<bool>(json['lastMessageIsSelf']),
      lastMessageStatus: serializer.fromJson<String>(json['lastMessageStatus']),
      lastMessageHasAtMe: serializer.fromJson<bool>(json['lastMessageHasAtMe']),
      lastMessageTime: serializer.fromJson<DateTime>(json['lastMessageTime']),
      unreadCount: serializer.fromJson<int>(json['unreadCount']),
      isPinned: serializer.fromJson<bool>(json['isPinned']),
      isMuted: serializer.fromJson<bool>(json['isMuted']),
      updatedAt: serializer.fromJson<DateTime>(json['updatedAt']),
      tenantId: serializer.fromJson<String>(json['tenantId']),
      userId: serializer.fromJson<String>(json['userId']),
      cachedAt: serializer.fromJson<int>(json['cachedAt']),
      groupMemberCount: serializer.fromJson<int>(json['groupMemberCount']),
      groupMemberStatus: serializer.fromJson<int?>(json['groupMemberStatus']),
      groupMemberAvatarsJson: serializer.fromJson<String?>(
        json['groupMemberAvatarsJson'],
      ),
      groupMemberItemsJson: serializer.fromJson<String?>(
        json['groupMemberItemsJson'],
      ),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'chatId': serializer.toJson<String>(chatId),
      'type': serializer.toJson<int>(
        $ConversationsTable.$convertertype.toJson(type),
      ),
      'targetName': serializer.toJson<String>(targetName),
      'targetAvatar': serializer.toJson<String?>(targetAvatar),
      'targetId': serializer.toJson<String?>(targetId),
      'lastMessageId': serializer.toJson<String?>(lastMessageId),
      'lastMessageSequence': serializer.toJson<String?>(lastMessageSequence),
      'lastReadSequence': serializer.toJson<String?>(lastReadSequence),
      'lastMessagePreview': serializer.toJson<String>(lastMessagePreview),
      'lastMessageType': serializer.toJson<String>(lastMessageType),
      'lastMessageSenderName': serializer.toJson<String?>(
        lastMessageSenderName,
      ),
      'lastMessageIsSelf': serializer.toJson<bool>(lastMessageIsSelf),
      'lastMessageStatus': serializer.toJson<String>(lastMessageStatus),
      'lastMessageHasAtMe': serializer.toJson<bool>(lastMessageHasAtMe),
      'lastMessageTime': serializer.toJson<DateTime>(lastMessageTime),
      'unreadCount': serializer.toJson<int>(unreadCount),
      'isPinned': serializer.toJson<bool>(isPinned),
      'isMuted': serializer.toJson<bool>(isMuted),
      'updatedAt': serializer.toJson<DateTime>(updatedAt),
      'tenantId': serializer.toJson<String>(tenantId),
      'userId': serializer.toJson<String>(userId),
      'cachedAt': serializer.toJson<int>(cachedAt),
      'groupMemberCount': serializer.toJson<int>(groupMemberCount),
      'groupMemberStatus': serializer.toJson<int?>(groupMemberStatus),
      'groupMemberAvatarsJson': serializer.toJson<String?>(
        groupMemberAvatarsJson,
      ),
      'groupMemberItemsJson': serializer.toJson<String?>(groupMemberItemsJson),
    };
  }

  Conversation copyWith({
    String? chatId,
    ConversationTypeDb? type,
    String? targetName,
    Value<String?> targetAvatar = const Value.absent(),
    Value<String?> targetId = const Value.absent(),
    Value<String?> lastMessageId = const Value.absent(),
    Value<String?> lastMessageSequence = const Value.absent(),
    Value<String?> lastReadSequence = const Value.absent(),
    String? lastMessagePreview,
    String? lastMessageType,
    Value<String?> lastMessageSenderName = const Value.absent(),
    bool? lastMessageIsSelf,
    String? lastMessageStatus,
    bool? lastMessageHasAtMe,
    DateTime? lastMessageTime,
    int? unreadCount,
    bool? isPinned,
    bool? isMuted,
    DateTime? updatedAt,
    String? tenantId,
    String? userId,
    int? cachedAt,
    int? groupMemberCount,
    Value<int?> groupMemberStatus = const Value.absent(),
    Value<String?> groupMemberAvatarsJson = const Value.absent(),
    Value<String?> groupMemberItemsJson = const Value.absent(),
  }) => Conversation(
    chatId: chatId ?? this.chatId,
    type: type ?? this.type,
    targetName: targetName ?? this.targetName,
    targetAvatar: targetAvatar.present ? targetAvatar.value : this.targetAvatar,
    targetId: targetId.present ? targetId.value : this.targetId,
    lastMessageId: lastMessageId.present
        ? lastMessageId.value
        : this.lastMessageId,
    lastMessageSequence: lastMessageSequence.present
        ? lastMessageSequence.value
        : this.lastMessageSequence,
    lastReadSequence: lastReadSequence.present
        ? lastReadSequence.value
        : this.lastReadSequence,
    lastMessagePreview: lastMessagePreview ?? this.lastMessagePreview,
    lastMessageType: lastMessageType ?? this.lastMessageType,
    lastMessageSenderName: lastMessageSenderName.present
        ? lastMessageSenderName.value
        : this.lastMessageSenderName,
    lastMessageIsSelf: lastMessageIsSelf ?? this.lastMessageIsSelf,
    lastMessageStatus: lastMessageStatus ?? this.lastMessageStatus,
    lastMessageHasAtMe: lastMessageHasAtMe ?? this.lastMessageHasAtMe,
    lastMessageTime: lastMessageTime ?? this.lastMessageTime,
    unreadCount: unreadCount ?? this.unreadCount,
    isPinned: isPinned ?? this.isPinned,
    isMuted: isMuted ?? this.isMuted,
    updatedAt: updatedAt ?? this.updatedAt,
    tenantId: tenantId ?? this.tenantId,
    userId: userId ?? this.userId,
    cachedAt: cachedAt ?? this.cachedAt,
    groupMemberCount: groupMemberCount ?? this.groupMemberCount,
    groupMemberStatus: groupMemberStatus.present
        ? groupMemberStatus.value
        : this.groupMemberStatus,
    groupMemberAvatarsJson: groupMemberAvatarsJson.present
        ? groupMemberAvatarsJson.value
        : this.groupMemberAvatarsJson,
    groupMemberItemsJson: groupMemberItemsJson.present
        ? groupMemberItemsJson.value
        : this.groupMemberItemsJson,
  );
  Conversation copyWithCompanion(ConversationsCompanion data) {
    return Conversation(
      chatId: data.chatId.present ? data.chatId.value : this.chatId,
      type: data.type.present ? data.type.value : this.type,
      targetName: data.targetName.present
          ? data.targetName.value
          : this.targetName,
      targetAvatar: data.targetAvatar.present
          ? data.targetAvatar.value
          : this.targetAvatar,
      targetId: data.targetId.present ? data.targetId.value : this.targetId,
      lastMessageId: data.lastMessageId.present
          ? data.lastMessageId.value
          : this.lastMessageId,
      lastMessageSequence: data.lastMessageSequence.present
          ? data.lastMessageSequence.value
          : this.lastMessageSequence,
      lastReadSequence: data.lastReadSequence.present
          ? data.lastReadSequence.value
          : this.lastReadSequence,
      lastMessagePreview: data.lastMessagePreview.present
          ? data.lastMessagePreview.value
          : this.lastMessagePreview,
      lastMessageType: data.lastMessageType.present
          ? data.lastMessageType.value
          : this.lastMessageType,
      lastMessageSenderName: data.lastMessageSenderName.present
          ? data.lastMessageSenderName.value
          : this.lastMessageSenderName,
      lastMessageIsSelf: data.lastMessageIsSelf.present
          ? data.lastMessageIsSelf.value
          : this.lastMessageIsSelf,
      lastMessageStatus: data.lastMessageStatus.present
          ? data.lastMessageStatus.value
          : this.lastMessageStatus,
      lastMessageHasAtMe: data.lastMessageHasAtMe.present
          ? data.lastMessageHasAtMe.value
          : this.lastMessageHasAtMe,
      lastMessageTime: data.lastMessageTime.present
          ? data.lastMessageTime.value
          : this.lastMessageTime,
      unreadCount: data.unreadCount.present
          ? data.unreadCount.value
          : this.unreadCount,
      isPinned: data.isPinned.present ? data.isPinned.value : this.isPinned,
      isMuted: data.isMuted.present ? data.isMuted.value : this.isMuted,
      updatedAt: data.updatedAt.present ? data.updatedAt.value : this.updatedAt,
      tenantId: data.tenantId.present ? data.tenantId.value : this.tenantId,
      userId: data.userId.present ? data.userId.value : this.userId,
      cachedAt: data.cachedAt.present ? data.cachedAt.value : this.cachedAt,
      groupMemberCount: data.groupMemberCount.present
          ? data.groupMemberCount.value
          : this.groupMemberCount,
      groupMemberStatus: data.groupMemberStatus.present
          ? data.groupMemberStatus.value
          : this.groupMemberStatus,
      groupMemberAvatarsJson: data.groupMemberAvatarsJson.present
          ? data.groupMemberAvatarsJson.value
          : this.groupMemberAvatarsJson,
      groupMemberItemsJson: data.groupMemberItemsJson.present
          ? data.groupMemberItemsJson.value
          : this.groupMemberItemsJson,
    );
  }

  @override
  String toString() {
    return (StringBuffer('Conversation(')
          ..write('chatId: $chatId, ')
          ..write('type: $type, ')
          ..write('targetName: $targetName, ')
          ..write('targetAvatar: $targetAvatar, ')
          ..write('targetId: $targetId, ')
          ..write('lastMessageId: $lastMessageId, ')
          ..write('lastMessageSequence: $lastMessageSequence, ')
          ..write('lastReadSequence: $lastReadSequence, ')
          ..write('lastMessagePreview: $lastMessagePreview, ')
          ..write('lastMessageType: $lastMessageType, ')
          ..write('lastMessageSenderName: $lastMessageSenderName, ')
          ..write('lastMessageIsSelf: $lastMessageIsSelf, ')
          ..write('lastMessageStatus: $lastMessageStatus, ')
          ..write('lastMessageHasAtMe: $lastMessageHasAtMe, ')
          ..write('lastMessageTime: $lastMessageTime, ')
          ..write('unreadCount: $unreadCount, ')
          ..write('isPinned: $isPinned, ')
          ..write('isMuted: $isMuted, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('tenantId: $tenantId, ')
          ..write('userId: $userId, ')
          ..write('cachedAt: $cachedAt, ')
          ..write('groupMemberCount: $groupMemberCount, ')
          ..write('groupMemberStatus: $groupMemberStatus, ')
          ..write('groupMemberAvatarsJson: $groupMemberAvatarsJson, ')
          ..write('groupMemberItemsJson: $groupMemberItemsJson')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hashAll([
    chatId,
    type,
    targetName,
    targetAvatar,
    targetId,
    lastMessageId,
    lastMessageSequence,
    lastReadSequence,
    lastMessagePreview,
    lastMessageType,
    lastMessageSenderName,
    lastMessageIsSelf,
    lastMessageStatus,
    lastMessageHasAtMe,
    lastMessageTime,
    unreadCount,
    isPinned,
    isMuted,
    updatedAt,
    tenantId,
    userId,
    cachedAt,
    groupMemberCount,
    groupMemberStatus,
    groupMemberAvatarsJson,
    groupMemberItemsJson,
  ]);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is Conversation &&
          other.chatId == this.chatId &&
          other.type == this.type &&
          other.targetName == this.targetName &&
          other.targetAvatar == this.targetAvatar &&
          other.targetId == this.targetId &&
          other.lastMessageId == this.lastMessageId &&
          other.lastMessageSequence == this.lastMessageSequence &&
          other.lastReadSequence == this.lastReadSequence &&
          other.lastMessagePreview == this.lastMessagePreview &&
          other.lastMessageType == this.lastMessageType &&
          other.lastMessageSenderName == this.lastMessageSenderName &&
          other.lastMessageIsSelf == this.lastMessageIsSelf &&
          other.lastMessageStatus == this.lastMessageStatus &&
          other.lastMessageHasAtMe == this.lastMessageHasAtMe &&
          other.lastMessageTime == this.lastMessageTime &&
          other.unreadCount == this.unreadCount &&
          other.isPinned == this.isPinned &&
          other.isMuted == this.isMuted &&
          other.updatedAt == this.updatedAt &&
          other.tenantId == this.tenantId &&
          other.userId == this.userId &&
          other.cachedAt == this.cachedAt &&
          other.groupMemberCount == this.groupMemberCount &&
          other.groupMemberStatus == this.groupMemberStatus &&
          other.groupMemberAvatarsJson == this.groupMemberAvatarsJson &&
          other.groupMemberItemsJson == this.groupMemberItemsJson);
}

class ConversationsCompanion extends UpdateCompanion<Conversation> {
  final Value<String> chatId;
  final Value<ConversationTypeDb> type;
  final Value<String> targetName;
  final Value<String?> targetAvatar;
  final Value<String?> targetId;
  final Value<String?> lastMessageId;
  final Value<String?> lastMessageSequence;
  final Value<String?> lastReadSequence;
  final Value<String> lastMessagePreview;
  final Value<String> lastMessageType;
  final Value<String?> lastMessageSenderName;
  final Value<bool> lastMessageIsSelf;
  final Value<String> lastMessageStatus;
  final Value<bool> lastMessageHasAtMe;
  final Value<DateTime> lastMessageTime;
  final Value<int> unreadCount;
  final Value<bool> isPinned;
  final Value<bool> isMuted;
  final Value<DateTime> updatedAt;
  final Value<String> tenantId;
  final Value<String> userId;
  final Value<int> cachedAt;
  final Value<int> groupMemberCount;
  final Value<int?> groupMemberStatus;
  final Value<String?> groupMemberAvatarsJson;
  final Value<String?> groupMemberItemsJson;
  final Value<int> rowid;
  const ConversationsCompanion({
    this.chatId = const Value.absent(),
    this.type = const Value.absent(),
    this.targetName = const Value.absent(),
    this.targetAvatar = const Value.absent(),
    this.targetId = const Value.absent(),
    this.lastMessageId = const Value.absent(),
    this.lastMessageSequence = const Value.absent(),
    this.lastReadSequence = const Value.absent(),
    this.lastMessagePreview = const Value.absent(),
    this.lastMessageType = const Value.absent(),
    this.lastMessageSenderName = const Value.absent(),
    this.lastMessageIsSelf = const Value.absent(),
    this.lastMessageStatus = const Value.absent(),
    this.lastMessageHasAtMe = const Value.absent(),
    this.lastMessageTime = const Value.absent(),
    this.unreadCount = const Value.absent(),
    this.isPinned = const Value.absent(),
    this.isMuted = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.tenantId = const Value.absent(),
    this.userId = const Value.absent(),
    this.cachedAt = const Value.absent(),
    this.groupMemberCount = const Value.absent(),
    this.groupMemberStatus = const Value.absent(),
    this.groupMemberAvatarsJson = const Value.absent(),
    this.groupMemberItemsJson = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  ConversationsCompanion.insert({
    required String chatId,
    required ConversationTypeDb type,
    required String targetName,
    this.targetAvatar = const Value.absent(),
    this.targetId = const Value.absent(),
    this.lastMessageId = const Value.absent(),
    this.lastMessageSequence = const Value.absent(),
    this.lastReadSequence = const Value.absent(),
    required String lastMessagePreview,
    required String lastMessageType,
    this.lastMessageSenderName = const Value.absent(),
    this.lastMessageIsSelf = const Value.absent(),
    this.lastMessageStatus = const Value.absent(),
    this.lastMessageHasAtMe = const Value.absent(),
    required DateTime lastMessageTime,
    this.unreadCount = const Value.absent(),
    this.isPinned = const Value.absent(),
    this.isMuted = const Value.absent(),
    required DateTime updatedAt,
    this.tenantId = const Value.absent(),
    this.userId = const Value.absent(),
    required int cachedAt,
    this.groupMemberCount = const Value.absent(),
    this.groupMemberStatus = const Value.absent(),
    this.groupMemberAvatarsJson = const Value.absent(),
    this.groupMemberItemsJson = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : chatId = Value(chatId),
       type = Value(type),
       targetName = Value(targetName),
       lastMessagePreview = Value(lastMessagePreview),
       lastMessageType = Value(lastMessageType),
       lastMessageTime = Value(lastMessageTime),
       updatedAt = Value(updatedAt),
       cachedAt = Value(cachedAt);
  static Insertable<Conversation> custom({
    Expression<String>? chatId,
    Expression<int>? type,
    Expression<String>? targetName,
    Expression<String>? targetAvatar,
    Expression<String>? targetId,
    Expression<String>? lastMessageId,
    Expression<String>? lastMessageSequence,
    Expression<String>? lastReadSequence,
    Expression<String>? lastMessagePreview,
    Expression<String>? lastMessageType,
    Expression<String>? lastMessageSenderName,
    Expression<bool>? lastMessageIsSelf,
    Expression<String>? lastMessageStatus,
    Expression<bool>? lastMessageHasAtMe,
    Expression<DateTime>? lastMessageTime,
    Expression<int>? unreadCount,
    Expression<bool>? isPinned,
    Expression<bool>? isMuted,
    Expression<DateTime>? updatedAt,
    Expression<String>? tenantId,
    Expression<String>? userId,
    Expression<int>? cachedAt,
    Expression<int>? groupMemberCount,
    Expression<int>? groupMemberStatus,
    Expression<String>? groupMemberAvatarsJson,
    Expression<String>? groupMemberItemsJson,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (chatId != null) 'chat_id': chatId,
      if (type != null) 'type': type,
      if (targetName != null) 'target_name': targetName,
      if (targetAvatar != null) 'target_avatar': targetAvatar,
      if (targetId != null) 'target_id': targetId,
      if (lastMessageId != null) 'last_message_id': lastMessageId,
      if (lastMessageSequence != null)
        'last_message_sequence': lastMessageSequence,
      if (lastReadSequence != null) 'last_read_sequence': lastReadSequence,
      if (lastMessagePreview != null)
        'last_message_preview': lastMessagePreview,
      if (lastMessageType != null) 'last_message_type': lastMessageType,
      if (lastMessageSenderName != null)
        'last_message_sender_name': lastMessageSenderName,
      if (lastMessageIsSelf != null) 'last_message_is_self': lastMessageIsSelf,
      if (lastMessageStatus != null) 'last_message_status': lastMessageStatus,
      if (lastMessageHasAtMe != null)
        'last_message_has_at_me': lastMessageHasAtMe,
      if (lastMessageTime != null) 'last_message_time': lastMessageTime,
      if (unreadCount != null) 'unread_count': unreadCount,
      if (isPinned != null) 'is_pinned': isPinned,
      if (isMuted != null) 'is_muted': isMuted,
      if (updatedAt != null) 'updated_at': updatedAt,
      if (tenantId != null) 'tenant_id': tenantId,
      if (userId != null) 'user_id': userId,
      if (cachedAt != null) 'cached_at': cachedAt,
      if (groupMemberCount != null) 'group_member_count': groupMemberCount,
      if (groupMemberStatus != null) 'group_member_status': groupMemberStatus,
      if (groupMemberAvatarsJson != null)
        'group_member_avatars_json': groupMemberAvatarsJson,
      if (groupMemberItemsJson != null)
        'group_member_items_json': groupMemberItemsJson,
      if (rowid != null) 'rowid': rowid,
    });
  }

  ConversationsCompanion copyWith({
    Value<String>? chatId,
    Value<ConversationTypeDb>? type,
    Value<String>? targetName,
    Value<String?>? targetAvatar,
    Value<String?>? targetId,
    Value<String?>? lastMessageId,
    Value<String?>? lastMessageSequence,
    Value<String?>? lastReadSequence,
    Value<String>? lastMessagePreview,
    Value<String>? lastMessageType,
    Value<String?>? lastMessageSenderName,
    Value<bool>? lastMessageIsSelf,
    Value<String>? lastMessageStatus,
    Value<bool>? lastMessageHasAtMe,
    Value<DateTime>? lastMessageTime,
    Value<int>? unreadCount,
    Value<bool>? isPinned,
    Value<bool>? isMuted,
    Value<DateTime>? updatedAt,
    Value<String>? tenantId,
    Value<String>? userId,
    Value<int>? cachedAt,
    Value<int>? groupMemberCount,
    Value<int?>? groupMemberStatus,
    Value<String?>? groupMemberAvatarsJson,
    Value<String?>? groupMemberItemsJson,
    Value<int>? rowid,
  }) {
    return ConversationsCompanion(
      chatId: chatId ?? this.chatId,
      type: type ?? this.type,
      targetName: targetName ?? this.targetName,
      targetAvatar: targetAvatar ?? this.targetAvatar,
      targetId: targetId ?? this.targetId,
      lastMessageId: lastMessageId ?? this.lastMessageId,
      lastMessageSequence: lastMessageSequence ?? this.lastMessageSequence,
      lastReadSequence: lastReadSequence ?? this.lastReadSequence,
      lastMessagePreview: lastMessagePreview ?? this.lastMessagePreview,
      lastMessageType: lastMessageType ?? this.lastMessageType,
      lastMessageSenderName:
          lastMessageSenderName ?? this.lastMessageSenderName,
      lastMessageIsSelf: lastMessageIsSelf ?? this.lastMessageIsSelf,
      lastMessageStatus: lastMessageStatus ?? this.lastMessageStatus,
      lastMessageHasAtMe: lastMessageHasAtMe ?? this.lastMessageHasAtMe,
      lastMessageTime: lastMessageTime ?? this.lastMessageTime,
      unreadCount: unreadCount ?? this.unreadCount,
      isPinned: isPinned ?? this.isPinned,
      isMuted: isMuted ?? this.isMuted,
      updatedAt: updatedAt ?? this.updatedAt,
      tenantId: tenantId ?? this.tenantId,
      userId: userId ?? this.userId,
      cachedAt: cachedAt ?? this.cachedAt,
      groupMemberCount: groupMemberCount ?? this.groupMemberCount,
      groupMemberStatus: groupMemberStatus ?? this.groupMemberStatus,
      groupMemberAvatarsJson:
          groupMemberAvatarsJson ?? this.groupMemberAvatarsJson,
      groupMemberItemsJson: groupMemberItemsJson ?? this.groupMemberItemsJson,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (chatId.present) {
      map['chat_id'] = Variable<String>(chatId.value);
    }
    if (type.present) {
      map['type'] = Variable<int>(
        $ConversationsTable.$convertertype.toSql(type.value),
      );
    }
    if (targetName.present) {
      map['target_name'] = Variable<String>(targetName.value);
    }
    if (targetAvatar.present) {
      map['target_avatar'] = Variable<String>(targetAvatar.value);
    }
    if (targetId.present) {
      map['target_id'] = Variable<String>(targetId.value);
    }
    if (lastMessageId.present) {
      map['last_message_id'] = Variable<String>(lastMessageId.value);
    }
    if (lastMessageSequence.present) {
      map['last_message_sequence'] = Variable<String>(
        lastMessageSequence.value,
      );
    }
    if (lastReadSequence.present) {
      map['last_read_sequence'] = Variable<String>(lastReadSequence.value);
    }
    if (lastMessagePreview.present) {
      map['last_message_preview'] = Variable<String>(lastMessagePreview.value);
    }
    if (lastMessageType.present) {
      map['last_message_type'] = Variable<String>(lastMessageType.value);
    }
    if (lastMessageSenderName.present) {
      map['last_message_sender_name'] = Variable<String>(
        lastMessageSenderName.value,
      );
    }
    if (lastMessageIsSelf.present) {
      map['last_message_is_self'] = Variable<bool>(lastMessageIsSelf.value);
    }
    if (lastMessageStatus.present) {
      map['last_message_status'] = Variable<String>(lastMessageStatus.value);
    }
    if (lastMessageHasAtMe.present) {
      map['last_message_has_at_me'] = Variable<bool>(lastMessageHasAtMe.value);
    }
    if (lastMessageTime.present) {
      map['last_message_time'] = Variable<DateTime>(lastMessageTime.value);
    }
    if (unreadCount.present) {
      map['unread_count'] = Variable<int>(unreadCount.value);
    }
    if (isPinned.present) {
      map['is_pinned'] = Variable<bool>(isPinned.value);
    }
    if (isMuted.present) {
      map['is_muted'] = Variable<bool>(isMuted.value);
    }
    if (updatedAt.present) {
      map['updated_at'] = Variable<DateTime>(updatedAt.value);
    }
    if (tenantId.present) {
      map['tenant_id'] = Variable<String>(tenantId.value);
    }
    if (userId.present) {
      map['user_id'] = Variable<String>(userId.value);
    }
    if (cachedAt.present) {
      map['cached_at'] = Variable<int>(cachedAt.value);
    }
    if (groupMemberCount.present) {
      map['group_member_count'] = Variable<int>(groupMemberCount.value);
    }
    if (groupMemberStatus.present) {
      map['group_member_status'] = Variable<int>(groupMemberStatus.value);
    }
    if (groupMemberAvatarsJson.present) {
      map['group_member_avatars_json'] = Variable<String>(
        groupMemberAvatarsJson.value,
      );
    }
    if (groupMemberItemsJson.present) {
      map['group_member_items_json'] = Variable<String>(
        groupMemberItemsJson.value,
      );
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('ConversationsCompanion(')
          ..write('chatId: $chatId, ')
          ..write('type: $type, ')
          ..write('targetName: $targetName, ')
          ..write('targetAvatar: $targetAvatar, ')
          ..write('targetId: $targetId, ')
          ..write('lastMessageId: $lastMessageId, ')
          ..write('lastMessageSequence: $lastMessageSequence, ')
          ..write('lastReadSequence: $lastReadSequence, ')
          ..write('lastMessagePreview: $lastMessagePreview, ')
          ..write('lastMessageType: $lastMessageType, ')
          ..write('lastMessageSenderName: $lastMessageSenderName, ')
          ..write('lastMessageIsSelf: $lastMessageIsSelf, ')
          ..write('lastMessageStatus: $lastMessageStatus, ')
          ..write('lastMessageHasAtMe: $lastMessageHasAtMe, ')
          ..write('lastMessageTime: $lastMessageTime, ')
          ..write('unreadCount: $unreadCount, ')
          ..write('isPinned: $isPinned, ')
          ..write('isMuted: $isMuted, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('tenantId: $tenantId, ')
          ..write('userId: $userId, ')
          ..write('cachedAt: $cachedAt, ')
          ..write('groupMemberCount: $groupMemberCount, ')
          ..write('groupMemberStatus: $groupMemberStatus, ')
          ..write('groupMemberAvatarsJson: $groupMemberAvatarsJson, ')
          ..write('groupMemberItemsJson: $groupMemberItemsJson, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $CallRecordsTable extends CallRecords
    with TableInfo<$CallRecordsTable, CallRecordData> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $CallRecordsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _callIdMeta = const VerificationMeta('callId');
  @override
  late final GeneratedColumn<String> callId = GeneratedColumn<String>(
    'call_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _chatIdMeta = const VerificationMeta('chatId');
  @override
  late final GeneratedColumn<String> chatId = GeneratedColumn<String>(
    'chat_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _callTypeMeta = const VerificationMeta(
    'callType',
  );
  @override
  late final GeneratedColumn<int> callType = GeneratedColumn<int>(
    'call_type',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _statusMeta = const VerificationMeta('status');
  @override
  late final GeneratedColumn<int> status = GeneratedColumn<int>(
    'status',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _durationMeta = const VerificationMeta(
    'duration',
  );
  @override
  late final GeneratedColumn<int> duration = GeneratedColumn<int>(
    'duration',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  static const VerificationMeta _callerIdMeta = const VerificationMeta(
    'callerId',
  );
  @override
  late final GeneratedColumn<String> callerId = GeneratedColumn<String>(
    'caller_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _calleeIdMeta = const VerificationMeta(
    'calleeId',
  );
  @override
  late final GeneratedColumn<String> calleeId = GeneratedColumn<String>(
    'callee_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _callerNameMeta = const VerificationMeta(
    'callerName',
  );
  @override
  late final GeneratedColumn<String> callerName = GeneratedColumn<String>(
    'caller_name',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _callerAvatarMeta = const VerificationMeta(
    'callerAvatar',
  );
  @override
  late final GeneratedColumn<String> callerAvatar = GeneratedColumn<String>(
    'caller_avatar',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _calleeNameMeta = const VerificationMeta(
    'calleeName',
  );
  @override
  late final GeneratedColumn<String> calleeName = GeneratedColumn<String>(
    'callee_name',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _calleeAvatarMeta = const VerificationMeta(
    'calleeAvatar',
  );
  @override
  late final GeneratedColumn<String> calleeAvatar = GeneratedColumn<String>(
    'callee_avatar',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _startTimeMeta = const VerificationMeta(
    'startTime',
  );
  @override
  late final GeneratedColumn<DateTime> startTime = GeneratedColumn<DateTime>(
    'start_time',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _endTimeMeta = const VerificationMeta(
    'endTime',
  );
  @override
  late final GeneratedColumn<DateTime> endTime = GeneratedColumn<DateTime>(
    'end_time',
    aliasedName,
    true,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _isCallerMeta = const VerificationMeta(
    'isCaller',
  );
  @override
  late final GeneratedColumn<bool> isCaller = GeneratedColumn<bool>(
    'is_caller',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("is_caller" IN (0, 1))',
    ),
  );
  static const VerificationMeta _tenantIdMeta = const VerificationMeta(
    'tenantId',
  );
  @override
  late final GeneratedColumn<String> tenantId = GeneratedColumn<String>(
    'tenant_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant(''),
  );
  static const VerificationMeta _userIdMeta = const VerificationMeta('userId');
  @override
  late final GeneratedColumn<String> userId = GeneratedColumn<String>(
    'user_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant(''),
  );
  static const VerificationMeta _cachedAtMeta = const VerificationMeta(
    'cachedAt',
  );
  @override
  late final GeneratedColumn<int> cachedAt = GeneratedColumn<int>(
    'cached_at',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [
    callId,
    chatId,
    callType,
    status,
    duration,
    callerId,
    calleeId,
    callerName,
    callerAvatar,
    calleeName,
    calleeAvatar,
    startTime,
    endTime,
    isCaller,
    tenantId,
    userId,
    cachedAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'call_records';
  @override
  VerificationContext validateIntegrity(
    Insertable<CallRecordData> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('call_id')) {
      context.handle(
        _callIdMeta,
        callId.isAcceptableOrUnknown(data['call_id']!, _callIdMeta),
      );
    } else if (isInserting) {
      context.missing(_callIdMeta);
    }
    if (data.containsKey('chat_id')) {
      context.handle(
        _chatIdMeta,
        chatId.isAcceptableOrUnknown(data['chat_id']!, _chatIdMeta),
      );
    } else if (isInserting) {
      context.missing(_chatIdMeta);
    }
    if (data.containsKey('call_type')) {
      context.handle(
        _callTypeMeta,
        callType.isAcceptableOrUnknown(data['call_type']!, _callTypeMeta),
      );
    } else if (isInserting) {
      context.missing(_callTypeMeta);
    }
    if (data.containsKey('status')) {
      context.handle(
        _statusMeta,
        status.isAcceptableOrUnknown(data['status']!, _statusMeta),
      );
    } else if (isInserting) {
      context.missing(_statusMeta);
    }
    if (data.containsKey('duration')) {
      context.handle(
        _durationMeta,
        duration.isAcceptableOrUnknown(data['duration']!, _durationMeta),
      );
    }
    if (data.containsKey('caller_id')) {
      context.handle(
        _callerIdMeta,
        callerId.isAcceptableOrUnknown(data['caller_id']!, _callerIdMeta),
      );
    } else if (isInserting) {
      context.missing(_callerIdMeta);
    }
    if (data.containsKey('callee_id')) {
      context.handle(
        _calleeIdMeta,
        calleeId.isAcceptableOrUnknown(data['callee_id']!, _calleeIdMeta),
      );
    } else if (isInserting) {
      context.missing(_calleeIdMeta);
    }
    if (data.containsKey('caller_name')) {
      context.handle(
        _callerNameMeta,
        callerName.isAcceptableOrUnknown(data['caller_name']!, _callerNameMeta),
      );
    }
    if (data.containsKey('caller_avatar')) {
      context.handle(
        _callerAvatarMeta,
        callerAvatar.isAcceptableOrUnknown(
          data['caller_avatar']!,
          _callerAvatarMeta,
        ),
      );
    }
    if (data.containsKey('callee_name')) {
      context.handle(
        _calleeNameMeta,
        calleeName.isAcceptableOrUnknown(data['callee_name']!, _calleeNameMeta),
      );
    }
    if (data.containsKey('callee_avatar')) {
      context.handle(
        _calleeAvatarMeta,
        calleeAvatar.isAcceptableOrUnknown(
          data['callee_avatar']!,
          _calleeAvatarMeta,
        ),
      );
    }
    if (data.containsKey('start_time')) {
      context.handle(
        _startTimeMeta,
        startTime.isAcceptableOrUnknown(data['start_time']!, _startTimeMeta),
      );
    } else if (isInserting) {
      context.missing(_startTimeMeta);
    }
    if (data.containsKey('end_time')) {
      context.handle(
        _endTimeMeta,
        endTime.isAcceptableOrUnknown(data['end_time']!, _endTimeMeta),
      );
    }
    if (data.containsKey('is_caller')) {
      context.handle(
        _isCallerMeta,
        isCaller.isAcceptableOrUnknown(data['is_caller']!, _isCallerMeta),
      );
    } else if (isInserting) {
      context.missing(_isCallerMeta);
    }
    if (data.containsKey('tenant_id')) {
      context.handle(
        _tenantIdMeta,
        tenantId.isAcceptableOrUnknown(data['tenant_id']!, _tenantIdMeta),
      );
    }
    if (data.containsKey('user_id')) {
      context.handle(
        _userIdMeta,
        userId.isAcceptableOrUnknown(data['user_id']!, _userIdMeta),
      );
    }
    if (data.containsKey('cached_at')) {
      context.handle(
        _cachedAtMeta,
        cachedAt.isAcceptableOrUnknown(data['cached_at']!, _cachedAtMeta),
      );
    } else if (isInserting) {
      context.missing(_cachedAtMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {tenantId, userId, callId};
  @override
  CallRecordData map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return CallRecordData(
      callId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}call_id'],
      )!,
      chatId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}chat_id'],
      )!,
      callType: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}call_type'],
      )!,
      status: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}status'],
      )!,
      duration: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}duration'],
      )!,
      callerId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}caller_id'],
      )!,
      calleeId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}callee_id'],
      )!,
      callerName: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}caller_name'],
      ),
      callerAvatar: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}caller_avatar'],
      ),
      calleeName: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}callee_name'],
      ),
      calleeAvatar: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}callee_avatar'],
      ),
      startTime: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}start_time'],
      )!,
      endTime: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}end_time'],
      ),
      isCaller: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}is_caller'],
      )!,
      tenantId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}tenant_id'],
      )!,
      userId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}user_id'],
      )!,
      cachedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}cached_at'],
      )!,
    );
  }

  @override
  $CallRecordsTable createAlias(String alias) {
    return $CallRecordsTable(attachedDatabase, alias);
  }
}

class CallRecordData extends DataClass implements Insertable<CallRecordData> {
  /// 通话ID（主键）
  final String callId;

  /// 会话ID
  final String chatId;

  /// 通话类型（1-语音 2-视频）
  final int callType;

  /// 通话状态（1-已接通 2-未接听 3-已拒绝 4-忙线 5-已取消）
  final int status;

  /// 通话时长（秒）
  final int duration;

  /// 主叫用户ID
  final String callerId;

  /// 被叫用户ID
  final String calleeId;

  /// 主叫昵称（冗余字段）
  final String? callerName;

  /// 主叫头像（冗余字段）
  final String? callerAvatar;

  /// 被叫昵称（冗余字段）
  final String? calleeName;

  /// 被叫头像（冗余字段）
  final String? calleeAvatar;

  /// 通话开始时间
  final DateTime startTime;

  /// 通话结束时间
  final DateTime? endTime;

  /// 是否为主叫方
  final bool isCaller;

  /// 租户与用户隔离字段
  final String tenantId;
  final String userId;

  /// 缓存时间戳（毫秒级）
  final int cachedAt;
  const CallRecordData({
    required this.callId,
    required this.chatId,
    required this.callType,
    required this.status,
    required this.duration,
    required this.callerId,
    required this.calleeId,
    this.callerName,
    this.callerAvatar,
    this.calleeName,
    this.calleeAvatar,
    required this.startTime,
    this.endTime,
    required this.isCaller,
    required this.tenantId,
    required this.userId,
    required this.cachedAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['call_id'] = Variable<String>(callId);
    map['chat_id'] = Variable<String>(chatId);
    map['call_type'] = Variable<int>(callType);
    map['status'] = Variable<int>(status);
    map['duration'] = Variable<int>(duration);
    map['caller_id'] = Variable<String>(callerId);
    map['callee_id'] = Variable<String>(calleeId);
    if (!nullToAbsent || callerName != null) {
      map['caller_name'] = Variable<String>(callerName);
    }
    if (!nullToAbsent || callerAvatar != null) {
      map['caller_avatar'] = Variable<String>(callerAvatar);
    }
    if (!nullToAbsent || calleeName != null) {
      map['callee_name'] = Variable<String>(calleeName);
    }
    if (!nullToAbsent || calleeAvatar != null) {
      map['callee_avatar'] = Variable<String>(calleeAvatar);
    }
    map['start_time'] = Variable<DateTime>(startTime);
    if (!nullToAbsent || endTime != null) {
      map['end_time'] = Variable<DateTime>(endTime);
    }
    map['is_caller'] = Variable<bool>(isCaller);
    map['tenant_id'] = Variable<String>(tenantId);
    map['user_id'] = Variable<String>(userId);
    map['cached_at'] = Variable<int>(cachedAt);
    return map;
  }

  CallRecordsCompanion toCompanion(bool nullToAbsent) {
    return CallRecordsCompanion(
      callId: Value(callId),
      chatId: Value(chatId),
      callType: Value(callType),
      status: Value(status),
      duration: Value(duration),
      callerId: Value(callerId),
      calleeId: Value(calleeId),
      callerName: callerName == null && nullToAbsent
          ? const Value.absent()
          : Value(callerName),
      callerAvatar: callerAvatar == null && nullToAbsent
          ? const Value.absent()
          : Value(callerAvatar),
      calleeName: calleeName == null && nullToAbsent
          ? const Value.absent()
          : Value(calleeName),
      calleeAvatar: calleeAvatar == null && nullToAbsent
          ? const Value.absent()
          : Value(calleeAvatar),
      startTime: Value(startTime),
      endTime: endTime == null && nullToAbsent
          ? const Value.absent()
          : Value(endTime),
      isCaller: Value(isCaller),
      tenantId: Value(tenantId),
      userId: Value(userId),
      cachedAt: Value(cachedAt),
    );
  }

  factory CallRecordData.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return CallRecordData(
      callId: serializer.fromJson<String>(json['callId']),
      chatId: serializer.fromJson<String>(json['chatId']),
      callType: serializer.fromJson<int>(json['callType']),
      status: serializer.fromJson<int>(json['status']),
      duration: serializer.fromJson<int>(json['duration']),
      callerId: serializer.fromJson<String>(json['callerId']),
      calleeId: serializer.fromJson<String>(json['calleeId']),
      callerName: serializer.fromJson<String?>(json['callerName']),
      callerAvatar: serializer.fromJson<String?>(json['callerAvatar']),
      calleeName: serializer.fromJson<String?>(json['calleeName']),
      calleeAvatar: serializer.fromJson<String?>(json['calleeAvatar']),
      startTime: serializer.fromJson<DateTime>(json['startTime']),
      endTime: serializer.fromJson<DateTime?>(json['endTime']),
      isCaller: serializer.fromJson<bool>(json['isCaller']),
      tenantId: serializer.fromJson<String>(json['tenantId']),
      userId: serializer.fromJson<String>(json['userId']),
      cachedAt: serializer.fromJson<int>(json['cachedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'callId': serializer.toJson<String>(callId),
      'chatId': serializer.toJson<String>(chatId),
      'callType': serializer.toJson<int>(callType),
      'status': serializer.toJson<int>(status),
      'duration': serializer.toJson<int>(duration),
      'callerId': serializer.toJson<String>(callerId),
      'calleeId': serializer.toJson<String>(calleeId),
      'callerName': serializer.toJson<String?>(callerName),
      'callerAvatar': serializer.toJson<String?>(callerAvatar),
      'calleeName': serializer.toJson<String?>(calleeName),
      'calleeAvatar': serializer.toJson<String?>(calleeAvatar),
      'startTime': serializer.toJson<DateTime>(startTime),
      'endTime': serializer.toJson<DateTime?>(endTime),
      'isCaller': serializer.toJson<bool>(isCaller),
      'tenantId': serializer.toJson<String>(tenantId),
      'userId': serializer.toJson<String>(userId),
      'cachedAt': serializer.toJson<int>(cachedAt),
    };
  }

  CallRecordData copyWith({
    String? callId,
    String? chatId,
    int? callType,
    int? status,
    int? duration,
    String? callerId,
    String? calleeId,
    Value<String?> callerName = const Value.absent(),
    Value<String?> callerAvatar = const Value.absent(),
    Value<String?> calleeName = const Value.absent(),
    Value<String?> calleeAvatar = const Value.absent(),
    DateTime? startTime,
    Value<DateTime?> endTime = const Value.absent(),
    bool? isCaller,
    String? tenantId,
    String? userId,
    int? cachedAt,
  }) => CallRecordData(
    callId: callId ?? this.callId,
    chatId: chatId ?? this.chatId,
    callType: callType ?? this.callType,
    status: status ?? this.status,
    duration: duration ?? this.duration,
    callerId: callerId ?? this.callerId,
    calleeId: calleeId ?? this.calleeId,
    callerName: callerName.present ? callerName.value : this.callerName,
    callerAvatar: callerAvatar.present ? callerAvatar.value : this.callerAvatar,
    calleeName: calleeName.present ? calleeName.value : this.calleeName,
    calleeAvatar: calleeAvatar.present ? calleeAvatar.value : this.calleeAvatar,
    startTime: startTime ?? this.startTime,
    endTime: endTime.present ? endTime.value : this.endTime,
    isCaller: isCaller ?? this.isCaller,
    tenantId: tenantId ?? this.tenantId,
    userId: userId ?? this.userId,
    cachedAt: cachedAt ?? this.cachedAt,
  );
  CallRecordData copyWithCompanion(CallRecordsCompanion data) {
    return CallRecordData(
      callId: data.callId.present ? data.callId.value : this.callId,
      chatId: data.chatId.present ? data.chatId.value : this.chatId,
      callType: data.callType.present ? data.callType.value : this.callType,
      status: data.status.present ? data.status.value : this.status,
      duration: data.duration.present ? data.duration.value : this.duration,
      callerId: data.callerId.present ? data.callerId.value : this.callerId,
      calleeId: data.calleeId.present ? data.calleeId.value : this.calleeId,
      callerName: data.callerName.present
          ? data.callerName.value
          : this.callerName,
      callerAvatar: data.callerAvatar.present
          ? data.callerAvatar.value
          : this.callerAvatar,
      calleeName: data.calleeName.present
          ? data.calleeName.value
          : this.calleeName,
      calleeAvatar: data.calleeAvatar.present
          ? data.calleeAvatar.value
          : this.calleeAvatar,
      startTime: data.startTime.present ? data.startTime.value : this.startTime,
      endTime: data.endTime.present ? data.endTime.value : this.endTime,
      isCaller: data.isCaller.present ? data.isCaller.value : this.isCaller,
      tenantId: data.tenantId.present ? data.tenantId.value : this.tenantId,
      userId: data.userId.present ? data.userId.value : this.userId,
      cachedAt: data.cachedAt.present ? data.cachedAt.value : this.cachedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('CallRecordData(')
          ..write('callId: $callId, ')
          ..write('chatId: $chatId, ')
          ..write('callType: $callType, ')
          ..write('status: $status, ')
          ..write('duration: $duration, ')
          ..write('callerId: $callerId, ')
          ..write('calleeId: $calleeId, ')
          ..write('callerName: $callerName, ')
          ..write('callerAvatar: $callerAvatar, ')
          ..write('calleeName: $calleeName, ')
          ..write('calleeAvatar: $calleeAvatar, ')
          ..write('startTime: $startTime, ')
          ..write('endTime: $endTime, ')
          ..write('isCaller: $isCaller, ')
          ..write('tenantId: $tenantId, ')
          ..write('userId: $userId, ')
          ..write('cachedAt: $cachedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    callId,
    chatId,
    callType,
    status,
    duration,
    callerId,
    calleeId,
    callerName,
    callerAvatar,
    calleeName,
    calleeAvatar,
    startTime,
    endTime,
    isCaller,
    tenantId,
    userId,
    cachedAt,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is CallRecordData &&
          other.callId == this.callId &&
          other.chatId == this.chatId &&
          other.callType == this.callType &&
          other.status == this.status &&
          other.duration == this.duration &&
          other.callerId == this.callerId &&
          other.calleeId == this.calleeId &&
          other.callerName == this.callerName &&
          other.callerAvatar == this.callerAvatar &&
          other.calleeName == this.calleeName &&
          other.calleeAvatar == this.calleeAvatar &&
          other.startTime == this.startTime &&
          other.endTime == this.endTime &&
          other.isCaller == this.isCaller &&
          other.tenantId == this.tenantId &&
          other.userId == this.userId &&
          other.cachedAt == this.cachedAt);
}

class CallRecordsCompanion extends UpdateCompanion<CallRecordData> {
  final Value<String> callId;
  final Value<String> chatId;
  final Value<int> callType;
  final Value<int> status;
  final Value<int> duration;
  final Value<String> callerId;
  final Value<String> calleeId;
  final Value<String?> callerName;
  final Value<String?> callerAvatar;
  final Value<String?> calleeName;
  final Value<String?> calleeAvatar;
  final Value<DateTime> startTime;
  final Value<DateTime?> endTime;
  final Value<bool> isCaller;
  final Value<String> tenantId;
  final Value<String> userId;
  final Value<int> cachedAt;
  final Value<int> rowid;
  const CallRecordsCompanion({
    this.callId = const Value.absent(),
    this.chatId = const Value.absent(),
    this.callType = const Value.absent(),
    this.status = const Value.absent(),
    this.duration = const Value.absent(),
    this.callerId = const Value.absent(),
    this.calleeId = const Value.absent(),
    this.callerName = const Value.absent(),
    this.callerAvatar = const Value.absent(),
    this.calleeName = const Value.absent(),
    this.calleeAvatar = const Value.absent(),
    this.startTime = const Value.absent(),
    this.endTime = const Value.absent(),
    this.isCaller = const Value.absent(),
    this.tenantId = const Value.absent(),
    this.userId = const Value.absent(),
    this.cachedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  CallRecordsCompanion.insert({
    required String callId,
    required String chatId,
    required int callType,
    required int status,
    this.duration = const Value.absent(),
    required String callerId,
    required String calleeId,
    this.callerName = const Value.absent(),
    this.callerAvatar = const Value.absent(),
    this.calleeName = const Value.absent(),
    this.calleeAvatar = const Value.absent(),
    required DateTime startTime,
    this.endTime = const Value.absent(),
    required bool isCaller,
    this.tenantId = const Value.absent(),
    this.userId = const Value.absent(),
    required int cachedAt,
    this.rowid = const Value.absent(),
  }) : callId = Value(callId),
       chatId = Value(chatId),
       callType = Value(callType),
       status = Value(status),
       callerId = Value(callerId),
       calleeId = Value(calleeId),
       startTime = Value(startTime),
       isCaller = Value(isCaller),
       cachedAt = Value(cachedAt);
  static Insertable<CallRecordData> custom({
    Expression<String>? callId,
    Expression<String>? chatId,
    Expression<int>? callType,
    Expression<int>? status,
    Expression<int>? duration,
    Expression<String>? callerId,
    Expression<String>? calleeId,
    Expression<String>? callerName,
    Expression<String>? callerAvatar,
    Expression<String>? calleeName,
    Expression<String>? calleeAvatar,
    Expression<DateTime>? startTime,
    Expression<DateTime>? endTime,
    Expression<bool>? isCaller,
    Expression<String>? tenantId,
    Expression<String>? userId,
    Expression<int>? cachedAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (callId != null) 'call_id': callId,
      if (chatId != null) 'chat_id': chatId,
      if (callType != null) 'call_type': callType,
      if (status != null) 'status': status,
      if (duration != null) 'duration': duration,
      if (callerId != null) 'caller_id': callerId,
      if (calleeId != null) 'callee_id': calleeId,
      if (callerName != null) 'caller_name': callerName,
      if (callerAvatar != null) 'caller_avatar': callerAvatar,
      if (calleeName != null) 'callee_name': calleeName,
      if (calleeAvatar != null) 'callee_avatar': calleeAvatar,
      if (startTime != null) 'start_time': startTime,
      if (endTime != null) 'end_time': endTime,
      if (isCaller != null) 'is_caller': isCaller,
      if (tenantId != null) 'tenant_id': tenantId,
      if (userId != null) 'user_id': userId,
      if (cachedAt != null) 'cached_at': cachedAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  CallRecordsCompanion copyWith({
    Value<String>? callId,
    Value<String>? chatId,
    Value<int>? callType,
    Value<int>? status,
    Value<int>? duration,
    Value<String>? callerId,
    Value<String>? calleeId,
    Value<String?>? callerName,
    Value<String?>? callerAvatar,
    Value<String?>? calleeName,
    Value<String?>? calleeAvatar,
    Value<DateTime>? startTime,
    Value<DateTime?>? endTime,
    Value<bool>? isCaller,
    Value<String>? tenantId,
    Value<String>? userId,
    Value<int>? cachedAt,
    Value<int>? rowid,
  }) {
    return CallRecordsCompanion(
      callId: callId ?? this.callId,
      chatId: chatId ?? this.chatId,
      callType: callType ?? this.callType,
      status: status ?? this.status,
      duration: duration ?? this.duration,
      callerId: callerId ?? this.callerId,
      calleeId: calleeId ?? this.calleeId,
      callerName: callerName ?? this.callerName,
      callerAvatar: callerAvatar ?? this.callerAvatar,
      calleeName: calleeName ?? this.calleeName,
      calleeAvatar: calleeAvatar ?? this.calleeAvatar,
      startTime: startTime ?? this.startTime,
      endTime: endTime ?? this.endTime,
      isCaller: isCaller ?? this.isCaller,
      tenantId: tenantId ?? this.tenantId,
      userId: userId ?? this.userId,
      cachedAt: cachedAt ?? this.cachedAt,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (callId.present) {
      map['call_id'] = Variable<String>(callId.value);
    }
    if (chatId.present) {
      map['chat_id'] = Variable<String>(chatId.value);
    }
    if (callType.present) {
      map['call_type'] = Variable<int>(callType.value);
    }
    if (status.present) {
      map['status'] = Variable<int>(status.value);
    }
    if (duration.present) {
      map['duration'] = Variable<int>(duration.value);
    }
    if (callerId.present) {
      map['caller_id'] = Variable<String>(callerId.value);
    }
    if (calleeId.present) {
      map['callee_id'] = Variable<String>(calleeId.value);
    }
    if (callerName.present) {
      map['caller_name'] = Variable<String>(callerName.value);
    }
    if (callerAvatar.present) {
      map['caller_avatar'] = Variable<String>(callerAvatar.value);
    }
    if (calleeName.present) {
      map['callee_name'] = Variable<String>(calleeName.value);
    }
    if (calleeAvatar.present) {
      map['callee_avatar'] = Variable<String>(calleeAvatar.value);
    }
    if (startTime.present) {
      map['start_time'] = Variable<DateTime>(startTime.value);
    }
    if (endTime.present) {
      map['end_time'] = Variable<DateTime>(endTime.value);
    }
    if (isCaller.present) {
      map['is_caller'] = Variable<bool>(isCaller.value);
    }
    if (tenantId.present) {
      map['tenant_id'] = Variable<String>(tenantId.value);
    }
    if (userId.present) {
      map['user_id'] = Variable<String>(userId.value);
    }
    if (cachedAt.present) {
      map['cached_at'] = Variable<int>(cachedAt.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('CallRecordsCompanion(')
          ..write('callId: $callId, ')
          ..write('chatId: $chatId, ')
          ..write('callType: $callType, ')
          ..write('status: $status, ')
          ..write('duration: $duration, ')
          ..write('callerId: $callerId, ')
          ..write('calleeId: $calleeId, ')
          ..write('callerName: $callerName, ')
          ..write('callerAvatar: $callerAvatar, ')
          ..write('calleeName: $calleeName, ')
          ..write('calleeAvatar: $calleeAvatar, ')
          ..write('startTime: $startTime, ')
          ..write('endTime: $endTime, ')
          ..write('isCaller: $isCaller, ')
          ..write('tenantId: $tenantId, ')
          ..write('userId: $userId, ')
          ..write('cachedAt: $cachedAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

abstract class _$ImDatabase extends GeneratedDatabase {
  _$ImDatabase(QueryExecutor e) : super(e);
  $ImDatabaseManager get managers => $ImDatabaseManager(this);
  late final $MessagesTable messages = $MessagesTable(this);
  late final $ConversationsTable conversations = $ConversationsTable(this);
  late final $CallRecordsTable callRecords = $CallRecordsTable(this);
  late final Index idxMessagesChatId = Index(
    'idx_messages_chat_id',
    'CREATE INDEX idx_messages_chat_id ON messages (chat_id)',
  );
  late final Index idxMessagesChatSequence = Index(
    'idx_messages_chat_sequence',
    'CREATE INDEX idx_messages_chat_sequence ON messages (chat_id, sequence)',
  );
  late final Index idxMessagesUserChat = Index(
    'idx_messages_user_chat',
    'CREATE INDEX idx_messages_user_chat ON messages (user_id, chat_id)',
  );
  late final Index idxMessagesClientMessageId = Index(
    'idx_messages_client_message_id',
    'CREATE UNIQUE INDEX idx_messages_client_message_id ON messages (client_message_id)',
  );
  late final Index idxCallRecordsChatId = Index(
    'idx_call_records_chat_id',
    'CREATE INDEX idx_call_records_chat_id ON call_records (chat_id)',
  );
  late final Index idxCallRecordsUserId = Index(
    'idx_call_records_user_id',
    'CREATE INDEX idx_call_records_user_id ON call_records (user_id)',
  );
  late final Index idxCallRecordsStartTime = Index(
    'idx_call_records_start_time',
    'CREATE INDEX idx_call_records_start_time ON call_records (start_time)',
  );
  late final Index idxCallRecordsCallId = Index(
    'idx_call_records_call_id',
    'CREATE UNIQUE INDEX idx_call_records_call_id ON call_records (call_id)',
  );
  late final MessageDao messageDao = MessageDao(this as ImDatabase);
  late final ConversationDao conversationDao = ConversationDao(
    this as ImDatabase,
  );
  late final CallRecordDao callRecordDao = CallRecordDao(this as ImDatabase);
  @override
  Iterable<TableInfo<Table, Object?>> get allTables =>
      allSchemaEntities.whereType<TableInfo<Table, Object?>>();
  @override
  List<DatabaseSchemaEntity> get allSchemaEntities => [
    messages,
    conversations,
    callRecords,
    idxMessagesChatId,
    idxMessagesChatSequence,
    idxMessagesUserChat,
    idxMessagesClientMessageId,
    idxCallRecordsChatId,
    idxCallRecordsUserId,
    idxCallRecordsStartTime,
    idxCallRecordsCallId,
  ];
}

typedef $$MessagesTableCreateCompanionBuilder =
    MessagesCompanion Function({
      required String messageId,
      Value<String?> clientMessageId,
      required String chatId,
      required MessageTypeDb type,
      required MessageStatusDb status,
      required String content,
      required String senderId,
      required String senderName,
      Value<String?> senderAvatar,
      required DateTime sentAt,
      Value<String?> sequence,
      required bool isOutgoing,
      Value<String?> extraJson,
      Value<String?> quoteInfoJson,
      required DateTime createdAt,
      Value<String> tenantId,
      Value<String> userId,
      required int cachedAt,
      Value<int> rowid,
    });
typedef $$MessagesTableUpdateCompanionBuilder =
    MessagesCompanion Function({
      Value<String> messageId,
      Value<String?> clientMessageId,
      Value<String> chatId,
      Value<MessageTypeDb> type,
      Value<MessageStatusDb> status,
      Value<String> content,
      Value<String> senderId,
      Value<String> senderName,
      Value<String?> senderAvatar,
      Value<DateTime> sentAt,
      Value<String?> sequence,
      Value<bool> isOutgoing,
      Value<String?> extraJson,
      Value<String?> quoteInfoJson,
      Value<DateTime> createdAt,
      Value<String> tenantId,
      Value<String> userId,
      Value<int> cachedAt,
      Value<int> rowid,
    });

class $$MessagesTableFilterComposer
    extends Composer<_$ImDatabase, $MessagesTable> {
  $$MessagesTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get messageId => $composableBuilder(
    column: $table.messageId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get clientMessageId => $composableBuilder(
    column: $table.clientMessageId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get chatId => $composableBuilder(
    column: $table.chatId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnWithTypeConverterFilters<MessageTypeDb, MessageTypeDb, int> get type =>
      $composableBuilder(
        column: $table.type,
        builder: (column) => ColumnWithTypeConverterFilters(column),
      );

  ColumnWithTypeConverterFilters<MessageStatusDb, MessageStatusDb, int>
  get status => $composableBuilder(
    column: $table.status,
    builder: (column) => ColumnWithTypeConverterFilters(column),
  );

  ColumnFilters<String> get content => $composableBuilder(
    column: $table.content,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get senderId => $composableBuilder(
    column: $table.senderId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get senderName => $composableBuilder(
    column: $table.senderName,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get senderAvatar => $composableBuilder(
    column: $table.senderAvatar,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get sentAt => $composableBuilder(
    column: $table.sentAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get sequence => $composableBuilder(
    column: $table.sequence,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get isOutgoing => $composableBuilder(
    column: $table.isOutgoing,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get extraJson => $composableBuilder(
    column: $table.extraJson,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get quoteInfoJson => $composableBuilder(
    column: $table.quoteInfoJson,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get tenantId => $composableBuilder(
    column: $table.tenantId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get userId => $composableBuilder(
    column: $table.userId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get cachedAt => $composableBuilder(
    column: $table.cachedAt,
    builder: (column) => ColumnFilters(column),
  );
}

class $$MessagesTableOrderingComposer
    extends Composer<_$ImDatabase, $MessagesTable> {
  $$MessagesTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get messageId => $composableBuilder(
    column: $table.messageId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get clientMessageId => $composableBuilder(
    column: $table.clientMessageId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get chatId => $composableBuilder(
    column: $table.chatId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get type => $composableBuilder(
    column: $table.type,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get status => $composableBuilder(
    column: $table.status,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get content => $composableBuilder(
    column: $table.content,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get senderId => $composableBuilder(
    column: $table.senderId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get senderName => $composableBuilder(
    column: $table.senderName,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get senderAvatar => $composableBuilder(
    column: $table.senderAvatar,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get sentAt => $composableBuilder(
    column: $table.sentAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get sequence => $composableBuilder(
    column: $table.sequence,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get isOutgoing => $composableBuilder(
    column: $table.isOutgoing,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get extraJson => $composableBuilder(
    column: $table.extraJson,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get quoteInfoJson => $composableBuilder(
    column: $table.quoteInfoJson,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get tenantId => $composableBuilder(
    column: $table.tenantId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get userId => $composableBuilder(
    column: $table.userId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get cachedAt => $composableBuilder(
    column: $table.cachedAt,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$MessagesTableAnnotationComposer
    extends Composer<_$ImDatabase, $MessagesTable> {
  $$MessagesTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get messageId =>
      $composableBuilder(column: $table.messageId, builder: (column) => column);

  GeneratedColumn<String> get clientMessageId => $composableBuilder(
    column: $table.clientMessageId,
    builder: (column) => column,
  );

  GeneratedColumn<String> get chatId =>
      $composableBuilder(column: $table.chatId, builder: (column) => column);

  GeneratedColumnWithTypeConverter<MessageTypeDb, int> get type =>
      $composableBuilder(column: $table.type, builder: (column) => column);

  GeneratedColumnWithTypeConverter<MessageStatusDb, int> get status =>
      $composableBuilder(column: $table.status, builder: (column) => column);

  GeneratedColumn<String> get content =>
      $composableBuilder(column: $table.content, builder: (column) => column);

  GeneratedColumn<String> get senderId =>
      $composableBuilder(column: $table.senderId, builder: (column) => column);

  GeneratedColumn<String> get senderName => $composableBuilder(
    column: $table.senderName,
    builder: (column) => column,
  );

  GeneratedColumn<String> get senderAvatar => $composableBuilder(
    column: $table.senderAvatar,
    builder: (column) => column,
  );

  GeneratedColumn<DateTime> get sentAt =>
      $composableBuilder(column: $table.sentAt, builder: (column) => column);

  GeneratedColumn<String> get sequence =>
      $composableBuilder(column: $table.sequence, builder: (column) => column);

  GeneratedColumn<bool> get isOutgoing => $composableBuilder(
    column: $table.isOutgoing,
    builder: (column) => column,
  );

  GeneratedColumn<String> get extraJson =>
      $composableBuilder(column: $table.extraJson, builder: (column) => column);

  GeneratedColumn<String> get quoteInfoJson => $composableBuilder(
    column: $table.quoteInfoJson,
    builder: (column) => column,
  );

  GeneratedColumn<DateTime> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => column);

  GeneratedColumn<String> get tenantId =>
      $composableBuilder(column: $table.tenantId, builder: (column) => column);

  GeneratedColumn<String> get userId =>
      $composableBuilder(column: $table.userId, builder: (column) => column);

  GeneratedColumn<int> get cachedAt =>
      $composableBuilder(column: $table.cachedAt, builder: (column) => column);
}

class $$MessagesTableTableManager
    extends
        RootTableManager<
          _$ImDatabase,
          $MessagesTable,
          Message,
          $$MessagesTableFilterComposer,
          $$MessagesTableOrderingComposer,
          $$MessagesTableAnnotationComposer,
          $$MessagesTableCreateCompanionBuilder,
          $$MessagesTableUpdateCompanionBuilder,
          (Message, BaseReferences<_$ImDatabase, $MessagesTable, Message>),
          Message,
          PrefetchHooks Function()
        > {
  $$MessagesTableTableManager(_$ImDatabase db, $MessagesTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$MessagesTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$MessagesTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$MessagesTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> messageId = const Value.absent(),
                Value<String?> clientMessageId = const Value.absent(),
                Value<String> chatId = const Value.absent(),
                Value<MessageTypeDb> type = const Value.absent(),
                Value<MessageStatusDb> status = const Value.absent(),
                Value<String> content = const Value.absent(),
                Value<String> senderId = const Value.absent(),
                Value<String> senderName = const Value.absent(),
                Value<String?> senderAvatar = const Value.absent(),
                Value<DateTime> sentAt = const Value.absent(),
                Value<String?> sequence = const Value.absent(),
                Value<bool> isOutgoing = const Value.absent(),
                Value<String?> extraJson = const Value.absent(),
                Value<String?> quoteInfoJson = const Value.absent(),
                Value<DateTime> createdAt = const Value.absent(),
                Value<String> tenantId = const Value.absent(),
                Value<String> userId = const Value.absent(),
                Value<int> cachedAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => MessagesCompanion(
                messageId: messageId,
                clientMessageId: clientMessageId,
                chatId: chatId,
                type: type,
                status: status,
                content: content,
                senderId: senderId,
                senderName: senderName,
                senderAvatar: senderAvatar,
                sentAt: sentAt,
                sequence: sequence,
                isOutgoing: isOutgoing,
                extraJson: extraJson,
                quoteInfoJson: quoteInfoJson,
                createdAt: createdAt,
                tenantId: tenantId,
                userId: userId,
                cachedAt: cachedAt,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String messageId,
                Value<String?> clientMessageId = const Value.absent(),
                required String chatId,
                required MessageTypeDb type,
                required MessageStatusDb status,
                required String content,
                required String senderId,
                required String senderName,
                Value<String?> senderAvatar = const Value.absent(),
                required DateTime sentAt,
                Value<String?> sequence = const Value.absent(),
                required bool isOutgoing,
                Value<String?> extraJson = const Value.absent(),
                Value<String?> quoteInfoJson = const Value.absent(),
                required DateTime createdAt,
                Value<String> tenantId = const Value.absent(),
                Value<String> userId = const Value.absent(),
                required int cachedAt,
                Value<int> rowid = const Value.absent(),
              }) => MessagesCompanion.insert(
                messageId: messageId,
                clientMessageId: clientMessageId,
                chatId: chatId,
                type: type,
                status: status,
                content: content,
                senderId: senderId,
                senderName: senderName,
                senderAvatar: senderAvatar,
                sentAt: sentAt,
                sequence: sequence,
                isOutgoing: isOutgoing,
                extraJson: extraJson,
                quoteInfoJson: quoteInfoJson,
                createdAt: createdAt,
                tenantId: tenantId,
                userId: userId,
                cachedAt: cachedAt,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map((e) => (e.readTable(table), BaseReferences(db, table, e)))
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$MessagesTableProcessedTableManager =
    ProcessedTableManager<
      _$ImDatabase,
      $MessagesTable,
      Message,
      $$MessagesTableFilterComposer,
      $$MessagesTableOrderingComposer,
      $$MessagesTableAnnotationComposer,
      $$MessagesTableCreateCompanionBuilder,
      $$MessagesTableUpdateCompanionBuilder,
      (Message, BaseReferences<_$ImDatabase, $MessagesTable, Message>),
      Message,
      PrefetchHooks Function()
    >;
typedef $$ConversationsTableCreateCompanionBuilder =
    ConversationsCompanion Function({
      required String chatId,
      required ConversationTypeDb type,
      required String targetName,
      Value<String?> targetAvatar,
      Value<String?> targetId,
      Value<String?> lastMessageId,
      Value<String?> lastMessageSequence,
      Value<String?> lastReadSequence,
      required String lastMessagePreview,
      required String lastMessageType,
      Value<String?> lastMessageSenderName,
      Value<bool> lastMessageIsSelf,
      Value<String> lastMessageStatus,
      Value<bool> lastMessageHasAtMe,
      required DateTime lastMessageTime,
      Value<int> unreadCount,
      Value<bool> isPinned,
      Value<bool> isMuted,
      required DateTime updatedAt,
      Value<String> tenantId,
      Value<String> userId,
      required int cachedAt,
      Value<int> groupMemberCount,
      Value<int?> groupMemberStatus,
      Value<String?> groupMemberAvatarsJson,
      Value<String?> groupMemberItemsJson,
      Value<int> rowid,
    });
typedef $$ConversationsTableUpdateCompanionBuilder =
    ConversationsCompanion Function({
      Value<String> chatId,
      Value<ConversationTypeDb> type,
      Value<String> targetName,
      Value<String?> targetAvatar,
      Value<String?> targetId,
      Value<String?> lastMessageId,
      Value<String?> lastMessageSequence,
      Value<String?> lastReadSequence,
      Value<String> lastMessagePreview,
      Value<String> lastMessageType,
      Value<String?> lastMessageSenderName,
      Value<bool> lastMessageIsSelf,
      Value<String> lastMessageStatus,
      Value<bool> lastMessageHasAtMe,
      Value<DateTime> lastMessageTime,
      Value<int> unreadCount,
      Value<bool> isPinned,
      Value<bool> isMuted,
      Value<DateTime> updatedAt,
      Value<String> tenantId,
      Value<String> userId,
      Value<int> cachedAt,
      Value<int> groupMemberCount,
      Value<int?> groupMemberStatus,
      Value<String?> groupMemberAvatarsJson,
      Value<String?> groupMemberItemsJson,
      Value<int> rowid,
    });

class $$ConversationsTableFilterComposer
    extends Composer<_$ImDatabase, $ConversationsTable> {
  $$ConversationsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get chatId => $composableBuilder(
    column: $table.chatId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnWithTypeConverterFilters<ConversationTypeDb, ConversationTypeDb, int>
  get type => $composableBuilder(
    column: $table.type,
    builder: (column) => ColumnWithTypeConverterFilters(column),
  );

  ColumnFilters<String> get targetName => $composableBuilder(
    column: $table.targetName,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get targetAvatar => $composableBuilder(
    column: $table.targetAvatar,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get targetId => $composableBuilder(
    column: $table.targetId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get lastMessageId => $composableBuilder(
    column: $table.lastMessageId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get lastMessageSequence => $composableBuilder(
    column: $table.lastMessageSequence,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get lastReadSequence => $composableBuilder(
    column: $table.lastReadSequence,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get lastMessagePreview => $composableBuilder(
    column: $table.lastMessagePreview,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get lastMessageType => $composableBuilder(
    column: $table.lastMessageType,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get lastMessageSenderName => $composableBuilder(
    column: $table.lastMessageSenderName,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get lastMessageIsSelf => $composableBuilder(
    column: $table.lastMessageIsSelf,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get lastMessageStatus => $composableBuilder(
    column: $table.lastMessageStatus,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get lastMessageHasAtMe => $composableBuilder(
    column: $table.lastMessageHasAtMe,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get lastMessageTime => $composableBuilder(
    column: $table.lastMessageTime,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get unreadCount => $composableBuilder(
    column: $table.unreadCount,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get isPinned => $composableBuilder(
    column: $table.isPinned,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get isMuted => $composableBuilder(
    column: $table.isMuted,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get tenantId => $composableBuilder(
    column: $table.tenantId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get userId => $composableBuilder(
    column: $table.userId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get cachedAt => $composableBuilder(
    column: $table.cachedAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get groupMemberCount => $composableBuilder(
    column: $table.groupMemberCount,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get groupMemberStatus => $composableBuilder(
    column: $table.groupMemberStatus,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get groupMemberAvatarsJson => $composableBuilder(
    column: $table.groupMemberAvatarsJson,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get groupMemberItemsJson => $composableBuilder(
    column: $table.groupMemberItemsJson,
    builder: (column) => ColumnFilters(column),
  );
}

class $$ConversationsTableOrderingComposer
    extends Composer<_$ImDatabase, $ConversationsTable> {
  $$ConversationsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get chatId => $composableBuilder(
    column: $table.chatId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get type => $composableBuilder(
    column: $table.type,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get targetName => $composableBuilder(
    column: $table.targetName,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get targetAvatar => $composableBuilder(
    column: $table.targetAvatar,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get targetId => $composableBuilder(
    column: $table.targetId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get lastMessageId => $composableBuilder(
    column: $table.lastMessageId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get lastMessageSequence => $composableBuilder(
    column: $table.lastMessageSequence,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get lastReadSequence => $composableBuilder(
    column: $table.lastReadSequence,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get lastMessagePreview => $composableBuilder(
    column: $table.lastMessagePreview,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get lastMessageType => $composableBuilder(
    column: $table.lastMessageType,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get lastMessageSenderName => $composableBuilder(
    column: $table.lastMessageSenderName,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get lastMessageIsSelf => $composableBuilder(
    column: $table.lastMessageIsSelf,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get lastMessageStatus => $composableBuilder(
    column: $table.lastMessageStatus,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get lastMessageHasAtMe => $composableBuilder(
    column: $table.lastMessageHasAtMe,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get lastMessageTime => $composableBuilder(
    column: $table.lastMessageTime,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get unreadCount => $composableBuilder(
    column: $table.unreadCount,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get isPinned => $composableBuilder(
    column: $table.isPinned,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get isMuted => $composableBuilder(
    column: $table.isMuted,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get tenantId => $composableBuilder(
    column: $table.tenantId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get userId => $composableBuilder(
    column: $table.userId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get cachedAt => $composableBuilder(
    column: $table.cachedAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get groupMemberCount => $composableBuilder(
    column: $table.groupMemberCount,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get groupMemberStatus => $composableBuilder(
    column: $table.groupMemberStatus,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get groupMemberAvatarsJson => $composableBuilder(
    column: $table.groupMemberAvatarsJson,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get groupMemberItemsJson => $composableBuilder(
    column: $table.groupMemberItemsJson,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$ConversationsTableAnnotationComposer
    extends Composer<_$ImDatabase, $ConversationsTable> {
  $$ConversationsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get chatId =>
      $composableBuilder(column: $table.chatId, builder: (column) => column);

  GeneratedColumnWithTypeConverter<ConversationTypeDb, int> get type =>
      $composableBuilder(column: $table.type, builder: (column) => column);

  GeneratedColumn<String> get targetName => $composableBuilder(
    column: $table.targetName,
    builder: (column) => column,
  );

  GeneratedColumn<String> get targetAvatar => $composableBuilder(
    column: $table.targetAvatar,
    builder: (column) => column,
  );

  GeneratedColumn<String> get targetId =>
      $composableBuilder(column: $table.targetId, builder: (column) => column);

  GeneratedColumn<String> get lastMessageId => $composableBuilder(
    column: $table.lastMessageId,
    builder: (column) => column,
  );

  GeneratedColumn<String> get lastMessageSequence => $composableBuilder(
    column: $table.lastMessageSequence,
    builder: (column) => column,
  );

  GeneratedColumn<String> get lastReadSequence => $composableBuilder(
    column: $table.lastReadSequence,
    builder: (column) => column,
  );

  GeneratedColumn<String> get lastMessagePreview => $composableBuilder(
    column: $table.lastMessagePreview,
    builder: (column) => column,
  );

  GeneratedColumn<String> get lastMessageType => $composableBuilder(
    column: $table.lastMessageType,
    builder: (column) => column,
  );

  GeneratedColumn<String> get lastMessageSenderName => $composableBuilder(
    column: $table.lastMessageSenderName,
    builder: (column) => column,
  );

  GeneratedColumn<bool> get lastMessageIsSelf => $composableBuilder(
    column: $table.lastMessageIsSelf,
    builder: (column) => column,
  );

  GeneratedColumn<String> get lastMessageStatus => $composableBuilder(
    column: $table.lastMessageStatus,
    builder: (column) => column,
  );

  GeneratedColumn<bool> get lastMessageHasAtMe => $composableBuilder(
    column: $table.lastMessageHasAtMe,
    builder: (column) => column,
  );

  GeneratedColumn<DateTime> get lastMessageTime => $composableBuilder(
    column: $table.lastMessageTime,
    builder: (column) => column,
  );

  GeneratedColumn<int> get unreadCount => $composableBuilder(
    column: $table.unreadCount,
    builder: (column) => column,
  );

  GeneratedColumn<bool> get isPinned =>
      $composableBuilder(column: $table.isPinned, builder: (column) => column);

  GeneratedColumn<bool> get isMuted =>
      $composableBuilder(column: $table.isMuted, builder: (column) => column);

  GeneratedColumn<DateTime> get updatedAt =>
      $composableBuilder(column: $table.updatedAt, builder: (column) => column);

  GeneratedColumn<String> get tenantId =>
      $composableBuilder(column: $table.tenantId, builder: (column) => column);

  GeneratedColumn<String> get userId =>
      $composableBuilder(column: $table.userId, builder: (column) => column);

  GeneratedColumn<int> get cachedAt =>
      $composableBuilder(column: $table.cachedAt, builder: (column) => column);

  GeneratedColumn<int> get groupMemberCount => $composableBuilder(
    column: $table.groupMemberCount,
    builder: (column) => column,
  );

  GeneratedColumn<int> get groupMemberStatus => $composableBuilder(
    column: $table.groupMemberStatus,
    builder: (column) => column,
  );

  GeneratedColumn<String> get groupMemberAvatarsJson => $composableBuilder(
    column: $table.groupMemberAvatarsJson,
    builder: (column) => column,
  );

  GeneratedColumn<String> get groupMemberItemsJson => $composableBuilder(
    column: $table.groupMemberItemsJson,
    builder: (column) => column,
  );
}

class $$ConversationsTableTableManager
    extends
        RootTableManager<
          _$ImDatabase,
          $ConversationsTable,
          Conversation,
          $$ConversationsTableFilterComposer,
          $$ConversationsTableOrderingComposer,
          $$ConversationsTableAnnotationComposer,
          $$ConversationsTableCreateCompanionBuilder,
          $$ConversationsTableUpdateCompanionBuilder,
          (
            Conversation,
            BaseReferences<_$ImDatabase, $ConversationsTable, Conversation>,
          ),
          Conversation,
          PrefetchHooks Function()
        > {
  $$ConversationsTableTableManager(_$ImDatabase db, $ConversationsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$ConversationsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$ConversationsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$ConversationsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> chatId = const Value.absent(),
                Value<ConversationTypeDb> type = const Value.absent(),
                Value<String> targetName = const Value.absent(),
                Value<String?> targetAvatar = const Value.absent(),
                Value<String?> targetId = const Value.absent(),
                Value<String?> lastMessageId = const Value.absent(),
                Value<String?> lastMessageSequence = const Value.absent(),
                Value<String?> lastReadSequence = const Value.absent(),
                Value<String> lastMessagePreview = const Value.absent(),
                Value<String> lastMessageType = const Value.absent(),
                Value<String?> lastMessageSenderName = const Value.absent(),
                Value<bool> lastMessageIsSelf = const Value.absent(),
                Value<String> lastMessageStatus = const Value.absent(),
                Value<bool> lastMessageHasAtMe = const Value.absent(),
                Value<DateTime> lastMessageTime = const Value.absent(),
                Value<int> unreadCount = const Value.absent(),
                Value<bool> isPinned = const Value.absent(),
                Value<bool> isMuted = const Value.absent(),
                Value<DateTime> updatedAt = const Value.absent(),
                Value<String> tenantId = const Value.absent(),
                Value<String> userId = const Value.absent(),
                Value<int> cachedAt = const Value.absent(),
                Value<int> groupMemberCount = const Value.absent(),
                Value<int?> groupMemberStatus = const Value.absent(),
                Value<String?> groupMemberAvatarsJson = const Value.absent(),
                Value<String?> groupMemberItemsJson = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => ConversationsCompanion(
                chatId: chatId,
                type: type,
                targetName: targetName,
                targetAvatar: targetAvatar,
                targetId: targetId,
                lastMessageId: lastMessageId,
                lastMessageSequence: lastMessageSequence,
                lastReadSequence: lastReadSequence,
                lastMessagePreview: lastMessagePreview,
                lastMessageType: lastMessageType,
                lastMessageSenderName: lastMessageSenderName,
                lastMessageIsSelf: lastMessageIsSelf,
                lastMessageStatus: lastMessageStatus,
                lastMessageHasAtMe: lastMessageHasAtMe,
                lastMessageTime: lastMessageTime,
                unreadCount: unreadCount,
                isPinned: isPinned,
                isMuted: isMuted,
                updatedAt: updatedAt,
                tenantId: tenantId,
                userId: userId,
                cachedAt: cachedAt,
                groupMemberCount: groupMemberCount,
                groupMemberStatus: groupMemberStatus,
                groupMemberAvatarsJson: groupMemberAvatarsJson,
                groupMemberItemsJson: groupMemberItemsJson,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String chatId,
                required ConversationTypeDb type,
                required String targetName,
                Value<String?> targetAvatar = const Value.absent(),
                Value<String?> targetId = const Value.absent(),
                Value<String?> lastMessageId = const Value.absent(),
                Value<String?> lastMessageSequence = const Value.absent(),
                Value<String?> lastReadSequence = const Value.absent(),
                required String lastMessagePreview,
                required String lastMessageType,
                Value<String?> lastMessageSenderName = const Value.absent(),
                Value<bool> lastMessageIsSelf = const Value.absent(),
                Value<String> lastMessageStatus = const Value.absent(),
                Value<bool> lastMessageHasAtMe = const Value.absent(),
                required DateTime lastMessageTime,
                Value<int> unreadCount = const Value.absent(),
                Value<bool> isPinned = const Value.absent(),
                Value<bool> isMuted = const Value.absent(),
                required DateTime updatedAt,
                Value<String> tenantId = const Value.absent(),
                Value<String> userId = const Value.absent(),
                required int cachedAt,
                Value<int> groupMemberCount = const Value.absent(),
                Value<int?> groupMemberStatus = const Value.absent(),
                Value<String?> groupMemberAvatarsJson = const Value.absent(),
                Value<String?> groupMemberItemsJson = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => ConversationsCompanion.insert(
                chatId: chatId,
                type: type,
                targetName: targetName,
                targetAvatar: targetAvatar,
                targetId: targetId,
                lastMessageId: lastMessageId,
                lastMessageSequence: lastMessageSequence,
                lastReadSequence: lastReadSequence,
                lastMessagePreview: lastMessagePreview,
                lastMessageType: lastMessageType,
                lastMessageSenderName: lastMessageSenderName,
                lastMessageIsSelf: lastMessageIsSelf,
                lastMessageStatus: lastMessageStatus,
                lastMessageHasAtMe: lastMessageHasAtMe,
                lastMessageTime: lastMessageTime,
                unreadCount: unreadCount,
                isPinned: isPinned,
                isMuted: isMuted,
                updatedAt: updatedAt,
                tenantId: tenantId,
                userId: userId,
                cachedAt: cachedAt,
                groupMemberCount: groupMemberCount,
                groupMemberStatus: groupMemberStatus,
                groupMemberAvatarsJson: groupMemberAvatarsJson,
                groupMemberItemsJson: groupMemberItemsJson,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map((e) => (e.readTable(table), BaseReferences(db, table, e)))
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$ConversationsTableProcessedTableManager =
    ProcessedTableManager<
      _$ImDatabase,
      $ConversationsTable,
      Conversation,
      $$ConversationsTableFilterComposer,
      $$ConversationsTableOrderingComposer,
      $$ConversationsTableAnnotationComposer,
      $$ConversationsTableCreateCompanionBuilder,
      $$ConversationsTableUpdateCompanionBuilder,
      (
        Conversation,
        BaseReferences<_$ImDatabase, $ConversationsTable, Conversation>,
      ),
      Conversation,
      PrefetchHooks Function()
    >;
typedef $$CallRecordsTableCreateCompanionBuilder =
    CallRecordsCompanion Function({
      required String callId,
      required String chatId,
      required int callType,
      required int status,
      Value<int> duration,
      required String callerId,
      required String calleeId,
      Value<String?> callerName,
      Value<String?> callerAvatar,
      Value<String?> calleeName,
      Value<String?> calleeAvatar,
      required DateTime startTime,
      Value<DateTime?> endTime,
      required bool isCaller,
      Value<String> tenantId,
      Value<String> userId,
      required int cachedAt,
      Value<int> rowid,
    });
typedef $$CallRecordsTableUpdateCompanionBuilder =
    CallRecordsCompanion Function({
      Value<String> callId,
      Value<String> chatId,
      Value<int> callType,
      Value<int> status,
      Value<int> duration,
      Value<String> callerId,
      Value<String> calleeId,
      Value<String?> callerName,
      Value<String?> callerAvatar,
      Value<String?> calleeName,
      Value<String?> calleeAvatar,
      Value<DateTime> startTime,
      Value<DateTime?> endTime,
      Value<bool> isCaller,
      Value<String> tenantId,
      Value<String> userId,
      Value<int> cachedAt,
      Value<int> rowid,
    });

class $$CallRecordsTableFilterComposer
    extends Composer<_$ImDatabase, $CallRecordsTable> {
  $$CallRecordsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get callId => $composableBuilder(
    column: $table.callId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get chatId => $composableBuilder(
    column: $table.chatId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get callType => $composableBuilder(
    column: $table.callType,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get status => $composableBuilder(
    column: $table.status,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get duration => $composableBuilder(
    column: $table.duration,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get callerId => $composableBuilder(
    column: $table.callerId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get calleeId => $composableBuilder(
    column: $table.calleeId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get callerName => $composableBuilder(
    column: $table.callerName,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get callerAvatar => $composableBuilder(
    column: $table.callerAvatar,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get calleeName => $composableBuilder(
    column: $table.calleeName,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get calleeAvatar => $composableBuilder(
    column: $table.calleeAvatar,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get startTime => $composableBuilder(
    column: $table.startTime,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get endTime => $composableBuilder(
    column: $table.endTime,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get isCaller => $composableBuilder(
    column: $table.isCaller,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get tenantId => $composableBuilder(
    column: $table.tenantId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get userId => $composableBuilder(
    column: $table.userId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get cachedAt => $composableBuilder(
    column: $table.cachedAt,
    builder: (column) => ColumnFilters(column),
  );
}

class $$CallRecordsTableOrderingComposer
    extends Composer<_$ImDatabase, $CallRecordsTable> {
  $$CallRecordsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get callId => $composableBuilder(
    column: $table.callId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get chatId => $composableBuilder(
    column: $table.chatId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get callType => $composableBuilder(
    column: $table.callType,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get status => $composableBuilder(
    column: $table.status,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get duration => $composableBuilder(
    column: $table.duration,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get callerId => $composableBuilder(
    column: $table.callerId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get calleeId => $composableBuilder(
    column: $table.calleeId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get callerName => $composableBuilder(
    column: $table.callerName,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get callerAvatar => $composableBuilder(
    column: $table.callerAvatar,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get calleeName => $composableBuilder(
    column: $table.calleeName,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get calleeAvatar => $composableBuilder(
    column: $table.calleeAvatar,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get startTime => $composableBuilder(
    column: $table.startTime,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get endTime => $composableBuilder(
    column: $table.endTime,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get isCaller => $composableBuilder(
    column: $table.isCaller,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get tenantId => $composableBuilder(
    column: $table.tenantId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get userId => $composableBuilder(
    column: $table.userId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get cachedAt => $composableBuilder(
    column: $table.cachedAt,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$CallRecordsTableAnnotationComposer
    extends Composer<_$ImDatabase, $CallRecordsTable> {
  $$CallRecordsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get callId =>
      $composableBuilder(column: $table.callId, builder: (column) => column);

  GeneratedColumn<String> get chatId =>
      $composableBuilder(column: $table.chatId, builder: (column) => column);

  GeneratedColumn<int> get callType =>
      $composableBuilder(column: $table.callType, builder: (column) => column);

  GeneratedColumn<int> get status =>
      $composableBuilder(column: $table.status, builder: (column) => column);

  GeneratedColumn<int> get duration =>
      $composableBuilder(column: $table.duration, builder: (column) => column);

  GeneratedColumn<String> get callerId =>
      $composableBuilder(column: $table.callerId, builder: (column) => column);

  GeneratedColumn<String> get calleeId =>
      $composableBuilder(column: $table.calleeId, builder: (column) => column);

  GeneratedColumn<String> get callerName => $composableBuilder(
    column: $table.callerName,
    builder: (column) => column,
  );

  GeneratedColumn<String> get callerAvatar => $composableBuilder(
    column: $table.callerAvatar,
    builder: (column) => column,
  );

  GeneratedColumn<String> get calleeName => $composableBuilder(
    column: $table.calleeName,
    builder: (column) => column,
  );

  GeneratedColumn<String> get calleeAvatar => $composableBuilder(
    column: $table.calleeAvatar,
    builder: (column) => column,
  );

  GeneratedColumn<DateTime> get startTime =>
      $composableBuilder(column: $table.startTime, builder: (column) => column);

  GeneratedColumn<DateTime> get endTime =>
      $composableBuilder(column: $table.endTime, builder: (column) => column);

  GeneratedColumn<bool> get isCaller =>
      $composableBuilder(column: $table.isCaller, builder: (column) => column);

  GeneratedColumn<String> get tenantId =>
      $composableBuilder(column: $table.tenantId, builder: (column) => column);

  GeneratedColumn<String> get userId =>
      $composableBuilder(column: $table.userId, builder: (column) => column);

  GeneratedColumn<int> get cachedAt =>
      $composableBuilder(column: $table.cachedAt, builder: (column) => column);
}

class $$CallRecordsTableTableManager
    extends
        RootTableManager<
          _$ImDatabase,
          $CallRecordsTable,
          CallRecordData,
          $$CallRecordsTableFilterComposer,
          $$CallRecordsTableOrderingComposer,
          $$CallRecordsTableAnnotationComposer,
          $$CallRecordsTableCreateCompanionBuilder,
          $$CallRecordsTableUpdateCompanionBuilder,
          (
            CallRecordData,
            BaseReferences<_$ImDatabase, $CallRecordsTable, CallRecordData>,
          ),
          CallRecordData,
          PrefetchHooks Function()
        > {
  $$CallRecordsTableTableManager(_$ImDatabase db, $CallRecordsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$CallRecordsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$CallRecordsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$CallRecordsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> callId = const Value.absent(),
                Value<String> chatId = const Value.absent(),
                Value<int> callType = const Value.absent(),
                Value<int> status = const Value.absent(),
                Value<int> duration = const Value.absent(),
                Value<String> callerId = const Value.absent(),
                Value<String> calleeId = const Value.absent(),
                Value<String?> callerName = const Value.absent(),
                Value<String?> callerAvatar = const Value.absent(),
                Value<String?> calleeName = const Value.absent(),
                Value<String?> calleeAvatar = const Value.absent(),
                Value<DateTime> startTime = const Value.absent(),
                Value<DateTime?> endTime = const Value.absent(),
                Value<bool> isCaller = const Value.absent(),
                Value<String> tenantId = const Value.absent(),
                Value<String> userId = const Value.absent(),
                Value<int> cachedAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => CallRecordsCompanion(
                callId: callId,
                chatId: chatId,
                callType: callType,
                status: status,
                duration: duration,
                callerId: callerId,
                calleeId: calleeId,
                callerName: callerName,
                callerAvatar: callerAvatar,
                calleeName: calleeName,
                calleeAvatar: calleeAvatar,
                startTime: startTime,
                endTime: endTime,
                isCaller: isCaller,
                tenantId: tenantId,
                userId: userId,
                cachedAt: cachedAt,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String callId,
                required String chatId,
                required int callType,
                required int status,
                Value<int> duration = const Value.absent(),
                required String callerId,
                required String calleeId,
                Value<String?> callerName = const Value.absent(),
                Value<String?> callerAvatar = const Value.absent(),
                Value<String?> calleeName = const Value.absent(),
                Value<String?> calleeAvatar = const Value.absent(),
                required DateTime startTime,
                Value<DateTime?> endTime = const Value.absent(),
                required bool isCaller,
                Value<String> tenantId = const Value.absent(),
                Value<String> userId = const Value.absent(),
                required int cachedAt,
                Value<int> rowid = const Value.absent(),
              }) => CallRecordsCompanion.insert(
                callId: callId,
                chatId: chatId,
                callType: callType,
                status: status,
                duration: duration,
                callerId: callerId,
                calleeId: calleeId,
                callerName: callerName,
                callerAvatar: callerAvatar,
                calleeName: calleeName,
                calleeAvatar: calleeAvatar,
                startTime: startTime,
                endTime: endTime,
                isCaller: isCaller,
                tenantId: tenantId,
                userId: userId,
                cachedAt: cachedAt,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map((e) => (e.readTable(table), BaseReferences(db, table, e)))
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$CallRecordsTableProcessedTableManager =
    ProcessedTableManager<
      _$ImDatabase,
      $CallRecordsTable,
      CallRecordData,
      $$CallRecordsTableFilterComposer,
      $$CallRecordsTableOrderingComposer,
      $$CallRecordsTableAnnotationComposer,
      $$CallRecordsTableCreateCompanionBuilder,
      $$CallRecordsTableUpdateCompanionBuilder,
      (
        CallRecordData,
        BaseReferences<_$ImDatabase, $CallRecordsTable, CallRecordData>,
      ),
      CallRecordData,
      PrefetchHooks Function()
    >;

class $ImDatabaseManager {
  final _$ImDatabase _db;
  $ImDatabaseManager(this._db);
  $$MessagesTableTableManager get messages =>
      $$MessagesTableTableManager(_db, _db.messages);
  $$ConversationsTableTableManager get conversations =>
      $$ConversationsTableTableManager(_db, _db.conversations);
  $$CallRecordsTableTableManager get callRecords =>
      $$CallRecordsTableTableManager(_db, _db.callRecords);
}
