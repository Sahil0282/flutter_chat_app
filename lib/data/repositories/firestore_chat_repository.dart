import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';

import '../../core/chat_id.dart';
import '../models/chat.dart';
import '../models/message.dart';
import 'repositories.dart';

/// Chats live in `chats/{chatId}` with messages in a sub-collection. Every
/// write here is checked again by `firebase/firestore.rules`.
class FirestoreChatRepository implements ChatRepository {
  FirestoreChatRepository(this._db);

  final FirebaseFirestore _db;

  CollectionReference<Map<String, dynamic>> get _chats =>
      _db.collection('chats');

  CollectionReference<Map<String, dynamic>> _messages(String chatId) =>
      _chats.doc(chatId).collection('messages');

  @override
  Stream<List<Chat>> watchChats(String uid) => _chats
      .where('participants', arrayContains: uid)
      .orderBy('updatedAt', descending: true)
      .limit(100)
      .snapshots()
      .map(
        (snap) => snap.docs.map((d) => Chat.fromMap(d.id, d.data())).toList(),
      );

  @override
  Stream<Chat?> watchChat(String chatId) => _chats
      .doc(chatId)
      .snapshots()
      .map((doc) => doc.exists ? Chat.fromMap(doc.id, doc.data()!) : null);

  @override
  Future<void> ensureChat(String me, String other) async {
    final id = chatIdFor(me, other);
    final ref = _chats.doc(id);
    final existing = await ref.get();
    if (existing.exists) return;
    try {
      await ref.set({
        'participants': participantsOf(id),
        'createdAt': FieldValue.serverTimestamp(),
        'updatedAt': FieldValue.serverTimestamp(),
        'lastMessage': null,
        'unread': {me: 0, other: 0},
        'lastRead': <String, Object?>{},
        'typing': <String, Object?>{},
      });
    } on FirebaseException catch (e) {
      // Both people opened the chat at the same moment: the other create won.
      if (e.code != 'permission-denied') rethrow;
      final again = await ref.get();
      if (!again.exists) rethrow;
    }
  }

  @override
  Stream<MessagePage> watchMessages(String chatId, {required int limit}) =>
      _messages(chatId)
          .orderBy('sentAt', descending: true)
          .limit(limit)
          .snapshots(includeMetadataChanges: true)
          .map(
            (snap) => MessagePage(
              messages: snap.docs
                  .map(
                    (d) => Message.fromMap(
                      d.id,
                      d.data(),
                      pending: d.metadata.hasPendingWrites,
                    ),
                  )
                  .toList(),
              hasMore: snap.docs.length >= limit,
            ),
          );

  @override
  void sendMessage({
    required String chatId,
    required String me,
    required String other,
    required String text,
    ReplyPreview? replyTo,
    void Function(Object error)? onError,
  }) {
    final messageRef = _messages(chatId).doc();
    final batch = _db.batch()
      ..set(messageRef, {
        'senderId': me,
        'text': text,
        'sentAt': FieldValue.serverTimestamp(),
        'replyTo': replyTo?.toMap(),
        'reactions': <String, Object?>{},
        'deleted': false,
      })
      ..update(_chats.doc(chatId), {
        'lastMessage': {
          'text': text,
          'senderId': me,
          'sentAt': FieldValue.serverTimestamp(),
        },
        'updatedAt': FieldValue.serverTimestamp(),
        'unread.$other': FieldValue.increment(1),
        'typing.$me': FieldValue.delete(),
      });
    // Not awaited: Firestore shows the message from its local cache at once,
    // and the future only completes when the server confirms.
    unawaited(batch.commit().catchError((Object e) => onError?.call(e)));
  }

  @override
  Future<void> setTyping(String chatId, String me, {required bool typing}) =>
      _chats.doc(chatId).update({
        'typing.$me': typing
            ? FieldValue.serverTimestamp()
            : FieldValue.delete(),
      });

  @override
  Future<void> markRead(String chatId, String me) => _chats.doc(chatId).update({
    'lastRead.$me': FieldValue.serverTimestamp(),
    'unread.$me': 0,
  });

  @override
  Future<void> setReaction(
    String chatId,
    String messageId,
    String me,
    String? emoji,
  ) => _messages(
    chatId,
  ).doc(messageId).update({'reactions.$me': emoji ?? FieldValue.delete()});

  @override
  Future<void> editMessage({
    required String chatId,
    required String messageId,
    required String me,
    required String text,
    required bool isLatest,
  }) {
    final batch = _db.batch()
      ..update(_messages(chatId).doc(messageId), {
        'text': text,
        'editedAt': FieldValue.serverTimestamp(),
      });
    if (isLatest) {
      batch.update(_chats.doc(chatId), {'lastMessage.text': text});
    }
    return batch.commit();
  }

  @override
  Future<void> deleteMessage({
    required String chatId,
    required String messageId,
    required String me,
    required bool isLatest,
  }) {
    final batch = _db.batch()
      ..update(_messages(chatId).doc(messageId), {
        'deleted': true,
        'text': '',
        'replyTo': null,
        'reactions': <String, Object?>{},
      });
    if (isLatest) {
      batch.update(_chats.doc(chatId), {'lastMessage.text': ''});
    }
    return batch.commit();
  }
}
