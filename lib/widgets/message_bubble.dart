import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../models/chat_message.dart';

class MessageBubble extends StatelessWidget {
  const MessageBubble({
    super.key,
    required this.message,
    this.onEdit,
    this.onRetry,
    this.onFavorite,
    this.isFavorite = false,
    this.isError = false,
  });

  final ChatMessage message;
  final VoidCallback? onEdit;
  final VoidCallback? onRetry;
  final VoidCallback? onFavorite;

  final bool isFavorite;
  final bool isError;

  Future<void> _copyMessage(BuildContext context) async {
    await Clipboard.setData(
      ClipboardData(text: message.text),
    );

    if (!context.mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Copied to clipboard'),
        duration: Duration(seconds: 2),
      ),
    );
  }

  String _formatTimestamp(DateTime timestamp) {
    final hour = timestamp.hour % 12 == 0
        ? 12
        : timestamp.hour % 12;

    final minute = timestamp.minute.toString().padLeft(2, '0');

    final period = timestamp.hour >= 12 ? 'PM' : 'AM';

    return '$hour:$minute $period';
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final isUser = message.isUser;

    final bubbleColor = isError
        ? colors.errorContainer
        : isUser
            ? colors.primary
            : colors.surfaceContainerHighest;

    final textColor = isError
        ? colors.onErrorContainer
        : isUser
            ? colors.onPrimary
            : colors.onSurface;

    return LayoutBuilder(
      builder: (context, constraints) {
        final availableWidth = constraints.maxWidth;

        final double widthFactor;

        if (availableWidth < 480) {
          widthFactor = 0.92;
        } else if (availableWidth < 800) {
          widthFactor = 0.82;
        } else {
          widthFactor = 0.72;
        }

        final maxBubbleWidth = availableWidth * widthFactor;

        return Padding(
          padding: EdgeInsets.symmetric(
            vertical: availableWidth < 480 ? 6 : 8,
          ),
          child: Align(
            alignment: isUser
                ? Alignment.centerRight
                : Alignment.centerLeft,
            child: ConstrainedBox(
              constraints: BoxConstraints(
                maxWidth: maxBubbleWidth,
              ),
              child: Column(
                crossAxisAlignment: isUser
                    ? CrossAxisAlignment.end
                    : CrossAxisAlignment.start,
                children: [
                  Container(
                    padding: EdgeInsets.fromLTRB(
                      availableWidth < 480 ? 13 : 16,
                      13,
                      availableWidth < 480 ? 10 : 12,
                      10,
                    ),
                    decoration: BoxDecoration(
                      color: bubbleColor,
                      borderRadius: BorderRadius.only(
                        topLeft: const Radius.circular(20),
                        topRight: const Radius.circular(20),
                        bottomLeft: Radius.circular(isUser ? 20 : 5),
                        bottomRight: Radius.circular(isUser ? 5 : 20),
                      ),
                      border: isError
                          ? Border.all(
                              color: colors.error.withValues(alpha: 0.35),
                            )
                          : null,
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        if (isError) ...[
                          Row(
                            children: [
                              Icon(
                                Icons.error_outline_rounded,
                                color: textColor,
                                size: 18,
                              ),
                              const SizedBox(width: 7),
                              Flexible(
                                child: Text(
                                  'Request failed',
                                  style: TextStyle(
                                    color: textColor,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 8),
                        ],

                        SelectableText(
                          message.text,
                          style: TextStyle(
                            color: textColor,
                            fontSize: 15,
                            height: 1.5,
                          ),
                        ),

                        const SizedBox(height: 5),

                        Wrap(
                          spacing: 3,
                          runSpacing: 2,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          children: [
                            if (!isUser && !isError)
                              IconButton(
                                tooltip: 'Copy response',
                                visualDensity: VisualDensity.compact,
                                padding: EdgeInsets.zero,
                                constraints: const BoxConstraints(
                                  minWidth: 36,
                                  minHeight: 36,
                                ),
                                onPressed: () => _copyMessage(context),
                                icon: Icon(
                                  Icons.copy_rounded,
                                  size: 16,
                                  color: textColor.withValues(alpha: 0.75),
                                ),
                              ),

                            if (!isUser && !isError && onFavorite != null)
                              IconButton(
                                tooltip: isFavorite
                                    ? 'Remove from favourites'
                                    : 'Add to favourites',
                                visualDensity: VisualDensity.compact,
                                padding: EdgeInsets.zero,
                                constraints: const BoxConstraints(
                                  minWidth: 36,
                                  minHeight: 36,
                                ),
                                onPressed: onFavorite,
                                icon: AnimatedSwitcher(
                                  duration: const Duration(milliseconds: 300),
                                  transitionBuilder: (child, animation) {
                                    return ScaleTransition(
                                      scale: animation,
                                      child: RotationTransition(
                                        turns: animation,
                                        child: child,
                                      ),
                                    );
                                  },
                                  child: Icon(
                                    isFavorite
                                        ? Icons.star_rounded
                                        : Icons.star_border_rounded,
                                    key: ValueKey(isFavorite),
                                    size: 23,
                                    color: isFavorite
                                        ? Colors.amber
                                        : textColor.withValues(alpha: 0.8),
                                  ),
                                ),
                              ),

                            if (onEdit != null)
                              IconButton(
                                tooltip: 'Edit question',
                                visualDensity: VisualDensity.compact,
                                padding: EdgeInsets.zero,
                                constraints: const BoxConstraints(
                                  minWidth: 36,
                                  minHeight: 36,
                                ),
                                onPressed: onEdit,
                                icon: Icon(
                                  Icons.edit_rounded,
                                  size: 17,
                                  color: textColor.withValues(alpha: 0.8),
                                ),
                              ),

                            if (onRetry != null && !isError)
                              IconButton(
                                tooltip: 'Regenerate response',
                                visualDensity: VisualDensity.compact,
                                padding: EdgeInsets.zero,
                                constraints: const BoxConstraints(
                                  minWidth: 36,
                                  minHeight: 36,
                                ),
                                onPressed: onRetry,
                                icon: Icon(
                                  Icons.refresh_rounded,
                                  size: 18,
                                  color: textColor.withValues(alpha: 0.8),
                                ),
                              ),
                          ],
                        ),

                        if (isError && onRetry != null)
                          SizedBox(
                            height: 36,
                            child: TextButton.icon(
                              onPressed: onRetry,
                              icon: const Icon(
                                Icons.refresh_rounded,
                                size: 17,
                              ),
                              label: const Text('Retry'),
                              style: TextButton.styleFrom(
                                foregroundColor: textColor,
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 8,
                                ),
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),

                  Padding(
                    padding: const EdgeInsets.only(
                      top: 5,
                      left: 5,
                      right: 5,
                    ),
                    child: Text(
                      _formatTimestamp(message.timestamp),
                      style: theme.textTheme.labelSmall?.copyWith(
                        color: colors.onSurfaceVariant,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}
