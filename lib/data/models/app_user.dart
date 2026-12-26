import 'firestore_parsing.dart';

/// A public profile from `users/{uid}`. Email addresses are deliberately not
/// part of it: other people only ever see a name and a @username.
class AppUser {
  const AppUser({
    required this.uid,
    required this.displayName,
    this.username,
    this.lastSeen,
    this.online = false,
  });

  factory AppUser.fromMap(String uid, Map<String, Object?> map) => AppUser(
    uid: uid,
    displayName: readString(map['displayName']).trim(),
    username: map['username'] is String ? map['username']! as String : null,
    lastSeen: readTime(map['lastSeen']),
    online: readBool(map['online']),
  );

  /// How long a heartbeat counts as "online". Clients refresh every minute.
  static const Duration onlineWindow = Duration(seconds: 90);

  final String uid;
  final String displayName;
  final String? username;
  final DateTime? lastSeen;
  final bool online;

  /// v1 accounts have no username yet and must pick one first.
  bool get needsSetup => username == null || displayName.isEmpty;

  String get name => displayName.isNotEmpty
      ? displayName
      : (username != null ? '@$username' : 'Someone');

  String get handle => username != null ? '@$username' : '';

  bool isOnline(DateTime now) =>
      online &&
      lastSeen != null &&
      now.difference(lastSeen!).abs() < onlineWindow;

  /// One or two letters for the avatar.
  String get initials {
    final words = name
        .replaceAll('@', '')
        .split(RegExp(r'\s+'))
        .where((w) => w.isNotEmpty)
        .toList();
    if (words.isEmpty) return '?';
    final first = String.fromCharCodes(words.first.runes.take(1));
    if (words.length == 1) return first.toUpperCase();
    final last = String.fromCharCodes(words.last.runes.take(1));
    return (first + last).toUpperCase();
  }
}
