import 'package:material_ui/material_ui.dart';

import '../models/chat_message.dart';
import '../services/ai_service.dart';
import '../services/favorites_service.dart';
import '../widgets/message_bubble.dart';
import 'favorites_screen.dart';

class _RequestDetails {
  const _RequestDetails({
    required this.question,
    required this.subject,
    required this.studyMode,
  });

  final String question;
  final String subject;
  final String studyMode;
}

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
  final _focusNode = FocusNode();

  final _aiService = AiService();
  final _favoritesService = FavoritesService();

  final List<ChatMessage> _messages = [];

  final Map<int, _RequestDetails> _requestDetails = {};
  final Set<int> _failedMessageIndexes = {};

  // Maps the current chat response index to its Firestore favourite ID.
  final Map<int, String> _favoriteIds = {};

  bool _isLoading = false;

  String _selectedSubject = 'General';
  String _selectedStudyMode = 'Learn Mode';

  final List<String> _subjects = [
    'General',
    'Artificial Intelligence',
    'Machine Learning',
    'Data Structures',
    'Computer Networks',
    'Python Programming',
    'Database Management Systems',
    'Operating Systems',
    'Mathematics',
    'Deep Learning',
    'Web Development',
  ];

  final Map<String, IconData> _studyModes = {
    'Learn Mode': Icons.menu_book_rounded,
    'Exam Mode': Icons.edit_note_rounded,
    'Quiz Mode': Icons.quiz_rounded,
    'Quick Revision': Icons.bolt_rounded,
  };

  final List<String> _suggestedQuestions = [
    'Explain Artificial Intelligence in simple words.',
    'What is Machine Learning?',
    'Explain Data Structures with examples.',
    'Help me prepare a study timetable.',
    'What are the important topics in Computer Networks?',
    'Explain Python programming basics.',
  ];

  @override
  void dispose() {
    _controller.dispose();
    _scrollController.dispose();
    _focusNode.dispose();
    super.dispose();
  }

  void _selectSuggestion(String question) {
    if (_isLoading) return;

    setState(() {
      _controller.text = question;
      _controller.selection = TextSelection.collapsed(
        offset: question.length,
      );
    });

    _focusNode.requestFocus();
  }

  Future<void> _sendMessage() async {
    final question = _controller.text.trim();

    if (question.isEmpty || _isLoading) return;

    _controller.clear();

    final history = _buildHistory();

    setState(() {
      _isLoading = true;
      _messages.add(
        ChatMessage(text: question, isUser: true),
      );
    });

    _scrollToBottom();

    await _requestAiResponse(
      question: question,
      subject: _selectedSubject,
      studyMode: _selectedStudyMode,
      history: history,
    );
  }

  List<Map<String, String>> _buildHistory({
    int? beforeMessageIndex,
  }) {
    final history = <Map<String, String>>[];
    final end = beforeMessageIndex ?? _messages.length;

    for (var i = 0; i < end && i < _messages.length; i++) {
      if (_requestDetails.containsKey(i)) continue;

      final message = _messages[i];

      history.add({
        'role': message.isUser ? 'user' : 'assistant',
        'content': message.text,
      });
    }

    return history;
  }

  String _buildPrompt({
    required String question,
    required String subject,
    required String studyMode,
  }) {
    return '''You are an intelligent, friendly and accurate AI Student Assistant.

STUDENT CONTEXT
Selected subject: $subject
Selected study mode: $studyMode

RESPONSE STYLE
- Learn Mode: Explain concepts clearly, step by step, using simple examples.
- Exam Mode: Give structured, exam-oriented answers with definitions, headings and important points.
- Quiz Mode: Teach interactively. Ask one question at a time when appropriate, explain the answer and encourage the student.
- Quick Revision: Give concise notes, key points, formulas and definitions.
- Use readable formatting and code blocks for programming examples.
- If a question is ambiguous, state your assumption or ask a brief clarification.

STUDENT'S CURRENT QUESTION
$question''';
  }

  Future<void> _requestAiResponse({
    required String question,
    required String subject,
    required String studyMode,
    List<Map<String, String>> history = const [],
  }) async {
    try {
      final prompt = _buildPrompt(
        question: question,
        subject: subject,
        studyMode: studyMode,
      );

      final reply = await _aiService.sendMessage(
        prompt,
        context: history,
      );

      if (!mounted) return;

      setState(() {
        final responseIndex = _messages.length;

        _messages.add(
          ChatMessage(text: reply, isUser: false),
        );

        _requestDetails[responseIndex] = _RequestDetails(
          question: question,
          subject: subject,
          studyMode: studyMode,
        );
      });
    } on AiException catch (error) {
      _addFailedMessage(
        question: question,
        subject: subject,
        studyMode: studyMode,
        errorMessage: error.message,
      );
    } catch (_) {
      _addFailedMessage(
        question: question,
        subject: subject,
        studyMode: studyMode,
        errorMessage: 'Something went wrong. Please try again.',
      );
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
        _scrollToBottom();
      }
    }
  }

  void _addFailedMessage({
    required String question,
    required String subject,
    required String studyMode,
    required String errorMessage,
  }) {
    if (!mounted) return;

    setState(() {
      final errorIndex = _messages.length;

      _messages.add(
        ChatMessage(text: errorMessage, isUser: false),
      );

      _requestDetails[errorIndex] = _RequestDetails(
        question: question,
        subject: subject,
        studyMode: studyMode,
      );

      _failedMessageIndexes.add(errorIndex);
    });

    _scrollToBottom();

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('AI request failed. Tap Retry to try again.'),
        duration: Duration(seconds: 3),
      ),
    );
  }

  Future<void> _retryFailedRequest(int responseIndex) async {
    if (_isLoading ||
        responseIndex < 0 ||
        responseIndex >= _messages.length) {
      return;
    }

    final details = _requestDetails[responseIndex];

    if (details == null) return;

    final userIndex = _findPreviousUserIndex(responseIndex);

    if (userIndex == -1) return;

    final history = _buildHistory(
      beforeMessageIndex: userIndex,
    );

    setState(() {
      _messages.removeRange(responseIndex, _messages.length);
      _removeRequestDetailsFrom(responseIndex);
      _isLoading = true;
    });

    _scrollToBottom();

    await _requestAiResponse(
      question: details.question,
      subject: details.subject,
      studyMode: details.studyMode,
      history: history,
    );
  }

  int _findPreviousUserIndex(int fromIndex) {
    for (var i = fromIndex - 1; i >= 0; i--) {
      if (_messages[i].isUser) return i;
    }

    return -1;
  }

  void _removeRequestDetailsFrom(int index) {
    _requestDetails.removeWhere((key, value) => key >= index);
    _failedMessageIndexes.removeWhere((key) => key >= index);
    _favoriteIds.removeWhere((key, value) => key >= index);
  }

  void _editMessage(int index) {
    if (_isLoading ||
        index < 0 ||
        index >= _messages.length ||
        !_messages[index].isUser) {
      return;
    }

    final originalQuestion = _messages[index].text;

    setState(() {
      _messages.removeRange(index, _messages.length);
      _removeRequestDetailsFrom(index);

      _controller.text = originalQuestion;
      _controller.selection = TextSelection.collapsed(
        offset: originalQuestion.length,
      );
    });

    _focusNode.requestFocus();
  }

  Future<void> _regenerateResponse(int responseIndex) async {
    if (_isLoading ||
        responseIndex < 0 ||
        responseIndex >= _messages.length ||
        _messages[responseIndex].isUser) {
      return;
    }

    final details = _requestDetails[responseIndex];

    if (details == null) return;

    final userIndex = _findPreviousUserIndex(responseIndex);

    if (userIndex == -1) return;

    final history = _buildHistory(
      beforeMessageIndex: userIndex,
    );

    setState(() {
      _messages.removeRange(userIndex + 1, _messages.length);
      _removeRequestDetailsFrom(userIndex + 1);
      _isLoading = true;
    });

    _scrollToBottom();

    await _requestAiResponse(
      question: details.question,
      subject: details.subject,
      studyMode: details.studyMode,
      history: history,
    );
  }

  // C11: Save or remove an AI response from Firebase.
  Future<void> _toggleFavorite(int index) async {
    if (index < 0 ||
        index >= _messages.length ||
        _messages[index].isUser ||
        _failedMessageIndexes.contains(index)) {
      return;
    }

    final message = _messages[index];
    final existingId = _favoriteIds[index];

    try {
      if (existingId != null) {
        await _favoritesService.deleteFavorite(existingId);

        if (!mounted) return;

        setState(() {
          _favoriteIds.remove(index);
        });

        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Removed from favourites.'),
          ),
        );

        return;
      }

      final details = _requestDetails[index];

      final favoriteId = await _favoritesService.saveFavorite(
        question: details?.question ?? 'Saved AI response',
        response: message.text,
        subject: details?.subject ?? 'General',
        studyMode: details?.studyMode ?? 'Learn Mode',
      );

      if (!mounted) return;

      setState(() {
        _favoriteIds[index] = favoriteId;
      });

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('⭐ Saved to My Favourites!'),
        ),
      );
    } catch (error) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Could not update favourite: $error'),
        ),
      );
    }
  }

  // C11: Open saved responses.
  Future<void> _openFavorites() async {
    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => const FavoritesScreen(),
      ),
    );
  }

  Future<void> _confirmClearConversation() async {
    if (_isLoading) return;

    if (_messages.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('There are no messages to clear.'),
        ),
      );

      return;
    }

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        icon: const Icon(Icons.delete_outline_rounded),
        title: const Text('Clear Conversation?'),
        content: const Text(
          'Delete all messages in this conversation? This cannot be undone.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Clear'),
          ),
        ],
      ),
    );

    if (confirmed == true && mounted) {
      setState(() {
        _messages.clear();
        _requestDetails.clear();
        _failedMessageIndexes.clear();
        _favoriteIds.clear();
        _controller.clear();
      });

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Conversation cleared.'),
        ),
      );
    }
  }

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!_scrollController.hasClients) return;

      _scrollController.animateTo(
        _scrollController.position.maxScrollExtent,
        duration: const Duration(milliseconds: 350),
        curve: Curves.easeOutCubic,
      );
    });
  }

  Widget _buildSubjectSelector() {
    final colors = Theme.of(context).colorScheme;

    return Padding(
      padding: const EdgeInsets.fromLTRB(18, 14, 18, 8),
      child: Container(
        padding: const EdgeInsets.symmetric(
          horizontal: 14,
          vertical: 5,
        ),
        decoration: BoxDecoration(
          color: colors.surfaceContainerHighest.withValues(alpha: 0.45),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: colors.outlineVariant.withValues(alpha: 0.5),
          ),
        ),
        child: Row(
          children: [
            Icon(
              Icons.menu_book_rounded,
              color: colors.primary,
            ),
            const SizedBox(width: 12),
            const Text(
              'Subject',
              style: TextStyle(fontWeight: FontWeight.w700),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: DropdownButtonFormField<String>(
                initialValue: _selectedSubject,
                isExpanded: true,
                decoration: const InputDecoration(
                  border: InputBorder.none,
                  contentPadding: EdgeInsets.symmetric(vertical: 8),
                ),
                items: _subjects.map((subject) {
                  return DropdownMenuItem<String>(
                    value: subject,
                    child: Text(
                      subject,
                      overflow: TextOverflow.ellipsis,
                    ),
                  );
                }).toList(),
                onChanged: _isLoading
                    ? null
                    : (value) {
                        if (value == null) return;

                        setState(() {
                          _selectedSubject = value;
                        });
                      },
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildStudyModeSelector() {
    final colors = Theme.of(context).colorScheme;

    return Padding(
      padding: const EdgeInsets.fromLTRB(18, 6, 18, 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                Icons.auto_awesome_rounded,
                size: 18,
                color: colors.primary,
              ),
              const SizedBox(width: 8),
              Text(
                'CHOOSE YOUR STUDY MODE',
                style: Theme.of(context).textTheme.labelLarge?.copyWith(
                      fontWeight: FontWeight.bold,
                      letterSpacing: 1,
                    ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: _studyModes.entries.map((entry) {
              final selected = _selectedStudyMode == entry.key;

              return ChoiceChip(
                avatar: Icon(entry.value, size: 18),
                label: Text(entry.key),
                selected: selected,
                onSelected: _isLoading
                    ? null
                    : (value) {
                        if (value) {
                          setState(() {
                            _selectedStudyMode = entry.key;
                          });
                        }
                      },
              );
            }).toList(),
          ),
          if (_selectedStudyMode == 'Quiz Mode') ...[
            const SizedBox(height: 12),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: colors.primaryContainer.withValues(alpha: 0.55),
                borderRadius: BorderRadius.circular(16),
              ),
              child: const Row(
                children: [
                  Icon(Icons.quiz_rounded),
                  SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      'Quiz Mode is active. Ask for a practice quiz to begin.',
                    ),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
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
            tooltip: 'My Favourites',
            onPressed: _openFavorites,
            icon: const Icon(Icons.star_rounded),
          ),
          IconButton(
            tooltip: 'Clear Conversation',
            onPressed: _isLoading ? null : _confirmClearConversation,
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
            icon: const Icon(Icons.logout_rounded),
          ),
          const SizedBox(width: 5),
        ],
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 1000),
          child: Column(
            children: [
              _buildSubjectSelector(),
              _buildStudyModeSelector(),
              Divider(
                height: 1,
                color: colors.outlineVariant.withValues(alpha: 0.5),
              ),
              Expanded(
                child: _buildMessages(),
              ),
              _buildComposer(),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildMessages() {
    if (_messages.isEmpty) return _emptyState();

    return ListView.builder(
      controller: _scrollController,
      padding: const EdgeInsets.fromLTRB(18, 18, 18, 12),
      itemCount: _messages.length + (_isLoading ? 1 : 0),
      itemBuilder: (context, index) {
        if (index == _messages.length) {
          return _buildLoadingIndicator();
        }

        final message = _messages[index];

        final hasRequest = _requestDetails.containsKey(index);
        final isFailed = _failedMessageIndexes.contains(index);

        return MessageBubble(
          key: ValueKey('message_$index'),
          message: message,
          isError: isFailed,
          isFavorite: _favoriteIds.containsKey(index),
          onFavorite: !message.isUser && !isFailed
              ? () => _toggleFavorite(index)
              : null,
          onEdit: message.isUser
              ? () => _editMessage(index)
              : null,
          onRetry: hasRequest && !message.isUser
              ? () => isFailed
                  ? _retryFailedRequest(index)
                  : _regenerateResponse(index)
              : null,
        );
      },
    );
  }

  Widget _buildLoadingIndicator() {
    final colors = Theme.of(context).colorScheme;

    return Align(
      alignment: Alignment.centerLeft,
      child: Container(
        margin: const EdgeInsets.symmetric(vertical: 10),
        padding: const EdgeInsets.symmetric(
          horizontal: 18,
          vertical: 13,
        ),
        decoration: BoxDecoration(
          color: colors.surfaceContainerHighest,
          borderRadius: BorderRadius.circular(18),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            SizedBox(
              height: 18,
              width: 18,
              child: CircularProgressIndicator(
                strokeWidth: 2.5,
                color: colors.primary,
              ),
            ),
            const SizedBox(width: 12),
            const Text('AI is thinking...'),
          ],
        ),
      ),
    );
  }

  Widget _emptyState() {
    final colors = Theme.of(context).colorScheme;

    return SingleChildScrollView(
      child: Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                height: 88,
                width: 88,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: colors.primaryContainer,
                ),
                child: Icon(
                  Icons.school_rounded,
                  size: 45,
                  color: colors.primary,
                ),
              ),
              const SizedBox(height: 20),
              Text(
                'How can I help you learn today?',
                style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 10),
              Text(
                'Your personal AI study companion. Ask questions, explore concepts and prepare for exams.',
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                      color: colors.onSurfaceVariant,
                    ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 30),
              Text(
                'SUGGESTED QUESTIONS',
                style: Theme.of(context).textTheme.labelLarge?.copyWith(
                      fontWeight: FontWeight.bold,
                      letterSpacing: 1.2,
                    ),
              ),
              const SizedBox(height: 16),
              Wrap(
                spacing: 10,
                runSpacing: 10,
                alignment: WrapAlignment.center,
                children: _suggestedQuestions.map((question) {
                  return ActionChip(
                    avatar: const Icon(
                      Icons.lightbulb_outline_rounded,
                      size: 18,
                    ),
                    label: Text(question),
                    onPressed: () => _selectSuggestion(question),
                  );
                }).toList(),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildComposer() {
    final colors = Theme.of(context).colorScheme;

    return SafeArea(
      top: false,
      child: Container(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
        decoration: BoxDecoration(
          color: colors.surface,
          border: Border(
            top: BorderSide(
              color: colors.outlineVariant.withValues(alpha: 0.5),
            ),
          ),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Expanded(
              child: TextField(
                controller: _controller,
                focusNode: _focusNode,
                minLines: 1,
                maxLines: 5,
                textInputAction: TextInputAction.send,
                onSubmitted: (_) => _sendMessage(),
                decoration: InputDecoration(
                  hintText: 'Ask your study question...',
                  prefixIcon: const Icon(Icons.edit_outlined),
                  filled: true,
                  fillColor: colors.surfaceContainerHighest.withValues(
                    alpha: 0.55,
                  ),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(18),
                    borderSide: BorderSide.none,
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(18),
                    borderSide: BorderSide(
                      color: colors.outlineVariant.withValues(alpha: 0.5),
                    ),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(18),
                    borderSide: BorderSide(
                      color: colors.primary,
                      width: 1.5,
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(width: 10),
            SizedBox(
              height: 54,
              width: 54,
              child: FilledButton(
                onPressed: _isLoading ? null : _sendMessage,
                style: FilledButton.styleFrom(
                  padding: EdgeInsets.zero,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(17),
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