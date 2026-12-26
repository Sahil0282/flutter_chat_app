import 'package:cloud_firestore/cloud_firestore.dart';

import '../../core/failures.dart';
import '../../core/validators.dart';
import '../models/app_user.dart';
import 'repositories.dart';

/// Profiles live in `users/{uid}`; `usernames/{lowercase}` maps each
/// username to its owner, so two people can never claim the same one.
class FirestoreProfileRepository implements ProfileRepository {
  FirestoreProfileRepository(this._db);

  final FirebaseFirestore _db;

  CollectionReference<Map<String, dynamic>> get _users =>
      _db.collection('users');
  CollectionReference<Map<String, dynamic>> get _usernames =>
      _db.collection('usernames');

  @override
  Stream<AppUser?> watchUser(String uid) => _users
      .doc(uid)
      .snapshots()
      .map((doc) => doc.exists ? AppUser.fromMap(doc.id, doc.data()!) : null);

  @override
  Future<bool> isUsernameAvailable(String username) async {
    final doc = await _usernames
        .doc(Validators.normalizeUsername(username))
        .get();
    return !doc.exists;
  }

  @override
  Future<void> createProfile({
    required String uid,
    required String displayName,
    required String username,
  }) async {
    final name = username.trim();
    final lower = Validators.normalizeUsername(name);
    final batch = _db.batch()
      ..set(_usernames.doc(lower), {'uid': uid})
      // A full overwrite on purpose: it also drops the email field that v1
      // stored on every profile.
      ..set(_users.doc(uid), {
        'uid': uid,
        'displayName': displayName.trim(),
        'username': name,
        'usernameLower': lower,
        'createdAt': FieldValue.serverTimestamp(),
        'lastSeen': FieldValue.serverTimestamp(),
        'online': true,
      });
    try {
      await batch.commit();
    } on FirebaseException catch (e) {
      if (e.code == 'permission-denied') {
        throw const AppFailure(
          'That username was just taken. Try another one.',
          code: 'username-taken',
        );
      }
      throw AppFailure(dataMessageFor(e.code), code: e.code);
    }
  }

  @override
  Future<void> updateDisplayName(String uid, String displayName) =>
      _users.doc(uid).update({'displayName': displayName.trim()});

  @override
  Future<List<AppUser>> searchByUsername(
    String prefix, {
    String? excludeUid,
  }) async {
    final q = Validators.normalizeUsername(prefix).replaceAll('@', '');
    if (q.isEmpty) return const [];
    final snap = await _users
        .where('usernameLower', isGreaterThanOrEqualTo: q)
        .where('usernameLower', isLessThan: '$q\uf8ff')
        .orderBy('usernameLower')
        .limit(20)
        .get();
    return snap.docs
        .where((d) => d.id != excludeUid)
        .map((d) => AppUser.fromMap(d.id, d.data()))
        .toList();
  }

  @override
  Future<void> setPresence(String uid, {required bool online}) => _users
      .doc(uid)
      .update({'online': online, 'lastSeen': FieldValue.serverTimestamp()});
}
