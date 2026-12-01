import 'package:flutter/material.dart';

import '../app/scope.dart';
import '../pro/paywall.dart';
import '../pro/pro.dart';
import 'app_picker.dart';
import 'parent_pin.dart';
import 'home.dart';

class AppsScreen extends StatefulWidget {
  const AppsScreen({super.key, required this.status});
  final ProtectionStatus status;

  @override
  State<AppsScreen> createState() => _AppsScreenState();
}

class _AppsScreenState extends State<AppsScreen> {
  late Set<String> _sel = Set.of(widget.status.locked);

  @override
  void initState() {
    super.initState();
    // Changing locked apps needs the parent PIN when one is set.
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      if (!await askPin(context, reason: 'Changing locked apps needs the parent PIN', always: true) && mounted) {
        Navigator.pop(context);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text('Locked apps (${_sel.length})'),
      ),
      body: AppPickerList(
        selected: _sel,
        limit: context.store.hasPro ? null : kFreeAppLimit,
        onLimit: () => openPro(context, reason: 'Free plan locks up to $kFreeAppLimit apps'),
        onChanged: (s) {
          setState(() => _sel = s);
          widget.status.setLocked(s);
        },
      ),
    );
  }
}
