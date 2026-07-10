import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:frontend/core/models/concept_model.dart';
import 'package:frontend/core/network/api_client.dart';
import 'package:frontend/core/providers/settings_provider.dart';

void main() {
  // Ensure Flutter binding is initialized for unit testing (required for SharedPreferences mock)
  TestWidgetsFlutterBinding.ensureInitialized();

  group('KODEJI Unit Tests', () {
    
    // --- 1. TEST OF CONCEPT MODEL PARSING ---
    test('Concept model should parse successfully from backend JSON payload', () {
      // Mock daily concept response from Node.js Express server matching real DB schema
      final mockJsonResponse = {
        "id": "test-uuid-1234",
        "framework": "flutter",
        "title": "Optimisation Flutter", // <-- Added root title field to match real schema
        "date": "2026-07-10",
        "language": "fr",
        "content": {
          "title": "Optimisation Flutter",
          "active_recall_question": "Quelle est la question ?",
          "explanation": "Voici l'explication théorique détaillée.",
          "code_example": "void main() {}",
          "key_point": "Le point à retenir.",
          "daily_challenge": "Faites cet exercice.",
          "daily_challenge_solution": "Voici la solution."
        }
      };

      final concept = Concept.fromJson(mockJsonResponse);

      expect(concept.id, 'test-uuid-1234');
      expect(concept.framework, 'flutter');
      expect(concept.title, 'Optimisation Flutter');
      expect(concept.activeRecallQuestion, 'Quelle est la question ?');
      expect(concept.explanation, "Voici l'explication théorique détaillée.");
      expect(concept.codeExample, 'void main() {}');
      expect(concept.keyPoint, 'Le point à retenir.');
      expect(concept.dailyChallenge, 'Faites cet exercice.');
      expect(concept.dailyChallengeSolution, 'Voici la solution.');
    });

    // --- 2. TEST OF API CLIENT RESOLUTION ---
    test('ApiClient should return dynamic localhost during local debug tests', () {
      // ApiClient baseUrl resolution test
      final url = ApiClient.baseUrl;
      
      // Since tests run on desktop JVM, it should fall back to standard localhost or specific web ports
      expect(url.contains('http://localhost:5000/api') || url.contains('http://10.0.2.2:5000/api'), true);
    });

    // --- 3. TEST OF SYSTEM SETTINGS PROVIDER (RIVERPOD + SHARED PREFERENCES) ---
    test('SettingsNotifier should load default and save new framework/language choices', () async {
      // Seed SharedPreferences with mock initial configurations
      SharedPreferences.setMockInitialValues({
        'framework': 'angular',
        'language': 'en',
      });

      // Create a container to handle Riverpod providers in isolation
      final container = ProviderContainer();
      addTearDown(container.dispose);

      // Read initial state from provider (should fallback to default values initially then load mocked)
      final initialSettings = container.read(settingsProvider);
      expect(initialSettings.framework, 'flutter'); // default synchronous fallback
      expect(initialSettings.language, 'fr'); // default synchronous fallback

      // Wait for internal asynchronous SharedPreferences load to complete
      await Future.delayed(const Duration(milliseconds: 100));

      final loadedSettings = container.read(settingsProvider);
      expect(loadedSettings.framework, 'angular'); // Successfully retrieved mock initial value
      expect(loadedSettings.language, 'en'); // Successfully retrieved mock initial value

      // Test state modification : Change active framework
      await container.read(settingsProvider.notifier).setFramework('flutter');
      final updatedFrameworkSettings = container.read(settingsProvider);
      expect(updatedFrameworkSettings.framework, 'flutter');

      // Test state modification : Change active language
      await container.read(settingsProvider.notifier).setLanguage('fr');
      final updatedLangSettings = container.read(settingsProvider);
      expect(updatedLangSettings.language, 'fr');
    });

  });
}