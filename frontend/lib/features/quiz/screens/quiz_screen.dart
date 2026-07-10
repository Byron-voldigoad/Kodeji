import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_markdown/flutter_markdown.dart';
import '../../../core/providers/quiz_provider.dart';
import '../../../core/providers/settings_provider.dart';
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
    final availableTopics = _frameworkTopics[settings.framework] ?? ['Général'];

    // SCREEN STATE 1: Loading
    if (quizState.isLoading && quizState.questions.isEmpty) {
      return const Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            CircularProgressIndicator(),
            SizedBox(height: 16),
            Text('Génération des questions par l\'IA...', style: TextStyle(color: AppTheme.textSecondary)),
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
              Text(quizState.errorMessage!),
              const SizedBox(height: 16),
              ElevatedButton(
                onPressed: () => ref.read(quizProvider.notifier).fetchQuiz(_currentSelectedTopic),
                child: const Text('Réessayer'),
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
            const Text(
              'Testez votre niveau',
              style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            const Text(
              'Sélectionnez un thème. L\'IA va générer un quiz de niveau entretien technique de 5 questions.',
              style: TextStyle(color: AppTheme.textSecondary),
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
                        children: const [
                          Text(
                            'Entraînement Intercalé',
                            style: TextStyle(fontWeight: FontWeight.bold, color: AppTheme.secondary),
                          ),
                          SizedBox(height: 4),
                          Text(
                            'Le mode Général mélange les sujets pour forcer votre cerveau à s\'adapter rapidement.',
                            style: TextStyle(fontSize: 12, color: AppTheme.textSecondary),
                          )
                        ],
                      ),
                    )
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
              const Text(
                'Quiz Terminé !',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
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
                        children: const [
                          Icon(Icons.assistant, color: AppTheme.success),
                          SizedBox(width: 8),
                          Text(
                            'Recommandation de l\'IA',
                            style: TextStyle(fontWeight: FontWeight.bold, color: AppTheme.success),
                          )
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

              // Finish actions buttons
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
                label: const Text('Recommencer le même sujet'),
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
                label: const Text('Choisir un autre sujet'),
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
                  'Thème : ${_currentSelectedTopic.toUpperCase()}',
                  style: const TextStyle(color: AppTheme.textSecondary, fontSize: 12),
                ),
                Text(
                  'Question ${quizState.currentQuestionIndex + 1} / $totalQuestions',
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

              // Color calculations after user validates an answer
              if (quizState.isAnswered) {
                if (index == question.correctAnswerIndex) {
                  // Correct answer is always highlighted green
                  optionColor = AppTheme.success.withValues(alpha: 0.2);
                  optionIcon = Icons.check_circle;
                } else if (index == quizState.selectedOptionIndex) {
                  // User selected a wrong answer -> highlight red
                  optionColor = AppTheme.error.withValues(alpha: 0.2);
                  optionIcon = Icons.cancel;
                } else {
                  // Dim non-selected wrong options
                  optionColor = AppTheme.cardBackground.withValues(alpha: 0.5);
                }
              }

              return Card(
                color: optionColor,
                child: ListTile(
                  title: Text(
                    optionText,
                    style: const TextStyle(fontSize: 14),
                  ),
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
                        children: const [
                          Icon(Icons.help_outline, color: AppTheme.primary),
                          SizedBox(width: 8),
                          Text(
                            'Explication théorique',
                            style: TextStyle(fontWeight: FontWeight.bold, color: AppTheme.primary),
                          )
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
                      ? 'Terminer et voir le score' 
                      : 'Question Suivante',
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}