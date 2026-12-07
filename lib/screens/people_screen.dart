import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../cubit/people_cubit.dart';
import '../models/person.dart';
import '../widgets/favourite_button.dart';
import '../widgets/person_tile.dart';
import 'details_screen.dart';
import 'favourites_screen.dart';
import 'settings_screen.dart';

class PeopleScreen extends StatelessWidget {
  const PeopleScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('People'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute<void>(builder: (_) => const FavouritesScreen()),
            ),
            child: const Text('Favourites'),
          ),
          TextButton(
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute<void>(builder: (_) => const SettingsScreen()),
            ),
            child: const Text('Settings'),
          ),
        ],
      ),
      body: BlocBuilder<PeopleCubit, PeopleState>(
        builder: (context, state) => switch (state) {
          PeopleLoading() => const Center(child: CircularProgressIndicator()),
          PeopleError(:final message) => _ErrorView(message: message),
          PeopleLoaded() => _PeopleList(state: state),
        },
      ),
    );
  }
}

class _ErrorView extends StatelessWidget {
  const _ErrorView({required this.message});
  final String message;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.cloud_off, size: 48),
            const SizedBox(height: 12),
            Text(message, textAlign: TextAlign.center),
            const SizedBox(height: 12),
            FilledButton(
              onPressed: () => context.read<PeopleCubit>().retry(),
              child: const Text('Retry'),
            ),
          ],
        ),
      ),
    );
  }
}

class _PeopleList extends StatelessWidget {
  const _PeopleList({required this.state});
  final PeopleLoaded state;

  void _open(BuildContext context, Person person) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(builder: (_) => DetailsScreen(person: person)),
    );
  }

  @override
  Widget build(BuildContext context) {
    final cubit = context.read<PeopleCubit>();
    return RefreshIndicator(
      onRefresh: cubit.refresh,
      child: ListView.separated(
        physics: const AlwaysScrollableScrollPhysics(),
        itemCount: state.people.length + 1 + (state.offline ? 1 : 0),
        separatorBuilder: (_, _) => const Divider(height: 1),
        itemBuilder: (context, index) {
          if (state.offline) {
            if (index == 0) {
              return MaterialBanner(
                leading: const Icon(Icons.cloud_off),
                content: const Text('Offline: showing the last saved list.'),
                actions: [
                  TextButton(
                    onPressed: cubit.retry,
                    child: const Text('Retry'),
                  ),
                ],
              );
            }
            index -= 1;
          }
          if (index == state.people.length) {
            return Padding(
              padding: const EdgeInsets.all(16),
              child: OutlinedButton(
                onPressed: state.loadingMore ? null : cubit.loadMore,
                child: state.loadingMore
                    ? const SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : Text('Load more (${state.people.length} shown)'),
              ),
            );
          }
          final person = state.people[index];
          return PersonTile(
            person: person,
            trailing: FavouriteButton(person: person),
            onTap: () => _open(context, person),
          );
        },
      ),
    );
  }
}
