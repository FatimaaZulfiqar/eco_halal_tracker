import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

class DailyStreakCard extends StatefulWidget {
  const DailyStreakCard({super.key, required this.userId});

  final String userId;

  @override
  State<DailyStreakCard> createState() => _DailyStreakCardState();
}

class _DailyStreakCardState extends State<DailyStreakCard>
    with WidgetsBindingObserver {
  late Future<({int score, int streak})> _progress;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _progress = _recordVisit();
  }

  @override
  void didUpdateWidget(covariant DailyStreakCard oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.userId != widget.userId) {
      _progress = _recordVisit();
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) _refresh();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  void _refresh() {
    setState(() => _progress = _recordVisit());
  }

  Future<({int score, int streak})> _recordVisit() {
    final firestore = FirebaseFirestore.instance;
    final progress = firestore.doc('users/${widget.userId}/engagement/daily');

    return firestore.runTransaction((transaction) async {
      final data = (await transaction.get(progress)).data();
      final now = DateTime.now().toUtc();
      final today = DateTime.utc(now.year, now.month, now.day);
      var score = 10;
      var streak = 1;

      if (data != null) {
        final last = (data['lastVisitAt'] as Timestamp).toDate().toUtc();
        final lastDay = DateTime.utc(last.year, last.month, last.day);
        final gap = today.difference(lastDay).inDays;
        final previousScore = data['score'] as int;
        final previousStreak = data['streak'] as int;

        if (gap <= 0) {
          return (score: previousScore, streak: previousStreak);
        }

        score += previousScore;
        if (gap == 1) streak += previousStreak;
      }

      transaction.set(progress, {
        'score': score,
        'streak': streak,
        'lastVisitAt': FieldValue.serverTimestamp(),
      });

      return (score: score, streak: streak);
    });
  }

  @override
  Widget build(BuildContext context) {
    return Card(
      child: FutureBuilder<({int score, int streak})>(
        key: ValueKey(widget.userId),
        future: _progress,
        builder: (context, snapshot) {
          if (snapshot.connectionState != ConnectionState.done) {
            return const ListTile(title: Text('Loading daily streak…'));
          }

          if (snapshot.hasError) {
            return ListTile(
              title: const Text('Daily streak is unavailable'),
              trailing: TextButton(
                onPressed: _refresh,
                child: const Text('Retry'),
              ),
            );
          }

          final progress = snapshot.requireData;
          final dayLabel = progress.streak == 1 ? 'day' : 'days';

          return ListTile(
            leading: const Icon(Icons.local_fire_department_outlined),
            title: Text('${progress.streak} $dayLabel in a row'),
            subtitle: Text('${progress.score} total points'),
          );
        },
      ),
    );
  }
}