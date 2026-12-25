import 'dart:async';

import 'package:flutter/material.dart';
import 'package:material_symbols_icons/symbols.dart';

import '../../../backend/modules/chat_preview.dart';
import '../../../backend/modules/chats.dart';
import '../../../backend/modules/messages.dart';
import '../../../core/config/komet_settings.dart';
import '../../../core/security/archive_lock.dart';
import '../../../core/storage/app_database.dart';
import '../../../core/storage/archived_chats_store.dart';
import '../../../core/storage/chat_encryption_store.dart';
import '../../../core/storage/token_storage.dart';
import '../../../core/utils/debouncer.dart';
import '../../../core/utils/format.dart';
import '../../../l10n/app_localizations.dart';
import '../../widgets/connection_status.dart';
import '../../widgets/komet_avatar.dart';
import '../../widgets/settings_card.dart';
import '../../widgets/small_spinner.dart';
import '../../widgets/swipe_route.dart';
import 'chat_screen.dart';

typedef _Entry = ({CachedMessage message, int deletedAt});

class DeletedMessagesScreen extends StatefulWidget {
  const DeletedMessagesScreen({super.key});

  @override
  State<DeletedMessagesScreen> createState() => _DeletedMessagesScreenState();
}

class _DeletedMessagesScreenState extends State<DeletedMessagesScreen> {
  static const int _pageSize = 100;
  static const double _loadMoreExtent = 600;

  final _scrollController = ScrollController();
  final _reloadDebounce = Debouncer(const Duration(milliseconds: 300));
  StreamSubscription<MessageEvent>? _eventsSub;

  int _accountId = 0;
  int _limit = _pageSize;
  int _loadSeq = 0;
  bool _loading = true;
  bool _hasMore = false;
  List<_Entry> _entries = const [];
  Map<int, CachedChat> _chatsById = const {};

  @override
  void initState() {
    super.initState();
    _scrollController.addListener(_onScroll);
    _eventsSub = chats.messageEvents
        .where((event) => event is MessageMarkedDeletedEvent)
        .listen((_) => _reloadDebounce.run(_reload));
    _reload();
  }

