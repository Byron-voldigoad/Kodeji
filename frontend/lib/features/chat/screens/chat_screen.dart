import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_markdown/flutter_markdown.dart';
import '../../../core/providers/chat_provider.dart';
import '../../../core/providers/settings_provider.dart';
import '../../../core/theme/app_theme.dart';

class ChatScreen extends ConsumerStatefulWidget {
  const ChatScreen({super.key});

  @override
  ConsumerState<ChatScreen> createState() => _ChatScreenState();
}

class _ChatScreenState extends ConsumerState<ChatScreen> {
  final TextEditingController _messageController = TextEditingController();
  final ScrollController _scrollController = ScrollController();
  bool _isFeynmanMode = false;

  @override
  void dispose() {
    _messageController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  /// Automatically scrolls to the bottom of the chat list
  void _scrollToBottom() {
    if (_scrollController.hasClients) {
      _scrollController.animateTo(
        _scrollController.position.maxScrollExtent,
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeOut,
      );
    }
  }

  /// Handles sending user text and resetting input state
  void _handleSend() {
    final text = _messageController.text.trim();
    if (text.isEmpty) return;

    _messageController.clear();
    ref.read(chatProvider.notifier).sendMessage(text, isFeynman: _isFeynmanMode);
    
    // Tiny delay to let the UI render the user bubble before scrolling
    Future.delayed(const Duration(milliseconds: 100), _scrollToBottom);
  }

  /// Triggers the Feynman Mode flow
  void _startFeynmanMode(String framework, String language) {
    setState(() {
      _isFeynmanMode = true;
    });
    
    final prompt = language == 'fr'
        ? "Propose-moi un concept clé du framework $framework et explique-le moi très simplement. Demande-moi ensuite de te le réexpliquer."
        : "Propose a key concept of the $framework framework, explain it simply, and then ask me to explain it back to you.";
        
    ref.read(chatProvider.notifier).sendMessage(prompt, isFeynman: true);
  }

  @override
  Widget build(BuildContext context) {
    final chatState = ref.watch(chatProvider);
    final settings = ref.watch(settingsProvider);

    // Call scroll to bottom whenever a new reply arrives
    ref.listen(chatProvider, (_, __) => WidgetsBinding.instance.addPostFrameCallback((_) => _scrollToBottom()));

    return Scaffold(
      appBar: PreferredSize(
        preferredSize: const Size.fromHeight(40),
        child: Container(
          color: AppTheme.cardBackground,
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                children: [
                  const Icon(Icons.info_outline, size: 16, color: AppTheme.textSecondary),
                  const SizedBox(width: 6),
                  Text(
                    'Contexte actif : ${settings.framework.toUpperCase()} (${settings.language.toUpperCase()})',
                    style: const TextStyle(fontSize: 12, color: AppTheme.textSecondary),
                  ),
                ],
              ),
              if (chatState.messages.isNotEmpty)
                IconButton(
                  icon: const Icon(Icons.delete_sweep, size: 20, color: AppTheme.error),
                  onPressed: () {
                    ref.read(chatProvider.notifier).clearChat();
                    setState(() {
                      _isFeynmanMode = false;
                    });
                  },
                )
            ],
          ),
        ),
      ),
      body: Column(
        children: [
          // Chat messages list
          Expanded(
            child: chatState.messages.isEmpty
                ? Center(
                    child: Padding(
                      padding: const EdgeInsets.all(24.0),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          const Icon(Icons.forum_outlined, size: 48, color: AppTheme.textSecondary),
                          const SizedBox(height: 16),
                          const Text(
                            'Posez une question technique ou lancez une session Feynman.',
                            textAlign: TextAlign.center,
                            style: TextStyle(color: AppTheme.textSecondary),
                          ),
                          const SizedBox(height: 16),
                          ElevatedButton.icon(
                            style: ElevatedButton.styleFrom(
                              backgroundColor: AppTheme.secondary,
                              foregroundColor: Colors.white,
                            ),
                            onPressed: () => _startFeynmanMode(settings.framework, settings.language),
                            icon: const Icon(Icons.psychology),
                            label: const Text('Mode Feynman : "Explique-moi"'),
                          ),
                        ],
                      ),
                    ),
                  )
                : ListView.builder(
                    controller: _scrollController,
                    padding: const EdgeInsets.all(16.0),
                    itemCount: chatState.messages.length,
                    itemBuilder: (context, index) {
                      final message = chatState.messages[index];
                      return Align(
                        alignment: message.isUser ? Alignment.centerRight : Alignment.centerLeft,
                        child: Container(
                          // Fixed: wrapped maxWidth inside BoxConstraints
                          constraints: BoxConstraints(
                            maxWidth: MediaQuery.of(context).size.width * 0.8,
                          ),
                          margin: const EdgeInsets.only(bottom: 12),
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            // Fixed: replaced deprecated withOpacity with withValues
                            color: message.isUser 
                                ? AppTheme.primary.withValues(alpha: 0.15) 
                                : AppTheme.cardBackground,
                            borderRadius: BorderRadius.only(
                              topLeft: const Radius.circular(12),
                              topRight: const Radius.circular(12),
                              bottomLeft: Radius.circular(message.isUser ? 12 : 0),
                              bottomRight: Radius.circular(message.isUser ? 0 : 12),
                            ),
                          ),
                          child: MarkdownBody(
                            data: message.content,
                            selectable: true,
                          ),
                        ),
                      );
                    },
                  ),
          ),

          // Loading Indicator
          if (chatState.isLoading)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 8.0),
              child: SizedBox(
                height: 20,
                width: 20,
                child: CircularProgressIndicator(strokeWidth: 2),
              ),
            ),

          // Feynman active chip helper
          if (_isFeynmanMode && chatState.messages.isNotEmpty)
            Container(
              // Fixed: replaced deprecated withOpacity with withValues
              color: AppTheme.secondary.withValues(alpha: 0.1),
              padding: const EdgeInsets.all(8),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Icon(Icons.psychology, size: 16, color: AppTheme.secondary),
                  const SizedBox(width: 8),
                  const Text(
                    'Mode Feynman actif : simplifiez et expliquez en retour.',
                    style: TextStyle(fontSize: 12, color: AppTheme.secondary, fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(width: 8),
                  GestureDetector(
                    onTap: () {
                      setState(() {
                        _isFeynmanMode = false;
                      });
                    },
                    child: const Icon(Icons.cancel, size: 16, color: AppTheme.error),
                  )
                ],
              ),
            ),

          // Message input bar
          Container(
            padding: const EdgeInsets.all(12.0),
            color: AppTheme.cardBackground,
            child: Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _messageController,
                    onSubmitted: (_) => _handleSend(),
                    decoration: InputDecoration(
                      hintText: _isFeynmanMode ? 'Répondez avec vos propres mots...' : 'Posez votre question...',
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(24.0),
                        borderSide: BorderSide.none,
                      ),
                      filled: true,
                      fillColor: AppTheme.background,
                      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                CircleAvatar(
                  backgroundColor: _isFeynmanMode ? AppTheme.secondary : AppTheme.primary,
                  child: IconButton(
                    icon: const Icon(Icons.send, color: Colors.white),
                    onPressed: _handleSend,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}