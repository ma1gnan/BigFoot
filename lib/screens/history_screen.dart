import 'package:flutter/material.dart';

class HistoryScreen extends StatelessWidget {
  const HistoryScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return const Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.bar_chart, size: 80),
          SizedBox(height: 16),
          Text('History & Insights', style: TextStyle(fontSize: 24)),
          Text('View hikes, achievements and recommendations.'),
        ],
      ),
    );
  }
}
