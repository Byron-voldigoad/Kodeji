import 'dart:convert';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:http/http.dart' as http;
import '../models/concept_model.dart';
import '../network/api_client.dart';
import 'settings_provider.dart';

/// Fetches the daily concept based on current framework and language settings
final dailyConceptProvider = FutureProvider<Concept>((ref) async {
  final settings = ref.watch(settingsProvider);

  final response = await http.post(
    Uri.parse('${ApiClient.baseUrl}/concept'),
    headers: {'Content-Type': 'application/json'},
    body: jsonEncode({
      'framework': settings.framework,
      'language': settings.language,
    }),
  );

  if (response.statusCode == 200) {
    final Map<String, dynamic> data = jsonDecode(response.body);
    return Concept.fromJson(data);
  } else {
    throw Exception('Failed to load concept from server');
  }
});