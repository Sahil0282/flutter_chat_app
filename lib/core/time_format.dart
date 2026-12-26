import 'package:intl/intl.dart';

/// Date and time labels used across the app. Every function takes `now` so
/// the output is predictable in tests.
abstract final class TimeFormat {
  static bool sameDay(DateTime a, DateTime b) =>
      a.year == b.year && a.month == b.month && a.day == b.day;

  static DateTime _day(DateTime d) => DateTime(d.year, d.month, d.day);

  /// "14:05" today, "Yesterday", "Mon", or "12 Dec" in the chats list.
  static String listTime(DateTime time, DateTime now) {
    final days = _day(now).difference(_day(time)).inDays;
    if (days <= 0) return DateFormat.Hm().format(time);
    if (days == 1) return 'Yesterday';
    if (days < 7) return DateFormat.E().format(time);
    if (time.year == now.year) return DateFormat('d MMM').format(time);
    return DateFormat('d MMM y').format(time);
  }

  /// "14:05" inside a message bubble.
  static String bubbleTime(DateTime time) => DateFormat.Hm().format(time);

  /// "Today", "Yesterday", "Monday 23 December" between days in a chat.
  static String dayLabel(DateTime time, DateTime now) {
    final days = _day(now).difference(_day(time)).inDays;
    if (days <= 0) return 'Today';
    if (days == 1) return 'Yesterday';
    if (time.year == now.year) return DateFormat('EEEE d MMMM').format(time);
    return DateFormat('d MMMM y').format(time);
  }

  /// "last seen just now", "last seen 5 min ago", "last seen yesterday at 21:10".
  static String lastSeen(DateTime? time, DateTime now) {
    if (time == null) return 'offline';
    final diff = now.difference(time);
    if (diff.inMinutes < 1) return 'last seen just now';
    if (diff.inMinutes < 60) return 'last seen ${diff.inMinutes} min ago';
    final days = _day(now).difference(_day(time)).inDays;
    final hm = DateFormat.Hm().format(time);
    if (days <= 0) return 'last seen today at $hm';
    if (days == 1) return 'last seen yesterday at $hm';
    return 'last seen ${DateFormat('d MMM').format(time)}';
  }
}
