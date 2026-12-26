# Natter

A real-time one-to-one messenger built with **Flutter (Dart)** and **Firebase**. It runs on the web and Android.

**Live demo: [sahildhawane.in/natter](https://www.sahildhawane.in/natter)**. Create an account, then search for a friend's username.

<p>
  <img src="docs/screenshots/desktop-dark.png" alt="Natter on a laptop in dark mode: chats list beside an open conversation with a reply, reactions and a Seen receipt" width="640">
  <img src="docs/screenshots/phone-light.png" alt="Natter on a phone in light mode" width="200">
</p>

## Features

- **Live messaging** with instant local echo: a message shows up the moment you send it, marked *Sending…* until the server confirms it.
- **Typing indicator, Sent / Seen receipts, online and last seen, unread counts**
- **Reply** (swipe right, or use the menu), **react**, **edit** within 15 minutes, **delete for everyone**
- **Find people by @username.** Email addresses are never shown to anyone.
- **Responsive:** one pane on phones, the chats list beside the conversation on wider screens
- **Light and dark themes** that follow the system, plus four accent colours. Your choice is saved on the device.
- Keyboard friendly on the web: Enter sends, Shift+Enter adds a new line, Esc cancels a reply or edit

## Security

Messages can only be read and written by the two people in a chat, and Firestore checks this on the server (see [`firebase/firestore.rules`](firebase/firestore.rules)). The rules also make sure that:

- nobody can send a message as someone else
- unread counts can only be cleared by their owner, or increased by one when a message is sent
- usernames are unique and permanent
- profiles have no extra fields, so an email can't be stored there

There are **28 rules tests** that run against the Firebase emulator ([`firebase/rules-test`](firebase/rules-test/rules.test.mjs)).

## How it's built

```
lib/
  core/          theme, validators, time labels, chat ids, error messages
  data/
    models/      AppUser, Chat, Message: tolerant parsing of Firestore maps
    repositories/  abstract interfaces + Firebase implementations
  features/      auth, home (responsive shell, presence), chats,
                 conversation (controller + widgets), search, settings
  widgets/       shared avatar, wordmark, empty states
```

- **State:** Provider. Repositories are injected at the top, so tests swap in in-memory fakes.
- **Data model:** `users/{uid}` holds public profiles, and `usernames/{name}` stores who owns each username. `chats/{uidA_uidB}` holds a summary of each chat (last message, unread counts, read markers, typing flags), and its `messages` sub-collection holds the messages.
- **Sending** is a single batched write: the message plus the chat summary. That way the chats list reads one document per chat, not every message.
- **Paging:** the newest 40 messages load first in a reversed list, and older ones load as you scroll up.

## Run it locally

You need Flutter 3.50+, Node and Java 25 (for the Firebase emulators).

```bash
firebase emulators:start --only auth,firestore --project demo-natter
```

```bash
flutter run -d chrome --dart-define=USE_EMULATOR=true
```

The `demo-` project id runs everything offline, so you don't need a Firebase account.

## Tests

```bash
flutter analyze && flutter test
```

```bash
cd firebase/rules-test && npm ci && cd ../.. && firebase emulators:exec --only firestore --project demo-natter "npm --prefix firebase/rules-test test"
```

- **38 Dart tests:** models, validators, time labels, the conversation controller (sending, replies, edits, typing, read receipts, paging), and widget tests of the main screens using fake repositories.
- **28 security rules tests**

GitHub Actions runs both suites on every push.

## Deploying

- **Web app:** hosted on Vercel. [`scripts/vercel-build.sh`](scripts/vercel-build.sh) installs Flutter 3.50.4 and runs `flutter build web`, and [`vercel.json`](vercel.json) serves `build/site`.
- **Two addresses:** [sahildhawane.in/natter](https://www.sahildhawane.in/natter), where the portfolio passes requests on to it, and [natter-chat-delta.vercel.app](https://natter-chat-delta.vercel.app). The build goes into a folder called `natter`, so the same files work at both.
- **Security rules and indexes:** `firebase deploy --only firestore`

## Limits

- Text messages only. Images and push notifications need Firebase Storage and Cloud Functions, which require the paid Blaze plan.
- Chats are one-to-one only, with no groups.

## Credits

The fonts are [Bricolage Grotesque](https://fonts.google.com/specimen/Bricolage+Grotesque) and [Figtree](https://fonts.google.com/specimen/Figtree), both under the SIL Open Font License (see `assets/fonts`).
