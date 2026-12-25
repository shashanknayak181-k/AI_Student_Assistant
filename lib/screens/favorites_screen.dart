import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../models/favorite_message.dart';
import '../services/favorites_service.dart';

class FavoritesScreen extends StatefulWidget {
  const FavoritesScreen({super.key});

  @override
  State<FavoritesScreen> createState() => _FavoritesScreenState();
}

class _FavoritesScreenState extends State<FavoritesScreen> {
  final FavoritesService _service = FavoritesService();

  final TextEditingController _searchController =
      TextEditingController();

  String _selectedCollection = 'All';

  Future<void> _editFavorite(FavoriteMessage favorite) async {
    final noteController = TextEditingController(
      text: favorite.note,
    );

    final collectionController = TextEditingController(
      text: favorite.collection,
    );

    final result = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: const Text('Organise favourite'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: collectionController,
                  decoration: const InputDecoration(
                    labelText: 'Collection',
                    hintText: 'e.g. Exam Preparation',
                    prefixIcon: Icon(Icons.folder_outlined),
                  ),
                ),
                const SizedBox(height: 16),
                TextField(
                  controller: noteController,
                  maxLines: 4,
                  decoration: const InputDecoration(
                    labelText: 'Personal note',
                    hintText: 'Add your own study notes...',
                    alignLabelWithHint: true,
                    prefixIcon: Icon(Icons.edit_note_rounded),
                  ),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext, false),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(dialogContext, true),
              child: const Text('Save changes'),
            ),
          ],
        );
      },
    );

    if (result == true) {
      try {
        await _service.updateFavorite(
          id: favorite.id,
          note: noteController.text,
          collection: collectionController.text,
        );

        if (!mounted) return;

        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Favourite updated.')),
        );
      } catch (error) {
        _showError(error);
      }
    }

    noteController.dispose();
    collectionController.dispose();
  }

  Future<void> _deleteFavorite(FavoriteMessage favorite) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Remove favourite?'),
        content: const Text(
          'This response will be removed from your saved favourites.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Remove'),
          ),
        ],
      ),
    );

    if (confirmed != true) return;

    try {
      await _service.deleteFavorite(favorite.id);

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Favourite removed.')),
      );
    } catch (error) {
      _showError(error);
    }
  }

  Future<void> _copyResponse(String response) async {
    await Clipboard.setData(
      ClipboardData(text: response),
    );

    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Response copied.')),
    );
  }

  void _showError(Object error) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('Something went wrong: $error')),
    );
  }

  Widget _buildFavoriteCard(FavoriteMessage favorite) {
    final colors = Theme.of(context).colorScheme;

    return Card(
      elevation: 0,
      margin: const EdgeInsets.only(bottom: 14),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
        side: BorderSide(
          color: colors.outlineVariant.withValues(alpha: 0.5),
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(
                  Icons.star_rounded,
                  color: Colors.amber.shade700,
                  size: 23,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    favorite.subject,
                    style: Theme.of(context).textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.bold,
                        ),
                  ),
                ),
                PopupMenuButton<String>(
                  onSelected: (value) {
                    if (value == 'edit') {
                      _editFavorite(favorite);
                    } else if (value == 'delete') {
                      _deleteFavorite(favorite);
                    } else if (value == 'copy') {
                      _copyResponse(favorite.response);
                    }
                  },
                  itemBuilder: (context) => const [
                    PopupMenuItem(
                      value: 'copy',
                      child: ListTile(
                        leading: Icon(Icons.copy_rounded),
                        title: Text('Copy response'),
                      ),
                    ),
                    PopupMenuItem(
                      value: 'edit',
                      child: ListTile(
                        leading: Icon(Icons.edit_note_rounded),
                        title: Text('Edit notes'),
                      ),
                    ),
                    PopupMenuItem(
                      value: 'delete',
                      child: ListTile(
                        leading: Icon(Icons.delete_outline_rounded),
                        title: Text('Remove favourite'),
                      ),
                    ),
                  ],
                ),
              ],
            ),

            const SizedBox(height: 10),

            Text(
              favorite.question,
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
            ),

            const SizedBox(height: 12),

            Text(
              favorite.response,
              maxLines: 7,
              overflow: TextOverflow.ellipsis,
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    height: 1.5,
                  ),
            ),

            const SizedBox(height: 14),

            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                Chip(
                  avatar: const Icon(Icons.folder_outlined, size: 16),
                  label: Text(favorite.collection),
                  visualDensity: VisualDensity.compact,
                ),
                Chip(
                  avatar: const Icon(Icons.school_outlined, size: 16),
                  label: Text(favorite.studyMode),
                  visualDensity: VisualDensity.compact,
                ),
              ],
            ),

            if (favorite.note.isNotEmpty) ...[
              const Divider(height: 24),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: colors.primaryContainer.withValues(alpha: 0.35),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  'MY NOTE\n${favorite.note}',
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        height: 1.5,
                      ),
                ),
              ),
            ],

            const SizedBox(height: 10),

            Row(
              children: [
                Text(
                  'Saved ${favorite.createdAt.day}/${favorite.createdAt.month}/${favorite.createdAt.year}',
                  style: Theme.of(context).textTheme.labelSmall?.copyWith(
                        color: colors.onSurfaceVariant,
                      ),
                ),
                const Spacer(),
                TextButton.icon(
                  onPressed: () => _editFavorite(favorite),
                  icon: const Icon(Icons.edit_note_rounded),
                  label: const Text('Organise'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(
        title: const Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.star_rounded, color: Colors.amber),
            SizedBox(width: 9),
            Text('My Favourites'),
          ],
        ),
        centerTitle: true,
      ),
      body: StreamBuilder<List<FavoriteMessage>>(
        stream: _service.watchFavorites(),
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Text(
                  'Unable to load favourites.\n${snapshot.error}',
                  textAlign: TextAlign.center,
                ),
              ),
            );
          }

          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(
              child: CircularProgressIndicator(),
            );
          }

          final allFavorites = snapshot.data ?? [];

          final collections = <String>{
            'All',
            ...allFavorites.map((item) => item.collection),
          }.toList();

          final query = _searchController.text.toLowerCase();

          final filtered = allFavorites.where((favorite) {
            final matchesSearch =
                favorite.question.toLowerCase().contains(query) ||
                favorite.response.toLowerCase().contains(query) ||
                favorite.subject.toLowerCase().contains(query) ||
                favorite.note.toLowerCase().contains(query);

            final matchesCollection =
                _selectedCollection == 'All' ||
                favorite.collection == _selectedCollection;

            return matchesSearch && matchesCollection;
          }).toList();

          return Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(18, 18, 18, 10),
                child: TextField(
                  controller: _searchController,
                  onChanged: (_) => setState(() {}),
                  decoration: InputDecoration(
                    hintText: 'Search saved responses...',
                    prefixIcon: const Icon(Icons.search_rounded),
                    suffixIcon: _searchController.text.isEmpty
                        ? null
                        : IconButton(
                            onPressed: () {
                              _searchController.clear();
                              setState(() {});
                            },
                            icon: const Icon(Icons.close_rounded),
                          ),
                    filled: true,
                    fillColor: colors.surfaceContainerHighest.withValues(
                      alpha: 0.45,
                    ),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(16),
                      borderSide: BorderSide.none,
                    ),
                  ),
                ),
              ),

              SizedBox(
                height: 48,
                child: ListView.separated(
                  padding: const EdgeInsets.symmetric(horizontal: 18),
                  scrollDirection: Axis.horizontal,
                  itemCount: collections.length,
                  separatorBuilder: (_, _) => const SizedBox(width: 8),
                  itemBuilder: (context, index) {
                    final collection = collections[index];

                    return ChoiceChip(
                      label: Text(collection),
                      selected: _selectedCollection == collection,
                      onSelected: (_) {
                        setState(() {
                          _selectedCollection = collection;
                        });
                      },
                    );
                  },
                ),
              ),

              Padding(
                padding: const EdgeInsets.fromLTRB(20, 12, 20, 4),
                child: Row(
                  children: [
                    Text(
                      '${filtered.length} saved responses',
                      style: Theme.of(context).textTheme.titleSmall?.copyWith(
                            fontWeight: FontWeight.bold,
                          ),
                    ),
                  ],
                ),
              ),

              Expanded(
                child: filtered.isEmpty
                    ? Center(
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              Icons.star_border_rounded,
                              size: 70,
                              color: colors.onSurfaceVariant,
                            ),
                            const SizedBox(height: 14),
                            Text(
                              allFavorites.isEmpty
                                  ? 'No favourites yet'
                                  : 'No matching favourites',
                              style: Theme.of(context).textTheme.titleMedium,
                            ),
                            const SizedBox(height: 6),
                            Text(
                              allFavorites.isEmpty
                                  ? 'Save useful AI responses to find them here.'
                                  : 'Try another search or collection.',
                              style: Theme.of(context).textTheme.bodySmall,
                            ),
                          ],
                        ),
                      )
                    : ListView.builder(
                        padding: const EdgeInsets.fromLTRB(18, 12, 18, 24),
                        itemCount: filtered.length,
                        itemBuilder: (context, index) {
                          return _buildFavoriteCard(filtered[index]);
                        },
                      ),
              ),
            ],
          );
        },
      ),
    );
  }
}