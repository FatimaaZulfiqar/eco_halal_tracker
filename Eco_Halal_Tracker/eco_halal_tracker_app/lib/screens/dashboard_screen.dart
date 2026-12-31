import 'dart:async';
import 'dart:math' as math;

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import '../services/daily_streak_card.dart';

import '../models/consumption_report.dart';
import '../models/health_profile.dart';
import '../models/product_analysis.dart';
import '../models/product_recommendation.dart';
import '../services/analysis_service.dart';
import '../services/app_data_controller.dart';
import '../services/open_food_facts_service.dart';
import '../services/recommendation_service.dart';
import '../theme/app_theme.dart';
import 'app_content.dart';
import 'scanner_screen.dart';

class DashboardScreen extends StatefulWidget {
  const DashboardScreen({
    super.key,
    required this.user,
    required this.controller,
    required this.onOpenReports,
    required this.onOpenAccount,
    this.profileName,
  });

  final User? user;
  final String? profileName;
  final AppDataController controller;
  final VoidCallback onOpenReports;
  final VoidCallback onOpenAccount;

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  final _barcodeController = TextEditingController(text: '3017620422003');
  final _api = OpenFoodFactsService();
  final _analysisService = AnalysisService();
  final _recommendationService = RecommendationService();

  ProductAnalysis? _latest;
  ProductRecommendation? _recommendation;
  UserHealthRequirements _lastRequirements = const UserHealthRequirements();
  bool _isLoading = false;
  bool _isRecommendationLoading = false;
  bool _loggedLatest = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _lastRequirements = widget.controller.requirements;
    widget.controller.addListener(_handleControllerChange);
  }

  @override
  void dispose() {
    widget.controller.removeListener(_handleControllerChange);
    _barcodeController.dispose();
    super.dispose();
  }

  void _handleControllerChange() {
    final current = widget.controller.requirements;
    if (_sameRequirements(current, _lastRequirements)) return;
    _lastRequirements = current;
    final latest = _latest;
    if (latest == null) return;

    final updated = _analysisService.analyze(
      product: latest.product,
      requirements: current,
    );
    if (mounted) {
      setState(() {
        _latest = updated;
        _recommendation = null;
      });
      unawaited(_loadRecommendation(updated));
    }
  }

  bool _sameRequirements(
    UserHealthRequirements a,
    UserHealthRequirements b,
  ) {
    return a.hasDiabetes == b.hasDiabetes &&
        a.hasHighCholesterol == b.hasHighCholesterol &&
        a.managingWeight == b.managingWeight;
  }

  Future<void> _scanWithCamera() async {
    final barcode = await Navigator.of(context).push<String>(
      MaterialPageRoute(builder: (_) => const ScannerScreen()),
    );
    if (barcode == null) return;
    _barcodeController.text = barcode;
    await _analyzeBarcode();
  }

  Future<void> _analyzeBarcode() async {
    FocusManager.instance.primaryFocus?.unfocus();
    setState(() {
      _isLoading = true;
      _error = null;
      _recommendation = null;
      _loggedLatest = false;
    });

    try {
      final product = await _api.fetchProduct(_barcodeController.text);
      final analysis = _analysisService.analyze(
        product: product,
        requirements: widget.controller.requirements,
      );
      if (!mounted) return;
      setState(() => _latest = analysis);
      unawaited(_loadRecommendation(analysis));
    } catch (error) {
      if (mounted) setState(() => _error = error.toString());
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _loadRecommendation(ProductAnalysis analysis) async {
    setState(() => _isRecommendationLoading = true);
    final result = await _recommendationService.recommend(
      analysis: analysis,
      requirements: widget.controller.requirements,
    );
    if (!mounted || _latest?.product.barcode != analysis.product.barcode) {
      return;
    }
    setState(() {
      _recommendation = result;
      _isRecommendationLoading = false;
    });
  }

  Future<void> _addToConsumption() async {
    final analysis = _latest;
    if (analysis == null) return;
    final quantityController = TextEditingController(text: '100');
    final quantity = await showDialog<double>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Add to consumption log'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Enter the amount of ${analysis.product.name} consumed.'),
            const SizedBox(height: 14),
            TextField(
              controller: quantityController,
              autofocus: true,
              keyboardType: const TextInputType.numberWithOptions(
                decimal: true,
              ),
              decoration: const InputDecoration(
                labelText: 'Portion in grams',
                suffixText: 'g',
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () {
              final value = double.tryParse(quantityController.text.trim());
              if (value == null || value <= 0 || value > 5000) return;
              Navigator.pop(context, value);
            },
            child: const Text('Add'),
          ),
        ],
      ),
    );
    quantityController.dispose();
    if (quantity == null) return;

    final saved = await widget.controller.logConsumption(
      analysis: analysis,
      quantityGrams: quantity,
    );
    if (!mounted) return;
    setState(() => _loggedLatest = saved);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          saved
              ? 'Added to today’s consumption log.'
              : 'Could not save this consumption entry.',
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.black,
      appBar: AppBar(
        title: const Text(
          'Eco-Halal Tracker',
          style: TextStyle(fontWeight: FontWeight.w900),
        ),
        actions: [
          IconButton(
            tooltip: 'View reports',
            onPressed: widget.onOpenReports,
            icon: const Icon(Icons.assessment_outlined),
          ),
        ],
      ),
      body: AnimatedBuilder(
        animation: widget.controller,
        builder: (context, _) {
          final report = widget.controller.report(ReportPeriod.week);
          final user = widget.user;
          return DecoratedBox(
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [AppColors.black, AppColors.deepBlack],
              ),
            ),
            child: SafeArea(
              child: ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  _DashboardHero(
                    displayName: widget.profileName ?? user?.displayName,
                    report: report,
                  ),
                  const SizedBox(height: 12),
                  if (user != null) ...[
                    const DashboardMessages(),
                    DailyStreakCard(userId: user.uid),
                    const SizedBox(height: 12),
                  ],
                  _StatisticsPanel(report: report),
                  const SizedBox(height: 12),
                  _PreferenceStrip(
                    requirements: widget.controller.requirements,
                    onEdit: widget.onOpenAccount,
                  ),
                  const SizedBox(height: 12),
                  _ScannerPanel(
                    barcodeController: _barcodeController,
                    isLoading: _isLoading,
                    onAnalyze: _analyzeBarcode,
                    onScan: _scanWithCamera,
                  ),
                  if (_error != null) ...[
                    const SizedBox(height: 12),
                    _ErrorCard(message: _error!),
                  ],
                  if (widget.controller.notice != null) ...[
                    const SizedBox(height: 12),
                    _NoticeCard(message: widget.controller.notice!),
                  ],
                  const SizedBox(height: 12),
                  if (_latest == null)
                    const _EmptyState()
                  else ...[
                    _ProductSummary(analysis: _latest!),
                    const SizedBox(height: 12),
                    _RecommendationPanel(
                      recommendation: _recommendation,
                      loading: _isRecommendationLoading,
                    ),
                    const SizedBox(height: 12),
                    FilledButton.icon(
                      onPressed: widget.controller.isSaving || _loggedLatest
                          ? null
                          : _addToConsumption,
                      icon: Icon(
                        _loggedLatest ? Icons.check : Icons.add_circle_outline,
                      ),
                      label: Text(
                        _loggedLatest
                            ? 'Added to consumption log'
                            : 'Add consumed portion',
                      ),
                    ),
                    const SizedBox(height: 12),
                    _AnalysisDetails(analysis: _latest!),
                  ],
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}

class _DashboardHero extends StatelessWidget {
  const _DashboardHero({required this.displayName, required this.report});

  final String? displayName;
  final ConsumptionReport report;

  @override
  Widget build(BuildContext context) {
    final name = displayName?.trim().isNotEmpty == true
        ? displayName!.trim()
        : 'Eco-Halal user';
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: AppColors.blueDark,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: AppColors.blue.withValues(alpha: 0.45)),
      ),
      child: Row(
        children: [
          Container(
            width: 58,
            height: 58,
            decoration: BoxDecoration(
              color: AppColors.green,
              borderRadius: BorderRadius.circular(18),
            ),
            child: const Icon(Icons.eco, color: AppColors.black),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Hello, $name',
                  style: const TextStyle(
                    color: AppColors.white,
                    fontSize: 22,
                    fontWeight: FontWeight.w900,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  report.records.isEmpty
                      ? 'Scan a product and start your consumption log.'
                      : '${report.records.length} products logged in the last 7 days.',
                  style: const TextStyle(color: Colors.white70),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _StatisticsPanel extends StatelessWidget {
  const _StatisticsPanel({required this.report});

  final ConsumptionReport report;

  @override
  Widget build(BuildContext context) {
    final daily = report.dailyTotals;
    final maxItems = daily.fold<int>(
      1,
      (current, value) => math.max(current, value.items),
    );
    return _Panel(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                '7-day consumption',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.w900),
              ),
              Text(
                '${report.records.length} items',
                style: const TextStyle(
                  color: AppColors.blue,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              _CompactMetric(
                label: 'Sugar',
                value: '${report.totalSugar.toStringAsFixed(1)} g',
              ),
              _CompactMetric(
                label: 'Sat. fat',
                value: '${report.totalSaturatedFat.toStringAsFixed(1)} g',
              ),
              _CompactMetric(
                label: 'Halal',
                value: '${report.halalRate}%',
              ),
            ],
          ),
          const SizedBox(height: 16),
          SizedBox(
            height: 58,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: daily.map((value) {
                return Expanded(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 3),
                    child: Container(
                      height: 8 + (value.items / maxItems * 42),
                      decoration: BoxDecoration(
                        color: value.items == 0
                            ? const Color(0xFFE5E9E6)
                            : AppColors.green,
                        borderRadius: BorderRadius.circular(5),
                      ),
                    ),
                  ),
                );
              }).toList(),
            ),
          ),
        ],
      ),
    );
  }
}

