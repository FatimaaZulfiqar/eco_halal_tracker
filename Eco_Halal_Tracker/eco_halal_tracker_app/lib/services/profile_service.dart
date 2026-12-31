import 'package:cloud_firestore/cloud_firestore.dart';

import '../models/health_profile.dart';

class ProfileService {
  ProfileService({FirebaseFirestore? firestore})
      : _providedFirestore = firestore;

  final FirebaseFirestore? _providedFirestore;
  late final _firestore = _providedFirestore ?? FirebaseFirestore.instance;
  static UserHealthRequirements _demoRequirements =
      const UserHealthRequirements();
  static final Map<String, UserHealthRequirements> _sessionRequirements = {};

  Future<UserHealthRequirements> load(String? userId) async {
    if (userId == null) return _demoRequirements;
    try {
      final snapshot = await _firestore.collection('users').doc(userId).get();
      final requirements = UserHealthRequirements.fromMap(snapshot.data());
      _sessionRequirements[userId] = requirements;
      return requirements;
    } on FirebaseException catch (error) {
      if (!_canUseSessionFallback(error)) rethrow;
      return _sessionRequirements[userId] ?? const UserHealthRequirements();
    }
  }

  Future<bool> save(
    String? userId,
    UserHealthRequirements requirements,
  ) async {
    if (userId == null) {
      _demoRequirements = requirements;
      return false;
    }

    _sessionRequirements[userId] = requirements;
    try {
      await _firestore.collection('users').doc(userId).set(
        {
          ...requirements.toMap(),
          'updatedAt': FieldValue.serverTimestamp(),
        },
        SetOptions(merge: true),
      );
      return true;
    } on FirebaseException catch (error) {
      if (!_canUseSessionFallback(error)) rethrow;
      return false;
    }
  }

  bool _canUseSessionFallback(FirebaseException error) {
    return error.code == 'permission-denied' ||
        error.code == 'unavailable' ||
        error.code == 'failed-precondition';
  }
}
