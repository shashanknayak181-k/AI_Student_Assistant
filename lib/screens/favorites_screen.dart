import 'package:material_ui/material_ui.dart';

import '../models/favorite_message.dart';
import '../services/favorites_service.dart';
import '../widgets/favorite_card.dart';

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

  late final Stream<List<FavoriteMessage>> _favoritesStream;

  @override
  void initState() {
    super.initState();
    _favoritesStream = _service.watchFavorites();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  // EDIT FAVOURITE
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
          icon: const Icon(
            Icons.auto_awesome_rounded,
            size: 30,
          ),
          title: const Text('Organise Favourite'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: collectionController,
                  textCapitalization: TextCapitalization.words,
                  decoration: InputDecoration(
                    labelText: 'Collection',
                    hintText: 'Exam Preparation',
                    prefixIcon: const Icon(
                      Icons.folder_outlined,
                    ),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                ),
                const SizedBox(height: 18),
                TextField(
                  controller: noteController,
                  maxLines: 5,
                  maxLength: 1000,
                  decoration: InputDecoration(
                    labelText: 'Personal Study Note',
                    hintText: 'Write your important notes here...',
                    alignLabelWithHint: true,
                    prefixIcon: const Icon(
                      Icons.edit_note_rounded,
                    ),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.pop(dialogContext, false);
              },
              child: const Text('Cancel'),
            ),
            FilledButton.icon(
              onPressed: () {
                Navigator.pop(dialogContext, true);
              },
              icon: const Icon(Icons.save_rounded),
              label: const Text('Save'),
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
          collection: collectionController.text.trim().isEmpty
              ? 'General'
              : collectionController.text.trim(),
        );

        if (!mounted) return;

        _showMessage('Favourite updated successfully.');
      } catch (error) {
        if (!mounted) return;
        _showError(error);
      }
    }

    noteController.dispose();
    collectionController.dispose();
  }

  // DELETE FAVOURITE
  Future<void> _deleteFavorite(FavoriteMessage favorite) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          icon: Icon(
            Icons.delete_outline_rounded,
            color: Theme.of(dialogContext).colorScheme.error,
            size: 32,
          ),
          title: const Text('Remove Favourite?'),
          content: const Text(
            'This saved response will be permanently removed '
            'from your favourites.',
          ),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.pop(dialogContext, false);
              },
              child: const Text('Cancel'),
            ),
            FilledButton(
              style: FilledButton.styleFrom(
                backgroundColor:
                    Theme.of(dialogContext).colorScheme.error,
              ),
              onPressed: () {
                Navigator.pop(dialogContext, true);
              },
              child: const Text('Remove'),
            ),
          ],
        );
      },
    );

    if (confirmed != true) return;

    try {
      await _service.deleteFavorite(favorite.id);

      if (!mounted) return;

      _showMessage('Favourite removed.');
    } catch (error) {
      if (!mounted) return;
      _showError(error);
    }
  }

  // OPEN COMPLETE SAVED RESPONSE
  void _openFavorite(FavoriteMessage favorite) {
    final colors = Theme.of(context).colorScheme;

    showDialog(
      context: context,
      builder: (dialogContext) {
        return Dialog(
          insetPadding: const EdgeInsets.all(18),
          child: ConstrainedBox(
            constraints: const BoxConstraints(
              maxWidth: 750,
              maxHeight: 750,
            ),
            child: Padding(
              padding: const EdgeInsets.all(22),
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
                        child: Text(
                          favorite.subject,
                          style: Theme.of(context)
                              .textTheme
                              .titleMedium
                              ?.copyWith(
                                fontWeight: FontWeight.bold,
                              ),
                        ),
                      ),
                      IconButton(
                        tooltip: 'Close',
                        onPressed: () {
                          Navigator.pop(dialogContext);
                        },
                        icon: const Icon(Icons.close_rounded),
                      ),
                    ],
                  ),

                  const SizedBox(height: 20),

                  Text(
                    'SAVED QUESTION',
                    style: Theme.of(context)
                        .textTheme
                        .labelSmall
                        ?.copyWith(
                          letterSpacing: 1.2,
                          fontWeight: FontWeight.bold,
                          color: colors.primary,
                        ),
                  ),

                  const SizedBox(height: 8),

                  SelectableText(
                    favorite.question.isEmpty
                        ? 'Saved AI Response'
                        : favorite.question,
                    style: Theme.of(context)
                        .textTheme
                        .titleLarge
                        ?.copyWith(
                          fontWeight: FontWeight.bold,
                          height: 1.4,
                        ),
                  ),

                  const SizedBox(height: 18),
                  const Divider(),
                  const SizedBox(height: 12),

                  Expanded(
                    child: SingleChildScrollView(
                      child: SelectableText(
                        favorite.message,
                        style: Theme.of(context)
                            .textTheme
                            .bodyLarge
                            ?.copyWith(
                              height: 1.65,
                            ),
                      ),
                    ),
                  ),

                  if (favorite.note.trim().isNotEmpty) ...[
                    const SizedBox(height: 12),
                    const Divider(),
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        Icon(
                          Icons.edit_note_rounded,
                          color: colors.primary,
                        ),
                        const SizedBox(width: 8),
                        const Text(
                          'MY STUDY NOTE',
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                            letterSpacing: 1,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    SelectableText(
                      favorite.note,
                      style: Theme.of(context)
                          .textTheme
                          .bodyMedium
                          ?.copyWith(height: 1.5),
                    ),
                  ],

                  const SizedBox(height: 14),

                  Align(
                    alignment: Alignment.centerRight,
                    child: TextButton.icon(
                      onPressed: () {
                        Navigator.pop(dialogContext);
                      },
                      icon: const Icon(Icons.check_rounded),
                      label: const Text('Done'),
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

  // SNACKBAR
  void _showMessage(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  void _showError(Object error) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('Operation failed: $error'),
        backgroundColor: Theme.of(context).colorScheme.error,
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  // SEARCH AND FILTER
  List<FavoriteMessage> _filterFavorites(
    List<FavoriteMessage> favorites,
  ) {
    final query = _searchController.text.trim().toLowerCase();

    return favorites.where((favorite) {
      final matchesCollection =
          _selectedCollection == 'All' ||
          favorite.collection == _selectedCollection;

      final matchesSearch =
          favorite.question.toLowerCase().contains(query) ||
          favorite.message.toLowerCase().contains(query) ||
          favorite.subject.toLowerCase().contains(query) ||
          favorite.studyMode.toLowerCase().contains(query) ||
          favorite.note.toLowerCase().contains(query);

      return matchesCollection && matchesSearch;
    }).toList();
  }

  // HEADER
  Widget _buildHeader(
    BuildContext context,
    List<FavoriteMessage> favorites,
  ) {
    final colors = Theme.of(context).colorScheme;

    return Container(
      width: double.infinity,
      margin: const EdgeInsets.fromLTRB(18, 18, 18, 12),
      padding: const EdgeInsets.all(22),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [
            colors.primaryContainer,
            colors.surfaceContainerHighest,
          ],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(22),
      ),
      child: Row(
        children: [
          Container(
            height: 58,
            width: 58,
            decoration: BoxDecoration(
              color: colors.surface.withValues(alpha: 0.75),
              borderRadius: BorderRadius.circular(18),
            ),
            child: const Icon(
              Icons.star_rounded,
              color: Colors.amber,
              size: 34,
            ),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Your Knowledge Library',
                  style: Theme.of(context)
                      .textTheme
                      .titleMedium
                      ?.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                ),
                const SizedBox(height: 5),
                Text(
                  'Keep your most useful AI explanations organised.',
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Column(
            children: [
              Text(
                '${favorites.length}',
                style: Theme.of(context)
                    .textTheme
                    .headlineMedium
                    ?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
              ),
              Text(
                'SAVED',
                style: Theme.of(context).textTheme.labelSmall,
              ),
            ],
          ),
        ],
      ),
    );
  }

  // SEARCH BAR
  Widget _buildSearch() {
    final colors = Theme.of(context).colorScheme;

    return Padding(
      padding: const EdgeInsets.fromLTRB(18, 6, 18, 12),
      child: TextField(
        controller: _searchController,
        onChanged: (_) => setState(() {}),
        decoration: InputDecoration(
          hintText: 'Search saved questions...',
          prefixIcon: const Icon(Icons.search_rounded),
          suffixIcon: _searchController.text.isEmpty
              ? null
              : IconButton(
                  tooltip: 'Clear search',
                  onPressed: () {
                    _searchController.clear();
                    setState(() {});
                  },
                  icon: const Icon(Icons.close_rounded),
                ),
          filled: true,
          fillColor: colors.surfaceContainerHighest.withValues(
            alpha: 0.5,
          ),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(17),
            borderSide: BorderSide.none,
          ),
        ),
      ),
    );
  }

  // COLLECTION FILTERS
  Widget _buildCollections(
    List<FavoriteMessage> favorites,
  ) {
    final collections = <String>{
      'All',
      ...favorites.map((favorite) => favorite.collection),
    }.toList()
      ..sort((a, b) {
        if (a == 'All') return -1;
        if (b == 'All') return 1;
        return a.compareTo(b);
      });

    if (!collections.contains(_selectedCollection)) {
      _selectedCollection = 'All';
    }

    return SizedBox(
      height: 48,
      child: ListView.separated(
        padding: const EdgeInsets.symmetric(horizontal: 18),
        scrollDirection: Axis.horizontal,
        itemCount: collections.length,
        separatorBuilder: (_, _) => const SizedBox(width: 8),
        itemBuilder: (context, index) {
          final collection = collections[index];

          return ChoiceChip(
            avatar: collection == 'All'
                ? const Icon(Icons.grid_view_rounded, size: 16)
                : const Icon(Icons.folder_outlined, size: 16),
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
    );
  }

  // EMPTY STATE
  Widget _buildEmptyState({
    required bool hasFavorites,
  }) {
    final colors = Theme.of(context).colorScheme;

    return Center(
      child: Padding(
        padding: const EdgeInsets.all(30),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              height: 100,
              width: 100,
              decoration: BoxDecoration(
                color: colors.primaryContainer.withValues(alpha: 0.65),
                shape: BoxShape.circle,
              ),
              child: Icon(
                hasFavorites
                    ? Icons.search_off_rounded
                    : Icons.star_border_rounded,
                size: 52,
                color: colors.primary,
              ),
            ),
            const SizedBox(height: 22),
            Text(
              hasFavorites
                  ? 'No matching responses'
                  : 'Your library is waiting!',
              textAlign: TextAlign.center,
              style: Theme.of(context)
                  .textTheme
                  .titleLarge
                  ?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
            ),
            const SizedBox(height: 9),
            Text(
              hasFavorites
                  ? 'Try another search or select a different collection.'
                  : 'Save useful AI responses using the star button '
                      'in your conversation.',
              textAlign: TextAlign.center,
              style: Theme.of(context)
                  .textTheme
                  .bodyMedium
                  ?.copyWith(
                    color: colors.onSurfaceVariant,
                    height: 1.5,
                  ),
            ),
          ],
        ),
      ),
    );
  }

  // MAIN SCREEN
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.auto_awesome_rounded,
              color: Colors.amber,
            ),
            SizedBox(width: 9),
            Text('My Favourites'),
          ],
        ),
        centerTitle: true,
      ),
      body: StreamBuilder<List<FavoriteMessage>>(
        stream: _favoritesStream,
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(25),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(
                      Icons.cloud_off_rounded,
                      size: 55,
                    ),
                    const SizedBox(height: 15),
                    const Text(
                      'Unable to load your favourites.',
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 8),
                    Text(
                      '${snapshot.error}',
                      textAlign: TextAlign.center,
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                    const SizedBox(height: 15),
                    FilledButton.icon(
                      onPressed: () {
                        setState(() {});
                      },
                      icon: const Icon(Icons.refresh_rounded),
                      label: const Text('Try again'),
                    ),
                  ],
                ),
              ),
            );
          }

          if (snapshot.connectionState == ConnectionState.waiting &&
              !snapshot.hasData) {
            return const Center(
              child: CircularProgressIndicator(),
            );
          }

          final favorites = snapshot.data ?? [];
          final filteredFavorites = _filterFavorites(favorites);

          return Column(
            children: [
              _buildHeader(context, favorites),
              _buildSearch(),
              _buildCollections(favorites),

              Padding(
                padding: const EdgeInsets.fromLTRB(20, 14, 20, 8),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        'SAVED RESPONSES',
                        style: Theme.of(context)
                            .textTheme
                            .labelLarge
                            ?.copyWith(
                              fontWeight: FontWeight.bold,
                              letterSpacing: 1.1,
                            ),
                      ),
                    ),
                    Text(
                      '${filteredFavorites.length} results',
                      style: Theme.of(context).textTheme.labelMedium,
                    ),
                  ],
                ),
              ),

              Expanded(
                child: filteredFavorites.isEmpty
                    ? _buildEmptyState(
                        hasFavorites: favorites.isNotEmpty,
                      )
                    : LayoutBuilder(
                        builder: (context, constraints) {
                          final isWide = constraints.maxWidth > 850;

                          if (isWide) {
                            return GridView.builder(
                              padding: const EdgeInsets.fromLTRB(
                                18,
                                10,
                                18,
                                25,
                              ),
                              gridDelegate:
                                  const SliverGridDelegateWithMaxCrossAxisExtent(
                                maxCrossAxisExtent: 570,
                                mainAxisExtent: 250,
                                crossAxisSpacing: 16,
                                mainAxisSpacing: 16,
                              ),
                              itemCount: filteredFavorites.length,
                              itemBuilder: (context, index) {
                                final favorite =
                                    filteredFavorites[index];

                                return FavoriteCard(
                                  favorite: favorite,
                                  onOpen: () => _openFavorite(favorite),
                                  onEdit: () => _editFavorite(favorite),
                                  onDelete: () => _deleteFavorite(favorite),
                                );
                              },
                            );
                          }

                          return ListView.builder(
                            padding: const EdgeInsets.fromLTRB(
                              18,
                              10,
                              18,
                              25,
                            ),
                            itemCount: filteredFavorites.length,
                            itemBuilder: (context, index) {
                              final favorite =
                                  filteredFavorites[index];

                              return FavoriteCard(
                                favorite: favorite,
                                onOpen: () => _openFavorite(favorite),
                                onEdit: () => _editFavorite(favorite),
                                onDelete: () => _deleteFavorite(favorite),
                              );
                            },
                          );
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