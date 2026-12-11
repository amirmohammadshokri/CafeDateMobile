import 'package:flutter/material.dart';
import '../../../app/theme/app_theme.dart';
import 'cafe_logo.dart';

class AuthFrame extends StatelessWidget {
  const AuthFrame({super.key, required this.title, required this.subtitle, required this.child});
  final String title;
  final String subtitle;
  final Widget child;
  @override
  Widget build(BuildContext context) => Scaffold(
    body: SafeArea(child: Center(child: SingleChildScrollView(
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 36),
      child: ConstrainedBox(constraints: const BoxConstraints(maxWidth: 430), child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          const Center(child: CafeLogo(size: 76)),
          const SizedBox(height: 16),
          const Text('کافه‌دیت', textAlign: TextAlign.center,
            style: TextStyle(color: CafeColors.accent, fontSize: 30, fontWeight: FontWeight.w800)),
          const SizedBox(height: 8),
          const Text('آدم مناسب، قرار مناسب', textAlign: TextAlign.center,
            style: TextStyle(color: CafeColors.muted, fontSize: 13)),
          const SizedBox(height: 52),
          Text(title, style: const TextStyle(fontSize: 24, fontWeight: FontWeight.bold)),
          const SizedBox(height: 8),
          Text(subtitle, style: const TextStyle(color: CafeColors.muted, height: 1.7)),
          const SizedBox(height: 28),
          Container(padding: const EdgeInsets.all(20), decoration: BoxDecoration(
            color: CafeColors.surface, borderRadius: BorderRadius.circular(24)), child: child),
        ],
      )),
    ))),
  );
}
