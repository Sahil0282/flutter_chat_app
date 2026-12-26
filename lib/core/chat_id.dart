/// A one-to-one chat is stored under an id built from both user ids, sorted so
/// that either person computes the same id. The Firestore rules rely on this:
/// only the two uids inside the id may read or write the chat.
String chatIdFor(String a, String b) {
  if (a.isEmpty || b.isEmpty) {
    throw ArgumentError('Both user ids are required.');
  }
  if (a == b) {
    throw ArgumentError('A chat needs two different people.');
  }
  if (a.contains('_') || b.contains('_')) {
    throw ArgumentError('User ids must not contain "_".');
  }
  final ids = [a, b]..sort();
  return ids.join('_');
}

/// The two participants encoded in [chatId], in sorted order.
List<String> participantsOf(String chatId) {
  final parts = chatId.split('_');
  if (parts.length != 2 || parts.any((p) => p.isEmpty)) {
    throw FormatException('Not a chat id: $chatId');
  }
  return parts;
}

/// The person in [chatId] who is not [me].
String otherParticipant(String chatId, String me) {
  final parts = participantsOf(chatId);
  if (!parts.contains(me)) {
    throw ArgumentError('$me is not part of $chatId');
  }
  return parts.first == me ? parts.last : parts.first;
}
