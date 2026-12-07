import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../cubit/favourites_cubit.dart';
import '../data/people_api.dart';
import '../models/person.dart';
import '../widgets/favourite_button.dart';
import '../widgets/person_avatar.dart';

class DetailsScreen extends StatelessWidget {
  const DetailsScreen({super.key, required this.person});

  final Person person;

  @override
  Widget build(BuildContext context) {
    final b = person.birthday.toLocal();
    final birthday =
        '${b.year}-${b.month.toString().padLeft(2, '0')}-${b.day.toString().padLeft(2, '0')}';
    return Scaffold(
      appBar: AppBar(
        title: Text(person.fullName),
        actions: [FavouriteButton(person: person)],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Center(child: PersonAvatar(url: person.picture, radius: 72)),
          const SizedBox(height: 16),
          Center(
            child: Text(
              person.fullName,
              style: Theme.of(context).textTheme.headlineSmall,
            ),
          ),
          const SizedBox(height: 16),
          _Row(Icons.email_outlined, 'Email', person.email),
          _Row(Icons.phone_outlined, 'Phone', person.phone),
          _Row(
            Icons.home_outlined,
            'Address',
            '${person.city}, ${person.postcode}, ${person.country} (${person.nat})',
          ),
          _Row(
            Icons.cake_outlined,
            'Birthday',
            '$birthday · ${person.age} years',
          ),
          _Row(
            Icons.place_outlined,
            'Coordinates',
            '${person.latitude}, ${person.longitude}',
          ),
          if (person.idValue != null)
            _Row(Icons.badge_outlined, 'ID', person.idValue!),
          BlocSelector<FavouritesCubit, FavouritesState, Person?>(
            selector: (state) => state.byId[person.uuid],
            builder: (context, stored) => stored == null
                ? const SizedBox.shrink()
                : Column(
                    children: [
                      ListTile(
                        leading: const Icon(Icons.sticky_note_2_outlined),
                        title: Text(stored.note ?? 'Add a note'),
                        subtitle: const Text('Note'),
                        trailing: const Icon(Icons.edit_outlined),
                        onTap: () => editNote(context, stored),
                      ),
                      Padding(
                        padding: const EdgeInsets.all(16),
                        child: OutlinedButton.icon(
                          icon: const Icon(Icons.cloud_upload_outlined),
                          label: const Text('Send to DummyJSON (POST)'),
                          onPressed: () => _post(context, stored),
                        ),
                      ),
                    ],
                  ),
          ),
        ],
      ),
    );
  }
}

Future<void> _post(BuildContext context, Person person) async {
  final messenger = ScaffoldMessenger.of(context);
  try {
    final id = await context.read<PeopleApi>().postToDummyJson(person);
    messenger.showSnackBar(SnackBar(content: Text('DummyJSON created id $id')));
  } on ApiException catch (e) {
    messenger.showSnackBar(SnackBar(content: Text(e.message)));
  }
}

Future<void> editNote(BuildContext context, Person person) async {
  final cubit = context.read<FavouritesCubit>();
  final controller = TextEditingController(text: person.note);
  final note = await showDialog<String>(
    context: context,
    builder: (context) => AlertDialog(
      title: Text('Note on ${person.firstName}'),
      content: TextField(
        controller: controller,
        autofocus: true,
        maxLines: 3,
        maxLength: 200,
        decoration: const InputDecoration(hintText: 'Write a short note'),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancel'),
        ),
        FilledButton(
          onPressed: () => Navigator.pop(context, controller.text),
          child: const Text('Save'),
        ),
      ],
    ),
  );
  controller.dispose();
  if (note != null) await cubit.updateNote(person.uuid, note);
}

class _Row extends StatelessWidget {
  const _Row(this.icon, this.label, this.value);
  final IconData icon;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) =>
      ListTile(leading: Icon(icon), title: Text(value), subtitle: Text(label));
}
