# Product

<!-- impeccable:product-schema 1 -->

## Platform

web

Flutter (Dart) app. Ships first as a web app with a public demo link; the Android build is kept working. Design language is Material 3, adapted to Natter's own palette and type.

## Users

- **Friends of the author** who use it for real one-to-one chats, on a phone browser or a laptop.
- **Portfolio visitors** (recruiters, other developers) who open the demo link, register in seconds and try a conversation.

## Product Purpose

Natter is a real-time one-to-one messenger. Success: a visitor signs up, finds someone by username and has a live conversation (typing, delivery, read state) without reading any instructions; the code shows the author can build a secure, tested Flutter + Firebase app.

## Positioning

The author's only Dart project, so it has to show the full range: a clean layered architecture, real-time state, Firestore security rules that are tested, responsive web layout and automated checks.

## Capabilities and Constraints

- Email and password accounts, password reset, a unique public @username; email addresses stay private.
- One-to-one chats only. Messages are text: reply, react, edit within 15 minutes, delete for everyone.
- Real time: live messages, typing indicator, sent / delivered / seen, online and last seen, unread counts.
- Firebase Spark (free) plan: no Cloud Functions, no Storage. That rules out push notifications and image messages for now.
- Legacy data in `chat_rooms/` from v1 is not migrated; the new model lives in `users/`, `usernames/` and `chats/`.

## Brand Commitments

Name: **Natter** (casual chit-chat). Voice: warm, brief, plain words. No exclamation-mark cheerleading.

## Evidence on Hand

No users, testimonials or metrics. Do not invent any.

## Product Principles

1. Privacy by default: nobody sees what they do not need to (no email directory, rules enforce participants only).
2. Instant feel: the UI never waits for the server to show what you did.
3. Every state is designed: loading, empty, offline, error, pending.
4. Familiar messenger patterns; personality lives in type, colour and one motion moment.

## Accessibility & Inclusion

Text contrast at least 4.5:1 in both themes, respects system text size and reduced motion, full keyboard use on web.
