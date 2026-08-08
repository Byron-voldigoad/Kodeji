import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/providers/settings_provider.dart';
import '../../../core/localization/app_localizations.dart'; // <-- NOUVEL IMPORT
import '../../concept/screens/concept_screen.dart';
import '../../chat/screens/chat_screen.dart';
import '../../quiz/screens/quiz_screen.dart';
import '../../progression/screens/progression_screen.dart';

class MainScreen extends ConsumerStatefulWidget {
  const MainScreen({super.key});

  @override
  ConsumerState<MainScreen> createState() => _MainScreenState();
}

class _MainScreenState extends ConsumerState<MainScreen> {
  int _currentIndex = 0;

  final List<Widget> _screens = const [
    ConceptScreen(),
    ChatScreen(),
    QuizScreen(),
    ProgressionScreen(),
  ];

  @override
  Widget build(BuildContext context) {
    final settings = ref.watch(settingsProvider);
    final loc = ref.watch(appLocalizationsProvider); // <-- AJOUT DE LA LOCALISATION

    return Scaffold(
      appBar: AppBar(
        title: Text(loc.get('app_title')), // <-- TRADUIT
        actions: [
          DropdownButton<String>(
            value: settings.framework,
            underline: const SizedBox(),
            icon: const Icon(Icons.arrow_drop_down, color: Colors.white),
            dropdownColor: Theme.of(context).cardColor,
            items: const [
              DropdownMenuItem(value: 'flutter', child: Text('Flutter ')),
              DropdownMenuItem(value: 'angular', child: Text('Angular ')),
            ],
            onChanged: (value) {
              if (value != null) {
                ref.read(settingsProvider.notifier).setFramework(value);
              }
            },
          ),
          const SizedBox(width: 8),
          DropdownButton<String>(
            value: settings.language,
            underline: const SizedBox(),
            icon: const Icon(Icons.language, color: Colors.white),
            dropdownColor: Theme.of(context).cardColor,
            items: const [
              DropdownMenuItem(value: 'fr', child: Text('FR ')),
              DropdownMenuItem(value: 'en', child: Text('EN ')),
            ],
            onChanged: (value) {
              if (value != null) {
                ref.read(settingsProvider.notifier).setLanguage(value);
              }
            },
          ),
          const SizedBox(width: 16),
        ],
      ),
      body: IndexedStack(
        index: _currentIndex,
        children: _screens,
      ),
      bottomNavigationBar: BottomNavigationBar(
        currentIndex: _currentIndex,
        onTap: (index) {
          setState(() {
            _currentIndex = index;
          });
        },
        items: [
          BottomNavigationBarItem(
            icon: const Icon(Icons.today),
            label: loc.get('concept_tab'), // <-- TRADUIT
          ),
          BottomNavigationBarItem(
            icon: const Icon(Icons.forum),
            label: loc.get('chat_tab'), // <-- TRADUIT
          ),
          BottomNavigationBarItem(
            icon: const Icon(Icons.quiz),
            label: loc.get('quiz_tab'), // <-- TRADUIT
          ),
          BottomNavigationBarItem(
            icon: const Icon(Icons.insights),
            label: loc.get('progression_tab'),
          ),
        ],
      ),
    );
  }
}