class _CompactMetric extends StatelessWidget {
  const _CompactMetric({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: const TextStyle(color: Colors.black54)),
          const SizedBox(height: 3),
          Text(
            value,
            style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w900),
          ),
        ],
      ),
    );
  }
}

class _PreferenceStrip extends StatelessWidget {
  const _PreferenceStrip({required this.requirements, required this.onEdit});

  final UserHealthRequirements requirements;
  final VoidCallback onEdit;

  @override
  Widget build(BuildContext context) {
    final labels = <String>[
      if (requirements.hasDiabetes) 'Diabetes',
      if (requirements.hasHighCholesterol) 'High cholesterol',
      if (requirements.managingWeight) 'Weight management',
    ];
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: AppColors.blueDark.withValues(alpha: 0.75),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        children: [
          const Icon(Icons.tune, color: AppColors.green),
          const SizedBox(width: 9),
          Expanded(
            child: Text(
              labels.isEmpty
                  ? 'No health preferences selected'
                  : labels.join(' • '),
              style: const TextStyle(color: AppColors.white),
            ),
          ),
          TextButton(onPressed: onEdit, child: const Text('Edit')),
        ],
      ),
    );
  }
}

class _ScannerPanel extends StatelessWidget {
  const _ScannerPanel({
    required this.barcodeController,
    required this.isLoading,
    required this.onAnalyze,
    required this.onScan,
  });

