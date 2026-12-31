import 'package:cloud_firestore/cloud_firestore.dart';

typedef AppDocument = DocumentSnapshot<Map<String, dynamic>>;

class AdminService {
  AdminService({FirebaseFirestore? firestore})
      : _db = firestore ?? FirebaseFirestore.instance;

  final FirebaseFirestore _db;

  Stream<bool> watchAccess(String uid) => _db
      .collection('admins')
      .doc(uid)
      .snapshots(includeMetadataChanges: true)
      .map((doc) => doc.exists && !doc.metadata.isFromCache);

  CollectionReference<Map<String, dynamic>> get profiles =>
      _db.collection('users');
  DocumentReference<Map<String, dynamic>> get settings =>
      _db.collection('appConfig').doc('global');

  Future<void> renameProfile(AppDocument profile, String name) =>
      profile.reference.update({'name': name});

  Future<void> removeProfile(AppDocument profile) =>
      profile.reference.set({'removed': true});

  Future<AdminStatistics> loadStatistics() async {
    final users = <String>{};
    await for (final page in _pages(profiles)) {
      users.addAll(page
          .where((doc) => doc.data()['removed'] != true)
          .map((doc) => doc.id));
    }

    var records = 0;
    var halal = 0;
    var assessed = 0;
    var measured = 0;
    var totalCarbon = 0.0;
    await for (final page in _pages(_db.collectionGroup('consumption'))) {
      for (final doc in page) {
        if (!users.contains(doc.reference.parent.parent?.id)) continue;
        records++;
        final data = doc.data();
        final status = data['halalStatus'];
        if (status == 'halal') halal++;
        if (status == 'halal' || status == 'haram' || status == 'mushbooh') {
          assessed++;
        }
        final grams = data['quantityGrams'];
        final factor = data['estimatedCarbonPerKg'];
        if (grams is num &&
            factor is num &&
            grams.isFinite &&
            factor.isFinite &&
            grams > 0 &&
            factor >= 0) {
          final carbon = factor * (grams / 1000);
          if (carbon.isFinite && (totalCarbon + carbon).isFinite) {
            totalCarbon += carbon;
            measured++;
          }
        }
      }
    }

    return AdminStatistics(
      users: users.length,
      records: records,
      averageFootprint: measured == 0 ? null : totalCarbon / measured,
      halalRate: assessed == 0 ? null : halal / assessed,
    );
  }

  Stream<List<QueryDocumentSnapshot<Map<String, dynamic>>>> _pages(
    Query<Map<String, dynamic>> query,
  ) async* {
    const pageSize = 300;
    var pageQuery = query.limit(pageSize);
    while (true) {
      final page = await pageQuery.get(const GetOptions(source: Source.server));
      yield page.docs;
      if (page.docs.length < pageSize) return;
      pageQuery = query.startAfterDocument(page.docs.last).limit(pageSize);
    }
  }
}

class AdminStatistics {
  const AdminStatistics({
    required this.users,
    required this.records,
    required this.averageFootprint,
    required this.halalRate,
  });

  final int users;
  final int records;
  final double? averageFootprint;
  final double? halalRate;
}
