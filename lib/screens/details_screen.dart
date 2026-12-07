import 'package:flutter/material.dart';

import '../models/person.dart';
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
      appBar: AppBar(title: Text(person.fullName)),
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
        ],
      ),
    );
  }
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
