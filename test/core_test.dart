import 'package:flutter_test/flutter_test.dart';
import 'package:natter/core/chat_id.dart';
import 'package:natter/core/failures.dart';
import 'package:natter/core/time_format.dart';
import 'package:natter/core/validators.dart';

void main() {
  group('chat ids', () {
    test('are the same whichever person computes them', () {
      expect(chatIdFor('bob', 'alice'), 'alice_bob');
      expect(chatIdFor('alice', 'bob'), 'alice_bob');
    });

    test('refuse a chat with yourself or a missing id', () {
      expect(() => chatIdFor('a', 'a'), throwsArgumentError);
      expect(() => chatIdFor('', 'b'), throwsArgumentError);
      expect(() => chatIdFor('a_b', 'c'), throwsArgumentError);
    });

    test('give back the other participant', () {
      expect(otherParticipant('alice_bob', 'alice'), 'bob');
      expect(otherParticipant('alice_bob', 'bob'), 'alice');
      expect(() => otherParticipant('alice_bob', 'eve'), throwsArgumentError);
      expect(() => participantsOf('nope'), throwsFormatException);
    });
  });

  group('validators', () {
    test('usernames: 3 to 20 letters, digits, dots or underscores', () {
      expect(Validators.username('ab'), isNotNull);
      expect(Validators.username('a' * 21), isNotNull);
      expect(Validators.username('has space'), isNotNull);
      expect(Validators.username('émile'), isNotNull);
      expect(Validators.username('sahil.d_28'), isNull);
    });

    test('display names must not be blank or too long', () {
      expect(Validators.displayName('   '), isNotNull);
      expect(Validators.displayName('x' * 41), isNotNull);
      expect(Validators.displayName('Asha Rao'), isNull);
    });

    test('email and password', () {
      expect(Validators.email('nope'), isNotNull);
      expect(Validators.email('a@b.co'), isNull);
      expect(Validators.password('short'), isNotNull);
      expect(Validators.password('longenough'), isNull);
    });

    test('messages are trimmed and must have content', () {
      expect(Validators.cleanMessage('   \n '), isNull);
      expect(Validators.cleanMessage('  hi  '), 'hi');
      expect(Validators.cleanMessage('x' * 4001), isNull);
    });
  });

  group('error messages', () {
    test('wrong email or password share one message', () {
      expect(
        authMessageFor('wrong-password'),
        authMessageFor('user-not-found'),
      );
      expect(
        authMessageFor('invalid-credential'),
        contains('Email or password is wrong'),
      );
    });

    test('unknown codes still read as a sentence', () {
      expect(authMessageFor('weird-code'), contains('weird-code'));
      expect(dataMessageFor('permission-denied'), contains('access'));
    });
  });

  group('time labels', () {
    final now = DateTime(2026, 12, 26, 15, 30);

    test('chats list', () {
      expect(TimeFormat.listTime(DateTime(2026, 12, 26, 9, 5), now), '09:05');
      expect(TimeFormat.listTime(DateTime(2026, 12, 25, 22), now), 'Yesterday');
      expect(TimeFormat.listTime(DateTime(2026, 12, 22), now), 'Tue');
      expect(TimeFormat.listTime(DateTime(2026, 3, 1), now), '1 Mar');
      expect(TimeFormat.listTime(DateTime(2025, 3, 1), now), '1 Mar 2025');
    });

    test('day separators', () {
      expect(TimeFormat.dayLabel(DateTime(2026, 12, 26, 1), now), 'Today');
      expect(TimeFormat.dayLabel(DateTime(2026, 12, 25), now), 'Yesterday');
      expect(
        TimeFormat.dayLabel(DateTime(2026, 12, 21), now),
        'Monday 21 December',
      );
    });

    test('last seen', () {
      expect(TimeFormat.lastSeen(null, now), 'offline');
      expect(
        TimeFormat.lastSeen(now.subtract(const Duration(seconds: 20)), now),
        'last seen just now',
      );
      expect(
        TimeFormat.lastSeen(now.subtract(const Duration(minutes: 5)), now),
        'last seen 5 min ago',
      );
      expect(
        TimeFormat.lastSeen(DateTime(2026, 12, 25, 21, 10), now),
        'last seen yesterday at 21:10',
      );
    });
  });
}
