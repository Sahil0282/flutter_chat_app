import 'dart:async';

import 'package:natter/core/chat_id.dart';
import 'package:natter/core/failures.dart';
import 'package:natter/data/models/app_user.dart';
import 'package:natter/data/models/chat.dart';
import 'package:natter/data/models/message.dart';
import 'package:natter/data/repositories/repositories.dart';

/// In-memory stand-ins for the Firebase repositories, so widgets and
/// controllers are tested without a network or an emulator.

Stream<T> _live<T>(T Function() read, Stream<void> changes) async* {
  yield read();
  await for (final _ in changes) {
    yield read();
  }
}

class FakeAuth implements AuthRepository {
  FakeAuth({String? uid, this.email}) : _uid = uid;

  final _changes = StreamController<void>.broadcast();
  String? _uid;
  String? email;

  /// When set, sign-in and sign-up throw it.
  AppFailure? failure;
  int signOutCalls = 0;
  int nextUid = 1;

  @override
  Stream<String?> uidChanges() => _live(() => _uid, _changes.stream);

  @override
  String? get currentUid => _uid;

  @override
  String? get currentEmail => email;

  @override
  Future<void> signIn({required String email, required String password}) async {
    if (failure != null) throw failure!;
    this.email = email;
    _uid = 'user${nextUid++}';
    _changes.add(null);
  }

  @override
  Future<String> signUp({
    required String email,
    required String password,
  }) async {
    if (failure != null) throw failure!;
    this.email = email;
    _uid = 'user${nextUid++}';
    _changes.add(null);
    return _uid!;
  }

  @override
  Future<void> sendPasswordReset(String email) async {}

  @override
  Future<void> signOut() async {
    signOutCalls++;
    _uid = null;
    _changes.add(null);
  }
}

class FakeProfiles implements ProfileRepository {
  FakeProfiles([Iterable<AppUser> users = const []]) {
    for (final u in users) {
      this.users[u.uid] = u;
    }
  }

  final Map<String, AppUser> users = {};
  final _changes = StreamController<void>.broadcast();
  final List<(String, bool)> presence = [];

  void put(AppUser user) {
    users[user.uid] = user;
    _changes.add(null);
  }

  @override
  Stream<AppUser?> watchUser(String uid) =>
      _live(() => users[uid], _changes.stream);

  @override
  Future<bool> isUsernameAvailable(String username) async => !users.values.any(
    (u) => u.username?.toLowerCase() == username.trim().toLowerCase(),
  );

  @override
  Future<void> createProfile({
    required String uid,
    required String displayName,
    required String username,
  }) async {
    if (!await isUsernameAvailable(username)) {
      throw const AppFailure('That username was just taken.');
    }
    put(AppUser(uid: uid, displayName: displayName, username: username));
  }

  @override
  Future<void> updateDisplayName(String uid, String displayName) async {
    final u = users[uid]!;
    put(AppUser(uid: uid, displayName: displayName, username: u.username));
  }

  @override
  Future<List<AppUser>> searchByUsername(
    String prefix, {
    String? excludeUid,
  }) async {
    final q = prefix.toLowerCase().replaceAll('@', '');
    return users.values
        .where((u) => u.uid != excludeUid)
        .where((u) => (u.username ?? '').toLowerCase().startsWith(q))
        .toList();
  }

  @override
  Future<void> setPresence(String uid, {required bool online}) async {
    presence.add((uid, online));
  }
}

class SentMessage {
  SentMessage(this.chatId, this.me, this.other, this.text, this.replyTo);

  final String chatId;
  final String me;
  final String other;
  final String text;
  final ReplyPreview? replyTo;
}

class FakeChats implements ChatRepository {
  final Map<String, Chat> chats = {};

  /// chatId → messages, newest first.
  final Map<String, List<Message>> messages = {};
  final _changes = StreamController<void>.broadcast();

  final List<SentMessage> sent = [];
  final List<(String, bool)> typingCalls = [];
  final List<String> markReadCalls = [];
  final List<(String, String?)> reactions = [];
  final List<(String, String)> edits = [];
  final List<String> deletes = [];
  final List<int> requestedLimits = [];

  void notify() => _changes.add(null);

  void putChat(Chat chat) {
    chats[chat.id] = chat;
    notify();
  }

  void putMessages(String chatId, List<Message> newestFirst) {
    messages[chatId] = newestFirst;
    notify();
  }

  @override
  Stream<List<Chat>> watchChats(String uid) => _live(
    () => chats.values.where((c) => c.participants.contains(uid)).toList()
      ..sort(
        (a, b) =>
            (b.updatedAt ?? DateTime(0)).compareTo(a.updatedAt ?? DateTime(0)),
      ),
    _changes.stream,
  );

  @override
  Stream<Chat?> watchChat(String chatId) =>
      _live(() => chats[chatId], _changes.stream);

  @override
  Future<void> ensureChat(String me, String other) async {
    final id = chatIdFor(me, other);
    chats.putIfAbsent(id, () => Chat(id: id, participants: participantsOf(id)));
  }

  @override
  Stream<MessagePage> watchMessages(String chatId, {required int limit}) {
    requestedLimits.add(limit);
    return _live(() {
      final all = messages[chatId] ?? const <Message>[];
      return MessagePage(
        messages: all.take(limit).toList(),
        hasMore: all.length > limit,
      );
    }, _changes.stream);
  }

  @override
  void sendMessage({
    required String chatId,
    required String me,
    required String other,
    required String text,
    ReplyPreview? replyTo,
    void Function(Object error)? onError,
  }) {
    sent.add(SentMessage(chatId, me, other, text, replyTo));
    final list = messages.putIfAbsent(chatId, () => []);
    list.insert(
      0,
      Message(
        id: 'm${sent.length}',
        senderId: me,
        text: text,
        replyTo: replyTo,
        pending: true,
      ),
    );
    notify();
  }

  @override
  Future<void> setTyping(
    String chatId,
    String me, {
    required bool typing,
  }) async => typingCalls.add((me, typing));

  @override
  Future<void> markRead(String chatId, String me) async =>
      markReadCalls.add(me);

  @override
  Future<void> setReaction(
    String chatId,
    String messageId,
    String me,
    String? emoji,
  ) async => reactions.add((messageId, emoji));

  @override
  Future<void> editMessage({
    required String chatId,
    required String messageId,
    required String me,
    required String text,
    required bool isLatest,
  }) async => edits.add((messageId, text));

  @override
  Future<void> deleteMessage({
    required String chatId,
    required String messageId,
    required String me,
    required bool isLatest,
  }) async => deletes.add(messageId);
}
