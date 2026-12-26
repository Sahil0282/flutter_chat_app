import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:natter/app.dart';
import 'package:natter/core/failures.dart';
import 'package:natter/data/models/app_user.dart';
import 'package:natter/data/models/chat.dart';
import 'package:natter/data/models/message.dart';
import 'package:natter/features/settings/settings_controller.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'fakes.dart';

const asha = AppUser(uid: 'asha1', displayName: 'Asha Rao', username: 'asha');
const ben = AppUser(uid: 'ben1', displayName: 'Ben Okafor', username: 'ben');
const chatId = 'asha1_ben1';

Future<void> pumpApp(
  WidgetTester tester, {
  required FakeAuth auth,
  FakeProfiles? profiles,
  FakeChats? chats,
}) async {
  SharedPreferences.setMockInitialValues({});
  final settings = await SettingsController.load();
  await tester.pumpWidget(
    NatterApp(
      auth: auth,
      profiles: profiles ?? FakeProfiles(),
      chats: chats ?? FakeChats(),
      settings: settings,
    ),
  );
  await settle(tester);
}

/// Lets the stacked streams (auth → profile → chats) deliver. Not
/// pumpAndSettle: spinners and the typing dots animate forever.
Future<void> settle(WidgetTester tester) async {
  for (var i = 0; i < 8; i++) {
    await tester.pump(const Duration(milliseconds: 16));
  }
}

void main() {
  testWidgets('signing in with empty fields explains what is missing', (
    tester,
  ) async {
    await pumpApp(tester, auth: FakeAuth());
    expect(find.text('Welcome back'), findsOneWidget);

    await tester.tap(find.widgetWithText(FilledButton, 'Sign in'));
    await tester.pump();

    expect(find.text('Enter your email.'), findsOneWidget);
    expect(find.text('Enter your password.'), findsOneWidget);
  });

  testWidgets('a failed sign-in shows a readable error', (tester) async {
    final auth = FakeAuth()
      ..failure = AppFailure(authMessageFor('invalid-credential'));
    await pumpApp(tester, auth: auth);

    await tester.enterText(
      find.widgetWithText(TextFormField, 'Email'),
      'a@b.co',
    );
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Password'),
      'whatever1',
    );
    await tester.tap(find.widgetWithText(FilledButton, 'Sign in'));
    await tester.pump();
    await tester.pump();

    expect(find.textContaining('Email or password is wrong'), findsOneWidget);
  });

  testWidgets('an account without a username is asked to pick one', (
    tester,
  ) async {
    await pumpApp(tester, auth: FakeAuth(uid: 'v1user'));
    expect(find.text('Almost there'), findsOneWidget);
    expect(find.widgetWithText(TextFormField, 'Username'), findsOneWidget);
  });

  testWidgets('a new user sees how to start, with their own username', (
    tester,
  ) async {
    await pumpApp(
      tester,
      auth: FakeAuth(uid: asha.uid),
      profiles: FakeProfiles([asha]),
    );
    expect(find.text('Nobody to natter with yet'), findsOneWidget);
    expect(find.textContaining('@asha'), findsOneWidget);
    expect(find.text('Find someone'), findsOneWidget);
  });

  testWidgets('the chats list shows the other person, preview and unread', (
    tester,
  ) async {
    final chats = FakeChats()
      ..putChat(
        Chat(
          id: chatId,
          participants: const ['asha1', 'ben1'],
          lastMessage: LastMessage(
            text: 'ramen on saturday?',
            senderId: ben.uid,
            sentAt: DateTime.now(),
          ),
          unread: const {'asha1': 2},
        ),
      );
    await pumpApp(
      tester,
      auth: FakeAuth(uid: asha.uid),
      profiles: FakeProfiles([asha, ben]),
      chats: chats,
    );
    await tester.pump();

    expect(find.text('Ben Okafor'), findsOneWidget);
    expect(find.text('ramen on saturday?'), findsOneWidget);
    expect(find.text('2'), findsOneWidget);
  });

  testWidgets('opening a chat shows messages, read state, and sends', (
    tester,
  ) async {
    final sentAt = DateTime.now().subtract(const Duration(minutes: 1));
    final chats = FakeChats()
      ..putChat(
        Chat(
          id: chatId,
          participants: const ['asha1', 'ben1'],
          lastMessage: LastMessage(
            text: 'see you',
            senderId: asha.uid,
            sentAt: sentAt,
          ),
          lastRead: {'ben1': DateTime.now()},
        ),
      )
      ..putMessages(chatId, [
        Message(id: 'm2', senderId: asha.uid, text: 'see you', sentAt: sentAt),
        Message(id: 'm1', senderId: ben.uid, text: 'saturday?', sentAt: sentAt),
      ]);
    await pumpApp(
      tester,
      auth: FakeAuth(uid: asha.uid),
      profiles: FakeProfiles([asha, ben]),
      chats: chats,
    );
    await tester.pump();

    await tester.tap(find.text('Ben Okafor'));
    await tester.pumpAndSettle();

    expect(find.text('saturday?'), findsOneWidget);
    expect(find.text('Seen'), findsOneWidget);

    await tester.enterText(find.byType(TextField), '  on my way  ');
    await tester.pump();
    await tester.tap(find.byTooltip('Send'));
    await tester.pump();

    expect(chats.sent.single.text, 'on my way');
    expect(find.text('Sending…'), findsOneWidget);
    final field = tester.widget<TextField>(find.byType(TextField));
    expect(field.controller!.text, isEmpty);
  });
}
