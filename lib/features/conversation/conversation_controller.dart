import 'dart:async';

import 'package:flutter/widgets.dart';

import '../../core/chat_id.dart';
import '../../core/validators.dart';
import '../../data/models/chat.dart';
import '../../data/models/message.dart';
import '../../data/repositories/repositories.dart';

/// State and actions for one open conversation: the live chat summary, the
/// loaded page of messages, paging, typing signals, read receipts, and the
/// reply / edit draft.
class ConversationController extends ChangeNotifier {
  ConversationController({
    required ChatRepository repository,
    required this.me,
    required this.otherUid,
    this.pageSize = 40,
  }) : _repo = repository,
       chatId = chatIdFor(me, otherUid);

  final ChatRepository _repo;
  final String me;
  final String otherUid;
  final String chatId;
  final int pageSize;

  /// Typing is re-announced at most this often while the person types...
  static const Duration typingRefresh = Duration(seconds: 4);

  /// ...and cleared after this long without a keystroke.
  static const Duration typingIdle = Duration(seconds: 5);

  late int _limit = pageSize;
  StreamSubscription<Chat?>? _chatSub;
  StreamSubscription<MessagePage>? _pageSub;
  Timer? _idleTimer;
  DateTime? _typingSentAt;
  bool _disposed = false;
  bool _markingRead = false;

  Chat? chat;
  MessagePage? page;
  Object? error;
  bool loadingMore = false;
  ReplyPreview? replyTo;
  Message? editing;

  /// Ids of messages that arrived while the conversation was open; the list
  /// animates these in. Older pages and the first load do not animate.
  final Map<String, DateTime> _arrivedAt = {};
  final Set<String> _seenIds = {};

  /// How long after arriving a message still plays its entrance.
  static const Duration freshWindow = Duration(seconds: 2);

  bool isFresh(String messageId) {
    final at = _arrivedAt[messageId];
    return at != null && DateTime.now().difference(at) < freshWindow;
  }

  bool _firstPage = true;

  List<Message> get messages => page?.messages ?? const [];
  bool get hasMore => page?.hasMore ?? false;
  bool get isLoading => page == null && error == null;
  bool get isTypingOut => _typingSentAt != null;

  Future<void> start() async {
    try {
      await _repo.ensureChat(me, otherUid);
    } catch (e) {
      _fail(e);
      return;
    }
    if (_disposed) return;
    _chatSub = _repo.watchChat(chatId).listen((c) {
      chat = c;
      _notify();
      _maybeMarkRead();
    }, onError: _fail);
    _listenToMessages();
  }

  void _listenToMessages() {
    unawaited(_pageSub?.cancel());
    _pageSub = _repo.watchMessages(chatId, limit: _limit).listen((p) {
      _trackFresh(p.messages);
      page = p;
      loadingMore = false;
      error = null;
      _notify();
      _maybeMarkRead();
    }, onError: _fail);
  }

  void _trackFresh(List<Message> newestFirst) {
    final newestSeen = messages.isEmpty ? null : messages.first;
    for (final m in newestFirst) {
      if (_seenIds.add(m.id) && !_firstPage) {
        // Only messages newer than what was on screen count as arrivals.
        final isNewer =
            newestSeen == null ||
            m.pending ||
            (m.sentAt != null &&
                newestSeen.sentAt != null &&
                m.sentAt!.isAfter(newestSeen.sentAt!));
        if (isNewer) {
          _arrivedAt[m.id] = DateTime.now();
        }
      }
    }
    _firstPage = false;
  }

  void loadMore() {
    if (loadingMore || !hasMore) return;
    loadingMore = true;
    _limit += pageSize;
    _notify();
    _listenToMessages();
  }

  // -------------------------------------------------------------- sending

  /// Sends (or saves an edit of) [raw]. Returns false if there was nothing
  /// to send. [onError] runs if the server later rejects the write.
  bool submit(String raw, {void Function(String text)? onError}) {
    final text = Validators.cleanMessage(raw);
    if (text == null) return false;
    final edit = editing;
    if (edit != null) {
      editing = null;
      _notify();
      unawaited(
        _repo
            .editMessage(
              chatId: chatId,
              messageId: edit.id,
              me: me,
              text: text,
              isLatest: messages.isNotEmpty && messages.first.id == edit.id,
            )
            .catchError((Object _) => onError?.call(text)),
      );
      return true;
    }
    final reply = replyTo;
    replyTo = null;
    _idleTimer?.cancel();
    _typingSentAt = null; // the send batch clears the typing flag
    _repo.sendMessage(
      chatId: chatId,
      me: me,
      other: otherUid,
      text: text,
      replyTo: reply,
      onError: (_) => onError?.call(text),
    );
    _notify();
    return true;
  }

  void startReply(Message m) {
    if (m.deleted) return;
    editing = null;
    replyTo = ReplyPreview(messageId: m.id, senderId: m.senderId, text: m.text);
    _notify();
  }

  void startEdit(Message m) {
    replyTo = null;
    editing = m;
    _notify();
  }

  void cancelDraftMode() {
    replyTo = null;
    editing = null;
    _notify();
  }

  // ----------------------------------------------------- typing and reads

  /// Call on every change in the message field.
  void onDraftChanged(String text) {
    if (editing != null) return;
    if (text.trim().isEmpty) {
      _stopTyping();
      return;
    }
    final now = DateTime.now();
    if (_typingSentAt == null ||
        now.difference(_typingSentAt!) > typingRefresh) {
      _typingSentAt = now;
      unawaited(
        _repo.setTyping(chatId, me, typing: true).catchError((Object _) {}),
      );
    }
    _idleTimer?.cancel();
    _idleTimer = Timer(typingIdle, _stopTyping);
  }

  void _stopTyping() {
    _idleTimer?.cancel();
    if (_typingSentAt == null) return;
    _typingSentAt = null;
    unawaited(
      _repo.setTyping(chatId, me, typing: false).catchError((Object _) {}),
    );
  }

  /// Clears my unread count and moves my read marker when the conversation
  /// is on screen and something new from the other person is in it.
  void _maybeMarkRead() {
    final c = chat;
    if (c == null || _markingRead || page == null) return;
    final state = WidgetsBinding.instance.lifecycleState;
    if (state != null && state != AppLifecycleState.resumed) return;
    final latestTheirs = messages
        .where((m) => m.senderId == otherUid && m.sentAt != null)
        .firstOrNull;
    final behind = latestTheirs != null && !c.hasRead(me, latestTheirs.sentAt);
    if (c.unreadFor(me) == 0 && !behind) return;
    _markingRead = true;
    unawaited(
      _repo
          .markRead(chatId, me)
          .catchError((Object _) {})
          .whenComplete(() => _markingRead = false),
    );
  }

  /// Call when the app comes back to the foreground.
  void onResumed() => _maybeMarkRead();

  // ------------------------------------------------- reactions and edits

  Future<void> react(Message m, String emoji) {
    final current = m.reactions[me];
    return _repo.setReaction(chatId, m.id, me, current == emoji ? null : emoji);
  }

  Future<void> delete(Message m) => _repo.deleteMessage(
    chatId: chatId,
    messageId: m.id,
    me: me,
    isLatest: messages.isNotEmpty && messages.first.id == m.id,
  );

  // ------------------------------------------------------------ plumbing

  void _fail(Object e) {
    error = e;
    loadingMore = false;
    _notify();
  }

  void _notify() {
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    _stopTyping();
    _idleTimer?.cancel();
    unawaited(_chatSub?.cancel());
    unawaited(_pageSub?.cancel());
    super.dispose();
  }
}
