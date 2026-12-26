import 'package:flutter_test/flutter_test.dart';
import 'package:natter/data/models/chat.dart';
import 'package:natter/data/models/message.dart';
import 'package:natter/features/conversation/conversation_controller.dart';

import 'fakes.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  const chatId = 'alice_bob';
  late FakeChats chats;
  late ConversationController c;

  Future<void> startWith({
    List<Message> messages = const [],
    Chat? chat,
  }) async {
    chats = FakeChats();
    if (chat != null) chats.chats[chat.id] = chat;
    chats.messages[chatId] = [...messages];
    c = ConversationController(
      repository: chats,
      me: 'alice',
      otherUid: 'bob',
      pageSize: 30,
    );
    await c.start();
    await pumpEventQueue();
  }

  tearDown(() => c.dispose());

  test('creates the chat and loads the first page', () async {
    await startWith(
      messages: [const Message(id: 'm1', senderId: 'bob', text: 'hi')],
    );
    expect(c.chatId, chatId);
    expect(chats.chats.containsKey(chatId), isTrue);
    expect(c.messages.single.text, 'hi');
    expect(c.isLoading, isFalse);
  });

  test('sends trimmed text and ignores blank drafts', () async {
    await startWith();
    expect(c.submit('   \n'), isFalse);
    expect(c.submit('  hello there  '), isTrue);
    expect(chats.sent.single.text, 'hello there');
    expect(chats.sent.single.other, 'bob');
  });

  test('a reply carries a preview of the original and then clears', () async {
    await startWith();
    c.startReply(const Message(id: 'm9', senderId: 'bob', text: 'saturday?'));
    expect(c.replyTo?.messageId, 'm9');
    c.submit('yes');
    expect(chats.sent.single.replyTo?.text, 'saturday?');
    expect(c.replyTo, isNull);
  });

  test('editing saves an edit instead of sending a new message', () async {
    final mine = Message(
      id: 'm1',
      senderId: 'alice',
      text: 'helo',
      sentAt: DateTime.now(),
    );
    await startWith(messages: [mine]);
    c.startEdit(mine);
    c.submit('hello');
    await pumpEventQueue();
    expect(chats.sent, isEmpty);
    expect(chats.edits.single, ('m1', 'hello'));
    expect(c.editing, isNull);
  });

  test(
    'typing is announced once, then cleared when the draft empties',
    () async {
      await startWith();
      c.onDraftChanged('h');
      c.onDraftChanged('he');
      c.onDraftChanged('hey');
      expect(chats.typingCalls, [('alice', true)]);
      c.onDraftChanged('');
      expect(chats.typingCalls, [('alice', true), ('alice', false)]);
    },
  );

  test('sending clears the typing flag without an extra write', () async {
    await startWith();
    c.onDraftChanged('hey');
    c.submit('hey');
    expect(c.isTypingOut, isFalse);
    expect(chats.typingCalls, [('alice', true)]);
  });

  test('marks the chat read when there are unread messages', () async {
    await startWith(
      chat: const Chat(
        id: chatId,
        participants: ['alice', 'bob'],
        unread: {'alice': 3},
      ),
      messages: [
        Message(id: 'm1', senderId: 'bob', text: 'hi', sentAt: DateTime.now()),
      ],
    );
    expect(chats.markReadCalls, contains('alice'));
  });

  test('loads older messages a page at a time', () async {
    await startWith(
      messages: [
        for (var i = 0; i < 45; i++)
          Message(id: 'm$i', senderId: 'bob', text: '$i'),
      ],
    );
    expect(c.messages.length, 30);
    expect(c.hasMore, isTrue);
    c.loadMore();
    await pumpEventQueue();
    expect(chats.requestedLimits.last, 60);
    expect(c.messages.length, 45);
    expect(c.hasMore, isFalse);
  });

  test('only messages that arrive while open are animated in', () async {
    await startWith(
      messages: [
        Message(
          id: 'old',
          senderId: 'bob',
          text: 'old',
          sentAt: DateTime(2026),
        ),
      ],
    );
    expect(c.isFresh('old'), isFalse);
    c.submit('new one');
    await pumpEventQueue();
    expect(c.isFresh(c.messages.first.id), isTrue);
  });
}
