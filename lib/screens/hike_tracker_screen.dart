import 'package:flutter/material.dart';

class HikeTrackerScreen extends StatelessWidget {
  const HikeTrackerScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return const Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.directions_walk, size: 80),
          SizedBox(height: 16),
          Text('Hike Tracker', style: TextStyle(fontSize: 24)),
          Text('Record your outdoor adventures.'),
        ],
      ),
    );
  }
}
