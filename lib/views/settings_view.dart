import 'package:flutter/material.dart';

class SettingsView extends StatelessWidget {
  const SettingsView({super.key});

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Icon(Icons.settings_outlined, size: 64, color: Colors.grey.shade300),
        const SizedBox(height: 16),
        Text(
          'Settings View',
          style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold, color: Colors.grey.shade400),
        ),
      ],
    );
  }
}
