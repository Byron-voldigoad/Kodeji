import 'dart:convert';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:http/http.dart' as http;
import '../models/quiz_model.dart';
import '../network/api_client.dart';
import 'settings_provider.dart';
import 'fcm_provider.dart';
import 'progression_provider.dart';

class QuizState {
  final List<QuizQuestion> questions;
  final int currentQuestionIndex;
  final int? selectedOptionIndex; // Null if the user hasn't tapped any answer yet
  final bool isAnswered;
  final int score;
  final bool isLoading;
  final String? errorMessage;
  final String? motivationalMessage;
  final String topic;

  QuizState({
    required this.questions,
    this.currentQuestionIndex = 0,
    this.selectedOptionIndex,
    this.isAnswered = false,
    this.score = 0,
    this.isLoading = false,
    this.errorMessage,
    this.motivationalMessage,
    this.topic = '',
  });

  QuizState copyWith({
    List<QuizQuestion>? questions,
    int? currentQuestionIndex,
    int? selectedOptionIndex,
    bool? isAnswered,
    int? score,
    bool? isLoading,
    String? errorMessage,
    String? motivationalMessage,
    String? topic,
  }) {
    return QuizState(
      questions: questions ?? this.questions,
      currentQuestionIndex: currentQuestionIndex ?? this.currentQuestionIndex,
      selectedOptionIndex: selectedOptionIndex ?? this.selectedOptionIndex,
      isAnswered: isAnswered ?? this.isAnswered,
      score: score ?? this.score,
      isLoading: isLoading ?? this.isLoading,
      errorMessage: errorMessage ?? this.errorMessage,
      motivationalMessage: motivationalMessage ?? this.motivationalMessage,
      topic: topic ?? this.topic,
    );
  }

  /// Helper to completely reset answer-specific states when switching questions
  QuizState resetForNextQuestion({required int nextIndex}) {
    return QuizState(
      questions: questions,
      currentQuestionIndex: nextIndex,
      selectedOptionIndex: null,
      isAnswered: false,
      score: score,
      isLoading: isLoading,
      errorMessage: errorMessage,
      motivationalMessage: motivationalMessage,
      topic: topic,
    );
  }
}

class QuizNotifier extends Notifier<QuizState> {
  @override
  QuizState build() {
    return QuizState(questions: [], isLoading: false);
  }

  /// Fetches a new 5-question quiz from the backend
  Future<void> fetchQuiz(String topic) async {
    state = QuizState(questions: [], isLoading: true, topic: topic);

    try {
      final settings = ref.read(settingsProvider);

      final response = await http.post(
        Uri.parse('${ApiClient.baseUrl}/quiz'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({
          'framework': settings.framework,
          'topic': topic,
          'language': settings.language,
        }),
      );

      if (response.statusCode == 200) {
        final Map<String, dynamic> data = jsonDecode(response.body);
        final quiz = Quiz.fromJson(data);
        state = QuizState(
          questions: quiz.questions,
          isLoading: false,
          topic: topic,
        );
      } else {
        state = QuizState(
          questions: [],
          isLoading: false,
          errorMessage: 'Échec de la génération du quiz par le serveur.',
        );
      }
    } catch (e) {
      state = QuizState(
        questions: [],
        isLoading: false,
        errorMessage: 'Une erreur réseau est survenue. Vérifiez la connexion.',
      );
    }
  }

  /// Registers user option selection and computes score changes
  void selectOption(int optionIndex) {
    if (state.isAnswered) return;

    final currentQuestion = state.questions[state.currentQuestionIndex];
    final isCorrect = optionIndex == currentQuestion.correctAnswerIndex;
    final newScore = isCorrect ? state.score + 1 : state.score;

    state = state.copyWith(
      selectedOptionIndex: optionIndex,
      isAnswered: true,
      score: newScore,
    );
  }

  /// Navigates to the next question or launches result evaluation if completed
  void nextQuestion() {
    if (state.currentQuestionIndex < state.questions.length - 1) {
      state = state.resetForNextQuestion(nextIndex: state.currentQuestionIndex + 1);
    } else {
      _saveQuizScore();
      _generateMotivationalFeedback();
    }
  }

  Future<void> _saveQuizScore() async {
    final token = await ref.read(fcmTokenProvider.notifier).resolveIdentity() ?? ref.read(fcmTokenProvider);
    if (token == null) return;
    final settings = ref.read(settingsProvider);
    try {
      final response = await http.post(
        Uri.parse('${ApiClient.baseUrl}/quiz/score'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({'fcm_token': token, 'framework': settings.framework, 'topic': state.topic, 'score': state.score, 'total': state.questions.length}),
      );
      if (response.statusCode == 201) {
        ref.invalidate(progressionProvider);
      }
    } catch (_) {
      // A score save must not block the end-of-quiz experience.
    }
  }

  /// Communicates with our chat endpoint to provide a custom study advice based on score
  Future<void> _generateMotivationalFeedback() async {
    state = state.copyWith(isLoading: true);
    final score = state.score;
    final total = state.questions.length;
    final settings = ref.read(settingsProvider);

    try {
      final response = await http.post(
        Uri.parse('${ApiClient.baseUrl}/chat'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({
          'messages': [
            {
              'role': 'user',
              'content': 'I just scored $score out of $total on a developer interview-level quiz about ${settings.framework} in the language ${settings.language}. Give me a very short, polite, motivating evaluation (max 2 sentences) recommending what I should focus on or review next.'
            }
          ],
          'mode': 'chat',
          'language': settings.language,
        }),
      );

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        state = state.copyWith(
          motivationalMessage: data['response'] ?? '',
          isLoading: false,
        );
      } else {
        state = state.copyWith(
          motivationalMessage: 'Bravo pour avoir complété ce test ! Continuez à réviser quotidiennement.',
          isLoading: false,
        );
      }
    } catch (e) {
      state = state.copyWith(
        motivationalMessage: 'Excellent effort ! La régularité est la clé de la maîtrise.',
        isLoading: false,
      );
    }
  }

  /// Resets back to the topic selection screen
  void resetQuiz() {
    state = QuizState(questions: [], isLoading: false);
  }
}

final quizProvider = NotifierProvider<QuizNotifier, QuizState>(() {
  return QuizNotifier();
});
