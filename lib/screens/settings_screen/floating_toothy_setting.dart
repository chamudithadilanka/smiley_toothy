import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../custom_widgets/routine_page.dart';
import '../../l10n/localization_service.dart';
import '../home_screen/widgets/animated_tooth.dart';

class FloatingToothySetting extends StatefulWidget {
  const FloatingToothySetting({super.key, required this.accent});

  final Color accent;

  @override
  State<FloatingToothySetting> createState() => _FloatingToothySettingState();
}

class _FloatingToothySettingState extends State<FloatingToothySetting> {
  static const _channel = MethodChannel('smiley/brush_alarms');
  AppLifecycleListener? _lifecycle;
  late final _sample = OverlayPortalController();
  Timer? _timeout;
  String? _status;
  bool _requested = false;
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    if (!kIsWeb && defaultTargetPlatform == TargetPlatform.android) {
      _lifecycle = AppLifecycleListener(onResume: _refresh);
      _refresh();
    }
  }

  @override
  void dispose() {
    _timeout?.cancel();
    _lifecycle?.dispose();
    super.dispose();
  }

  Future<void> _refresh() async {
    final enable = _requested;
    _requested = false;
    try {
      var status = await _channel.invokeMethod<String>('bubbleStatus');
      if (!mounted) return;
      if (enable && status == 'off') {
        status = await _channel.invokeMethod<String>('setBubble', true);
      }
      if (mounted) setState(() => _status = status ?? 'unavailable');
    } on MissingPluginException {
      // Hot reload can update Flutter without installing the Android code.
      if (mounted) setState(() => _status = 'update');
    } on PlatformException {
      if (mounted) setState(() => _status = 'unavailable');
    }
  }

  Future<void> _perform(Future<void> Function() action) async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      await action();
    } on PlatformException {
      _requested = false;
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(context.tr('bubble_error'))));
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _toggle(bool value) => _perform(() async {
    final status = await _channel.invokeMethod<String>('setBubble', value);
    if (!mounted) return;
    _status = status;
    if (value && status == 'permission') {
      _requested = true;
      await _channel.invokeMethod<void>('bubblePermission');
    }
  });

  void _dismiss() {
    _timeout?.cancel();
    _sample.hide();
  }

  bool get _nativeAvailable =>
      _status == 'on' || _status == 'off' || _status == 'permission';

  Future<void> _preview() => _perform(() async {
    final hour = DateTime.now().hour;
    if (_nativeAvailable) {
      try {
        await _channel.invokeMethod<void>('previewBubble', {
          'text': context.tr('bubble_0'),
          'night': hour >= 18 || hour < 6,
          'dismiss': context.tr('dismiss'),
        });
        return;
      } on MissingPluginException {
        _status = 'update';
      } on PlatformException {
        // The in-app sample also works if Android rejects a preview window.
      }
    }
    if (!mounted) return;
    _timeout?.cancel();
    _sample.show();
    _timeout = Timer(const Duration(seconds: 7), _dismiss);
  });

  @override
  Widget build(BuildContext context) {
    if (_status == null || _status == 'unsupported') {
      return const SizedBox.shrink();
    }
    final hint = switch (_status) {
      'update' => 'bubble_update',
      'unavailable' => 'bubble_error',
      _ => 'bubble_hint',
    };
    return Padding(
      padding: const EdgeInsets.only(top: 16),
      child: RoutinePanel(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            SwitchListTile.adaptive(
              key: const ValueKey('floating-toothy'),
              secondary: RoutineIcon(Icons.bubble_chart_rounded, widget.accent),
              title: Text(
                context.tr('bubble_title'),
                style: const TextStyle(
                  color: routineInk,
                  fontSize: 15,
                  fontWeight: FontWeight.w700,
                ),
              ),
              activeTrackColor: widget.accent,
              value: _status == 'on',
              onChanged: _busy || !_nativeAvailable ? null : _toggle,
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 18),
              child: Text(
                context.tr(hint),
                style: const TextStyle(
                  color: routineMuted,
                  fontSize: 13,
                  height: 1.45,
                ),
              ),
            ),
            OverlayPortal(
              controller: _sample,
              overlayChildBuilder: (_) => _ToothySample(onClose: _dismiss),
              child: TextButton.icon(
                key: const ValueKey('preview-toothy'),
                onPressed: _busy ? null : _preview,
                style: TextButton.styleFrom(foregroundColor: widget.accent),
                icon: const Icon(Icons.visibility_outlined, size: 18),
                label: Text(context.tr('bubble_preview')),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ToothySample extends StatelessWidget {
  const _ToothySample({required this.onClose});
  final VoidCallback onClose;

  @override
  Widget build(BuildContext context) {
    final hour = DateTime.now().hour;
    final night = hour >= 18 || hour < 6;
    final color = night ? const Color(0xff5337ae) : const Color(0xff1051cc);
    final reduced = MediaQuery.disableAnimationsOf(context);
    return SafeArea(
      minimum: const EdgeInsets.all(8),
      child: Align(
        alignment: const Alignment(1, -.46),
        child: TweenAnimationBuilder<double>(
          tween: Tween(begin: reduced ? 1 : 0, end: 1),
          duration: const Duration(milliseconds: 360),
          curve: Curves.easeOutCubic,
          builder:
              (_, value, child) => Transform.translate(
                offset: Offset(72 * (1 - value), 0),
                child: Opacity(opacity: value, child: child),
              ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Flexible(
                child: Material(
                  elevation: 5,
                  borderRadius: BorderRadius.circular(18),
                  color: color,
                  child: InkWell(
                    borderRadius: BorderRadius.circular(18),
                    onTap: onClose,
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 256),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          IconButton(
                            tooltip: context.tr('dismiss'),
                            icon: const Icon(
                              Icons.close_rounded,
                              color: Colors.white,
                              size: 19,
                            ),
                            onPressed: onClose,
                          ),
                          Flexible(
                            child: Padding(
                              padding: const EdgeInsets.fromLTRB(0, 10, 14, 10),
                              child: Text(
                                context.tr('bubble_0'),
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 14,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 9),
              Badge(
                label: const Text('1'),
                backgroundColor: const Color(0xffff385c),
                child: Container(
                  width: 58,
                  height: 58,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [
                        night
                            ? const Color(0xffdac5ff)
                            : const Color(0xffb6edff),
                        color,
                      ],
                    ),
                    border: Border.all(color: Colors.white, width: 2),
                  ),
                  child: AnimatedTooth(
                    status: ToothStatus.normal,
                    onTap: onClose,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
