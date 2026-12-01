import 'package:flutter/material.dart';

import '../app/native.dart';
import '../app/theme.dart';
import 'widgets.dart';

/// Extra steps for phones that block or kill background apps (Xiaomi/Redmi/POCO, Oppo,
/// Realme, OnePlus, Vivo). Without these the lock can appear only sometimes.
/// The service is switched on but not running. Restarting it fixes it now; the phone setup
/// steps stop it happening again.
Future<void> showLockStopped(BuildContext context) =>
    showPhoneSetup(context, stopped: true);

Future<void> showPhoneSetup(
  BuildContext context, {
  bool stopped = false,
}) async {
  final info = await Native.oemInfo();
  if (!context.mounted) return;
  final brand = info['brand'] as String? ?? 'Your phone';
  final xiaomi = info['xiaomi'] == true;
  final oem =
      info['needsGuide'] ==
      true; // Xiaomi, Oppo/realme/OnePlus, Vivo: they have an Autostart switch
  final popupOk = info['popupAllowed'] as bool?;
  final autostartOk = info['autostartAllowed'] as bool?;
  final batteryOk = info['batteryOk'] == true;
  await showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    builder: (sheet) {
      // Counted per build: the sheet redraws (keyboard, resume), and the numbers must restart at 1.
      var n = 0;
      return SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(22, 0, 22, 16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                stopped
                    ? 'Restart the lock'
                    : 'Make the lock reliable on $brand',
                style: sheet.tt.headlineSmall,
              ),
              const SizedBox(height: 8),
              Text(
                stopped
                    ? '$brand stopped LockFeed in the background, so locked apps open without a quiz. '
                          'Step 1 fixes it now. The other steps stop it from happening again.'
                    : '$brand phones save battery by stopping apps in the background. Turn these on so the '
                          'quiz shows up every time.',
                style: TextStyle(color: sheet.lf.muted, height: 1.4),
              ),
              const SizedBox(height: 16),
              if (stopped)
                SetupStep(
                  n: ++n,
                  title: 'Check LockFeed’s two switches',
                  body:
                      'Usage access and Display over other apps must both be on for LockFeed. Then open LockFeed again.',
                  button: 'Open',
                  onTap: () => Native.openAccessibilitySettings(),
                ),
              if (xiaomi)
                SetupStep(
                  n: ++n,
                  title:
                      'Display pop-up windows while running in the background',
                  body:
                      'Other permissions → allow it. This is the main reason the lock skips on Redmi/POCO.',
                  done: popupOk == true,
                  button: 'Open permission',
                  onTap: () => Native.openOem('popup'),
                ),
              if (oem)
                SetupStep(
                  n: ++n,
                  title: 'Autostart',
                  body: xiaomi
                      ? 'Allow LockFeed to start by itself. Without it, Redmi/POCO stops the lock when you clear recent apps.'
                      : 'Allow LockFeed to start by itself. Without it, $brand can stop the lock when you clear recent apps.',
                  done: autostartOk == true,
                  button: 'Open Autostart',
                  onTap: () => Native.openOem('autostart'),
                ),
              SetupStep(
                n: ++n,
                title: 'Battery: No restrictions',
                body:
                    'Set LockFeed’s battery saver to “No restrictions” / “Unrestricted”.',
                done: batteryOk,
                button: 'Open battery settings',
                onTap: () => Native.openOem('battery'),
              ),
              SetupStep(
                n: ++n,
                title: 'Lock LockFeed in Recents',
                body:
                    'Open Recents, long-press (or swipe down on) LockFeed and tap the lock icon so cleaning doesn’t close it.',
              ),
              const SizedBox(height: 8),
              Text(
                'Even if a screen is blocked, LockFeed now covers the locked app with its own screen, so it stays locked.',
                style: TextStyle(
                  color: sheet.lf.muted,
                  fontSize: 12.5,
                  height: 1.4,
                ),
              ),
            ],
          ),
        ),
      );
    },
  );
}

class SetupStep extends StatelessWidget {
  const SetupStep({
    super.key,
    required this.n,
    required this.title,
    required this.body,
    this.button,
    this.onTap,
    this.done = false,
    this.footer,
  });
  final int n;
  final Widget? footer;
  final String title, body;
  final String? button;
  final VoidCallback? onTap;
  final bool done;

  @override
  Widget build(BuildContext context) {
    final lf = context.lf;
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Panel(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                CircleAvatar(
                  radius: 13,
                  backgroundColor: done ? lf.success : kYellow,
                  child: done
                      ? const Icon(
                          Icons.check_rounded,
                          size: 16,
                          color: Colors.white,
                        )
                      : Text(
                          '$n',
                          style: const TextStyle(
                            fontWeight: FontWeight.w800,
                            color: kInk,
                            fontSize: 13,
                          ),
                        ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    title,
                    style: const TextStyle(fontWeight: FontWeight.w700),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 6),
            Text(body, style: TextStyle(color: lf.muted, height: 1.35)),
            ?footer,
            if (button != null) ...[
              const SizedBox(height: 10),
              OutlinedButton(onPressed: onTap, child: Text(button!)),
            ],
          ],
        ),
      ),
    );
  }
}