  @override
  void dispose() {
    _eventsSub?.cancel();
    _reloadDebounce.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  void _reload() => unawaited(_load());

  void _onScroll() {
    if (!_hasMore || _loading) return;
    if (_scrollController.position.extentAfter > _loadMoreExtent) return;
    _loading = true;
    _limit += _pageSize;
    _reload();
  }

  Future<void> _load() async {
    final seq = ++_loadSeq;
    final limit = _limit;
    final accountId = await TokenStorage.getActiveAccountId() ?? 0;
    final rows = await AppDatabase.loadDeletedMessages(
      accountId,
      limit: limit,
      excludedChatIds: ArchiveLock.instance.enabled.value
          ? ArchivedChatsStore.instance.archivedChatIds(accountId)
          : const {},
    );
    final messages = await CachedMessage.fromDbRowsAsync(rows);
    final chatRows = await AppDatabase.loadChatsByIds(
      accountId,
      {for (final message in messages) message.chatId}.toList(),
    );
    if (!mounted || seq != _loadSeq) return;
    setState(() {
      _accountId = accountId;
      _entries = [
        for (final (index, message) in messages.indexed)
          (message: message, deletedAt: rows[index]['deleted_at'] as int),
      ];
      _chatsById = {
        for (final row in chatRows) row['id'] as int: CachedChat.fromDbRow(row),
      };
      _hasMore = rows.length == limit;
      _loading = false;
    });
  }

  ({String name, String avatar, int? peerId}) _identityOf(
    AppLocalizations l10n,
    CachedChat? chat,
    int chatId,
  ) {
    if (chatId == 0) {
      return (
        name: l10n.searchScreenSavedMessages,
        avatar: chat?.iconUrl ?? '',
        peerId: null,
      );
    }
    final peerId = chat?.type == 'DIALOG' ? chatId ^ _accountId : null;
    final title = chat?.title ?? '';
    if (peerId == null || peerId <= 0) {
      return (name: title, avatar: chat?.iconUrl ?? '', peerId: null);
    }
    final cachedAvatar = ContactCache.getAvatar(peerId) ?? '';
    return (
      name:
          ContactCache.get(peerId) ??
          (title.isEmpty ? l10n.userFallbackName(peerId) : title),
      avatar: cachedAvatar.isEmpty ? chat?.iconUrl ?? '' : cachedAvatar,
      peerId: peerId,
    );
  }

  String _bodyOf(AppLocalizations l10n, CachedMessage message) {
    if (message.e2ee != CachedMessage.e2eeNone ||
        ChatEncryptionStore.instance.isEnabled(_accountId, message.chatId)) {
      return l10n.deletedFeedEncrypted;
    }
    final text = message.text ?? '';
    if (text.isNotEmpty) return text;
    return messagePreviewText(message.previewPayload) ??
        l10n.scheduledAttachGeneric;
  }

  void _open(CachedMessage message, String name, String avatar, String type) {
    pushSwipeable(
      context,
      (_) => ChatScreen(
        chatId: message.chatId,
        name: name,
        imageUrl: avatar,
        chatType: type,
        initialMessageId: message.id,
        initialMessageTime: message.time,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final l10n = AppLocalizations.of(context)!;
    return Scaffold(
      backgroundColor: cs.surface,
      appBar: ConnectionTitleBar(
        titleText: l10n.deletedFeedTitle,
        backgroundColor: cs.surface,
      ),
      body: SafeArea(
        top: false,
        child: ValueListenableBuilder<bool>(
          valueListenable: KometSettings.viewDeleted,
          builder: (context, keepsDeleted, _) => Column(
            children: [
              if (!keepsDeleted)
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
                  child: SettingsCard(
                    children: [
                      SettingsToggleTile(
                        icon: Symbols.delete_history,
                        label: l10n.deletedFeedEnable,
                        subtitle: l10n.deletedFeedEnableSubtitle,
                        value: keepsDeleted,
                        onChanged: KometSettings.setViewDeleted,
                      ),
                    ],
                  ),
                ),
              Expanded(child: _content(cs, l10n)),
            ],
          ),
        ),
      ),
    );
  }

  Widget _content(ColorScheme cs, AppLocalizations l10n) {
    if (_entries.isEmpty) {
      return _loading
          ? const Center(child: SmallSpinner(size: 36))
          : _empty(cs, l10n);
    }
    return ListView.separated(
      controller: _scrollController,
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 40),
      itemCount: _entries.length,
      separatorBuilder: (_, _) => const SizedBox(height: 8),
      itemBuilder: (context, index) => _tile(cs, l10n, _entries[index]),
    );
  }

  Widget _empty(ColorScheme cs, AppLocalizations l10n) => Center(
    child: Padding(
      padding: const EdgeInsets.symmetric(horizontal: 32),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Symbols.delete_history, size: 56, color: cs.onSurfaceVariant),
          const SizedBox(height: 12),
          Text(
            l10n.deletedFeedEmpty,
            textAlign: TextAlign.center,
            style: TextStyle(color: cs.onSurface, fontSize: 16),
          ),
          const SizedBox(height: 6),
          Text(
            l10n.deletedFeedEmptyHint,
            textAlign: TextAlign.center,
            style: TextStyle(color: cs.onSurfaceVariant, fontSize: 13),
          ),
        ],
      ),
    ),
  );

  Widget _tile(ColorScheme cs, AppLocalizations l10n, _Entry entry) {
    final message = entry.message;
    final chat = _chatsById[message.chatId];
    final identity = _identityOf(l10n, chat, message.chatId);
    final type = chat?.type ?? 'CHAT';
    final sender = type == 'CHAT' ? ContactCache.get(message.senderId) : null;
    return Material(
      key: ValueKey(message.id),
      color: cs.surfaceContainerHigh,
      borderRadius: BorderRadius.circular(18),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () => _open(message, identity.name, identity.avatar, type),
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              KometAvatar(
                name: identity.name,
                imageUrl: identity.avatar,
                size: 42,
                userId: identity.peerId,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      identity.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: cs.onSurface,
                        fontSize: 15,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    if (sender != null)
                      Text(
                        sender,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(color: cs.primary, fontSize: 13),
                      ),
                    const SizedBox(height: 2),
                    Text(
                      _bodyOf(l10n, message),
                      maxLines: 6,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(color: cs.onSurface, fontSize: 14),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      formatDateTimeWords(
                        l10n,
                        DateTime.fromMillisecondsSinceEpoch(entry.deletedAt),
                      ),
                      style: TextStyle(
                        color: cs.onSurfaceVariant,
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
