import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../app/theme.dart';
import 'coffee.dart';
import 'onboarding.dart';
import 'settings_screen.dart';
import 'widgets.dart';

class SupportScreen extends StatelessWidget {
  const SupportScreen({super.key});

  Future<void> _open(BuildContext context, String url) async {
    final ok = await launchUrl(Uri.parse(url), mode: LaunchMode.externalApplication);
    if (!ok && context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Couldn’t open the link.')));
    }
  }

  @override
  Widget build(BuildContext context) {
    final lf = context.lf;
    return Scaffold(
      appBar: AppBar(title: const Text('Support the developer')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
        children: [
          const Center(child: LogoMark(size: 96)),
          const SizedBox(height: 12),
          Text('Free. No ads. No tracking.', textAlign: TextAlign.center, style: context.tt.headlineSmall),
          const SizedBox(height: 8),
          Text(
            'LockFeed is made by an independent developer. If it helped you scroll less and learn more, '
            'you can buy them a coffee. Every feature stays free either way.',
            textAlign: TextAlign.center,
            style: TextStyle(color: lf.muted, height: 1.45),
          ),
          const SizedBox(height: 28),
          const CoffeeButton(),
          const SizedBox(height: 10),
          Text('Opens buymeacoffee.com in your browser.',
              textAlign: TextAlign.center, style: TextStyle(color: lf.muted, fontSize: 12)),
          const SizedBox(height: 28),
          Text('Other ways to help', style: context.tt.titleMedium),
          const SizedBox(height: 10),
          Panel(
            onTap: () => _open(context, kPlayStoreUrl),
            child: Row(
              children: [
                Icon(Icons.star_rounded, color: lf.warm),
                const SizedBox(width: 12),
                const Expanded(child: Text('Rate LockFeed on Google Play', style: TextStyle(fontWeight: FontWeight.w600))),
                Icon(Icons.chevron_right_rounded, color: lf.muted),
              ],
            ),
          ),
          const SizedBox(height: 8),
          Panel(
            onTap: () => _open(context, kPlayStoreUrl),
            child: Row(
              children: [
                Icon(Icons.mail_outline_rounded, color: context.cs.primary),
                const SizedBox(width: 12),
                const Expanded(child: Text('Leave a review with your ideas', style: TextStyle(fontWeight: FontWeight.w600))),
                Icon(Icons.chevron_right_rounded, color: lf.muted),
              ],
            ),
          ),
          const SizedBox(height: 8),
          Panel(
            child: Row(
              children: [
                const Icon(Icons.favorite_rounded, color: Color(0xFFEC4899)),
                const SizedBox(width: 12),
                Expanded(
                  child: Text('Tell a friend who scrolls too much',
                      style: TextStyle(color: lf.text, fontWeight: FontWeight.w600)),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
