import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';

import '../models/consumption_record.dart';
import '../models/consumption_report.dart';
import '../models/health_profile.dart';
import '../models/product_analysis.dart';
import 'consumption_service.dart';
import 'profile_service.dart';
import 'report_service.dart';

class AppDataController extends ChangeNotifier {
  AppDataController({
    required User? user,
    ProfileService? profileService,
    ConsumptionService? consumptionService,
    ReportService? reportService,
  })  : _userId = user?.uid,
        _profileService = profileService ?? ProfileService(),
        _consumptionService = consumptionService ?? ConsumptionService(),
        _reportService = reportService ?? ReportService();

  final String? _userId;
  final ProfileService _profileService;
  final ConsumptionService _consumptionService;
  final ReportService _reportService;

  UserHealthRequirements _requirements = const UserHealthRequirements();
  List<ConsumptionRecord> _records = [];
  bool _isLoading = true;
  bool _isSaving = false;
  bool _disposed = false;
  String? _notice;

  UserHealthRequirements get requirements => _requirements;
  List<ConsumptionRecord> get records => List.unmodifiable(_records);
  bool get isLoading => _isLoading;
  bool get isSaving => _isSaving;
  String? get notice => _notice;
  bool get isDemo => _userId == null;

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }

  @override
  void notifyListeners() {
    if (!_disposed) super.notifyListeners();
  }

  Future<void> initialize() async {
    _isLoading = true;
    notifyListeners();

    try {
      _requirements = await _profileService.load(_userId);
    } catch (_) {
      _notice =
          'Health preferences could not be loaded. Default settings are in use.';
    }

    try {
      _records = (await _consumptionService.load(_userId)).toList();
    } catch (_) {
      _notice =
          'Cloud history could not be loaded. New entries will remain visible in this session.';
    }

    _records.sort((a, b) => b.consumedAt.compareTo(a.consumedAt));
    _isLoading = false;
    notifyListeners();
  }

  Future<void> updateRequirements(
    UserHealthRequirements requirements,
  ) async {
    _requirements = requirements;
    _isSaving = true;
    _notice = null;
    notifyListeners();
    try {
      final storedInCloud = await _profileService.save(_userId, requirements);
      if (!storedInCloud && !isDemo) {
        _notice =
            'Preference saved for this session. Cloud sync needs the included Firestore rules to be deployed.';
      }
    } catch (_) {
      _notice = isDemo
          ? null
          : 'The preference is active now but could not be saved to your cloud profile.';
    } finally {
      _isSaving = false;
      notifyListeners();
    }
  }

  Future<bool> logConsumption({
    required ProductAnalysis analysis,
    required double quantityGrams,
  }) async {
    _isSaving = true;
    _notice = null;
    notifyListeners();
    try {
      final result = await _consumptionService.add(
        userId: _userId,
        analysis: analysis,
        quantityGrams: quantityGrams,
      );
      _records.insert(0, result.record);
      if (!result.storedInCloud && !isDemo) {
        _notice =
            'Added for this session. Cloud sync needs the included Firestore rules to be deployed.';
      }
      return true;
    } catch (_) {
      final record = ConsumptionRecord.fromAnalysis(
        id: 'session-${DateTime.now().microsecondsSinceEpoch}',
        analysis: analysis,
        quantityGrams: quantityGrams,
      );
      _records.insert(0, record);
      _notice = isDemo
          ? null
          : 'Added for this session. Cloud sync needs the included Firestore rules to be deployed.';
      return true;
    } finally {
      _isSaving = false;
      notifyListeners();
    }
  }

  ConsumptionReport report(ReportPeriod period, {DateTime? now}) {
    return _reportService.build(
      records: _records,
      period: period,
      requirements: _requirements,
      now: now,
    );
  }
}
