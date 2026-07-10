class Concept {
  final String id;
  final String framework;
  final String title;
  final String activeRecallQuestion;
  final String explanation;
  final String codeExample;
  final String keyPoint;
  final String dailyChallenge;
  final String dailyChallengeSolution;
  final String date;
  final String language;

  Concept({
    required this.id,
    required this.framework,
    required this.title,
    required this.activeRecallQuestion,
    required this.explanation,
    required this.codeExample,
    required this.keyPoint,
    required this.dailyChallenge,
    required this.dailyChallengeSolution,
    required this.date,
    required this.language,
  });

  factory Concept.fromJson(Map<String, dynamic> json) {
    // Sub-object parsing
    final content = json['content'] as Map<String, dynamic>;
    
    return Concept(
      id: json['id'] ?? '',
      framework: json['framework'] ?? '',
      title: json['title'] ?? '',
      activeRecallQuestion: content['active_recall_question'] ?? '',
      explanation: content['explanation'] ?? '',
      codeExample: content['code_example'] ?? '',
      keyPoint: content['key_point'] ?? '',
      dailyChallenge: content['daily_challenge'] ?? '',
      dailyChallengeSolution: content['daily_challenge_solution'] ?? '',
      date: json['date'] ?? '',
      language: json['language'] ?? '',
    );
  }
}