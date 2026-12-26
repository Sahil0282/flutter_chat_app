import 'package:cloud_firestore/cloud_firestore.dart';

/// Small helpers that read loosely typed Firestore maps without crashing on
/// missing or unexpected fields (old v1 documents, half-written data).

DateTime? readTime(Object? value) {
  if (value is Timestamp) return value.toDate();
  if (value is DateTime) return value;
  return null;
}

String readString(Object? value, [String fallback = '']) =>
    value is String ? value : fallback;

bool readBool(Object? value, [bool fallback = false]) =>
    value is bool ? value : fallback;

Map<String, Object?> readMap(Object? value) {
  if (value is Map) {
    return value.map((key, v) => MapEntry(key.toString(), v));
  }
  return const {};
}

Map<String, int> readIntMap(Object? value) =>
    readMap(value).map((key, v) => MapEntry(key, v is num ? v.toInt() : 0));

Map<String, DateTime> readTimeMap(Object? value) {
  final out = <String, DateTime>{};
  readMap(value).forEach((key, v) {
    final t = readTime(v);
    if (t != null) out[key] = t;
  });
  return out;
}

Map<String, String> readStringMap(Object? value) {
  final out = <String, String>{};
  readMap(value).forEach((key, v) {
    if (v is String && v.isNotEmpty) out[key] = v;
  });
  return out;
}

List<String> readStringList(Object? value) =>
    value is List ? value.whereType<String>().toList() : const [];
