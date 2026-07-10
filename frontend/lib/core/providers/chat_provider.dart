import 'dart:convert';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:http/http.dart' as http;
import '../models/chat_message_model.dart';
import '../network/api_client.dart';
import 'settings_provider.dart';

class ChatState {
  final List<ChatMessage> messages;
  final bool isLoading;

  ChatState({required this.messages, this.isLoading = false});

  ChatState copyWith({List<ChatMessage>? messages, bool? isLoading}) {
    return ChatState(
      messages: messages ?? this.messages,
      isLoading: isLoading ?? this.isLoading,
    );
  }
}

class ChatNotifier extends Notifier<ChatState> {
  @override
  ChatState build() {
    return ChatState(messages: []);
  }

  /// Clears the message history of the current active session
  void clearChat() {
    state = ChatState(messages: []);
  }

  /// Sends a message and updates the state with the assistant's reply
  Future<void> sendMessage(String text, {bool isFeynman = false}) async {
    final userMessage = ChatMessage(
      content: text,
      isUser: true,
      timestamp: DateTime.now(),
    );

    state = state.copyWith(
      messages: [...state.messages, userMessage],
      isLoading: true,
    );

    try {
      final settings = ref.read(settingsProvider);

      // Map local ChatMessage models to API-compatible system/user messages
      final apiMessages = state.messages.map((msg) {
        return {
          'role': msg.isUser ? 'user' : 'assistant',
          'content': msg.content,
        };
      }).toList();

      final response = await http.post(
        Uri.parse('${ApiClient.baseUrl}/chat'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({
          'messages': apiMessages,
          'mode': isFeynman ? 'feynman' : 'chat',
          'contextFramework': settings.framework,
          'language': settings.language,
        }),
      );

      if (response.statusCode == 200) {
        final Map<String, dynamic> data = jsonDecode(response.body);
        final botReply = ChatMessage(
          content: data['response'] ?? '',
          isUser: false,
          timestamp: DateTime.now(),
        );

        state = state.copyWith(
          messages: [...state.messages, botReply],
          isLoading: false,
        );
      } else {
        _addErrorSystemMessage('Une erreur est survenue lors du traitement.');
      }
    } catch (e) {
      _addErrorSystemMessage('Impossible de joindre le serveur. Vérifiez votre connexion.');
    }
  }

  void _addErrorSystemMessage(String errorText) {
    final errorReply = ChatMessage(
      content: errorText,
      isUser: false,
      timestamp: DateTime.now(),
    );
    state = state.copyWith(
      messages: [...state.messages, errorReply],
      isLoading: false,
    );
  }
}

final chatProvider = NotifierProvider<ChatNotifier, ChatState>(() {
  return ChatNotifier();
});