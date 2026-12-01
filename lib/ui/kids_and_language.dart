import 'package:flutter/material.dart';

import '../app/scope.dart';
import '../app/theme.dart';
import '../data/states.dart';
import '../data/vocab.dart';
import 'app_picker.dart';
import 'home.dart';
import 'kids_setup.dart';
import 'onboarding.dart';
import 'widgets.dart';

/// Pick the state for the "State PSC" topic. Returns true if one is set afterwards.
Future<bool> pickState(BuildContext context) async {
  final store = context.store;
  final picked = await showModalBottomSheet<String>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    showDragHandle: true,
    builder: (sheet) => ConstrainedBox(
      constraints: BoxConstraints(maxHeight: MediaQuery.sizeOf(sheet).height * 0.8),
      child: SafeArea(
        top: false,
        child: ListView(
          shrinkWrap: true,
          padding: const EdgeInsets.only(bottom: 12),
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 0, 24, 4),
              child: Text('Which state are you preparing for?', style: sheet.tt.headlineSmall),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 0, 24, 12),
              child: Text('Questions on its history, places, culture and institutions.',
                  style: TextStyle(color: sheet.lf.muted, fontSize: 13)),
            ),
            for (final (code, name) in kStates)
              ListTile(
                title: Text(name, style: const TextStyle(fontWeight: FontWeight.w600)),
                trailing: Icon(
                  store.homeState == code ? Icons.check_circle_rounded : Icons.radio_button_unchecked_rounded,
                  color: store.homeState == code ? sheet.cs.primary : sheet.lf.muted,
                ),
                onTap: () => Navigator.pop(sheet, code),
              ),
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 8, 24, 0),
              child: Text('Your state is not listed yet? Pick the nearest one; more states are coming.',
                  style: TextStyle(color: sheet.lf.muted, fontSize: 12.5)),
            ),
          ],
        ),
      ),
    ),
  );
  if (picked != null) await store.setHomeState(picked);
  return store.homeState != null;
}

/// Pick which language the "Learn a Language" topic teaches.
Future<void> pickLanguage(BuildContext context) async {
  final store = context.store;
  // Scrollable and height-limited so every language is reachable on small screens.
  final picked = await showModalBottomSheet<String>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    showDragHandle: true,
    builder: (sheet) => ConstrainedBox(
      constraints: BoxConstraints(maxHeight: MediaQuery.sizeOf(sheet).height * 0.8),
      child: SafeArea(
        top: false,
        child: ListView(
          shrinkWrap: true,
          padding: const EdgeInsets.only(bottom: 12),
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 0, 24, 12),
              child: Text('Which language do you want to learn?', style: sheet.tt.headlineSmall),
            ),
            for (final l in kLanguages)
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
                child: Panel(
                  flat: true,
                  onTap: () => Navigator.pop(sheet, l.code),
                  color: store.learnLang == l.code ? sheet.lf.accentSoft : null,
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                  child: Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(l.name, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 16)),
                            const SizedBox(height: 2),
                            Text('${l.words.length} everyday words and phrases',
                                style: TextStyle(color: sheet.lf.muted, fontSize: 13)),
                          ],
                        ),
                      ),
                      Icon(
                        store.learnLang == l.code ? Icons.check_circle_rounded : Icons.radio_button_unchecked_rounded,
                        color: store.learnLang == l.code ? sheet.cs.primary : sheet.lf.muted,
                      ),
                    ],
                  ),
                ),
              ),
          ],
        ),
      ),
    ),
  );
  if (picked != null) {
    await store.setLearnLang(picked);
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Now learning ${languageByCode(picked).name}')),
      );
    }
  }
}

/// Kids mode from Settings or Home: the guided setup first time (free users may walk through it and
/// are asked for Pro at the end), the settings screen once it is on.
Future<void> openKidsMode(BuildContext context, ProtectionStatus status) => openKidsSetup(context, status);

/// Choose games for kids: they always ask a kids' question before opening.
class KidsModeScreen extends StatelessWidget {
  const KidsModeScreen({super.key, required this.status});
  final ProtectionStatus status;

  @override
  Widget build(BuildContext context) {
    final store = context.store;
    return Scaffold(
      appBar: AppBar(title: const Text('Kids mode')),
      body: ListenableBuilder(
        listenable: store,
        builder: (context, _) => AppPickerList(
          selected: store.kidApps,
          onChanged: (s) async {
            await store.setKidApps(s);
            // Kids' apps must be locked for the puzzle to appear.
            await status.setLocked({...status.locked, ...s});
          },
          header: Padding(
            padding: const EdgeInsets.fromLTRB(20, 4, 20, 8),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Pick the games your child plays. Each time they open one, they answer a kids’ question '
                  'first: animals, India, space, English, science and maths. Learning before playing.',
                  style: TextStyle(color: context.lf.muted, height: 1.4),
                ),
                const SizedBox(height: 12),
                TextFormField(
                  initialValue: store.kidName,
                  textCapitalization: TextCapitalization.words,
                  maxLength: 20,
                  decoration: const InputDecoration(labelText: 'Child’s first name', counterText: ''),
                  onChanged: store.setKidName,
                ),
                const SizedBox(height: 14),
                Text('Level', style: context.tt.titleMedium),
                const SizedBox(height: 8),
                SegmentedButton<int>(
                  showSelectedIcon: false,
                  segments: const [
                    ButtonSegment(value: 0, label: Text('Ages 3–4')),
                    ButtonSegment(value: 1, label: Text('Ages 5–7')),
                    ButtonSegment(value: 2, label: Text('Ages 8–11')),
                  ],
                  selected: {store.kidLevel},
                  onSelectionChanged: (v) => store.setKidLevel(v.first),
                ),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Also show questions in Hindi', style: TextStyle(fontWeight: FontWeight.w600)),
                  subtitle: const Text('For picture questions'),
                  value: store.kidHindi,
                  onChanged: store.setKidHindi,
                ),
                Text('Ask again after', style: context.tt.titleMedium),
                const SizedBox(height: 8),
                KidMinutesPicker(value: store.kidMinutes, onChanged: store.setKidMinutes),
                const SizedBox(height: 14),
                Panel(
                  color: context.lf.accentSoft,
                  child: Row(
                    children: [
                      const LogoMark(size: 36),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text('${store.kidApps.length} kids’ app${store.kidApps.length == 1 ? '' : 's'} selected',
                            style: const TextStyle(fontWeight: FontWeight.w600)),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
