import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

class AppSettings {
  final String framework; // 'flutter' or 'angular'
  final String language;  // 'fr' or 'en'

  AppSettings({required this.framework, required this.language});

  AppSettings copyWith({String? framework, String? language}) {
    return AppSettings(
      framework: framework ?? this.framework,
      language: language ?? this.language,
    );
  }
}

// In Riverpod 3.0+, we extend Notifier<T> instead of StateNotifier<T>
class SettingsNotifier extends Notifier<AppSettings> {
  
  // The build method is now the synchronous entry point of the Notifier
  @override
  AppSettings build() {
    // Asynchronously load the saved settings in the background
    _loadSettings();
    
    // Return a default state immediately while preferences are loading
    return AppSettings(framework: 'flutter', language: 'fr');
  }

  Future<void> _loadSettings() async {
    final prefs = await SharedPreferences.getInstance();
    final framework = prefs.getString('framework') ?? 'flutter';
    final language = prefs.getString('language') ?? 'fr';
    
    // Update the state using the built-in 'state' property inherited from Notifier
    state = AppSettings(framework: framework, language: language);
  }

  Future<void> setFramework(String framework) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('framework', framework);
    state = state.copyWith(framework: framework);
  }

  Future<void> setLanguage(String language) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('language', language);
    state = state.copyWith(language: language);
  }
}

// Declared using the new NotifierProvider instead of StateNotifierProvider
final settingsProvider = NotifierProvider<SettingsNotifier, AppSettings>(() {
  return SettingsNotifier();
});