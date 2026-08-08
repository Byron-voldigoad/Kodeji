import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/localization/app_localizations.dart';
import '../../../core/providers/progression_provider.dart';
import '../../../core/theme/app_theme.dart';

class ProgressionScreen extends ConsumerWidget {
  const ProgressionScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final progress = ref.watch(progressionProvider);
    final loc = ref.watch(appLocalizationsProvider);
    return Scaffold(
      body: RefreshIndicator(
        onRefresh: () => ref.read(progressionProvider.notifier).refresh(),
        child: progress.when(
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (_, __) => ListView(children: [const SizedBox(height: 160), Center(child: Text(loc.get('error_connecting_server')))]),
          data: (data) => ListView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.fromLTRB(16, 18, 16, 32),
            children: [
              Text(loc.get('progression_title'), style: Theme.of(context).textTheme.titleLarge),
              const SizedBox(height: 16),
              _StatsCard(data: data, loc: loc),
              if (data.totalConcepts == 0 && data.quizHistory.isEmpty) Padding(padding: const EdgeInsets.only(top: 36), child: Text(loc.get('no_progression'), textAlign: TextAlign.center, style: const TextStyle(color: AppTheme.textSecondary))) else ...[
                const SizedBox(height: 24),
                _Section(title: loc.get('quiz_evolution'), child: _TrendChart(points: data.quizHistory.reversed.map((item) => ((item['score'] ?? 0) as num) / ((item['total'] ?? 1) as num)).toList(), color: AppTheme.primary, suffix: '%')),
                const SizedBox(height: 20),
                _Section(title: loc.get('mastery_evolution'), child: _TrendChart(points: data.masteryTimeline.map((item) => (item['count'] ?? 0) as num).toList(), color: AppTheme.success, suffix: '')),
                const SizedBox(height: 20),
                if (data.concepts.isNotEmpty) _Section(title: loc.get('review_schedule'), child: Column(children: data.concepts.map((item) => _ConceptRow(item: item, loc: loc)).toList())),
                if (data.concepts.isNotEmpty) const SizedBox(height: 20),
                if (data.quizHistory.isNotEmpty) _Section(title: loc.get('quiz_history'), child: Column(children: data.quizHistory.map((item) => _QuizRow(item: item)).toList())),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _StatsCard extends StatelessWidget {
  final ProgressionData data;
  final AppLocalizations loc;
  const _StatsCard({required this.data, required this.loc});
  @override Widget build(BuildContext context) => Card(child: Padding(padding: const EdgeInsets.symmetric(vertical: 18), child: Row(mainAxisAlignment: MainAxisAlignment.spaceAround, children: [_Stat(value: data.totalConcepts, label: loc.get('tracked_concepts'), color: AppTheme.primary), _Stat(value: data.learning, label: loc.get('learning_concepts'), color: Colors.orange), _Stat(value: data.mastered, label: loc.get('mastered_concepts'), color: AppTheme.success)])));
}
class _Stat extends StatelessWidget { final int value; final String label; final Color color; const _Stat({required this.value, required this.label, required this.color}); @override Widget build(BuildContext context) => SizedBox(width: 92, child: Column(children: [Text('$value', style: TextStyle(fontSize: 28, fontWeight: FontWeight.w800, color: color)), const SizedBox(height: 4), Text(label, textAlign: TextAlign.center, style: const TextStyle(fontSize: 11, color: AppTheme.textSecondary))])); }
class _Section extends StatelessWidget { final String title; final Widget child; const _Section({required this.title, required this.child}); @override Widget build(BuildContext context) => Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text(title, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold)), const SizedBox(height: 8), Card(child: Padding(padding: const EdgeInsets.all(12), child: child))]); }

class _TrendChart extends StatelessWidget {
  final List<num> points; final Color color; final String suffix;
  const _TrendChart({required this.points, required this.color, required this.suffix});
  @override Widget build(BuildContext context) {
    if (points.isEmpty) return const SizedBox(height: 80, child: Center(child: Text('—', style: TextStyle(color: AppTheme.textSecondary))));
    final current = points.last;
    return SizedBox(height: 116, child: Stack(children: [CustomPaint(size: const Size(double.infinity, 116), painter: _LinePainter(points: points, color: color)), Align(alignment: Alignment.topRight, child: Text(suffix == '%' ? '${(current * 100).round()}%' : '$current', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: color)))]));
  }
}
class _LinePainter extends CustomPainter { final List<num> points; final Color color; _LinePainter({required this.points, required this.color}); @override void paint(Canvas canvas, Size size) { final paint = Paint()..color = color..style = PaintingStyle.stroke..strokeWidth = 3..strokeCap = StrokeCap.round; final max = points.reduce((a,b) => a > b ? a : b).toDouble(); final min = points.reduce((a,b) => a < b ? a : b).toDouble(); final range = (max - min).abs() < 0.01 ? 1 : max - min; final path = Path(); for (var i = 0; i < points.length; i++) { final x = points.length == 1 ? size.width / 2 : i * size.width / (points.length - 1); final y = size.height - 12 - ((points[i] - min) / range) * (size.height - 36); i == 0 ? path.moveTo(x, y) : path.lineTo(x, y); } canvas.drawPath(path, paint); } @override bool shouldRepaint(_LinePainter old) => old.points != points || old.color != color; }
class _ConceptRow extends StatelessWidget {
  final Map<String, dynamic> item;
  final AppLocalizations loc;

  const _ConceptRow({required this.item, required this.loc});

  @override
  Widget build(BuildContext context) {
    final days = item['interval_days'] ?? 0;
    final mastered = days > 7;
    final reviewLabel = mastered
        ? loc.get('mastered_concepts')
        : days == 0
            ? loc.get('review_today')
            : loc.get('review_in_days').replaceFirst('{}', '$days');

    return ListTile(
      contentPadding: EdgeInsets.zero,
      leading: Icon(
        mastered ? Icons.verified : Icons.schedule,
        color: mastered ? AppTheme.success : Colors.orange,
      ),
      title: Text(item['title'] ?? ''),
      trailing: Text(
        reviewLabel,
        style: TextStyle(
          fontSize: 11,
          color: mastered ? AppTheme.success : Colors.orange,
        ),
      ),
    );
  }
}

class _QuizRow extends StatelessWidget {
  final Map<String, dynamic> item;

  const _QuizRow({required this.item});

  @override
  Widget build(BuildContext context) {
    final score = item['score'] ?? 0;
    final total = item['total'] ?? 1;
    final good = score / total >= .6;
    final date = (item['created_at'] ?? '').toString();

    return ListTile(
      contentPadding: EdgeInsets.zero,
      leading: Icon(
        good ? Icons.emoji_events : Icons.assignment,
        color: good ? Colors.amber : AppTheme.textSecondary,
      ),
      title: Text((item['topic'] ?? '').toString().toUpperCase()),
      subtitle: Text(date.length >= 10 ? date.substring(0, 10) : date),
      trailing: Text(
        '$score / $total',
        style: TextStyle(
          fontWeight: FontWeight.bold,
          color: good ? AppTheme.success : AppTheme.error,
        ),
      ),
    );
  }
}
