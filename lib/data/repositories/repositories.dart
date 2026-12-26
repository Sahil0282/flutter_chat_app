import '../models/app_user.dart';
import '../models/chat.dart';
import '../models/message.dart';

/// The contracts the UI depends on. Firebase implementations live next to
/// this file; tests use in-memory fakes, so widgets are tested without a
/// network or an emulator.

abstract class AuthRepository {
  /// Emits the signed-in uid, or null when signed out.
  Stream<String?> uidChanges();
  String? get currentUid;
  String? get currentEmail;

  /// Throws [AppFailure] with a readable message.
  Future<void> signIn({required String email, required String password});

  /// Creates the account and returns its uid. Throws [AppFailure].
  Future<String> signUp({required String email, required String password});
  Future<void> sendPasswordReset(String email);
  Future<void> signOut();
}

abstract class ProfileRepository {
  Stream<AppUser?> watchUser(String uid);
  Future<bool> isUsernameAvailable(String username);

  /// Claims the username and writes the public profile in one batch.
  /// Throws [AppFailure] if the username was taken in the meantime.
  Future<void> createProfile({
    required String uid,
    required String displayName,
    required String username,
  });
  Future<void> updateDisplayName(String uid, String displayName);

  /// People whose username starts with [prefix], excluding [excludeUid].
  Future<List<AppUser>> searchByUsername(String prefix, {String? excludeUid});

  /// Heartbeat for the "online" dot and "last seen".
  Future<void> setPresence(String uid, {required bool online});
}

/// One page of a conversation, newest message first.
class MessagePage {
  const MessagePage({required this.messages, required this.hasMore});

  final List<Message> messages;
  final bool hasMore;
}

abstract class ChatRepository {
  /// The user's chats, most recently active first.
  Stream<List<Chat>> watchChats(String uid);
  Stream<Chat?> watchChat(String chatId);

  /// Creates the chat document between [me] and [other] if it is missing.
  Future<void> ensureChat(String me, String other);

  /// The newest [limit] messages. Pending (unsent) messages are included and
  /// flagged, so the UI shows them instantly.
  Stream<MessagePage> watchMessages(String chatId, {required int limit});

  /// Writes the message and updates the chat summary in one batch. Returns as
  /// soon as the write is queued locally; [onError] runs if the server
  /// rejects it later.
  void sendMessage({
    required String chatId,
    required String me,
    required String other,
    required String text,
    ReplyPreview? replyTo,
    void Function(Object error)? onError,
  });

  Future<void> setTyping(String chatId, String me, {required bool typing});
  Future<void> markRead(String chatId, String me);
  Future<void> setReaction(
    String chatId,
    String messageId,
    String me,
    String? emoji,
  );
  Future<void> editMessage({
    required String chatId,
    required String messageId,
    required String me,
    required String text,
    required bool isLatest,
  });
  Future<void> deleteMessage({
    required String chatId,
    required String messageId,
    required String me,
    required bool isLatest,
  });
}
