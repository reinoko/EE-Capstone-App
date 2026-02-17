import 'package:flutter/material.dart';

class HistoryView extends StatelessWidget {
  const HistoryView({super.key});

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Icon(Icons.history, size: 64, color: Colors.grey.shade300),
        const SizedBox(height: 16),
        Text(
          'History View',
          style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold, color: Colors.grey.shade400),
        ),
      ],
    );
  }
}
