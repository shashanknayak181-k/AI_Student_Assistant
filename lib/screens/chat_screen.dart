import 'package:material_ui/material_ui.dart';

import '../models/chat_message.dart';
import '../services/ai_service.dart';
import '../widgets/message_bubble.dart';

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

  final List<Map<String, dynamic>> _suggestions = [
    {
      'category': 'ARTIFICIAL INTELLIGENCE',
      'title': 'Explore AI & ML',
      'description': 'Understand AI, ML and deep learning.',
      'question': 'Explain Artificial Intelligence, Machine Learning '
          'and Deep Learning with simple examples.',
      'icon': Icons.psychology_rounded,
    },
    {
      'category': 'PROGRAMMING',
      'title': 'Code Assistant',
      'description': 'Learn programming with practical examples.',
      'question': 'Teach me Python programming from basics with examples.',
      'icon': Icons.terminal_rounded,
    },
    {
      'category': 'MATHEMATICS',
      'title': 'Solve a Problem',
      'description': 'Understand difficult mathematical concepts.',
      'question': 'Explain the fundamentals of linear algebra '
          'with simple examples.',
      'icon': Icons.functions_rounded,
    },
    {
      'category': 'STUDY PLANNER',
      'title': 'Plan My Studies',
      'description': 'Create a productive study schedule.',
      'question': 'Create an effective weekly study plan for '
          'an engineering student.',
      'icon': Icons.auto_awesome_rounded,
    },
  ];

  @override
  void dispose() {
    _controller.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  // Send a suggested question.
  void _sendSuggestedQuestion(String question) {
    if (_isLoading) return;

    _controller.text = question;
    _sendMessage();
  }

  // Clear conversation after confirmation.
  Future<void> _clearConversation() async {
    if (_messages.isEmpty || _isLoading) return;

    final shouldClear = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          icon: const Icon(Icons.delete_outline_rounded),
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

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Conversation cleared successfully.'),
        ),
      );
    }
  }

  // Send message to AI.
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

      if (mounted) {
        setState(() {
          _messages.add(
            ChatMessage(
              text: reply,
              isUser: false,
            ),
          );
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

  // Display errors.
  Future<void> _showError(String message) async {
    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
      ),
    );
  }

  // Scroll to latest message.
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
          IconButton(
            tooltip: 'Clear Conversation',
            onPressed: _messages.isEmpty || _isLoading
                ? null
                : _clearConversation,
            icon: const Icon(Icons.delete_outline_rounded),
          ),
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
          IconButton(
            tooltip: 'Sign out',
            onPressed: widget.onSignOut,
            icon: const Icon(Icons.logout),
          ),
        ],
      ),

      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 1000),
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

  // Message list.
  Widget _buildMessages() {
    if (_messages.isEmpty) {
      return _emptyState();
    }

    return ListView.builder(
      controller: _scrollController,
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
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

  // Premium welcome dashboard with suggested questions.
  Widget _emptyState() {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;

    return LayoutBuilder(
      builder: (context, constraints) {
        final columns = constraints.maxWidth > 650 ? 2 : 1;

        return SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 32, 20, 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Container(
                height: 76,
                width: 76,
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [
                      colors.primary,
                      colors.tertiary,
                    ],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  borderRadius: BorderRadius.circular(24),
                  boxShadow: [
                    BoxShadow(
                      color: colors.primary.withValues(alpha: 0.25),
                      blurRadius: 24,
                      offset: const Offset(0, 8),
                    ),
                  ],
                ),
                child: Icon(
                  Icons.auto_awesome_rounded,
                  size: 38,
                  color: colors.onPrimary,
                ),
              ),

              const SizedBox(height: 24),

              Text(
                'YOUR PERSONAL LEARNING COMPANION',
                textAlign: TextAlign.center,
                style: theme.textTheme.labelMedium?.copyWith(
                  color: colors.primary,
                  fontWeight: FontWeight.bold,
                  letterSpacing: 2,
                ),
              ),

              const SizedBox(height: 12),

              Text(
                'What would you like\\nto learn today?',
                textAlign: TextAlign.center,
                style: theme.textTheme.headlineMedium?.copyWith(
                  fontWeight: FontWeight.bold,
                  height: 1.2,
                ),
              ),

              const SizedBox(height: 12),

              Text(
                'Explore concepts, solve problems and discover '
                'new ideas with your AI learning assistant.',
                textAlign: TextAlign.center,
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: colors.onSurfaceVariant,
                  height: 1.5,
                ),
              ),

              const SizedBox(height: 32),

              Row(
                children: [
                  Icon(
                    Icons.auto_awesome,
                    color: colors.primary,
                    size: 18,
                  ),
                  const SizedBox(width: 8),
                  Text(
                    'EXPLORE SUGGESTIONS',
                    style: theme.textTheme.labelLarge?.copyWith(
                      fontWeight: FontWeight.bold,
                      letterSpacing: 1.2,
                    ),
                  ),
                ],
              ),

              const SizedBox(height: 16),

              GridView.builder(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                itemCount: _suggestions.length,
                gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: columns,
                  crossAxisSpacing: 14,
                  mainAxisSpacing: 14,
                  mainAxisExtent: 145,
                ),
                itemBuilder: (context, index) {
                  final suggestion = _suggestions[index];

                  return _suggestionCard(
                    suggestion: suggestion,
                    colors: colors,
                    theme: theme,
                  );
                },
              ),

              const SizedBox(height: 20),

              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    Icons.bolt_rounded,
                    size: 16,
                    color: colors.tertiary,
                  ),
                  const SizedBox(width: 6),
                  Text(
                    'Powered by AI • Built for learning',
                    style: theme.textTheme.labelSmall?.copyWith(
                      color: colors.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ],
          ),
        );
      },
    );
  }

  // Individual suggestion card.
  Widget _suggestionCard({
    required Map<String, dynamic> suggestion,
    required ColorScheme colors,
    required ThemeData theme,
  }) {
    return Card(
      elevation: 0,
      margin: EdgeInsets.zero,
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(18),
        side: BorderSide(
          color: colors.outlineVariant.withValues(alpha: 0.65),
        ),
      ),
      child: InkWell(
        onTap: () => _sendSuggestedQuestion(
          suggestion['question'] as String,
        ),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              Container(
                height: 48,
                width: 48,
                decoration: BoxDecoration(
                  color: colors.primaryContainer,
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Icon(
                  suggestion['icon'] as IconData,
                  color: colors.onPrimaryContainer,
                  size: 25,
                ),
              ),

              const SizedBox(width: 14),

              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(
                      suggestion['category'] as String,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.labelSmall?.copyWith(
                        color: colors.primary,
                        fontWeight: FontWeight.bold,
                        letterSpacing: 0.7,
                      ),
                    ),

                    const SizedBox(height: 6),

                    Text(
                      suggestion['title'] as String,
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                    ),

                    const SizedBox(height: 4),

                    Text(
                      suggestion['description'] as String,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: colors.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),

              Icon(
                Icons.arrow_forward_ios_rounded,
                size: 15,
                color: colors.primary,
              ),
            ],
          ),
        ),
      ),
    );
  }

  // Message input.
  Widget _buildComposer(ColorScheme colors) {
    return SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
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
                decoration: InputDecoration(
                  hintText: 'Ask a study question...',
                  prefixIcon: const Icon(Icons.edit_outlined),
                  filled: true,
                  fillColor: colors.surfaceContainerHighest,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(18),
                    borderSide: BorderSide.none,
                  ),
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
                child: const Icon(Icons.send_rounded),
              ),
            ),
          ],
        ),
      ),
    );
  }
}