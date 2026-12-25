import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:komet/backend/api.dart';
import 'package:komet/backend/modules/chat_parsing.dart';
import 'package:komet/backend/modules/chats.dart';
import 'package:komet/core/config/komet_settings.dart';
import 'package:komet/core/protocol/opcode_map.dart';
import 'package:komet/core/protocol/packet.dart';
import 'package:komet/core/storage/app_database.dart';
import 'package:komet/core/storage/chat_anti_read_store.dart';
import 'package:komet/core/storage/ghost_read_store.dart';
import 'package:komet/core/storage/per_chat_json_store.dart';
import 'package:path_provider_platform_interface/path_provider_platform_interface.dart';
import 'package:plugin_platform_interface/plugin_platform_interface.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _SyntheticPathProvider extends PathProviderPlatform
    with MockPlatformInterfaceMixin {
  _SyntheticPathProvider(this.path);

  final String path;

  @override
  Future<String?> getApplicationSupportPath() async => path;
}

class _RecordingApi extends Api {
  final markedChats = <int>[];

  @override
  Future<Packet> sendRequest(
    int opcode,
    Map<dynamic, dynamic> payload, {
    bool silent = false,
    void Function()? beforeSend,
  }) async {
    if (opcode == Opcode.chatMark) markedChats.add(payload['chatId'] as int);
    return Packet(cmd: CmdType.ok, payload: const <String, dynamic>{});
  }
}

const _account = 1;
const _hiddenChat = 900201;
const _openChat = 900202;

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final store = ChatAntiReadStore.instance;
  late Directory directory;

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    directory = await Directory.systemTemp.createTemp('synthetic_anti_read');
    PathProviderPlatform.instance = _SyntheticPathProvider(directory.path);
    KometSettings.antiRead.value = false;
    await store.clearAll();
    await GhostReadStore.instance.clearAll();
    await AppDatabase.init();
    await AppDatabase.saveProfile(ProfileData.stub(_account));
    await AppDatabase.saveChats([
      for (final chatId in const [_hiddenChat, _openChat])
        CachedChat(
          id: chatId,
          accountId: _account,
          type: 'DIALOG',
          title: 'Synthetic dialog',
          unreadCount: 3,
          lastEventTime: 0,
          cachedAt: 0,
          dontDisturbUntil: 0,
          isOnline: false,
          seenTime: 0,
          participants: const {_account: 0, 20: 0},
        ).toDbRow()..['in_list'] = ChatListState.visible,
    ]);
  });

  tearDown(() async {
    await PerChatJsonStore.flushAll();
    KometSettings.antiRead.value = false;
    await AppDatabase.close();
    await directory.delete(recursive: true);
  });

  Future<void> read(Api api, int chatId) => chats.markReadUpTo(
    api,
    _account,
    chatId,
    '101',
    1000,
    remaining: 1,
  );

  test('a chat without its own mode follows the global setting', () {
    expect(store.modeOf(_account, _openChat), ChatAntiReadMode.inherit);
    expect(store.readsStayLocal(_account, _openChat), isFalse);

    KometSettings.antiRead.value = true;
    expect(store.readsStayLocal(_account, _openChat), isTrue);
  });

  test('only the chat with hidden reads keeps its receipt local', () async {
    final api = _RecordingApi();
    await store.setMode(_account, _hiddenChat, ChatAntiReadMode.on);

    await read(api, _hiddenChat);
    await read(api, _openChat);

    expect(api.markedChats, [_openChat]);
    expect(GhostReadStore.instance.of(_account, _hiddenChat)?.mark, 1000);
    expect(GhostReadStore.instance.of(_account, _openChat), isNull);
  });

  test('a chat can show reads while the global setting hides them', () async {
    final api = _RecordingApi();
    KometSettings.antiRead.value = true;
    await store.setMode(_account, _openChat, ChatAntiReadMode.off);

    await read(api, _hiddenChat);
    await read(api, _openChat);

    expect(api.markedChats, [_openChat]);
  });

  test('turning the global setting off keeps hidden chats hidden', () async {
    final api = _RecordingApi();
    KometSettings.antiRead.value = true;
    await store.setMode(_account, _hiddenChat, ChatAntiReadMode.on);
    await read(api, _hiddenChat);
    await read(api, _openChat);
    expect(api.markedChats, isEmpty);

    KometSettings.antiRead.value = false;
    await chats.revealAllLocalReads(api, accountId: _account);

    expect(api.markedChats, [_openChat]);
  });

  test('returning to the global setting removes the override', () async {
    await store.setMode(_account, _hiddenChat, ChatAntiReadMode.on);
    await store.setMode(_account, _hiddenChat, ChatAntiReadMode.inherit);

    expect(store.modeOf(_account, _hiddenChat), ChatAntiReadMode.inherit);
    expect(store.readsStayLocal(_account, _hiddenChat), isFalse);
  });
}
