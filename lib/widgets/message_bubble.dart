import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';

import '../models/chat_message.dart';

class MessageBubble extends StatelessWidget {
  const MessageBubble({super.key, required this.message});

  final ChatMessage message;

  // Copy AI response to clipboard.
  Future<void> _copyMessage(BuildContext context) async {
    await Clipboard.setData(
      ClipboardData(text: message.text),
    );

    if (!context.mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Copied to clipboard!'),
        duration: Duration(seconds: 2),
      ),
    );
  }

  // Format timestamp.
  String _formatTimestamp(DateTime timestamp) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final messageDate = DateTime(
      timestamp.year,
      timestamp.month,
      timestamp.day,
    );

    final difference = today.difference(messageDate).inDays;

    String dateLabel;

    if (difference == 0) {
      dateLabel = 'Today';
    } else if (difference == 1) {
      dateLabel = 'Yesterday';
    } else {
      dateLabel =
          '${timestamp.day.toString().padLeft(2, '0')}/'
          '${timestamp.month.toString().padLeft(2, '0')}/'
          '${timestamp.year}';
    }

    final hour = timestamp.hour % 12 == 0
        ? 12
        : timestamp.hour % 12;

    final minute = timestamp.minute.toString().padLeft(2, '0');

    final period = timestamp.hour >= 12 ? 'PM' : 'AM';

    return '$dateLabel • $hour:$minute $period';
  }

  @override
  Widget build(BuildContext context) {
    final alignment = message.isUser
        ? Alignment.centerRight
        : Alignment.centerLeft;

    final colors = Theme.of(context).colorScheme;

    final color = message.isUser
        ? colors.primaryContainer
        : colors.surfaceContainerHighest;

    return Align(
      alignment: alignment,
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxWidth: MediaQuery.of(context).size.width > 700
              ? 620
              : 300,
        ),
        child: Column(
          crossAxisAlignment: message.isUser
              ? CrossAxisAlignment.end
              : CrossAxisAlignment.start,
          children: [
            Container(
              margin: const EdgeInsets.symmetric(vertical: 5),
              padding: const EdgeInsets.symmetric(
                vertical: 11,
                horizontal: 14,
              ),
              decoration: BoxDecoration(
                color: color,
                borderRadius: BorderRadius.only(
                  topLeft: const Radius.circular(18),
                  topRight: const Radius.circular(18),
                  bottomLeft: Radius.circular(message.isUser ? 18 : 4),
                  bottomRight: Radius.circular(message.isUser ? 4 : 18),
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    message.text,
                    style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                      color: message.isUser
                          ? colors.onPrimaryContainer
                          : colors.onSurfaceVariant,
                    ),
                  ),

                  // Copy button for AI responses only.
                  if (!message.isUser) ...[
                    const SizedBox(height: 6),
                    Align(
                      alignment: Alignment.bottomRight,
                      child: IconButton(
                        tooltip: 'Copy response',
                        visualDensity: VisualDensity.compact,
                        onPressed: () => _copyMessage(context),
                        icon: Icon(
                          Icons.copy_rounded,
                          size: 18,
                          color: colors.onSurfaceVariant,
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),

            // Message timestamp.
            Padding(
              padding: const EdgeInsets.only(
                left: 8,
                right: 8,
                bottom: 8,
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    Icons.access_time_rounded,
                    size: 11,
                    color: colors.onSurfaceVariant.withValues(alpha: 0.65),
                  ),
                  const SizedBox(width: 4),
                  Text(
                    _formatTimestamp(message.timestamp),
                    style: Theme.of(context).textTheme.labelSmall?.copyWith(
                      color: colors.onSurfaceVariant.withValues(alpha: 0.75),
                      fontSize: 10,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
