import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_markdown/flutter_markdown.dart';
import 'package:http/http.dart' as http;
import '../../../core/providers/concept_provider.dart';
import '../../../core/providers/spaced_repetition_provider.dart';
import '../../../core/localization/app_localizations.dart'; // <-- NOUVEL IMPORT
import '../../../core/network/api_client.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/models/concept_model.dart';
import 'package:google_fonts/google_fonts.dart';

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
  bool _isReviewed = false;
  Concept? _activeReviewConcept;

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

  /// Handles submitting the rating to the backend using the SM-2 provider
  Future<void> _handleReviewRating(String conceptId, int rating, String feedbackMsg) async {
    await ref.read(dueConceptsProvider.notifier).submitReview(conceptId, rating);
    setState(() {
      _isReviewed = true;
      if (_activeReviewConcept != null) {
        _activeReviewConcept = null;
        _showExplanation = false;
        _answerController.clear();
        _feedbackText = '';
        _showChallengeSolution = false;
        _isReviewed = false;
      }
    });
    
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(feedbackMsg),
        backgroundColor: AppTheme.success,
        duration: const Duration(seconds: 2),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final conceptAsync = ref.watch(dailyConceptProvider);
    final dueConceptsAsync = ref.watch(dueConceptsProvider);
    final loc = ref.watch(appLocalizationsProvider); // <-- INITIALISATION LOCALISATION

    return Scaffold(
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // --- SECTION : LISTE DES RÉVISIONS DUES (ANKI) ---
            dueConceptsAsync.when(
              loading: () => const SizedBox(),
              error: (err, stack) => const SizedBox(),
              data: (dueList) {
                if (dueList.isEmpty || _activeReviewConcept != null) return const SizedBox();
                return Card(
                  color: AppTheme.secondary.withValues(alpha: 0.1),
                  child: Padding(
                    padding: const EdgeInsets.all(12.0),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            const Icon(Icons.history, color: AppTheme.secondary),
                            const SizedBox(width: 8),
                            Text(
                              '${loc.get('due_reviews_today')} (${dueList.length})', // <-- TRADUIT
                              style: const TextStyle(fontWeight: FontWeight.bold, color: AppTheme.secondary),
                            ),
                          ],
                        ),
                        const SizedBox(height: 8),
                        ListView.builder(
                          shrinkWrap: true,
                          physics: const NeverScrollableScrollPhysics(),
                          itemCount: dueList.length,
                          itemBuilder: (context, index) {
                            final item = dueList[index];
                            return ListTile(
                              dense: true,
                              title: Text(item.title, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.bold)),
                              trailing: const Icon(Icons.play_circle_outline, color: AppTheme.secondary, size: 20),
                              onTap: () {
                                setState(() {
                                  _activeReviewConcept = item;
                                  _showExplanation = false;
                                  _answerController.clear();
                                  _feedbackText = '';
                                  _showChallengeSolution = false;
                                  _isReviewed = false;
                                });
                              },
                            );
                          },
                        )
                      ],
                    ),
                  ),
                );
              },
            ),
            if (_activeReviewConcept != null || conceptAsync is AsyncData) const SizedBox(height: 12),

            // --- CORPS DU CONCEPT ---
            _activeReviewConcept != null 
                ? _buildConceptBody(_activeReviewConcept!, loc) 
                : conceptAsync.when(
                    loading: () => const Center(child: Padding(
                      padding: EdgeInsets.all(32.0),
                      child: CircularProgressIndicator(),
                    )),
                    error: (err, stack) => Center(
                      child: Padding(
                        padding: const EdgeInsets.symmetric(vertical: 32.0),
                        child: Column(
                          children: [
                            const Icon(Icons.error_outline, size: 48, color: AppTheme.error),
                            const SizedBox(height: 16),
                            Text(loc.get('error_connecting_server')), // <-- TRADUIT
                            const SizedBox(height: 16),
                            ElevatedButton(
                              onPressed: () => ref.refresh(dailyConceptProvider),
                              child: Text(loc.get('retry')), // <-- TRADUIT
                            ),
                          ],
                        ),
                      ),
                    ),
                    data: (concept) => _buildConceptBody(concept, loc),
                  ),
          ],
        ),
      ),
    );
  }

  /// Builds the concept interface
  Widget _buildConceptBody(Concept concept, AppLocalizations loc) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (_activeReviewConcept != null)
          Container(
            padding: const EdgeInsets.all(8),
            margin: const EdgeInsets.only(bottom: 12),
            decoration: BoxDecoration(
              color: AppTheme.secondary.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Icon(Icons.psychology, size: 16, color: AppTheme.secondary),
                const SizedBox(width: 8),
                Text(
                  loc.get('mode_revision_active'), // <-- TRADUIT
                  style: const TextStyle(fontSize: 12, color: AppTheme.secondary, fontWeight: FontWeight.bold),
                ),
                const Spacer(),
                GestureDetector(
                  onTap: () {
                    setState(() {
                      _activeReviewConcept = null;
                      _showExplanation = false;
                      _answerController.clear();
                      _feedbackText = '';
                      _showChallengeSolution = false;
                      _isReviewed = false;
                    });
                  },
                  child: const Icon(Icons.cancel, size: 16, color: AppTheme.error),
                )
              ],
            ),
          ),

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
                  'Concept • ${concept.date}',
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
            color: AppTheme.primary.withValues(alpha: 0.05),
            child: Padding(
              padding: const EdgeInsets.all(16.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      const Icon(Icons.psychology, color: AppTheme.primary),
                      const SizedBox(width: 8),
                      Text(
                        loc.get('active_recall'), // <-- TRADUIT
                        style: const TextStyle(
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
                      hintText: loc.get('write_what_you_know'), // <-- TRADUIT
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
                    label: Text(loc.get('validate_and_reveal')), // <-- TRADUIT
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
                  Text(
                    loc.get('full_explanation'), // <-- TRADUIT
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                      color: AppTheme.primary,
                    ),
                  ),
                  const Divider(),
                  MarkdownBody(
                    data: concept.explanation,
                    selectable: true,
                    styleSheet: MarkdownStyleSheet.fromTheme(Theme.of(context)).copyWith(
                      p: const TextStyle(height: 1.5, fontSize: 14),
                      code: GoogleFonts.jetBrainsMono(
                        backgroundColor: AppTheme.background,
                        color: Colors.amberAccent,
                        fontSize: 12,
                      ),
                      codeblockPadding: const EdgeInsets.all(12),
                      codeblockDecoration: BoxDecoration(
                        color: AppTheme.background,
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(color: AppTheme.textSecondary.withValues(alpha: 0.15)),
                      ),
                    ),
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
                    Text(
                      loc.get('code_example'), // <-- TRADUIT
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                        color: Colors.amber,
                      ),
                    ),
                    const Divider(),
                    MarkdownBody(
                      data: concept.codeExample,
                      selectable: true,
                      styleSheet: MarkdownStyleSheet.fromTheme(Theme.of(context)).copyWith(
                        p: const TextStyle(height: 1.5, fontSize: 14),
                        code: GoogleFonts.jetBrainsMono(
                          backgroundColor: AppTheme.background,
                          color: Colors.amberAccent,
                          fontSize: 12,
                        ),
                        codeblockPadding: const EdgeInsets.all(12),
                        codeblockDecoration: BoxDecoration(
                          color: AppTheme.background,
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(color: AppTheme.textSecondary.withValues(alpha: 0.15)),
                        ),
                      ),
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
              color: AppTheme.success.withValues(alpha: 0.05),
              child: Padding(
                padding: const EdgeInsets.all(16.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        const Icon(Icons.analytics, color: AppTheme.success),
                        const SizedBox(width: 8),
                        Text(
                          loc.get('ai_feedback'), // <-- TRADUIT
                          style: const TextStyle(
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
                      MarkdownBody(
                        data: _feedbackText,
                        styleSheet: MarkdownStyleSheet.fromTheme(Theme.of(context)).copyWith(
                          p: const TextStyle(height: 1.5, fontSize: 14),
                          code: GoogleFonts.jetBrainsMono(
                            backgroundColor: AppTheme.background,
                            color: Colors.amberAccent,
                            fontSize: 12,
                          ),
                          codeblockPadding: const EdgeInsets.all(12),
                          codeblockDecoration: BoxDecoration(
                            color: AppTheme.background,
                            borderRadius: BorderRadius.circular(8),
                            border: Border.all(color: AppTheme.textSecondary.withValues(alpha: 0.15)),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),
          ],

          // Key point Box
          Card(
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
                        Text(
                          loc.get('key_point'), // <-- TRADUIT
                          style: const TextStyle(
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
                  Text(
                    loc.get('daily_challenge'), // <-- TRADUIT
                    style: const TextStyle(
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
                      child: Text(loc.get('view_suggested_solution')), // <-- TRADUIT
                    )
                  else ...[
                    const SizedBox(height: 8),
                    Text(
                      loc.get('suggested_solution'), // <-- TRADUIT
                      style: const TextStyle(fontWeight: FontWeight.bold),
                    ),
                    const SizedBox(height: 4),
                    MarkdownBody(
                      data: concept.dailyChallengeSolution,
                      styleSheet: MarkdownStyleSheet.fromTheme(Theme.of(context)).copyWith(
                        p: const TextStyle(height: 1.5, fontSize: 14),
                        code: GoogleFonts.jetBrainsMono(
                          backgroundColor: AppTheme.background,
                          color: Colors.amberAccent,
                          fontSize: 12,
                        ),
                        codeblockPadding: const EdgeInsets.all(12),
                        codeblockDecoration: BoxDecoration(
                          color: AppTheme.background,
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(color: AppTheme.textSecondary.withValues(alpha: 0.15)),
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),

          // --- BOUTONS D'ÉVALUATION D'ASSIMILATION (ANKI) ---
          if (!_isReviewed) ...[
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16.0),
                child: Column(
                  children: [
                    Text(
                      loc.get('how_do_you_rate'), // <-- TRADUIT
                      style: const TextStyle(fontSize: 14, fontWeight: FontWeight.bold),
                    ),
                    const SizedBox(height: 16),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                      children: [
                        _buildAnkiButton(
                          label: loc.get('rate_again'), // <-- TRADUIT
                          color: AppTheme.error,
                          onPressed: () => _handleReviewRating(concept.id, 1, 'Calendrier de révision mis à jour !'),
                        ),
                        _buildAnkiButton(
                          label: loc.get('rate_hard'), // <-- TRADUIT
                          color: Colors.orange,
                          onPressed: () => _handleReviewRating(concept.id, 2, 'Calendrier de révision mis à jour !'),
                        ),
                        _buildAnkiButton(
                          label: loc.get('rate_good'), // <-- TRADUIT
                          color: AppTheme.primary,
                          onPressed: () => _handleReviewRating(concept.id, 3, 'Calendrier de révision mis à jour !'),
                        ),
                        _buildAnkiButton(
                          label: loc.get('rate_easy'), // <-- TRADUIT
                          color: AppTheme.success,
                          onPressed: () => _handleReviewRating(concept.id, 4, 'Calendrier de révision mis à jour !'),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),
          ],
          
          if (_activeReviewConcept == null)
            TextButton.icon(
              onPressed: () {
                setState(() {
                  _showExplanation = false;
                  _feedbackText = '';
                  _showChallengeSolution = false;
                  _answerController.clear();
                  _isReviewed = false;
                });
              },
              icon: const Icon(Icons.refresh),
              label: Text(loc.get('start_recall_over')), // <-- TRADUIT
            ),
        ],
      ],
    );
  }

  /// Builds a colored option button for the review system
  Widget _buildAnkiButton({required String label, required Color color, required VoidCallback onPressed}) {
    return ElevatedButton(
      style: ElevatedButton.styleFrom(
        backgroundColor: color,
        foregroundColor: Colors.white,
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
      ),
      onPressed: onPressed,
      child: Text(label, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold)),
    );
  }
}