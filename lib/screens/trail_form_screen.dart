import 'package:flutter/material.dart';

class TrailFormScreen extends StatelessWidget {
  const TrailFormScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return const Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.add_location_alt, size: 80),
          SizedBox(height: 16),
          Text('Add or Edit Trail', style: TextStyle(fontSize: 24)),
          Text('Create and manage your trails.'),
        ],
      ),
    );
  }
}
