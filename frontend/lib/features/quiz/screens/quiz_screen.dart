import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_markdown/flutter_markdown.dart';
import '../../../core/providers/quiz_provider.dart';
import '../../../core/providers/settings_provider.dart';
import '../../../core/localization/app_localizations.dart';
import '../../../core/theme/app_theme.dart';

class QuizScreen extends ConsumerStatefulWidget {
  const QuizScreen({super.key});

  @override
  ConsumerState<QuizScreen> createState() => _QuizScreenState();
}

class _QuizScreenState extends ConsumerState<QuizScreen> {
  // Topics catalog defined per active framework
  final Map<String, List<String>> _frameworkTopics = {
    'flutter': ['Général (Intercalage)', 'widgets', 'state', 'navigation'],
    'angular': ['Général (Intercalage)', 'directives', 'routing', 'RxJS', 'Signals'],
  };

  String _currentSelectedTopic = '';

  @override
  Widget build(BuildContext context) {
    final settings = ref.watch(settingsProvider);
    final quizState = ref.watch(quizProvider);
    final loc = ref.watch(appLocalizationsProvider); // <-- LOCALISATION
    final availableTopics = _frameworkTopics[settings.framework] ?? ['Général'];

    // SCREEN STATE 1: Loading
    if (quizState.isLoading && quizState.questions.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const CircularProgressIndicator(),
            const SizedBox(height: 16),
            Text(loc.get('quiz_loading'), style: const TextStyle(color: AppTheme.textSecondary)), // <-- TRADUIT
          ],
        ),
      );
    }

    // SCREEN STATE 2: Error
    if (quizState.errorMessage != null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(16.0),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(Icons.error_outline, size: 48, color: AppTheme.error),
              const SizedBox(height: 16),
              Text(loc.get('quiz_error')), // <-- TRADUIT
              const SizedBox(height: 16),
              ElevatedButton(
                onPressed: () => ref.read(quizProvider.notifier).fetchQuiz(_currentSelectedTopic),
                child: Text(loc.get('retry')), // <-- TRADUIT
              ),
            ],
          ),
        ),
      );
    }

    // SCREEN STATE 3: Topic Selection Screen
    if (quizState.questions.isEmpty) {
      return SingleChildScrollView(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              loc.get('quiz_title'), // <-- TRADUIT
              style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            Text(
              loc.get('quiz_subtitle'), // <-- TRADUIT
              style: const TextStyle(color: AppTheme.textSecondary),
            ),
            const SizedBox(height: 20),

            // Mode Intercalage banner
            Card(
              color: AppTheme.secondary.withValues(alpha: 0.1),
              child: Padding(
                padding: const EdgeInsets.all(16.0),
                child: Row(
                  children: [
                    const Icon(Icons.shuffle, color: AppTheme.secondary),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            loc.get('interleaved_training'), // <-- TRADUIT
                            style: const TextStyle(fontWeight: FontWeight.bold, color: AppTheme.secondary),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            loc.get('interleaved_subtitle'), // <-- TRADUIT
                            style: const TextStyle(fontSize: 12, color: AppTheme.textSecondary),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),

            // Topics List View
            ListView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: availableTopics.length,
              itemBuilder: (context, index) {
                final topicName = availableTopics[index];
                return Card(
                  child: ListTile(
                    leading: Icon(
                      topicName.startsWith('Général') ? Icons.casino : Icons.label_important_outline,
                      color: AppTheme.primary,
                    ),
                    title: Text(
                      topicName.toUpperCase(),
                      style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
                    ),
                    trailing: const Icon(Icons.arrow_forward_ios, size: 16),
                    onTap: () {
                      _currentSelectedTopic = topicName;
                      ref.read(quizProvider.notifier).fetchQuiz(topicName);
                    },
                  ),
                );
              },
            ),
          ],
        ),
      );
    }

    // SCREEN STATE 4: Final Scorecard and Evaluation Results
    if (quizState.motivationalMessage != null) {
      final finalScore = quizState.score;
      final totalQuestions = quizState.questions.length;

      return Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24.0),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Icon(Icons.emoji_events, size: 64, color: Colors.amber),
              const SizedBox(height: 16),
              Text(
                loc.get('quiz_completed'), // <-- TRADUIT
                textAlign: TextAlign.center,
                style: const TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 16),

              // Visual score circle
              Center(
                child: Container(
                  width: 100,
                  height: 100,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    border: Border.all(color: AppTheme.primary, width: 4),
                    color: AppTheme.cardBackground,
                  ),
                  child: Text(
                    '$finalScore / $totalQuestions',
                    style: const TextStyle(fontSize: 26, fontWeight: FontWeight.bold, color: AppTheme.primary),
                  ),
                ),
              ),
              const SizedBox(height: 24),

              // AI Recommendation Card
              Card(
                color: AppTheme.success.withValues(alpha: 0.05),
                child: Padding(
                  padding: const EdgeInsets.all(16.0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          const Icon(Icons.assistant, color: AppTheme.success),
                          const SizedBox(width: 8),
                          Text(
                            loc.get('ai_recommendation'), // <-- TRADUIT
                            style: const TextStyle(fontWeight: FontWeight.bold, color: AppTheme.success),
                          ),
                        ],
                      ),
                      const Divider(),
                      if (quizState.isLoading)
                        const Center(
                          child: Padding(
                            padding: EdgeInsets.all(8.0),
                            child: CircularProgressIndicator(),
                          ),
                        )
                      else
                        Text(
                          quizState.motivationalMessage!,
                          style: const TextStyle(fontSize: 14, height: 1.4),
                        ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 24),

              // Finish action buttons
              ElevatedButton.icon(
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppTheme.primary,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 12),
                ),
                onPressed: () {
                  ref.read(quizProvider.notifier).fetchQuiz(_currentSelectedTopic);
                },
                icon: const Icon(Icons.replay),
                label: Text(loc.get('restart_same_topic')), // <-- TRADUIT
              ),
              const SizedBox(height: 12),
              OutlinedButton.icon(
                style: OutlinedButton.styleFrom(
                  padding: const EdgeInsets.symmetric(vertical: 12),
                ),
                onPressed: () {
                  ref.read(quizProvider.notifier).resetQuiz();
                },
                icon: const Icon(Icons.list),
                label: Text(loc.get('choose_another_topic')), // <-- TRADUIT
              ),
            ],
          ),
        ),
      );
    }

    // SCREEN STATE 5: Active Quiz Execution (Question per Question)
    final question = quizState.questions[quizState.currentQuestionIndex];
    final totalQuestions = quizState.questions.length;

    return Scaffold(
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Header progress line
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  '${loc.get('theme')} : ${_currentSelectedTopic.toUpperCase()}', // <-- TRADUIT
                  style: const TextStyle(color: AppTheme.textSecondary, fontSize: 12),
                ),
                Text(
                  '${loc.get('question')} ${quizState.currentQuestionIndex + 1} / $totalQuestions', // <-- TRADUIT
                  style: const TextStyle(fontWeight: FontWeight.bold, color: AppTheme.primary),
                ),
              ],
            ),
            const SizedBox(height: 8),
            LinearProgressIndicator(
              value: (quizState.currentQuestionIndex + 1) / totalQuestions,
              backgroundColor: AppTheme.cardBackground,
              color: AppTheme.primary,
            ),
            const SizedBox(height: 20),

            // Question Card
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16.0),
                child: Text(
                  question.question,
                  style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold, height: 1.4),
                ),
              ),
            ),
            const SizedBox(height: 16),

            // Multiple Choice Options List
            ...List.generate(question.options.length, (index) {
              final optionText = question.options[index];
              Color optionColor = AppTheme.cardBackground;
              IconData? optionIcon;

              if (quizState.isAnswered) {
                if (index == question.correctAnswerIndex) {
                  optionColor = AppTheme.success.withValues(alpha: 0.2);
                  optionIcon = Icons.check_circle;
                } else if (index == quizState.selectedOptionIndex) {
                  optionColor = AppTheme.error.withValues(alpha: 0.2);
                  optionIcon = Icons.cancel;
                } else {
                  optionColor = AppTheme.cardBackground.withValues(alpha: 0.5);
                }
              }

              return Card(
                color: optionColor,
                child: ListTile(
                  title: Text(optionText, style: const TextStyle(fontSize: 14)),
                  trailing: optionIcon != null ? Icon(optionIcon, color: optionColor.withValues(alpha: 1.0)) : null,
                  onTap: () => ref.read(quizProvider.notifier).selectOption(index),
                ),
              );
            }),

            const SizedBox(height: 16),

            // Correct Answer Explanation Box
            if (quizState.isAnswered) ...[
              Card(
                color: AppTheme.primary.withValues(alpha: 0.05),
                child: Padding(
                  padding: const EdgeInsets.all(16.0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          const Icon(Icons.help_outline, color: AppTheme.primary),
                          const SizedBox(width: 8),
                          Text(
                            loc.get('theoretical_explanation'), // <-- TRADUIT
                            style: const TextStyle(fontWeight: FontWeight.bold, color: AppTheme.primary),
                          ),
                        ],
                      ),
                      const Divider(),
                      MarkdownBody(data: question.explanation),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 16),

              // Navigate Button
              ElevatedButton(
                style: ElevatedButton.styleFrom(
                  padding: const EdgeInsets.symmetric(vertical: 12),
                ),
                onPressed: () => ref.read(quizProvider.notifier).nextQuestion(),
                child: Text(
                  quizState.currentQuestionIndex == totalQuestions - 1
                      ? loc.get('see_results')    // <-- TRADUIT
                      : loc.get('next_question'), // <-- TRADUIT
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}