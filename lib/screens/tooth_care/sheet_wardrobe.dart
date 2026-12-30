import 'package:flutter/material.dart';
import '../../ads/family_banner.dart';

import '../../l10n/localization_service.dart';
import '../../service/tooth_rewards.dart';
import 'bedtime_scene.dart';

class SheetWardrobe extends StatelessWidget {
  const SheetWardrobe({super.key});

  @override
  Widget build(BuildContext context) => Semantics(
    label: context.tr('bed_sheets'),
    button: true,
    child: GestureDetector(
      key: const ValueKey('sheet-wardrobe'),
      behavior: HitTestBehavior.opaque,
      onTap:
          () => showDialog<void>(
            context: context,
            barrierColor: const Color(0x990e0939),
            builder:
                (_) => const PickerWithBanner(
                  placement: AdPlacement.sheets,
                  child: _SheetPicker(),
                ),
          ),
      child: const RepaintBoundary(child: CustomPaint(painter: _Cupboard())),
    ),
  );
}

class _SheetPicker extends StatefulWidget {
  const _SheetPicker();

  @override
  State<_SheetPicker> createState() => _SheetPickerState();
}

class _SheetPickerState extends State<_SheetPicker> {
  static const purple = Color(0xff583db7);
  static const ink = Color(0xff30245e);
  final changes = ToothRewards.changes;
  BedSheet selected = ToothRewards.read().sheet;
  bool saving = false, failed = false;

  Future<void> _apply(bool purchase) async {
    if (saving) return;
    final afterSave = PickerWithBanner.of(context).onTap(context);
    setState(() => saving = true);
    try {
      final applied = await ToothRewards.equip(selected, purchase: purchase);
      if (!mounted) return;
      if (applied || ToothRewards.read().sheet == selected) {
        if (applied) afterSave();
        if (ModalRoute.isCurrentOf(context) == true) Navigator.pop(context);
        return;
      }
    } catch (_) {
      if (!mounted) return;
      failed = true;
    }
    setState(() => saving = false);
  }

