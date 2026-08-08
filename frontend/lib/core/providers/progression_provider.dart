import 'dart:convert';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:http/http.dart' as http;
import '../network/api_client.dart';
import 'fcm_provider.dart';
import 'settings_provider.dart';

class ProgressionData {
  final int totalConcepts;
  final int mastered;
  final int learning;
  final List<Map<String, dynamic>> concepts;
  final List<Map<String, dynamic>> quizHistory;
  final List<Map<String, dynamic>> masteryTimeline;
  const ProgressionData({required this.totalConcepts, required this.mastered, required this.learning, required this.concepts, required this.quizHistory, required this.masteryTimeline});
  factory ProgressionData.empty() => const ProgressionData(totalConcepts: 0, mastered: 0, learning: 0, concepts: [], quizHistory: [], masteryTimeline: []);
  factory ProgressionData.fromJson(Map<String, dynamic> json) {
    final stats = json['stats'] as Map<String, dynamic>? ?? {};
    List<Map<String, dynamic>> list(String key) => List<Map<String, dynamic>>.from((json[key] as List? ?? []).map((item) => Map<String, dynamic>.from(item as Map)));
    return ProgressionData(totalConcepts: stats['total_concepts'] ?? 0, mastered: stats['mastered'] ?? 0, learning: stats['learning'] ?? 0, concepts: list('concepts'), quizHistory: list('quiz_history'), masteryTimeline: list('mastery_timeline'));
  }
}

class ProgressionNotifier extends Notifier<AsyncValue<ProgressionData>> {
  @override
  AsyncValue<ProgressionData> build() {
    ref.watch(settingsProvider);
    ref.watch(fcmTokenProvider);
    Future.microtask(refresh);
    return const AsyncValue.loading();
  }

  Future<void> refresh() async {
    final token = ref.read(fcmTokenProvider);
    if (token == null) {
      state = AsyncValue.data(ProgressionData.empty());
      return;
    }
    state = const AsyncValue.loading();
    try {
      final settings = ref.read(settingsProvider);
      final response = await http.post(Uri.parse('${ApiClient.baseUrl}/user/progression'), headers: {'Content-Type': 'application/json'}, body: jsonEncode({'fcm_token': token, 'framework': settings.framework}));
      if (response.statusCode != 200) throw Exception('Server error: ${response.statusCode}');
      state = AsyncValue.data(ProgressionData.fromJson(jsonDecode(response.body)));
    } catch (error, stackTrace) {
      state = AsyncValue.error(error, stackTrace);
    }
  }
}

final progressionProvider = NotifierProvider<ProgressionNotifier, AsyncValue<ProgressionData>>(() {
  return ProgressionNotifier();
});
