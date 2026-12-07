import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../cubit/favourites_cubit.dart';
import '../widgets/person_tile.dart';
import 'details_screen.dart';

class FavouritesScreen extends StatelessWidget {
  const FavouritesScreen({super.key});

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
              decoration: const InputDecoration(
                prefixIcon: Icon(Icons.search),
                hintText: 'Search by first or last name',
                border: OutlineInputBorder(),
                isDense: true,
              ),
              onChanged: cubit.search,
            ),
          ),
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
