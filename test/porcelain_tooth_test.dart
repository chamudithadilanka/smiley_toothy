import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:smiley_toothy/custom_widgets/porcelain_tooth.dart';

void main() {
  testWidgets(
    'enamel lightens cyan and preserves the brush, hearts and alpha',
    (tester) async {
      final key = GlobalKey();
      await tester.pumpWidget(
        Center(
          child: RepaintBoundary(
            key: key,
            child: PorcelainTooth(
              child: Row(
                mainAxisSize: MainAxisSize.min,
                textDirection: TextDirection.ltr,
                children: [
                  for (final color in const [
                    Color(0xffb5e4fb),
                    Color(0xff55ce1a),
                    Color(0xffec3657),
                    Colors.transparent,
                  ])
                    SizedBox(
                      width: 25,
                      height: 100,
                      child: ColoredBox(color: color),
                    ),
                ],
              ),
            ),
          ),
        ),
      );
      final boundary =
          key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
      final rgba = await tester.runAsync(() async {
        final image = await boundary.toImage();
        final bytes = await image.toByteData();
        image.dispose();
        return bytes!.buffer.asUint8List();
      });
      List<int> pixel(int x) {
        final start = (50 * 100 + x) * 4;
        return rgba!.sublist(start, start + 4);
      }

      final enamel = pixel(12);
      expect(enamel[0], greaterThan(220));
      expect(enamel[2] - enamel[0], lessThan(26));
      expect(pixel(37)[1], greaterThan(190));
      expect(pixel(37)[0], lessThan(105));
      expect(pixel(62)[0], greaterThan(210));
      expect(pixel(62)[1], lessThan(75));
      expect(pixel(87)[3], 0);
    },
  );
}
