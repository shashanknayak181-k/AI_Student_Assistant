import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../models/favorite_message.dart';

class FavoriteCard extends StatelessWidget {
  const FavoriteCard({
    super.key,
    required this.favorite,
    required this.onEdit,
    required this.onDelete,
  });

  final FavoriteMessage favorite;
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

  Future<void> _share(BuildContext context) async {
    await Clipboard.setData(
      ClipboardData(
        text: '${favorite.subject}\n\n${favorite.message}',
      ),
    );

    if (!context.mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Response copied. You can now share it.'),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;

    return Card(
      elevation: 0,
      margin: const EdgeInsets.only(bottom: 16),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(22),
        side: BorderSide(
          color: colors.outlineVariant.withValues(alpha: 0.55),
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: colors.primaryContainer,
                    borderRadius: BorderRadius.circular(13),
                  ),
                  child: Icon(
                    Icons.auto_awesome_rounded,
                    color: colors.primary,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        favorite.subject,
                        style: theme.textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.bold,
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
                  size: 25,
                ),
              ],
            ),

            const SizedBox(height: 18),

            SelectableText(
              favorite.message,
              style: theme.textTheme.bodyMedium?.copyWith(
                height: 1.65,
              ),
            ),

            if (favorite.note.isNotEmpty) ...[
              const SizedBox(height: 16),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(13),
                decoration: BoxDecoration(
                  color: colors.secondaryContainer.withValues(alpha: 0.5),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Icon(
                          Icons.sticky_note_2_outlined,
                          size: 17,
                          color: colors.secondary,
                        ),
                        const SizedBox(width: 7),
                        Text(
                          'MY STUDY NOTE',
                          style: theme.textTheme.labelSmall?.copyWith(
                            fontWeight: FontWeight.bold,
                            letterSpacing: 1,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 7),
                    Text(favorite.note),
                  ],
                ),
              ),
            ],

            const SizedBox(height: 15),

            Wrap(
              spacing: 8,
              runSpacing: 8,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                Chip(
                  avatar: const Icon(
                    Icons.folder_outlined,
                    size: 16,
                  ),
                  label: Text(favorite.collection),
                  visualDensity: VisualDensity.compact,
                ),
                Text(
                  '${favorite.createdAt.day.toString().padLeft(2, '0')}/'
                  '${favorite.createdAt.month.toString().padLeft(2, '0')}/'
                  '${favorite.createdAt.year}',
                  style: theme.textTheme.labelSmall?.copyWith(
                    color: colors.onSurfaceVariant,
                  ),
                ),
              ],
            ),

            const Divider(height: 25),

            Wrap(
              alignment: WrapAlignment.end,
              spacing: 5,
              children: [
                IconButton(
                  tooltip: 'Copy response',
                  onPressed: () => _copy(context),
                  icon: const Icon(Icons.copy_rounded),
                ),
                IconButton(
                  tooltip: 'Share response',
                  onPressed: () => _share(context),
                  icon: const Icon(Icons.share_rounded),
                ),
                IconButton(
                  tooltip: 'Edit note and collection',
                  onPressed: onEdit,
                  icon: const Icon(Icons.edit_note_rounded),
                ),
                IconButton(
                  tooltip: 'Remove favourite',
                  onPressed: onDelete,
                  icon: Icon(
                    Icons.delete_outline_rounded,
                    color: colors.error,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}