import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../cubit/favourites_cubit.dart';
import '../widgets/person_tile.dart';
import 'details_screen.dart';

class FavouritesScreen extends StatefulWidget {
  const FavouritesScreen({super.key});

  @override
  State<FavouritesScreen> createState() => _FavouritesScreenState();
}

class _FavouritesScreenState extends State<FavouritesScreen> {
  final _search = TextEditingController();

  @override
  void initState() {
    super.initState();
    _search.text = context.read<FavouritesCubit>().state.query;
  }

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final cubit = context.read<FavouritesCubit>();
    return Scaffold(
      appBar: AppBar(
        title: BlocSelector<FavouritesCubit, FavouritesState, int>(
          selector: (state) => state.count,
          builder: (context, count) => Text('Favourites ($count)'),
        ),
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
            child: TextField(
              controller: _search,
              textInputAction: TextInputAction.search,
              onSubmitted: cubit.submitSearch,
              decoration: const InputDecoration(
                prefixIcon: Icon(Icons.search),
                hintText: 'Search by first or last name',
                border: OutlineInputBorder(),
                isDense: true,
              ),
              onChanged: cubit.search,
            ),
          ),
          BlocBuilder<FavouritesCubit, FavouritesState>(
            buildWhen: (a, b) => a.recentSearches != b.recentSearches,
            builder: (context, state) => state.recentSearches.isEmpty
                ? const SizedBox.shrink()
                : SizedBox(
                    height: 40,
                    child: ListView(
                      scrollDirection: Axis.horizontal,
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      children: [
                        for (final q in state.recentSearches)
                          Padding(
                            padding: const EdgeInsets.only(right: 8),
                            child: ActionChip(
                              avatar: const Icon(Icons.history, size: 16),
                              label: Text(q),
                              onPressed: () {
                                _search.text = q;
                                cubit.submitSearch(q);
                              },
                            ),
                          ),
                      ],
                    ),
                  ),
          ),
          const _StatsBar(),
          Expanded(
            child: BlocBuilder<FavouritesCubit, FavouritesState>(
              builder: (context, state) {
                if (state.loading) {
                  return const Center(child: CircularProgressIndicator());
                }
                if (state.people.isEmpty) {
                  return Center(
                    child: Text(
                      state.query.isEmpty
                          ? 'No favourites yet. Tap the star on a person.'
                          : 'Nobody matches "${state.query}".',
                    ),
                  );
                }
                return ListView.separated(
                  itemCount: state.people.length,
                  separatorBuilder: (_, _) => const Divider(height: 1),
                  itemBuilder: (context, index) {
                    final person = state.people[index];
                    return Dismissible(
                      key: ValueKey(person.uuid),
                      direction: DismissDirection.endToStart,
                      background: Container(
                        color: Theme.of(context).colorScheme.errorContainer,
                        alignment: Alignment.centerRight,
                        padding: const EdgeInsets.symmetric(horizontal: 20),
                        child: const Icon(Icons.delete_outline),
                      ),
                      onDismissed: (_) {
                        cubit.remove(person.uuid);
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text('${person.fullName} removed'),
                            action: SnackBarAction(
                              label: 'Undo',
                              onPressed: () => cubit.toggle(person),
                            ),
                          ),
                        );
                      },
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          PersonTile(
                            person: person,
                            trailing: IconButton(
                              tooltip: 'Edit note',
                              icon: const Icon(Icons.edit_note),
                              onPressed: () => editNote(context, person),
                            ),
                            onTap: () => Navigator.of(context).push(
                              MaterialPageRoute<void>(
                                builder: (_) => DetailsScreen(person: person),
                              ),
                            ),
                          ),
                          if (person.note != null)
                            Padding(
                              padding: const EdgeInsets.fromLTRB(72, 0, 16, 10),
                              child: Text(
                                '“${person.note}”',
                                style: const TextStyle(
                                  fontStyle: FontStyle.italic,
                                ),
                              ),
                            ),
                        ],
                      ),
                    );
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

/// Stretch 2: favourites per nationality and average age, from SQL.
class _StatsBar extends StatelessWidget {
  const _StatsBar();

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<FavouritesCubit, FavouritesState>(
      builder: (context, state) {
        if (state.byNat.isEmpty) return const SizedBox.shrink();
        final nats = state.byNat.entries
            .map((e) => '${e.key} ${e.value}')
            .join(' · ');
        final avg = state.averageAge?.toStringAsFixed(1) ?? '–';
        return Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 4),
          child: Row(
            children: [
              const Icon(Icons.bar_chart, size: 18),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  '$nats   ·   average age $avg',
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}
