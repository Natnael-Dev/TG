import 'package:flutter/material.dart';

/// Simulated call UI; no audio or video is transmitted.
class CallScreen extends StatelessWidget {
  const CallScreen({super.key, required this.contactId, this.video = false});
  final String contactId;
  final bool video;
  @override
  Widget build(BuildContext context) => const Scaffold();
}
