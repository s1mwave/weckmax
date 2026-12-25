import 'per_chat_json_store.dart';

class PeerNoteStore extends PerChatJsonStore<String> {
  PeerNoteStore._()
    : super(
        prefsKey: 'peer_notes',
        fromJson: (raw) =>
            raw is String && raw.trim().isNotEmpty ? raw : null,
        toJson: (value) => value,
      );

  static final PeerNoteStore instance = PeerNoteStore._();

  static const int maxLength = 1000;

  String? noteOf(int accountId, int userId) => read(accountId, userId);

  Future<void> setNote(int accountId, int userId, String text) {
    final trimmed = text.trim();
    return write(accountId, userId, trimmed.isEmpty ? null : trimmed);
  }
}
