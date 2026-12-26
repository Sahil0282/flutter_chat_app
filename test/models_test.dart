import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:natter/data/models/app_user.dart';
import 'package:natter/data/models/chat.dart';
import 'package:natter/data/models/message.dart';

void main() {
  final now = DateTime(2026, 12, 26, 12);
  Timestamp ts(DateTime d) => Timestamp.fromDate(d);

  group('AppUser', () {
    test('reads a full profile', () {
      final u = AppUser.fromMap('u1', {
        'displayName': ' Asha Rao ',
        'username': 'asha',
        'lastSeen': ts(now),
        'online': true,
      });
      expect(u.name, 'Asha Rao');
      expect(u.handle, '@asha');
      expect(u.initials, 'AR');
      expect(u.needsSetup, isFalse);
    });

    test('a v1 profile (email only) needs setup and does not crash', () {
      final u = AppUser.fromMap('u1', {'uid': 'u1', 'email': 'a@b.co'});
      expect(u.needsSetup, isTrue);
      expect(u.name, 'Someone');
      expect(u.initials, 'S');
    });

    test('is online only with a recent heartbeat', () {
      final fresh = AppUser(
        uid: 'u',
        displayName: 'A',
        online: true,
        lastSeen: now.subtract(const Duration(seconds: 30)),
      );
      final stale = AppUser(
        uid: 'u',
        displayName: 'A',
        online: true,
        lastSeen: now.subtract(const Duration(minutes: 5)),
      );
      expect(fresh.isOnline(now), isTrue);
      expect(stale.isOnline(now), isFalse);
    });
  });

  group('Chat', () {
    final chat = Chat.fromMap('alice_bob', {
      'participants': ['alice', 'bob'],
      'lastMessage': {'text': 'hi', 'senderId': 'alice', 'sentAt': ts(now)},
      'unread': {'bob': 2, 'alice': 0},
      'lastRead': {'bob': ts(now.subtract(const Duration(minutes: 1)))},
      'typing': {'bob': ts(now.subtract(const Duration(seconds: 3)))},
    });

    test('reads summary fields', () {
      expect(chat.otherId('alice'), 'bob');
      expect(chat.unreadFor('bob'), 2);
      expect(chat.unreadFor('nobody'), 0);
      expect(chat.lastMessage!.text, 'hi');
    });

    test('typing expires', () {
      expect(chat.isTyping('bob', now), isTrue);
      expect(
        chat.isTyping('bob', now.add(const Duration(minutes: 1))),
        isFalse,
      );
      expect(chat.isTyping('alice', now), isFalse);
    });

    test('read receipts compare the read marker with the send time', () {
      expect(
        chat.hasRead('bob', now.subtract(const Duration(minutes: 2))),
        isTrue,
      );
      expect(chat.hasRead('bob', now), isFalse);
      expect(chat.hasRead('bob', null), isFalse);
    });

    test('falls back to the id when participants are missing', () {
      final c = Chat.fromMap('alice_bob', const {});
      expect(c.participants, ['alice', 'bob']);
      expect(c.lastMessage, isNull);
    });
  });

  group('Message', () {
    test('reads reactions, replies and pending state', () {
      final m = Message.fromMap('m1', {
        'senderId': 'alice',
        'text': 'hey',
        'sentAt': null,
        'replyTo': {'messageId': 'm0', 'senderId': 'bob', 'text': 'yo'},
        'reactions': {'bob': '❤️', 'carol': '❤️', 'dave': '😂'},
      }, pending: true);
      expect(m.pending, isTrue);
      expect(m.sentAt, isNull);
      expect(m.replyTo!.text, 'yo');
      expect(m.reactionCounts, {'❤️': 2, '😂': 1});
    });

    test('only the sender can edit, and only for 15 minutes', () {
      final m = Message(
        id: 'm',
        senderId: 'alice',
        text: 'x',
        sentAt: now.subtract(const Duration(minutes: 5)),
      );
      expect(m.canEdit('alice', now), isTrue);
      expect(m.canEdit('bob', now), isFalse);
      expect(m.canEdit('alice', now.add(const Duration(minutes: 11))), isFalse);
    });

    test('deleted or unsent messages cannot be edited or deleted', () {
      const pending = Message(id: 'p', senderId: 'a', text: 'x', pending: true);
      final deleted = Message(
        id: 'd',
        senderId: 'a',
        text: '',
        deleted: true,
        sentAt: now,
      );
      expect(pending.canDelete('a'), isFalse);
      expect(deleted.canDelete('a'), isFalse);
      expect(deleted.canEdit('a', now), isFalse);
    });

    test('reply previews are cut to 200 characters', () {
      final r = ReplyPreview(messageId: 'm', senderId: 'a', text: 'x' * 500);
      expect((r.toMap()['text']! as String).length, 200);
    });
  });
}
