import 'package:material_ui/material_ui.dart';

import '../models/chat_message.dart';
import '../services/ai_service.dart';
import '../widgets/message_bubble.dart';

/// Displays the current conversation and message composer.
class ChatScreen extends StatefulWidget {
  const ChatScreen({
    super.key,
    required this.onSignOut,
    required this.isDarkMode,
    required this.onToggleTheme,
  });

  final VoidCallback onSignOut;
  final bool isDarkMode;
  final VoidCallback onToggleTheme;

  @override
  State<ChatScreen> createState() => _ChatScreenState();
}

class _ChatScreenState extends State<ChatScreen> {
  final _controller = TextEditingController();
  final _scrollController = ScrollController();
  final _aiService = AiService();

  final List<ChatMessage> _messages = [];

  bool _isLoading = false;

  @override
  void dispose() {
    _controller.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  // Clear conversation after confirmation.
  Future<void> _clearConversation() async {
    if (_messages.isEmpty || _isLoading) return;

    final shouldClear = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: const Text('Clear Conversation?'),
          content: const Text(
            'Are you sure you want to delete all messages '
            'in this conversation? This action cannot be undone.',
          ),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.pop(dialogContext, false);
              },
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () {
                Navigator.pop(dialogContext, true);
              },
              child: const Text('Clear'),
            ),
          ],
        );
      },
    );

    if (shouldClear == true && mounted) {
      setState(() {
        _messages.clear();
      });

      _scrollToBottom();

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Conversation cleared successfully.'),
        ),
      );
    }
  }

  // Send message to AI
  Future<void> _sendMessage() async {
    final text = _controller.text.trim();

    if (text.isEmpty || _isLoading) return;

    final recent = _messages.skip(
      _messages.length > 6
          ? _messages.length - 6
          : 0,
    );

    final chatContext = [
      for (final message in recent)
        {
          'role': message.isUser ? 'user' : 'assistant',
          'content': message.text,
        },
    ];

    _controller.clear();

    final userMessage = ChatMessage(
      text: text,
      isUser: true,
    );

    setState(() {
      _isLoading = true;
      _messages.add(userMessage);
    });

    _scrollToBottom();

    try {
      final reply = await _aiService.sendMessage(
        text,
        context: chatContext,
      );

      final assistantMessage = ChatMessage(
        text: reply,
        isUser: false,
      );

      if (mounted) {
        setState(() {
          _messages.add(assistantMessage);
        });
      }
    } on AiException catch (error) {
      await _showError(error.message);
    } catch (_) {
      await _showError(
        'Could not reach the AI. Check your connection.',
      );
    } finally {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }

      _scrollToBottom();
    }
  }

  // Display errors
  Future<void> _showError(String message) async {
    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
      ),
    );
  }

  // Scroll to latest message
  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scrollController.hasClients) {
        _scrollController.animateTo(
          _scrollController.position.maxScrollExtent,
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeOut,
        );
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(
        title: const Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.school_rounded),
            SizedBox(width: 8),
            Text('AI Student Assistant'),
          ],
        ),

        centerTitle: true,

        actions: [
          // Clear conversation button
          IconButton(
            tooltip: 'Clear Conversation',
            onPressed: _messages.isEmpty || _isLoading
                ? null
                : _clearConversation,
            icon: const Icon(Icons.delete_outline_rounded),
          ),

          // Light / Dark theme toggle
          IconButton(
            tooltip: widget.isDarkMode
                ? 'Switch to Light Mode'
                : 'Switch to Dark Mode',
            onPressed: widget.onToggleTheme,
            icon: Icon(
              widget.isDarkMode
                  ? Icons.light_mode_rounded
                  : Icons.dark_mode_rounded,
            ),
          ),

          // Logout button
          IconButton(
            tooltip: 'Sign out',
            onPressed: widget.onSignOut,
            icon: const Icon(Icons.logout),
          ),
        ],
      ),

      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 900),

          child: Column(
            children: [
              Expanded(
                child: _buildMessages(),
              ),

              _buildComposer(colors),
            ],
          ),
        ),
      ),
    );
  }

  // Message list
  Widget _buildMessages() {
    if (_messages.isEmpty) {
      return _emptyState();
    }

    return ListView.builder(
      controller: _scrollController,

      padding: const EdgeInsets.fromLTRB(
        16,
        16,
        16,
        8,
      ),

      itemCount: _messages.length + (_isLoading ? 1 : 0),

      itemBuilder: (context, index) {
        if (index == _messages.length) {
          return const Align(
            alignment: Alignment.centerLeft,

            child: Padding(
              padding: EdgeInsets.all(12),

              child: SizedBox(
                width: 24,
                height: 24,

                child: CircularProgressIndicator(
                  strokeWidth: 3,
                ),
              ),
            ),
          );
        }

        return MessageBubble(
          message: _messages[index],
        );
      },
    );
  }

  // Welcome screen
  Widget _emptyState() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),

        child: Column(
          mainAxisSize: MainAxisSize.min,

          children: [
            Icon(
              Icons.chat_bubble_outline_rounded,
              size: 64,
              color: Theme.of(context).colorScheme.primary,
            ),

            const SizedBox(height: 16),

            Text(
              'How can I help you learn today?',
              style: Theme.of(context).textTheme.titleLarge,
              textAlign: TextAlign.center,
            ),

            const SizedBox(height: 8),

            const Text(
              'Ask me to explain a concept, solve a problem, or make a study plan.',
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }

  // Message input
  Widget _buildComposer(ColorScheme colors) {
    return SafeArea(
      top: false,

      child: Padding(
        padding: const EdgeInsets.fromLTRB(
          16,
          8,
          16,
          16,
        ),

        child: Row(
          crossAxisAlignment: CrossAxisAlignment.end,

          children: [
            Expanded(
              child: TextField(
                controller: _controller,

                minLines: 1,
                maxLines: 5,

                textInputAction: TextInputAction.send,

                onSubmitted: (_) => _sendMessage(),

                decoration: const InputDecoration(
                  hintText: 'Ask a study question...',
                  prefixIcon: Icon(Icons.edit_outlined),
                ),
              ),
            ),

            const SizedBox(width: 8),

            SizedBox(
              height: 52,
              width: 52,

              child: FilledButton(
                onPressed: _isLoading ? null : _sendMessage,

                style: FilledButton.styleFrom(
                  padding: EdgeInsets.zero,

                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                  ),
                ),

                child: const Icon(
                  Icons.send_rounded,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
