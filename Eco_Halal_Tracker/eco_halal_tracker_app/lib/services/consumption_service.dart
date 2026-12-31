import 'package:cloud_firestore/cloud_firestore.dart';

import '../models/consumption_record.dart';
import '../models/product_analysis.dart';

class ConsumptionService {
  ConsumptionService({FirebaseFirestore? firestore})
      : _providedFirestore = firestore;

  final FirebaseFirestore? _providedFirestore;
  late final _firestore = _providedFirestore ?? FirebaseFirestore.instance;
  static final List<ConsumptionRecord> _demoRecords = [];
  static final Map<String, List<ConsumptionRecord>> _sessionRecords = {};

  Future<List<ConsumptionRecord>> load(String? userId) async {
    if (userId == null) {
      return List.unmodifiable(_demoRecords);
    }

    try {
      final snapshot = await _firestore
          .collection('users')
          .doc(userId)
          .collection('consumption')
          .orderBy('consumedAt', descending: true)
          .limit(250)
          .get();
      final cloudRecords = snapshot.docs
          .map((doc) => ConsumptionRecord.fromMap(doc.id, doc.data()))
          .toList();
      final sessionRecords = _sessionRecords[userId] ?? const [];
      return _mergeRecords(cloudRecords, sessionRecords);
    } catch (_) {
      return List.unmodifiable(_sessionRecords[userId] ?? const []);
    }
  }

  Future<ConsumptionSaveResult> add({
    required String? userId,
    required ProductAnalysis analysis,
    required double quantityGrams,
  }) async {
    if (userId == null) {
      final record = ConsumptionRecord.fromAnalysis(
        id: 'demo-${DateTime.now().microsecondsSinceEpoch}',
        analysis: analysis,
        quantityGrams: quantityGrams,
      );
      _demoRecords.insert(0, record);
      return ConsumptionSaveResult(record: record, storedInCloud: false);
    }

    try {
      final reference = _firestore
          .collection('users')
          .doc(userId)
          .collection('consumption')
          .doc();
      final record = ConsumptionRecord.fromAnalysis(
        id: reference.id,
        analysis: analysis,
        quantityGrams: quantityGrams,
      );
      await reference.set(record.toMap());
      return ConsumptionSaveResult(record: record, storedInCloud: true);
    } catch (_) {
      final record = ConsumptionRecord.fromAnalysis(
        id: 'session-${DateTime.now().microsecondsSinceEpoch}',
        analysis: analysis,
        quantityGrams: quantityGrams,
      );
      _sessionRecords.putIfAbsent(userId, () => []).insert(0, record);
      return ConsumptionSaveResult(record: record, storedInCloud: false);
    }
  }

  List<ConsumptionRecord> _mergeRecords(
    List<ConsumptionRecord> cloudRecords,
    List<ConsumptionRecord> sessionRecords,
  ) {
    final byId = <String, ConsumptionRecord>{
      for (final record in cloudRecords) record.id: record,
      for (final record in sessionRecords) record.id: record,
    };
    final merged = byId.values.toList()
      ..sort((a, b) => b.consumedAt.compareTo(a.consumedAt));
    return merged;
  }
}

class ConsumptionSaveResult {
  const ConsumptionSaveResult({
    required this.record,
    required this.storedInCloud,
  });

  final ConsumptionRecord record;
  final bool storedInCloud;
}
