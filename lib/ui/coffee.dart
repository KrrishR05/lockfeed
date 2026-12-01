import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';


const kBuyMeACoffeeUrl = 'https://buymeacoffee.com/nihalrodge';
const kCoffeeYellow = Color(0xFFFFDD00);
const kCoffeeInk = Color(0xFF0D0C22);

Future<bool> openCoffeePage() =>
    launchUrl(Uri.parse(kBuyMeACoffeeUrl), mode: LaunchMode.externalApplication);

/// Yellow "Buy me a coffee" button in Buy Me a Coffee's own colours.
class CoffeeButton extends StatelessWidget {
  const CoffeeButton({super.key, this.onPressed, this.label = 'Buy me a coffee', this.compact = false});
  final VoidCallback? onPressed;
  final String label;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final style = FilledButton.styleFrom(
      backgroundColor: kCoffeeYellow,
      foregroundColor: kCoffeeInk,
      minimumSize: compact ? const Size(0, 38) : const Size.fromHeight(54),
      padding: compact ? const EdgeInsets.symmetric(horizontal: 14) : null,
      textStyle: TextStyle(fontSize: compact ? 13.5 : 16, fontWeight: FontWeight.w700),
    );
    return FilledButton.icon(
      style: style,
      onPressed: onPressed ?? openCoffeePage,
      icon: Icon(Icons.local_cafe_rounded, size: compact ? 18 : 22),
      label: Text(label),
    );
  }
}
