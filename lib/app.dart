import 'package:flutter/material.dart';

/// Root widget. Theme and routing will be wired in from `core/theme`
/// and `core/routing` once views exist.
class HiddenCairoApp extends StatelessWidget {
  const HiddenCairoApp({super.key});

  @override
  Widget build(BuildContext context) {
    return const MaterialApp(
      title: 'Hidden Cairo',
      debugShowCheckedModeBanner: false,
      // No screens yet — views will be added during feature development.
      home: SizedBox.shrink(),
    );
  }
}
