import 'package:drift/drift.dart' hide isNull;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shengyu_ui_admin_im/infrastructure/database/im_database.dart';
import 'package:shengyu_ui_admin_im/infrastructure/database/tables/messages_table.dart';

void main() {
  test('Drift v5 -> v6 migration adds tenant_id composite PKs and cleans empty client_message_id', () async {
    final executor = NativeDatabase.memory(
      setup: (rawDb) {
        // 模拟 v5 历史表结构（无 tenant_id，旧主键，含空串 client_message_id）
        rawDb.execute('''
          CREATE TABLE conversations (
            user_id TEXT NOT NULL DEFAULT '',
            chat_id TEXT NOT NULL,
            type TEXT NOT NULL,
            target_name TEXT NOT NULL,
            target_avatar TEXT,
            target_id TEXT NOT NULL,
            last_message_id TEXT,
            last_message_sequence INTEGER,
            last_read_sequence INTEGER,
            last_message_preview TEXT,
            last_message_type TEXT,
            last_message_sender_name TEXT,
            last_message_is_self INTEGER,
            last_message_status TEXT,
            last_message_has_at_me INTEGER,
            last_message_time INTEGER,
            unread_count INTEGER NOT NULL DEFAULT 0,
            is_pinned INTEGER NOT NULL DEFAULT 0,
            is_muted INTEGER NOT NULL DEFAULT 0,
            group_member_avatars_json TEXT,
            group_member_items_json TEXT,
            updated_at INTEGER NOT NULL,
            PRIMARY KEY (user_id, chat_id)
          );
        ''');
        rawDb.execute('''
          CREATE TABLE messages (
            user_id TEXT NOT NULL DEFAULT '',
            message_id TEXT NOT NULL,
            client_message_id TEXT,
            chat_id TEXT NOT NULL,
            type TEXT NOT NULL,
            status TEXT NOT NULL,
            content TEXT NOT NULL,
            sender_id TEXT NOT NULL,
            sender_name TEXT NOT NULL,
            sender_avatar TEXT,
            sent_at INTEGER NOT NULL,
            sequence INTEGER,
            is_outgoing INTEGER NOT NULL,
            extra_json TEXT,
            quote_info_json TEXT,
            created_at INTEGER NOT NULL,
            cached_at INTEGER NOT NULL DEFAULT 0,
            PRIMARY KEY (user_id, message_id)
          );
        ''');
        rawDb.execute('''
          CREATE TABLE call_records (
            user_id TEXT NOT NULL DEFAULT '',
            call_id TEXT NOT NULL,
            chat_id TEXT NOT NULL,
            caller_id TEXT NOT NULL,
            caller_name TEXT NOT NULL,
            caller_avatar TEXT,
            callee_id TEXT NOT NULL,
            callee_name TEXT NOT NULL,
            callee_avatar TEXT,
            call_type INTEGER NOT NULL,
            status INTEGER NOT NULL,
            duration INTEGER NOT NULL DEFAULT 0,
            start_time INTEGER NOT NULL,
            end_time INTEGER,
            created_at INTEGER NOT NULL,
            PRIMARY KEY (user_id, call_id)
          );
        ''');
        rawDb.execute('''
          INSERT INTO messages (
            user_id, message_id, client_message_id, chat_id, type, status,
            content, sender_id, sender_name, sent_at, is_outgoing, created_at, cached_at
          ) VALUES (
            'u1', 'm1', '', 'c1', 'text', 'sent',
            'hello v5', 'u1', 'Alice', 1700000000000, 1, 1700000000000, 1700000000000
          );
        ''');
        rawDb.execute('PRAGMA user_version = 5;');
      },
    );

    final db = ImDatabase(executor);
    addTearDown(() async => db.close());

    // 触发 v5 -> v6 迁移并校验历史空串 client_message_id 已清洗为 NULL
    final migratedRows = await db
        .customSelect("SELECT tenant_id, user_id, message_id, client_message_id FROM messages WHERE message_id = 'm1'")
        .get();
    expect(migratedRows, hasLength(1));
    expect(migratedRows.first.read<String?>('client_message_id'), isNull);

    // 验证复合主键 {tenant_id, user_id, message_id} 支持不同租户写入同 user_id + message_id 不冲突
    final now = DateTime.now();
    final cachedAt = now.millisecondsSinceEpoch;
    await db.into(db.messages).insert(
          MessagesCompanion.insert(
            tenantId: const Value('100'),
            userId: const Value('u_shared'),
            messageId: 'm_same',
            chatId: 'chat_1',
            type: MessageTypeDb.text,
            status: MessageStatusDb.sent,
            content: 'tenant 100 msg',
            senderId: 'u_shared',
            senderName: 'User',
            sentAt: now,
            isOutgoing: true,
            createdAt: now,
            cachedAt: cachedAt,
          ),
        );
    await db.into(db.messages).insert(
          MessagesCompanion.insert(
            tenantId: const Value('200'),
            userId: const Value('u_shared'),
            messageId: 'm_same',
            chatId: 'chat_1',
            type: MessageTypeDb.text,
            status: MessageStatusDb.sent,
            content: 'tenant 200 msg',
            senderId: 'u_shared',
            senderName: 'User',
            sentAt: now,
            isOutgoing: true,
            createdAt: now,
            cachedAt: cachedAt,
          ),
        );

    final tenant100 = await (db.select(db.messages)
          ..where((t) => t.tenantId.equals('100') & t.messageId.equals('m_same')))
        .getSingle();
    final tenant200 = await (db.select(db.messages)
          ..where((t) => t.tenantId.equals('200') & t.messageId.equals('m_same')))
        .getSingle();
    expect(tenant100.content, 'tenant 100 msg');
    expect(tenant200.content, 'tenant 200 msg');
  });
}
