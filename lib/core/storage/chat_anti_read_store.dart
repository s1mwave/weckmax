import '../config/build_profile.dart';
import '../config/komet_settings.dart';
import 'per_chat_json_store.dart';

enum ChatAntiReadMode { inherit, on, off }

class ChatAntiReadStore extends PerChatJsonStore<bool> {
  ChatAntiReadStore._()
    : super(
        prefsKey: 'chat_anti_read',
        fromJson: (raw) => raw is bool ? raw : null,
        toJson: (value) => value,
      );

  static final ChatAntiReadStore instance = ChatAntiReadStore._();

  ChatAntiReadMode modeOf(int accountId, int chatId) =>
      switch (read(accountId, chatId)) {
        null => ChatAntiReadMode.inherit,
        true => ChatAntiReadMode.on,
        false => ChatAntiReadMode.off,
      };

  Future<void> setMode(int accountId, int chatId, ChatAntiReadMode mode) =>
      write(accountId, chatId, switch (mode) {
        ChatAntiReadMode.inherit => null,
        ChatAntiReadMode.on => true,
        ChatAntiReadMode.off => false,
      });

  bool readsStayLocal(int accountId, int chatId) =>
      BuildProfile.stealthPresence &&
      (read(accountId, chatId) ?? KometSettings.readReceiptsStayLocal);
}
