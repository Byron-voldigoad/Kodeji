import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_markdown/flutter_markdown.dart';
import 'package:http/http.dart' as http;
import '../../../core/providers/concept_provider.dart';
import '../../../core/network/api_client.dart';
import '../../../core/theme/app_theme.dart';

class ConceptScreen extends ConsumerStatefulWidget {
  const ConceptScreen({super.key});

  @override
  ConsumerState<ConceptScreen> createState() => _ConceptScreenState();
}

class _ConceptScreenState extends ConsumerState<ConceptScreen> {
  final TextEditingController _answerController = TextEditingController();
  bool _showExplanation = false;
  bool _isLoadingFeedback = false;
  String _feedbackText = '';
  bool _showChallengeSolution = false;

  @override
  void dispose() {
    _answerController.dispose();
    super.dispose();
  }

  /// Submits the user response to the chat API to get a personalized feedback comparison
  Future<void> _submitActiveRecall(String officialExplanation) async {
    final userAnswer = _answerController.text.trim();
    if (userAnswer.isEmpty) {
      setState(() {
        _showExplanation = true;
      });
      return;
    }

    setState(() {
      _showExplanation = true;
      _isLoadingFeedback = true;
    });

    try {
      final response = await http.post(
        Uri.parse('${ApiClient.baseUrl}/chat'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({
          'messages': [
            {
              'role': 'user',
              'content': 'Official concept explanation: "$officialExplanation". '
                         'My try at explaining it: "$userAnswer". '
                         'Compare my explanation with the official one. Point out gaps, missing points, and give a short, constructive evaluation.'
            }
          ],
          'mode': 'chat',
          'language': 'fr'
        }),
      );

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        setState(() {
          _feedbackText = data['response'] ?? '';
        });
      } else {
        setState(() {
          _feedbackText = 'Impossible de charger l\'évaluation de l\'IA.';
        });
      }
    } catch (e) {
      setState(() {
        _feedbackText = 'Une erreur réseau est survenue lors de l\'analyse de votre réponse.';
      });
    } finally {
      setState(() {
        _isLoadingFeedback = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final conceptAsync = ref.watch(dailyConceptProvider);

    return Scaffold(
      body: conceptAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (err, stack) => Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(Icons.error_outline, size: 48, color: AppTheme.error),
              const SizedBox(height: 16),
              const Text('Erreur de connexion avec le serveur.'),
              const SizedBox(height: 16),
              ElevatedButton(
                onPressed: () => ref.refresh(dailyConceptProvider),
                child: const Text('Réessayer'),
              ),
            ],
          ),
        ),
        data: (concept) {
          return SingleChildScrollView(
            padding: const EdgeInsets.all(16.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // Concept Title Card
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(16.0),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          concept.title,
                          style: Theme.of(context).textTheme.titleLarge,
                        ),
                        const SizedBox(height: 8),
                        Text(
                          'Concept du jour • ${concept.date}',
                          style: Theme.of(context).textTheme.bodyMedium,
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 16),

                if (!_showExplanation) ...[
                  // ACTIVE RECALL INPUT STATE
                  Card(
                    // Fixed: replaced deprecated withOpacity with withValues
                    color: AppTheme.primary.withValues(alpha: 0.05),
                    child: Padding(
                      padding: const EdgeInsets.all(16.0),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Row(
                            children: const [
                              Icon(Icons.psychology, color: AppTheme.primary),
                              SizedBox(width: 8),
                              Text(
                                'Rappel Actif (Active Recall)',
                                style: TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.bold,
                                  color: AppTheme.primary,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 12),
                          Text(
                            concept.activeRecallQuestion,
                            style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w500),
                          ),
                          const SizedBox(height: 16),
                          TextField(
                            controller: _answerController,
                            maxLines: 4,
                            decoration: InputDecoration(
                              hintText: 'Écrivez ce que vous savez à ce sujet...',
                              border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(8.0),
                              ),
                              filled: true,
                              fillColor: AppTheme.background,
                            ),
                          ),
                          const SizedBox(height: 16),
                          ElevatedButton.icon(
                            style: ElevatedButton.styleFrom(
                              backgroundColor: AppTheme.primary,
                              foregroundColor: Colors.white,
                              padding: const EdgeInsets.symmetric(vertical: 12),
                            ),
                            onPressed: () => _submitActiveRecall(concept.explanation),
                            icon: const Icon(Icons.check_circle_outline),
                            label: const Text('Valider et afficher l\'explication'),
                          ),
                        ],
                      ),
                    ),
                  ),
                ] else ...[
                  // REVEALED CONCEPT STATE
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(16.0),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'Explication complète',
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                              color: AppTheme.primary,
                            ),
                          ),
                          const Divider(),
                          MarkdownBody(
                            data: concept.explanation,
                            selectable: true,
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),

                  // Code Sample Box
                  if (concept.codeExample.isNotEmpty) ...[
                    Card(
                      child: Padding(
                        padding: const EdgeInsets.all(16.0),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'Exemple de code',
                              style: TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.bold,
                                color: Colors.amber,
                              ),
                            ),
                            const Divider(),
                            MarkdownBody(
                              data: concept.codeExample,
                              selectable: true,
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),
                  ],

                  // AI Feedback Box (If user submitted an answer)
                  if (_answerController.text.trim().isNotEmpty) ...[
                    Card(
                      // Fixed: replaced deprecated withOpacity with withValues
                      color: AppTheme.success.withValues(alpha: 0.05),
                      child: Padding(
                        padding: const EdgeInsets.all(16.0),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: const [
                                Icon(Icons.analytics, color: AppTheme.success),
                                SizedBox(width: 8),
                                Text(
                                  'Évaluation IA de votre rappel',
                                  style: TextStyle(
                                    fontSize: 16,
                                    fontWeight: FontWeight.bold,
                                    color: AppTheme.success,
                                  ),
                                ),
                              ],
                            ),
                            const Divider(),
                            if (_isLoadingFeedback)
                              const Center(
                                child: Padding(
                                  padding: EdgeInsets.all(16.0),
                                  child: CircularProgressIndicator(),
                                ),
                              )
                            else
                              MarkdownBody(data: _feedbackText),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),
                  ],

                  // Key point Box
                  Card(
                    // Fixed: replaced deprecated withOpacity with withValues
                    color: AppTheme.secondary.withValues(alpha: 0.05),
                    child: Padding(
                      padding: const EdgeInsets.all(16.0),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Icon(Icons.lightbulb_outline, color: AppTheme.secondary),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Text(
                                  'Point Clé',
                                  style: TextStyle(
                                    fontSize: 15,
                                    fontWeight: FontWeight.bold,
                                    color: AppTheme.secondary,
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Text(concept.keyPoint),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),

                  // Daily Challenge Box
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(16.0),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          const Text(
                            'Défi Pratique',
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                              color: Colors.cyan,
                            ),
                          ),
                          const Divider(),
                          Text(concept.dailyChallenge),
                          const SizedBox(height: 12),
                          if (!_showChallengeSolution)
                            OutlinedButton(
                              onPressed: () {
                                setState(() {
                                  _showChallengeSolution = true;
                                });
                              },
                              child: const Text('Voir la solution suggérée'),
                            )
                          else ...[
                            const SizedBox(height: 8),
                            const Text(
                              'Solution suggérée',
                              style: TextStyle(fontWeight: FontWeight.bold),
                            ),
                            const SizedBox(height: 4),
                            MarkdownBody(data: concept.dailyChallengeSolution),
                          ],
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 24),
                  
                  // Reset Button to restart daily recall (for testing purposes)
                  TextButton.icon(
                    onPressed: () {
                      setState(() {
                        _showExplanation = false;
                        _feedbackText = '';
                        _showChallengeSolution = false;
                        _answerController.clear();
                      });
                    },
                    icon: const Icon(Icons.refresh),
                    label: const Text('Recommencer le test de rappel'),
                  ),
                ],
              ],
            ),
          );
        },
      ),
    );
  }
}