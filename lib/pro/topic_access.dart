import 'package:flutter/material.dart';

import '../app/scope.dart';
import '../data/categories.dart';
import 'paywall.dart';
import 'pro.dart';

/// Can the user use this topic right now? Free topics and everything during Pro / the free month: yes.
/// A free user may keep ONE exam topic of their choice (the first one they pick; switching waits a week).
/// Anything else opens the Pro screen. Returns true when the topic may be used.
Future<bool> openTopic(BuildContext context, QuizCategory c) async {
  final store = context.store;
  if (store.topicOpen(c.id)) return true;
  if (!categoryFreeChoice(c.id)) return requirePro(context, '${c.name} is a Pro topic');

  final current = store.freeTopic;
  if (current == null) {
    final ok = await showDialog<bool>(
      context: context,
      builder: (d) => AlertDialog(
        title: Text('Make ${c.name} your free topic?'),
        content: Text(
          'The free plan includes one exam topic of your choice. You can switch it after $kFreeTopicSwitchDays days.',
          style: const TextStyle(height: 1.4),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(d, false), child: const Text('Not now')),
          FilledButton(onPressed: () => Navigator.pop(d, true), child: const Text('Yes')),
        ],
      ),
    );
    if (ok != true) return false;
    await store.setFreeTopic(c.id);
    return true;
  }
  final wait = store.freeTopicSwitchIn;
  if (wait > 0) {
    if (context.mounted) {
      openPro(
        context,
        reason: 'Your free topic is ${categoryById(current).name}. You can switch in $wait day${wait == 1 ? '' : 's'}.',
      );
    }
    return false;
  }
  if (!context.mounted) return false;
  final ok = await showDialog<bool>(
    context: context,
    builder: (d) => AlertDialog(
      title: const Text('Switch your free topic?'),
      content: Text(
        'Free plan includes one exam topic. Switch from ${categoryById(current).name} to ${c.name}? '
        'You can switch again after $kFreeTopicSwitchDays days.',
        style: const TextStyle(height: 1.4),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(d, false), child: const Text('Cancel')),
        FilledButton(onPressed: () => Navigator.pop(d, true), child: const Text('Switch')),
      ],
    ),
  );
  if (ok != true) return false;
  await store.setFreeTopic(c.id);
  return true;
}
