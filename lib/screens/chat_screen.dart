import 'package:material_ui/material_ui.dart';

import '../models/chat_message.dart';
import '../models/conversation.dart';
import '../services/ai_service.dart';
import '../services/favorites_service.dart';
import '../services/conversation_service.dart';
import '../widgets/message_bubble.dart';
import '../widgets/loading_indicator.dart' as royal_doll;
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

  // C12: Conversation search controllers.
  final _searchController = TextEditingController();
  final _searchFocusNode = FocusNode();

  final Map<int, GlobalKey> _messageKeys = {};
  List<int> _searchMatches = [];
  int _currentSearchMatch = -1;
  bool _isSearchVisible = false;

  // C13: Chat message text size.
  double _chatFontScale = 1.0;
  static const double _minChatFontScale = 0.8;
  static const double _maxChatFontScale = 1.4;
  static const double _chatFontScaleStep = 0.1;

  final _aiService = AiService();
  final _favoritesService = FavoritesService();
  final _conversationService = ConversationService();

  String? _currentConversationId;
  bool _isHistoryLoading = false;

  final List<ChatMessage> _messages = [];

  final Map<int, _RequestDetails> _requestDetails = {};
  final Set<int> _failedMessageIndexes = {};
  final Map<int, String> _favoriteIds = {};

  bool _isLoading = false;
  bool _isWaitingForFirstToken = false;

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
    _searchController.dispose();
    _searchFocusNode.dispose();
    super.dispose();
  }

  // C12: Open or close conversation search.
  void _toggleSearch() {
    setState(() {
      _isSearchVisible = !_isSearchVisible;

      if (!_isSearchVisible) {
        _searchController.clear();
        _searchMatches.clear();
        _currentSearchMatch = -1;
      }
    });

    if (_isSearchVisible) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) {
          _searchFocusNode.requestFocus();
        }
      });
    }
  }

  // C12: Find matching messages.
  void _searchConversation(String query) {
    final term = query.trim().toLowerCase();

    setState(() {
      _searchMatches = term.isEmpty
          ? <int>[]
          : List<int>.generate(
              _messages.length,
              (index) => index,
            ).where((index) {
              return _messages[index].text.toLowerCase().contains(term);
            }).toList();

      _currentSearchMatch = _searchMatches.isEmpty ? -1 : 0;
    });

    if (_currentSearchMatch >= 0) {
      _scrollToSearchMatch();
    }
  }

  // C12: Navigate between search results.
  void _moveSearchMatch(int direction) {
    if (_searchMatches.isEmpty) return;

    setState(() {
      _currentSearchMatch =
          (_currentSearchMatch + direction + _searchMatches.length) %
              _searchMatches.length;
    });

    _scrollToSearchMatch();
  }

  // C12: Scroll to the selected matching message.
  void _scrollToSearchMatch() {
    if (_currentSearchMatch < 0 ||
        _currentSearchMatch >= _searchMatches.length) {
      return;
    }

    final messageIndex = _searchMatches[_currentSearchMatch];
    final key = _messageKeys[messageIndex];

    WidgetsBinding.instance.addPostFrameCallback((_) {
      final targetContext = key?.currentContext;

      if (!mounted || targetContext == null) return;

      Scrollable.ensureVisible(
        targetContext,
        duration: const Duration(milliseconds: 350),
        curve: Curves.easeInOutCubic,
        alignment: 0.25,
      );
    });
  }

  // C12: Search interface.
  Widget _buildConversationSearch() {
    final colors = Theme.of(context).colorScheme;

    final hasQuery = _searchController.text.trim().isNotEmpty;
    final matchCount = _searchMatches.length;

    final currentCount =
        _currentSearchMatch < 0 ? 0 : _currentSearchMatch + 1;

    return Padding(
      padding: const EdgeInsets.fromLTRB(18, 10, 18, 10),
      child: Container(
        padding: const EdgeInsets.symmetric(
          horizontal: 12,
          vertical: 5,
        ),
        decoration: BoxDecoration(
          color: colors.surfaceContainerHighest.withValues(
            alpha: 0.55,
          ),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: colors.outlineVariant.withValues(alpha: 0.65),
          ),
        ),
        child: Row(
          children: [
            Icon(
              Icons.search_rounded,
              color: colors.primary,
            ),
            const SizedBox(width: 8),
            Expanded(
              child: TextField(
                controller: _searchController,
                focusNode: _searchFocusNode,
                onChanged: _searchConversation,
                textInputAction: TextInputAction.search,
                decoration: const InputDecoration(
                  hintText: 'Search this conversation...',
                  border: InputBorder.none,
                  isDense: true,
                ),
              ),
            ),
            if (hasQuery) ...[
              Text(
                '$currentCount/$matchCount',
                style: Theme.of(context).textTheme.labelMedium?.copyWith(
                      color: colors.onSurfaceVariant,
                      fontWeight: FontWeight.w700,
                    ),
              ),
              const SizedBox(width: 4),
              IconButton(
                tooltip: 'Previous match',
                visualDensity: VisualDensity.compact,
                onPressed: matchCount == 0
                    ? null
                    : () => _moveSearchMatch(-1),
                icon: const Icon(Icons.keyboard_arrow_up_rounded),
              ),
              IconButton(
                tooltip: 'Next match',
                visualDensity: VisualDensity.compact,
                onPressed: matchCount == 0
                    ? null
                    : () => _moveSearchMatch(1),
                icon: const Icon(Icons.keyboard_arrow_down_rounded),
              ),
              IconButton(
                tooltip: 'Clear search',
                visualDensity: VisualDensity.compact,
                onPressed: () {
                  _searchController.clear();
                  _searchConversation('');
                  _searchFocusNode.requestFocus();
                },
                icon: const Icon(Icons.close_rounded),
              ),
            ] else if (_messages.isNotEmpty)
              Text(
                'Search messages',
                style: Theme.of(context).textTheme.labelSmall?.copyWith(
                      color: colors.onSurfaceVariant,
                    ),
              ),
          ],
        ),
      ),
    );
  }

  // C13: Change the text scale used by chat messages.
  void _changeChatFontSize(String action) {
    setState(() {
      switch (action) {
        case 'increase':
          _chatFontScale = (_chatFontScale + _chatFontScaleStep)
              .clamp(_minChatFontScale, _maxChatFontScale)
              .toDouble();
          break;

        case 'decrease':
          _chatFontScale = (_chatFontScale - _chatFontScaleStep)
              .clamp(_minChatFontScale, _maxChatFontScale)
              .toDouble();
          break;

        case 'reset':
          _chatFontScale = 1.0;
          break;
      }
    });
  }

  String get _chatFontSizeLabel =>
      '${(_chatFontScale * 100).round()}%';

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

  // C15: Start a fresh, unsaved conversation. It is created in Firestore
  // when the first message is sent, so empty chats do not create documents.
  void _startNewChat() {
    if (_isLoading) return;
    setState(() {
      _currentConversationId = null;
      _messages.clear();
      _requestDetails.clear();
      _failedMessageIndexes.clear();
      _favoriteIds.clear();
      _messageKeys.clear();
      _searchMatches.clear();
      _currentSearchMatch = -1;
      _searchController.clear();
      _controller.clear();
      _isSearchVisible = false;
      _selectedSubject = 'General';
      _selectedStudyMode = 'Learn Mode';
    });
  }

  Future<String> _ensureConversation(String firstQuestion) async {
    if (_currentConversationId != null) return _currentConversationId!;
    final id = await _conversationService.createConversation(
      title: firstQuestion.length > 45
          ? '${firstQuestion.substring(0, 45)}...'
          : firstQuestion,
      subject: _selectedSubject,
      studyMode: _selectedStudyMode,
    );
    if (mounted) setState(() => _currentConversationId = id);
    return id;
  }

  Future<void> _persistMessage({
    required ChatMessage message,
    required String conversationId,
    required String subject,
    required String studyMode,
    String question = '',
    bool isError = false,
  }) async {
    try {
      await _conversationService.saveMessage(
        conversationId: conversationId,
        message: message,
        subject: subject,
        studyMode: studyMode,
        question: question,
        isError: isError,
      );
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Could not save conversation: $error')),
        );
      }
    }
  }

  Future<void> _openConversation(Conversation conversation) async {
    if (_isLoading || _isHistoryLoading) return;
    setState(() => _isHistoryLoading = true);
    try {
      final loaded = await _conversationService.loadMessages(conversation.id);
      if (!mounted) return;
      setState(() {
        _currentConversationId = conversation.id;
        _messages
          ..clear()
          ..addAll(loaded);
        _requestDetails.clear();
        _failedMessageIndexes.clear();
        _favoriteIds.clear();
        _messageKeys.clear();
        _searchMatches.clear();
        _currentSearchMatch = -1;
        _searchController.clear();
        _controller.clear();
        _selectedSubject = _subjects.contains(conversation.subject)
            ? conversation.subject : 'General';
        _selectedStudyMode = _studyModes.containsKey(conversation.studyMode)
            ? conversation.studyMode : 'Learn Mode';
        for (var i = 0; i < loaded.length; i++) {
          final message = loaded[i];
          if (!message.isUser && message.question.isNotEmpty) {
            _requestDetails[i] = _RequestDetails(
              question: message.question,
              subject: message.subject,
              studyMode: message.studyMode,
            );
          }
          if (message.isError) _failedMessageIndexes.add(i);
        }
      });
      if (MediaQuery.of(context).size.width < 900) {
        Navigator.of(context).maybePop();
      }
      _scrollToBottom();
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Could not open conversation: $error')),
        );
      }
    } finally {
      if (mounted) setState(() => _isHistoryLoading = false);
    }
  }

  Future<void> _deleteConversation(Conversation conversation) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Delete conversation?'),
        content: Text('Delete "${conversation.title}" and all its messages?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    try {
      await _conversationService.deleteConversation(conversation.id);
      if (_currentConversationId == conversation.id) _startNewChat();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Conversation deleted.')),
        );
      }
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Could not delete conversation: $error')),
        );
      }
    }
  }

  // Premium application sidebar: navigation, study setup and recent history.
  Widget _buildHistoryPanel() {
    final colors = Theme.of(context).colorScheme;

    return Container(
      width: 300,
      decoration: BoxDecoration(
        color: colors.surfaceContainerLow,
        border: Border(
          right: BorderSide(
            color: colors.outlineVariant.withValues(alpha: 0.55),
          ),
        ),
      ),
      child: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 20, 16, 18),
              child: Row(
                children: [
                  Container(
                    width: 38,
                    height: 38,
                    decoration: BoxDecoration(
                      color: colors.primaryContainer,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Icon(
                      Icons.school_rounded,
                      color: colors.onPrimaryContainer,
                      size: 21,
                    ),
                  ),
                  const SizedBox(width: 11),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'AI Student Assistant',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: Theme.of(context).textTheme.titleSmall?.copyWith(
                                fontWeight: FontWeight.w800,
                                letterSpacing: -0.2,
                              ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          'YOUR STUDY WORKSPACE',
                          style: Theme.of(context).textTheme.labelSmall?.copyWith(
                                color: colors.onSurfaceVariant,
                                letterSpacing: 1.05,
                                fontWeight: FontWeight.w600,
                              ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 14),
              child: FilledButton.icon(
                onPressed: _isLoading ? null : _startNewChat,
                icon: const Icon(Icons.add_rounded, size: 19),
                label: const Text('New chat'),
                style: FilledButton.styleFrom(
                  minimumSize: const Size.fromHeight(44),
                  alignment: Alignment.centerLeft,
                  padding: const EdgeInsets.symmetric(horizontal: 15),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 10),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 10),
              child: Material(
                color: Colors.transparent,
                borderRadius: BorderRadius.circular(10),
                child: ListTile(
                  dense: true,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                  leading: Icon(Icons.star_outline_rounded, color: colors.onSurfaceVariant),
                  title: const Text('My Favourites'),
                  trailing: Icon(Icons.chevron_right_rounded, color: colors.onSurfaceVariant),
                  onTap: _openFavorites,
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 13, 16, 7),
              child: Text(
                'STUDY SETUP',
                style: Theme.of(context).textTheme.labelSmall?.copyWith(
                      color: colors.onSurfaceVariant,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 1.15,
                    ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Subject',
                    style: Theme.of(context).textTheme.labelMedium?.copyWith(
                          color: colors.onSurfaceVariant,
                          fontWeight: FontWeight.w600,
                        ),
                  ),
                  const SizedBox(height: 5),
                  DropdownButtonFormField<String>(
                    initialValue: _selectedSubject,
                    isExpanded: true,
                    decoration: InputDecoration(
                      prefixIcon: const Icon(Icons.menu_book_outlined, size: 19),
                      isDense: true,
                      filled: true,
                      fillColor: colors.surfaceContainerHighest.withValues(alpha: 0.48),
                      contentPadding: const EdgeInsets.symmetric(horizontal: 10, vertical: 11),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(10),
                        borderSide: BorderSide(color: colors.outlineVariant.withValues(alpha: 0.5)),
                      ),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(10),
                        borderSide: BorderSide(color: colors.outlineVariant.withValues(alpha: 0.5)),
                      ),
                    ),
                    items: _subjects.map((subject) {
                      return DropdownMenuItem<String>(
                        value: subject,
                        child: Text(subject, overflow: TextOverflow.ellipsis),
                      );
                    }).toList(),
                    onChanged: _isLoading
                        ? null
                        : (value) {
                            if (value != null) {
                              setState(() => _selectedSubject = value);
                            }
                          },
                  ),
                  const SizedBox(height: 13),
                  Text(
                    'Study mode',
                    style: Theme.of(context).textTheme.labelMedium?.copyWith(
                          color: colors.onSurfaceVariant,
                          fontWeight: FontWeight.w600,
                        ),
                  ),
                  const SizedBox(height: 5),
                  ..._studyModes.entries.map((entry) {
                    final selected = _selectedStudyMode == entry.key;
                    return Padding(
                      padding: const EdgeInsets.only(bottom: 3),
                      child: Material(
                        color: selected
                            ? colors.secondaryContainer.withValues(alpha: 0.72)
                            : Colors.transparent,
                        borderRadius: BorderRadius.circular(9),
                        child: ListTile(
                          dense: true,
                          visualDensity: const VisualDensity(vertical: -2),
                          contentPadding: const EdgeInsets.symmetric(horizontal: 10),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(9),
                          ),
                          leading: Icon(
                            entry.value,
                            size: 19,
                            color: selected ? colors.onSecondaryContainer : colors.onSurfaceVariant,
                          ),
                          title: Text(
                            entry.key,
                            style: Theme.of(context).textTheme.bodySmall?.copyWith(
                                  fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                                  color: selected ? colors.onSecondaryContainer : colors.onSurface,
                                ),
                          ),
                          trailing: selected
                              ? Icon(Icons.check_rounded, size: 17, color: colors.onSecondaryContainer)
                              : null,
                          onTap: _isLoading
                              ? null
                              : () => setState(() => _selectedStudyMode = entry.key),
                        ),
                      ),
                    );
                  }),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 10, 16, 7),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      'RECENT CONVERSATIONS',
                      style: Theme.of(context).textTheme.labelSmall?.copyWith(
                            color: colors.onSurfaceVariant,
                            fontWeight: FontWeight.w800,
                            letterSpacing: 1.0,
                          ),
                    ),
                  ),
                  Icon(Icons.history_rounded, size: 16, color: colors.onSurfaceVariant),
                ],
              ),
            ),
            Expanded(
              child: StreamBuilder<List<Conversation>>(
                stream: _conversationService.watchConversations(),
                builder: (context, snapshot) {
                  if (snapshot.hasError) {
                    return Center(
                      child: Padding(
                        padding: const EdgeInsets.all(14),
                        child: Text(
                          'Could not load history.\n${snapshot.error}',
                          textAlign: TextAlign.center,
                        ),
                      ),
                    );
                  }
                  if (snapshot.connectionState == ConnectionState.waiting) {
                    return const Center(child: CircularProgressIndicator());
                  }

                  final conversations = snapshot.data ?? [];
                  if (conversations.isEmpty) {
                    return Center(
                      child: Padding(
                        padding: const EdgeInsets.all(18),
                        child: Text(
                          'Your conversations will appear here.',
                          textAlign: TextAlign.center,
                          style: TextStyle(color: colors.onSurfaceVariant),
                        ),
                      ),
                    );
                  }

                  return ListView.builder(
                    padding: const EdgeInsets.fromLTRB(10, 0, 10, 8),
                    itemCount: conversations.length,
                    itemBuilder: (context, index) {
                      final conversation = conversations[index];
                      final selected = conversation.id == _currentConversationId;

                      return Padding(
                        padding: const EdgeInsets.only(bottom: 3),
                        child: Material(
                          color: selected
                              ? colors.primaryContainer.withValues(alpha: 0.55)
                              : Colors.transparent,
                          borderRadius: BorderRadius.circular(10),
                          child: ListTile(
                            dense: true,
                            visualDensity: const VisualDensity(vertical: -1),
                            selected: selected,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(10),
                            ),
                            leading: Icon(
                              Icons.chat_bubble_outline_rounded,
                              size: 19,
                              color: selected ? colors.primary : colors.onSurfaceVariant,
                            ),
                            title: Text(
                              conversation.title,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
                            ),
                            subtitle: Text(
                              conversation.subject,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(fontSize: 11),
                            ),
                            onTap: () => _openConversation(conversation),
                            trailing: IconButton(
                              tooltip: 'Delete conversation',
                              visualDensity: VisualDensity.compact,
                              icon: const Icon(Icons.delete_outline_rounded, size: 18),
                              onPressed: _isLoading
                                  ? null
                                  : () => _deleteConversation(conversation),
                            ),
                          ),
                        ),
                      );
                    },
                  );
                },
              ),
            ),
            Divider(height: 1, color: colors.outlineVariant.withValues(alpha: 0.55)),
            Padding(
              padding: const EdgeInsets.fromLTRB(14, 9, 12, 10),
              child: Row(
                children: [
                  CircleAvatar(
                    radius: 17,
                    backgroundColor: colors.secondaryContainer,
                    child: Icon(Icons.person_outline_rounded, size: 19, color: colors.onSecondaryContainer),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Student account',
                          style: Theme.of(context).textTheme.labelMedium?.copyWith(fontWeight: FontWeight.w700),
                        ),
                        Text(
                          'Signed in',
                          style: Theme.of(context).textTheme.labelSmall?.copyWith(color: colors.onSurfaceVariant),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    tooltip: 'Sign out',
                    onPressed: widget.onSignOut,
                    icon: const Icon(Icons.logout_rounded, size: 19),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _sendMessage() async {
    final question = _controller.text.trim();

    if (question.isEmpty || _isLoading) return;

    _controller.clear();

    final history = _buildHistory();
    final subject = _selectedSubject;
    final studyMode = _selectedStudyMode;

    setState(() {
      _isLoading = true;
      // Show the Royal Doll immediately, including while the first
      // message is being saved to Firestore before the API call starts.
      _isWaitingForFirstToken = true;
      _messages.add(ChatMessage(text: question, isUser: true));
    });
    _scrollToBottom();

    try {
      final conversationId = await _ensureConversation(question);
      await _persistMessage(
        conversationId: conversationId,
        message: _messages.last,
        subject: subject,
        studyMode: studyMode,
      );
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Could not start conversation: $error')),
        );
      }
    }

    await _requestAiResponse(
      question: question,
      subject: subject,
      studyMode: studyMode,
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
    var streamedText = '';
    var responseIndex = -1;

    if (mounted) {
      setState(() => _isWaitingForFirstToken = true);
    }

    try {
      final prompt = _buildPrompt(
        question: question,
        subject: subject,
        studyMode: studyMode,
      );

      await for (final piece in _aiService.streamMessage(
        prompt,
        context: history,
      )) {
        if (!mounted) return;
        if (piece.isEmpty) continue;

        streamedText += piece;

        setState(() {
          _isWaitingForFirstToken = false;
          if (responseIndex == -1) {
            responseIndex = _messages.length;
            _messages.add(ChatMessage(
              text: streamedText,
              isUser: false,
              question: question,
              subject: subject,
              studyMode: studyMode,
            ));
            _requestDetails[responseIndex] = _RequestDetails(
              question: question,
              subject: subject,
              studyMode: studyMode,
            );
          } else {
            _messages[responseIndex] = ChatMessage(
              text: streamedText,
              isUser: false,
              question: question,
              subject: subject,
              studyMode: studyMode,
            );
          }
        });

        _scrollToBottom();
      }

      if (!mounted) return;

      if (streamedText.trim().isEmpty) {
        throw const AiException('The AI returned an empty message.');
      }

      final conversationId = _currentConversationId;
      if (conversationId != null) {
        await _persistMessage(
          conversationId: conversationId,
          message: _messages[responseIndex],
          subject: subject,
          studyMode: studyMode,
          question: question,
        );
      }

      if (_isSearchVisible && _searchController.text.trim().isNotEmpty) {
        _searchConversation(_searchController.text);
      }
    } on AiException catch (error) {
      if (responseIndex >= 0 && mounted) {
        setState(() {
          _messages.removeAt(responseIndex);
          _requestDetails.remove(responseIndex);
        });
      }
      _addFailedMessage(
        question: question,
        subject: subject,
        studyMode: studyMode,
        errorMessage: error.message,
      );
    } catch (_) {
      if (responseIndex >= 0 && mounted) {
        setState(() {
          _messages.removeAt(responseIndex);
          _requestDetails.remove(responseIndex);
        });
      }
      _addFailedMessage(
        question: question,
        subject: subject,
        studyMode: studyMode,
        errorMessage: 'Something went wrong. Please try again.',
      );
    } finally {
      if (mounted) {
        setState(() {
          _isLoading = false;
          _isWaitingForFirstToken = false;
        });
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
        ChatMessage(text: errorMessage, isUser: false, question: question,
          subject: subject, studyMode: studyMode, isError: true),
      );

      _requestDetails[errorIndex] = _RequestDetails(
        question: question,
        subject: subject,
        studyMode: studyMode,
      );

      _failedMessageIndexes.add(errorIndex);
    });

    final conversationId = _currentConversationId;
    if (conversationId != null) {
      _persistMessage(
        conversationId: conversationId,
        message: _messages.last,
        subject: subject,
        studyMode: studyMode,
        question: question,
        isError: true,
      );
    }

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
    _messageKeys.removeWhere((key, value) => key >= index);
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

      if (_isSearchVisible) {
        _searchMatches.clear();
        _currentSearchMatch = -1;
      }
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

      if (_isSearchVisible) {
        _searchMatches.clear();
        _currentSearchMatch = -1;
      }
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
      final conversationId = _currentConversationId;
      if (conversationId != null) {
        try {
          await _conversationService.deleteConversation(conversationId);
        } catch (error) {
          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(content: Text('Could not clear saved conversation: $error')),
            );
          }
          return;
        }
      }
      setState(() {
        _currentConversationId = null;
        _messages.clear();
        _requestDetails.clear();
        _failedMessageIndexes.clear();
        _favoriteIds.clear();
        _messageKeys.clear();
        _searchMatches.clear();
        _currentSearchMatch = -1;
        _searchController.clear();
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

  // C14: Reusable font-size menu for responsive toolbars.
  Widget _buildFontSizeMenu() {
    return PopupMenuButton<String>(
      tooltip: 'Chat text size',
      icon: const Icon(Icons.text_fields_rounded),
      onSelected: _changeChatFontSize,
      itemBuilder: (context) => [
        PopupMenuItem<String>(
          value: 'decrease',
          enabled: _chatFontScale > _minChatFontScale,
          child: const Row(
            children: [
              Icon(Icons.remove_rounded),
              SizedBox(width: 12),
              Text('Decrease text size'),
            ],
          ),
        ),
        PopupMenuItem<String>(
          value: 'increase',
          enabled: _chatFontScale < _maxChatFontScale,
          child: const Row(
            children: [
              Icon(Icons.add_rounded),
              SizedBox(width: 12),
              Text('Increase text size'),
            ],
          ),
        ),
        PopupMenuItem<String>(
          value: 'reset',
          enabled: _chatFontScale != 1.0,
          child: Row(
            children: [
              const Icon(Icons.restart_alt_rounded),
              const SizedBox(width: 12),
              Text('Reset to default ($_chatFontSizeLabel)'),
            ],
          ),
        ),
      ],
    );
  }

  // C14: Less frequently used actions move into this menu on small screens.
  Widget _buildMoreActionsMenu() {
    return PopupMenuButton<String>(
      tooltip: 'More options',
      icon: const Icon(Icons.more_vert_rounded),
      onSelected: (action) {
        switch (action) {
          case 'favorites':
            _openFavorites();
            break;
          case 'clear':
            _confirmClearConversation();
            break;
          case 'theme':
            widget.onToggleTheme();
            break;
          case 'signout':
            widget.onSignOut();
            break;
        }
      },
      itemBuilder: (context) => [
        const PopupMenuItem<String>(
          value: 'favorites',
          child: Row(
            children: [
              Icon(Icons.star_rounded),
              SizedBox(width: 12),
              Text('My Favourites'),
            ],
          ),
        ),
        PopupMenuItem<String>(
          value: 'clear',
          enabled: !_isLoading,
          child: const Row(
            children: [
              Icon(Icons.delete_outline_rounded),
              SizedBox(width: 12),
              Text('Clear Conversation'),
            ],
          ),
        ),
        PopupMenuItem<String>(
          value: 'theme',
          child: Row(
            children: [
              Icon(
                widget.isDarkMode
                    ? Icons.light_mode_rounded
                    : Icons.dark_mode_rounded,
              ),
              const SizedBox(width: 12),
              Text(widget.isDarkMode ? 'Light Mode' : 'Dark Mode'),
            ],
          ),
        ),
        const PopupMenuItem<String>(
          value: 'signout',
          child: Row(
            children: [
              Icon(Icons.logout_rounded),
              SizedBox(width: 12),
              Text('Sign out'),
            ],
          ),
        ),
      ],
    );
  }

  // Main workspace: the sidebar owns navigation and study configuration.
  // The chat toolbar intentionally contains only chat-level controls.
  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;

    return LayoutBuilder(
      builder: (context, constraints) {
        final screenWidth = constraints.maxWidth;
        final isCompact = screenWidth < 600;
        final showSidebar = screenWidth >= 900;
        final contentMaxWidth = screenWidth >= 1400 ? 1120.0 : 1000.0;

        return Scaffold(
          drawer: !showSidebar
              ? Drawer(
                  width: 320,
                  child: _buildHistoryPanel(),
                )
              : null,
          appBar: AppBar(
            leading: !showSidebar
                ? Builder(
                    builder: (context) => IconButton(
                      tooltip: 'Open navigation',
                      icon: const Icon(Icons.menu_rounded),
                      onPressed: () => Scaffold.of(context).openDrawer(),
                    ),
                  )
                : null,
            title: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (showSidebar) ...[
                  Icon(Icons.school_rounded, size: 21, color: colors.primary),
                  const SizedBox(width: 9),
                ],
                Flexible(
                  child: Text(
                    'AI Student Assistant',
                    overflow: TextOverflow.ellipsis,
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w700,
                          letterSpacing: -0.25,
                        ),
                  ),
                ),
              ],
            ),
            centerTitle: !showSidebar,
            actions: [
              IconButton(
                tooltip: _isSearchVisible ? 'Close search' : 'Search messages',
                onPressed: _toggleSearch,
                icon: Icon(
                  _isSearchVisible ? Icons.search_off_rounded : Icons.search_rounded,
                ),
              ),
              _buildFontSizeMenu(),
              IconButton(
                tooltip: 'Delete conversation',
                onPressed: _isLoading ? null : _confirmClearConversation,
                icon: const Icon(Icons.delete_outline_rounded),
              ),
              IconButton(
                tooltip: widget.isDarkMode ? 'Switch to light mode' : 'Switch to dark mode',
                onPressed: widget.onToggleTheme,
                icon: Icon(
                  widget.isDarkMode ? Icons.light_mode_rounded : Icons.dark_mode_rounded,
                ),
              ),
              SizedBox(width: isCompact ? 2 : 10),
            ],
          ),
          body: Row(
            children: [
              if (showSidebar) _buildHistoryPanel(),
              Expanded(
                child: Center(
                  child: ConstrainedBox(
                    constraints: BoxConstraints(maxWidth: contentMaxWidth),
                    child: Column(
                      children: [
                        if (_isSearchVisible) _buildConversationSearch(),
                        Divider(
                          height: 1,
                          color: colors.outlineVariant.withValues(alpha: 0.45),
                        ),
                        Expanded(
                          child: MediaQuery(
                            data: MediaQuery.of(context).copyWith(
                              textScaler: TextScaler.linear(_chatFontScale),
                            ),
                            child: _buildMessages(),
                          ),
                        ),
                        _buildComposer(),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildMessages() {
    if (_messages.isEmpty) return _emptyState();

    return ListView.builder(
      controller: _scrollController,
      padding: EdgeInsets.fromLTRB(
        MediaQuery.of(context).size.width < 600 ? 10 : 18,
        18,
        MediaQuery.of(context).size.width < 600 ? 10 : 18,
        12,
      ),
      itemCount: _messages.length +
          (_isLoading && _isWaitingForFirstToken ? 1 : 0),
      itemBuilder: (context, index) {
        if (index == _messages.length) {
          return _buildLoadingIndicator();
        }

        final message = _messages[index];

        final messageKey = _messageKeys.putIfAbsent(
          index,
          () => GlobalKey(),
        );

        final hasRequest = _requestDetails.containsKey(index);
        final isFailed = _failedMessageIndexes.contains(index);

        return MessageBubble(
          key: messageKey,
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

  // C7: Existing Royal Doll Lottie loading animation.
  Widget _buildLoadingIndicator() {
    return const royal_doll.LoadingIndicator();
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
        padding: EdgeInsets.fromLTRB(
          MediaQuery.of(context).size.width < 600 ? 10 : 16,
          12,
          MediaQuery.of(context).size.width < 600 ? 10 : 16,
          16,
        ),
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
            const SizedBox(width: 8),
            SizedBox(
              height: 52,
              width: 52,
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
