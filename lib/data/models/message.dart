import 'firestore_parsing.dart';

/// A short copy of the message being replied to, stored on the reply so it
/// still reads correctly if the original scrolls out of the loaded page.
class ReplyPreview {
  const ReplyPreview({
    required this.messageId,
    required this.senderId,
    required this.text,
  });

  static const int maxText = 200;

  static ReplyPreview? fromMap(Object? value) {
    final map = readMap(value);
    if (map.isEmpty) return null;
    return ReplyPreview(
      messageId: readString(map['messageId']),
      senderId: readString(map['senderId']),
      text: readString(map['text']),
    );
  }

  Map<String, Object?> toMap() => {
    'messageId': messageId,
    'senderId': senderId,
    'text': text.length > maxText ? text.substring(0, maxText) : text,
  };

  final String messageId;
  final String senderId;
  final String text;
}

/// One message from `chats/{chatId}/messages/{id}`.
class Message {
  const Message({
    required this.id,
    required this.senderId,
    required this.text,
    this.sentAt,
    this.replyTo,
    this.reactions = const {},
    this.deleted = false,
    this.editedAt,
    this.pending = false,
  });

  factory Message.fromMap(
    String id,
    Map<String, Object?> map, {
    bool pending = false,
  }) => Message(
    id: id,
    senderId: readString(map['senderId']),
    text: readString(map['text']),
    sentAt: readTime(map['sentAt']),
    replyTo: ReplyPreview.fromMap(map['replyTo']),
    reactions: readStringMap(map['reactions']),
    deleted: readBool(map['deleted']),
    editedAt: readTime(map['editedAt']),
    pending: pending,
  );

  /// How long after sending a message can still be edited. Mirrors the rule.
  static const Duration editWindow = Duration(minutes: 15);

  /// Reactions offered in the message menu.
  static const List<String> reactionChoices = [
    '❤️',
    '😂',
    '👍',
    '😮',
    '😢',
    '🙏',
  ];

  final String id;
  final String senderId;
  final String text;

  /// Server time. `null` while the message is still on its way.
  final DateTime? sentAt;
  final ReplyPreview? replyTo;

  /// uid → emoji. One reaction per person.
  final Map<String, String> reactions;
  final bool deleted;
  final DateTime? editedAt;

  /// True until the server has confirmed the write.
  final bool pending;

  DateTime sentAtOr(DateTime fallback) => sentAt ?? fallback;

  bool canEdit(String uid, DateTime now) =>
      senderId == uid &&
      !deleted &&
      !pending &&
      sentAt != null &&
      now.difference(sentAt!) < editWindow;

  bool canDelete(String uid) => senderId == uid && !deleted && !pending;

  /// Reactions grouped for display: emoji → how many people picked it.
  Map<String, int> get reactionCounts {
    final counts = <String, int>{};
    for (final emoji in reactions.values) {
      counts[emoji] = (counts[emoji] ?? 0) + 1;
    }
    return counts;
  }
}