  Widget _coins(int value) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      const Icon(
        Icons.monetization_on_rounded,
        color: Color(0xffffa020),
        size: 19,
      ),
      const SizedBox(width: 3),
      Text(
        '$value',
        style: const TextStyle(
          color: Color(0xff814010),
          fontWeight: FontWeight.w800,
        ),
      ),
    ],
  );

  Widget _choice(BedSheet sheet, ToothRewards rewards) {
    final chosen = selected == sheet;
    final active = sheet == rewards.sheet;
    return Expanded(
      child: Semantics(
        button: true,
        selected: chosen,
        child: GestureDetector(
          key: ValueKey('sheet-${sheet.name}'),
          onTap:
              saving
                  ? null
                  : () => setState(() {
                    selected = sheet;
                    failed = false;
                  }),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 180),
            padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 4),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(18),
              border: Border.all(
                color: chosen ? purple : const Color(0xffe7e2fb),
                width: 2,
              ),
              color: chosen ? const Color(0xffefeaff) : Colors.white,
            ),
            child: Column(
              children: [
                AspectRatio(
                  aspectRatio: 2.5,
                  child: CustomPaint(painter: SheetPreview(sheet)),
                ),
                const SizedBox(height: 6),
                Text(
                  context.tr('sheet_${sheet.name}'),
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                    color: ink,
                  ),
                ),
                const SizedBox(height: 3),
                if (rewards.owns(sheet))
                  Text(
                    context.tr(active ? 'pet_active' : 'pet_unlocked'),
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 13,
                      color: active ? const Color(0xff007f6a) : purple,
                      fontWeight: FontWeight.w600,
                    ),
                  )
                else
                  _coins(sheet.price),
              ],
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: changes,
    builder: (context, _) {
      final rewards = ToothRewards.read();
      final owned = rewards.owns(selected);
      final active = selected == rewards.sheet;
      final missing = owned ? 0 : selected.price - rewards.coins;
      final action =
          missing > 0
              ? localization.format('pet_need', {'n': missing})
              : context.tr(
                active
                    ? 'pet_active'
                    : owned
                    ? 'pet_wear'
                    : 'pet_buy',
              );
      return Dialog(
        backgroundColor: const Color(0xfff9f7ff),
        insetPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 18),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(28)),
        clipBehavior: Clip.antiAlias,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 410),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                padding: const EdgeInsets.fromLTRB(18, 12, 4, 12),
                decoration: const BoxDecoration(
                  gradient: LinearGradient(
                    colors: [Color(0xff403487), Color(0xff8350d9)],
                  ),
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        context.tr('bed_sheets'),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontWeight: FontWeight.w800,
                          fontSize: 20,
                          color: Colors.white,
                        ),
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 9,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: _coins(rewards.coins),
                    ),
                    const CloseButton(color: Colors.white),
                  ],
                ),
              ),
              Flexible(
                child: SingleChildScrollView(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(14, 16, 14, 16),
                    child: Column(
                      children: [
                        for (var i = 0; i < BedSheet.values.length; i += 2) ...[
                          Row(
                            children: [
                              _choice(BedSheet.values[i], rewards),
                              const SizedBox(width: 10),
                              if (i + 1 < BedSheet.values.length)
                                _choice(BedSheet.values[i + 1], rewards)
                              else
                                const Spacer(),
                            ],
                          ),
                          const SizedBox(height: 12),
                        ],
                        if (failed)
                          Text(
                            context.tr('save_failed'),
                            style: const TextStyle(color: Colors.red),
                          ),
                        FilledButton(
                          key: const ValueKey('apply-sheet'),
                          style: FilledButton.styleFrom(
                            backgroundColor: purple,
                            disabledBackgroundColor: const Color(0xffe8e4fa),
                            disabledForegroundColor: ink,
                            minimumSize: const Size(double.infinity, 50),
                          ),
                          onPressed:
                              saving || active || missing > 0
                                  ? null
                                  : () => _apply(!owned),
                          child: Wrap(
                            alignment: WrapAlignment.center,
                            crossAxisAlignment: WrapCrossAlignment.center,
                            spacing: 8,
                            children: [
                              if (active)
                                const Icon(
                                  Icons.check_circle_rounded,
                                  size: 19,
                                ),
                              SelectionLabel(
                                enabled: !active && missing <= 0,
                                child: Text(
                                  action,
                                  textAlign: TextAlign.center,
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ),
                              if (!owned && missing <= 0)
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 7,
                                    vertical: 2,
                                  ),
                                  decoration: BoxDecoration(
                                    color: Colors.white,
                                    borderRadius: BorderRadius.circular(20),
                                  ),
                                  child: _coins(selected.price),
                                ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      );
    },
  );
}

class _Cupboard extends CustomPainter {
  const _Cupboard();

  @override
  void paint(Canvas c, Size size) {
    // A little arched linen press, with folded quilts behind the glass.
    c.scale(size.width / 96, size.height / 165);
    Paint fill(int color) => Paint()..color = Color(color);
    void panel(
      double x,
      double y,
      double w,
      double h,
      double radius,
      int top,
      int bottom,
    ) {
      final rect = Rect.fromLTWH(x, y, w, h);
      c.drawRRect(
        RRect.fromRectAndRadius(rect, Radius.circular(radius)),
        Paint()
          ..shader = LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Color(top), Color(bottom)],
          ).createShader(rect),
      );
    }

    // The cabinet hangs above the bed on a rounded wooden ledge.
    panel(4, 22, 92, 143, 12, 0x66271c59, 0x88271c59);
    panel(0, 145, 96, 13, 6, 0xffffd895, 0xffcc6b46);
    panel(4, 19, 88, 131, 10, 0xffffce86, 0xffad5059);
    panel(5, 15, 86, 130, 10, 0xfffff6ce, 0xffffa963);
    panel(8, 25, 80, 88, 8, 0xffc57267, 0xffe58d66);
    for (final x in [10.0, 49.0]) {
      panel(x, 26, 37, 85, 6, 0xfffffaf0, 0xffffd397);
      panel(x + 4, 30, 29, 62, 9, 0xff482b74, 0xff9970c8);
      const colors = [
        0xff86e5fa,
        0xffff88af,
        0xffae9aff,
        0xffffcf61,
        0xff52dbc9,
      ];
      for (int i = 0; i < 5; i++) {
        final y = 79.0 - i * 10;
        final color = colors[(i + (x == 10 ? 0 : 2)) % 5];
        panel(x + 6, y, 25, 9, 4, 0xfffff7f9, color);
        panel(x + 8, y + 4, 16, 3, 2, color, color);
      }
      panel(x + 7, 33, 5, 52, 3, 0x70ffffff, 0x10ffffff);
      final knob = Offset(x == 10 ? 38 : 58, 100);
      c.drawCircle(knob, 6, fill(0xffcf7856));
      c.drawCircle(knob.translate(0, -2), 5, fill(0xffffb633));
      c.drawCircle(knob.translate(-1, -4), 2, fill(0xfffff4a3));
    }
    panel(9, 115, 78, 26, 7, 0xffb55353, 0xffae5257);
    panel(10, 115, 76, 23, 7, 0xfffff8d7, 0xffffbe72);
    panel(35, 122, 26, 8, 4, 0xfff89e36, 0xffc75546);
    panel(36, 122, 24, 4, 2, 0xffffef96, 0xffffba39);
    final arch =
        Path()
          ..moveTo(7, 24)
          ..quadraticBezierTo(48, -13, 89, 24)
          ..close();
    c.drawPath(arch, fill(0xffffd280));
    panel(0, 16, 96, 11, 6, 0xffffefb8, 0xfff4864d);
    c.drawCircle(const Offset(48, 15), 13, fill(0xfffff3be));
    c.drawPath(
      Path()
        ..moveTo(48, 23)
        ..cubicTo(27, 9, 46, 4, 48, 12)
        ..cubicTo(50, 4, 69, 9, 48, 23),
      fill(0xffed527c),
    );
  }

  @override
  bool shouldRepaint(_Cupboard old) => false;
}