  final TextEditingController barcodeController;
  final bool isLoading;
  final VoidCallback onAnalyze;
  final VoidCallback onScan;

  @override
  Widget build(BuildContext context) {
    return _Panel(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Scan and analyze',
            style: TextStyle(fontSize: 19, fontWeight: FontWeight.w900),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: barcodeController,
            keyboardType: TextInputType.number,
            decoration: const InputDecoration(
              labelText: 'Barcode',
              border: OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: FilledButton.icon(
                  onPressed: isLoading ? null : onAnalyze,
                  icon: isLoading
                      ? const SizedBox(
                          width: 16,
                          height: 16,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Icon(Icons.search),
                  label: const Text('Analyze'),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: isLoading ? null : onScan,
                  style: OutlinedButton.styleFrom(
                    foregroundColor: AppColors.blue,
                    side: const BorderSide(color: AppColors.blue),
                    backgroundColor: AppColors.white,
                  ),
                  icon: const Icon(Icons.qr_code_scanner),
                  label: const Text('Scan'),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _ProductSummary extends StatelessWidget {
  const _ProductSummary({required this.analysis});

  final ProductAnalysis analysis;

  @override
  Widget build(BuildContext context) {
    final product = analysis.product;
    return _Panel(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              _ProductImage(url: product.imageUrl, size: 76),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      product.name,
                      style: const TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                    Text(product.brand),
                    Text(
                      'Barcode ${product.barcode}',
                      style: const TextStyle(color: Colors.black54),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              _ScoreBadge(
                label: 'Halal',
                value: halalStatusLabel(analysis.halalStatus),
                color: _statusColor(analysis.halalStatus),
              ),
              _ScoreBadge(
                label: 'Health',
                value: '${analysis.healthScore}',
                color: AppColors.blue,
              ),
              _ScoreBadge(
                label: 'Eco',
                value: '${analysis.ecoScore}',
                color: AppColors.greenDark,
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _ScoreBadge extends StatelessWidget {
  const _ScoreBadge({
    required this.label,
    required this.value,
    required this.color,
  });

  final String label;
  final String value;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Container(
        margin: const EdgeInsets.only(right: 7),
        padding: const EdgeInsets.all(10),
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.1),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Column(
          children: [
            Text(label, style: const TextStyle(color: Colors.black54)),
            const SizedBox(height: 3),
            Text(
              value,
              style: TextStyle(fontWeight: FontWeight.w900, color: color),
            ),
          ],
        ),
      ),
    );
  }
}

class _RecommendationPanel extends StatelessWidget {
  const _RecommendationPanel({
    required this.recommendation,
    required this.loading,
  });

  final ProductRecommendation? recommendation;
  final bool loading;

  @override
  Widget build(BuildContext context) {
    final value = recommendation;
    return _Panel(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Row(
            children: [
              Icon(Icons.recommend_outlined, color: AppColors.blue),
              SizedBox(width: 9),
              Text(
                'Personalized recommendation',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.w900),
              ),
            ],
          ),
          const SizedBox(height: 12),
          if (loading)
            const LinearProgressIndicator()
          else if (value != null) ...[
            Text(value.summary),
            const SizedBox(height: 8),
            Text(
              value.guidance,
              style: const TextStyle(color: Colors.black54),
            ),
            if (value.alternatives.isNotEmpty) ...[
              const SizedBox(height: 14),
              const Text(
                'Suggested alternatives',
                style: TextStyle(fontWeight: FontWeight.w900),
              ),
              ...value.alternatives.map(
                (item) => ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: _ProductImage(url: item.product.imageUrl, size: 48),
                  title: Text(item.product.name),
                  subtitle: Text(item.reason),
                  trailing: Text(
                    '${item.healthScore}/100',
                    style: const TextStyle(
                      color: AppColors.greenDark,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                ),
              ),
            ],
          ],
        ],
      ),
    );
  }
}

class _ProductImage extends StatelessWidget {
  const _ProductImage({required this.url, required this.size});

  final String url;
  final double size;

  @override
  Widget build(BuildContext context) {
    final placeholder = Container(
      width: size,
      height: size,
      color: const Color(0xFFE7EEE9),
      child: const Icon(Icons.fastfood),
    );
    return ClipRRect(
      borderRadius: BorderRadius.circular(12),
      child: url.isEmpty || url == 'Unknown'
          ? placeholder
          : Image.network(
              url,
              width: size,
              height: size,
              fit: BoxFit.cover,
              errorBuilder: (_, __, ___) => placeholder,
            ),
    );
  }
}

class _AnalysisDetails extends StatelessWidget {
  const _AnalysisDetails({required this.analysis});

  final ProductAnalysis analysis;

  @override
  Widget build(BuildContext context) {
    return _Panel(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Analysis details',
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.w900),
          ),
          const SizedBox(height: 8),
          ...analysis.messages.map(
            (message) => ListTile(
              contentPadding: EdgeInsets.zero,
              leading: Icon(
                _riskIcon(message.risk),
                color: _riskColor(message.risk),
              ),
              title: Text(message.title),
              subtitle: Text(message.message),
            ),
          ),
          const Divider(),
          ExpansionTile(
            tilePadding: EdgeInsets.zero,
            title: Text(
              'Ingredient breakdown (${analysis.ingredients.length})',
              style: const TextStyle(fontWeight: FontWeight.w800),
            ),
            children: analysis.ingredients.isEmpty
                ? const [
                    ListTile(
                      contentPadding: EdgeInsets.zero,
                      title: Text('No ingredient data was available.'),
                    ),
                  ]
                : analysis.ingredients
                    .map(
                      (ingredient) => ListTile(
                        contentPadding: EdgeInsets.zero,
                        title: Text(ingredient.name),
                        subtitle: Text(ingredient.reason),
                        trailing: Text(
                          halalStatusLabel(ingredient.status),
                          style: TextStyle(
                            color: _statusColor(ingredient.status),
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                    )
                    .toList(),
          ),
        ],
      ),
    );
  }
}

class _ErrorCard extends StatelessWidget {
  const _ErrorCard({required this.message});

  final String message;

  @override
  Widget build(BuildContext context) {
    return Card(
      color: const Color(0xFFFFE8E8),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Text(message, style: const TextStyle(color: Color(0xFF9B2424))),
      ),
    );
  }
}

class _NoticeCard extends StatelessWidget {
  const _NoticeCard({required this.message});

  final String message;

  @override
  Widget build(BuildContext context) {
    return Card(
      color: const Color(0xFFFFF3D8),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Row(
          children: [
            const Icon(Icons.cloud_off_outlined, color: Color(0xFF8A5A00)),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                message,
                style: const TextStyle(color: Color(0xFF704900)),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _EmptyState extends StatelessWidget {
  const _EmptyState();

  @override
  Widget build(BuildContext context) {
    return const _Panel(
      child: Padding(
        padding: EdgeInsets.symmetric(vertical: 24),
        child: Column(
          children: [
            Icon(Icons.document_scanner_outlined, size: 44),
            SizedBox(height: 10),
            Text(
              'Scan or enter a barcode to see product analysis and personalized recommendations.',
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }
}

class _Panel extends StatelessWidget {
  const _Panel({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(padding: const EdgeInsets.all(16), child: child),
    );
  }
}

Color _statusColor(HalalStatus status) {
  switch (status) {
    case HalalStatus.halal:
      return const Color(0xFF1F7A4D);
    case HalalStatus.haram:
      return const Color(0xFFB73535);
    case HalalStatus.mushbooh:
      return const Color(0xFFA96D09);
    case HalalStatus.unknown:
      return Colors.blueGrey;
  }
}

Color _riskColor(HealthRisk risk) {
  switch (risk) {
    case HealthRisk.safe:
      return const Color(0xFF1F7A4D);
    case HealthRisk.caution:
      return const Color(0xFFA96D09);
    case HealthRisk.warning:
      return const Color(0xFFB73535);
  }
}

IconData _riskIcon(HealthRisk risk) {
  switch (risk) {
    case HealthRisk.safe:
      return Icons.check_circle;
    case HealthRisk.caution:
      return Icons.info;
    case HealthRisk.warning:
      return Icons.warning;
  }
}
