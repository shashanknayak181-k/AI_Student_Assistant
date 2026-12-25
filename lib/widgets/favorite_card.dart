import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../models/favorite_message.dart';

class FavoriteCard extends StatelessWidget {
  const FavoriteCard({
    super.key,
    required this.favorite,
    required this.onOpen,
    required this.onEdit,
    required this.onDelete,
  });

  final FavoriteMessage favorite;
  final VoidCallback onOpen;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  Future<void> _copy(BuildContext context) async {
    await Clipboard.setData(
      ClipboardData(text: favorite.message),
    );

    if (!context.mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Response copied successfully.'),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;

    final preview = favorite.message.trim();

    return Card(
      elevation: 0,
      margin: const EdgeInsets.only(bottom: 12),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(18),
        side: BorderSide(
          color: colors.outlineVariant.withValues(alpha: 0.5),
        ),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onOpen,
        child: Padding(
          padding: const EdgeInsets.all(18),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [

              // TOP SECTION
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(9),
                    decoration: BoxDecoration(
                      color: colors.primaryContainer.withValues(
                        alpha: 0.7,
                      ),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Icon(
                      Icons.auto_awesome_rounded,
                      color: colors.primary,
                      size: 20,
                    ),
                  ),

                  const SizedBox(width: 11),

                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          favorite.subject.toUpperCase(),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: theme.textTheme.labelSmall?.copyWith(
                            letterSpacing: 1,
                            fontWeight: FontWeight.bold,
                            color: colors.primary,
                          ),
                        ),

                        const SizedBox(height: 3),

                        Text(
                          favorite.studyMode,
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: colors.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                  ),

                  Icon(
                    Icons.star_rounded,
                    color: Colors.amber.shade700,
                    size: 23,
                  ),
                ],
              ),

              const SizedBox(height: 18),

              // QUESTION / TITLE
              Text(
                favorite.question.isNotEmpty
                    ? favorite.question
                    : 'Saved AI Response',
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: theme.textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w700,
                  height: 1.35,
                ),
              ),

              const SizedBox(height: 10),

              // SHORT RESPONSE PREVIEW
              Text(
                preview.isEmpty
                    ? 'No response available.'
                    : preview,
                maxLines: 3,
                overflow: TextOverflow.ellipsis,
                style: theme.textTheme.bodyMedium?.copyWith(
                  height: 1.5,
                  color: colors.onSurfaceVariant,
                ),
              ),

              const SizedBox(height: 15),

              // FOOTER
              Row(
                children: [
                  Icon(
                    Icons.folder_outlined,
                    size: 15,
                    color: colors.onSurfaceVariant,
                  ),

                  const SizedBox(width: 5),

                  Expanded(
                    child: Text(
                      favorite.collection,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.labelSmall?.copyWith(
                        color: colors.onSurfaceVariant,
                      ),
                    ),
                  ),

                  Text(
                    '${favorite.createdAt.day.toString().padLeft(2, '0')}/'
                    '${favorite.createdAt.month.toString().padLeft(2, '0')}/'
                    '${favorite.createdAt.year}',
                    style: theme.textTheme.labelSmall?.copyWith(
                      color: colors.onSurfaceVariant,
                    ),
                  ),

                  const SizedBox(width: 8),

                  Icon(
                    Icons.arrow_forward_rounded,
                    size: 18,
                    color: colors.primary,
                  ),
                ],
              ),

              const Divider(height: 25),

              // ACTIONS
              Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  IconButton(
                    tooltip: 'Copy response',
                    onPressed: () => _copy(context),
                    icon: const Icon(
                      Icons.copy_rounded,
                      size: 19,
                    ),
                  ),

                  IconButton(
                    tooltip: 'Edit note',
                    onPressed: onEdit,
                    icon: const Icon(
                      Icons.edit_note_rounded,
                      size: 21,
                    ),
                  ),

                  IconButton(
                    tooltip: 'Remove favourite',
                    onPressed: onDelete,
                    icon: Icon(
                      Icons.delete_outline_rounded,
                      color: colors.error,
                      size: 20,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}