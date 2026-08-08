import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:http/http.dart' as http;
import '../models/concept_model.dart';
import '../network/api_client.dart';
import 'settings_provider.dart';
import 'fcm_provider.dart';

/// Provider containing the list of concepts due for review today
final dueConceptsProvider = NotifierProvider<DueConceptsNotifier, AsyncValue<List<Concept>>>(() {
  return DueConceptsNotifier();
});

class DueConceptsNotifier extends Notifier<AsyncValue<List<Concept>>> {
  @override
  AsyncValue<List<Concept>> build() {
    // Reload due concepts automatically when active framework or language switches
    ref.listen(settingsProvider, (previous, next) {
      loadDueConcepts();
    });
    // Load once on creation
    Future.microtask(() => loadDueConcepts());
    return const AsyncValue.loading();
  }

  /// Fetches due concepts list from backend
  Future<void> loadDueConcepts() async {
    state = const AsyncValue.loading();
    final fcmToken = ref.read(fcmTokenProvider);
    final settings = ref.read(settingsProvider);

    // If running on Web, skip silently since FCM token is absent
    if (fcmToken == null) {
      state = const AsyncValue.data([]);
      return;
    }

    try {
      final response = await http.post(
        Uri.parse('${ApiClient.baseUrl}/spaced-repetition/due'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({
          'fcm_token': fcmToken,
          'framework': settings.framework,
        }),
      );

      if (response.statusCode == 200) {
        final List<dynamic> list = jsonDecode(response.body);
        final concepts = list.map((item) => Concept.fromJson(item)).toList();
        state = AsyncValue.data(concepts);
      } else {
        state = AsyncValue.error('Server error: ${response.statusCode}', StackTrace.current);
      }
    } catch (e, stack) {
      state = AsyncValue.error('Network failure: $e', stack);
    }
  }

  /// Submits an Anki-style difficulty rating for a concept and removes it from today's due list
  Future<void> submitReview(String conceptId, int rating) async {
    final fcmToken = ref.read(fcmTokenProvider);
    if (fcmToken == null) return;

    try {
      final response = await http.post(
        Uri.parse('${ApiClient.baseUrl}/spaced-repetition/review'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({
          'fcm_token': fcmToken,
          'concept_id': conceptId,
          'rating': rating,
        }),
      );

      if (response.statusCode == 200) {
        // Remove the completed concept from the local due list directly to refresh UI without full API reload
        state.whenData((list) {
          final updatedList = list.where((item) => item.id != conceptId).toList();
          state = AsyncValue.data(updatedList);
        });
      }
    } catch (e) {
      debugPrint('FCM Review failed: $e');
    }
  }
}
