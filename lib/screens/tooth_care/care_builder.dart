import 'dart:async';
import 'package:flutter/material.dart';
import '../../service/tooth_care.dart';
import '../home_screen/widgets/animated_tooth.dart';

extension CompanionMood on ToothCare {
  ToothStatus get mood =>
      plaque >= .62
          ? ToothStatus.sad
          : plaque > 0
          ? ToothStatus.normal
          : ToothStatus.happy;
}

class CareBuilder extends StatefulWidget {
  const CareBuilder({super.key, required this.builder});
  final Widget Function(ToothCare care) builder;

  @override
  State<CareBuilder> createState() => _CareBuilderState();
}

class _CareBuilderState extends State<CareBuilder> {
  late final _changes = ToothCare.changes;
  late final Timer _timer;
  late final AppLifecycleListener _lifecycle;
  @override
  void initState() {
    super.initState();
    _timer = Timer.periodic(const Duration(minutes: 1), (_) => _refresh());
    _lifecycle = AppLifecycleListener(onResume: _refresh);
  }

  void _refresh() {
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    _timer.cancel();
    _lifecycle.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: _changes,
    builder: (_, _) => widget.builder(ToothCare.today()),
  );
}
