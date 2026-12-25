import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:komet/backend/modules/chat_parsing.dart';
import 'package:komet/backend/modules/chats.dart';
import 'package:komet/backend/modules/messages.dart';
import 'package:komet/core/storage/app_database.dart';
import 'package:path_provider_platform_interface/path_provider_platform_interface.dart';
import 'package:plugin_platform_interface/plugin_platform_interface.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

class _SyntheticPathProvider extends PathProviderPlatform
    with MockPlatformInterfaceMixin {
  _SyntheticPathProvider(this.path);

  final String path;

  @override
  Future<String?> getApplicationSupportPath() async => path;
}

const _account = 1;
const _peer = 20;
const _firstChat = 900301;
const _secondChat = 900302;

Map<String, dynamic> _message(
  String id,
  int chatId, {
  required int time,
  int senderId = _peer,
}) => CachedMessage(
  id: id,
  accountId: _account,
  chatId: chatId,
  senderId: senderId,
  text: 'Synthetic $id',
  time: time,
).toDbRow();

Future<List<String>> _feed({
  int limit = 10,
  Set<int> excluded = const {},
}) async => [
  for (final row in await AppDatabase.loadDeletedMessages(
    _account,
    limit: limit,
    excludedChatIds: excluded,
  ))
    row['id'] as String,
];

void main() {
  late Directory directory;

  setUp(() async {
    directory = await Directory.systemTemp.createTemp('synthetic_feed');
    PathProviderPlatform.instance = _SyntheticPathProvider(directory.path);
    await AppDatabase.init();
    await AppDatabase.saveProfile(ProfileData.stub(_account));
    await AppDatabase.saveChats([
      for (final chatId in const [_firstChat, _secondChat])
        CachedChat(
          id: chatId,
          accountId: _account,
          type: 'CHAT',
          title: 'Synthetic chat',
          unreadCount: 0,
          lastEventTime: 0,
          cachedAt: 0,
          dontDisturbUntil: 0,
          isOnline: false,
          seenTime: 0,
          participants: const {_account: 0, _peer: 0},
        ).toDbRow()..['in_list'] = ChatListState.visible,
    ]);
    await AppDatabase.saveMessages([
      _message('101', _firstChat, time: 1000),
      _message('102', _firstChat, time: 2000),
      _message('103', _secondChat, time: 3000),
      _message('104', _secondChat, time: 4000, senderId: _account),
    ]);
  });

  tearDown(() async {
    await AppDatabase.close();
    await directory.delete(recursive: true);
  });

  test('the feed joins chats and puts the latest deletion first', () async {
    await AppDatabase.markMessageDeleted(_account, _secondChat, '103');
    await Future<void>.delayed(const Duration(milliseconds: 5));
    await AppDatabase.markMessageDeleted(_account, _firstChat, '101');

    expect(await _feed(), ['101', '103']);
    expect(await _feed(limit: 1), ['101']);
  });

  test('own messages and excluded chats stay out of the feed', () async {
    await AppDatabase.markMessagesDeleted(_account, _secondChat, const [
      '103',
      '104',
    ]);
    await AppDatabase.markMessageDeleted(_account, _firstChat, '101');

    expect(await _feed(excluded: const {_secondChat}), ['101']);
    expect(await _feed(), isNot(contains('104')));
  });

  test('saving or deleting again keeps the first deletion time', () async {
    await AppDatabase.markMessageDeleted(_account, _firstChat, '101');
    final before = await AppDatabase.loadDeletedMessages(_account, limit: 1);
    await Future<void>.delayed(const Duration(milliseconds: 5));

    final stored = await AppDatabase.loadMessage(_account, _firstChat, '101');
    await AppDatabase.saveMessages([Map<String, dynamic>.from(stored!)]);
    await AppDatabase.markMessageDeleted(_account, _firstChat, '101');

    final after = await AppDatabase.loadDeletedMessages(_account, limit: 1);
    expect(after.single['deleted_at'], before.single['deleted_at']);
  });

  test('deleting an unknown message is harmless', () async {
    await AppDatabase.markMessageDeleted(_account, 900399, '999');

    expect(await _feed(), isEmpty);
  });

  test('clearing a chat removes its messages from the feed', () async {
    await AppDatabase.markMessageDeleted(_account, _firstChat, '101');
    await AppDatabase.clearMessages(_account, _firstChat);

    expect(await _feed(), isEmpty);
  });

  test('messages deleted before the upgrade use their own time', () async {
    await AppDatabase.close();
    final raw = await databaseFactory.openDatabase(
      '${directory.path}${Platform.pathSeparator}komet.db',
    );
    await raw.execute('DROP TABLE deleted_log');
    await raw.execute('DROP INDEX idx_messages_deleted');
    await raw.update('messages', {'deleted': 1}, where: "id = '102'");
    await raw.setVersion(31);
    await raw.close();

    final rows = await AppDatabase.loadDeletedMessages(_account, limit: 10);
    expect(rows.single['deleted_at'], 2000);
  });
}
