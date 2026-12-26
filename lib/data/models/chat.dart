import '../../core/chat_id.dart';
import 'firestore_parsing.dart';

/// The newest message, copied onto the chat so the chats list needs one read
/// per chat instead of one per message.
class LastMessage {
  const LastMessage({required this.text, required this.senderId, this.sentAt});

  static LastMessage? fromMap(Object? value) {
    final map = readMap(value);
    if (map.isEmpty) return null;
    return LastMessage(
      text: readString(map['text']),
      senderId: readString(map['senderId']),
      sentAt: readTime(map['sentAt']),
    );
  }

  final String text;
  final String senderId;
  final DateTime? sentAt;
}

/// A one-to-one conversation from `chats/{chatId}`.
class Chat {
  const Chat({
    required this.id,
    required this.participants,
    this.lastMessage,
    this.updatedAt,
    this.unread = const {},
    this.lastRead = const {},
    this.typing = const {},
  });

  factory Chat.fromMap(String id, Map<String, Object?> map) {
    final participants = readStringList(map['participants']);
    return Chat(
      id: id,
      participants: participants.isEmpty ? participantsOf(id) : participants,
      lastMessage: LastMessage.fromMap(map['lastMessage']),
      updatedAt: readTime(map['updatedAt']),
      unread: readIntMap(map['unread']),
      lastRead: readTimeMap(map['lastRead']),
      typing: readTimeMap(map['typing']),
    );
  }

  /// A typing flag older than this is treated as stale (the other app closed
  /// without clearing it).
  static const Duration typingWindow = Duration(seconds: 20);

  final String id;
  final List<String> participants;
  final LastMessage? lastMessage;
  final DateTime? updatedAt;
  final Map<String, int> unread;
  final Map<String, DateTime> lastRead;
  final Map<String, DateTime> typing;

  String otherId(String me) => otherParticipant(id, me);

  int unreadFor(String uid) => unread[uid] ?? 0;

  bool isTyping(String uid, DateTime now) {
    final since = typing[uid];
    return since != null && now.difference(since).abs() < typingWindow;
  }

  /// Whether [reader] has opened the chat since [sentAt].
  bool hasRead(String reader, DateTime? sentAt) {
    final read = lastRead[reader];
    if (read == null || sentAt == null) return false;
    return !read.isBefore(sentAt);
  }
}
