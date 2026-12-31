import 'package:flutter/material.dart';
import 'package:hive/hive.dart';

import '../color_theme/profile_look.dart';
import '../color_theme/smile_palette.dart';
import '../screens/register_screen/register_screen.dart';
import '../service/hive_service.dart';
import '../service/tooth_rewards.dart';
import 'tooth_outfit.dart';

const routineInk = Color(0xff192947);
const routineMuted = Color(0xff566583);

class RoutinePalette {
  RoutinePalette()
    : this.forProfile(
        ProfileLook.from(
          Hive.isBoxOpen('userBox') ? HivService.getUser()?.gender : null,
        ),
        ToothRewards.read(),
      );

  RoutinePalette.forProfile(this.look, this.rewards);

  final ProfileLook look;
  final ToothRewards rewards;
  Color get accent => rewards.theme.accent(look);
  Color get paper => Color.lerp(Colors.white, accent, .045)!;
  LinearGradient get gradient {
    final colors = rewards.theme.colors(look);
    return LinearGradient(
      begin: Alignment.topLeft,
      end: Alignment.bottomRight,
      colors: [colors.first, Color.lerp(colors.first, colors[1], .76)!],
    );
  }

  Widget avatar(double size) => Container(
    height: size,
    width: size,
    decoration: BoxDecoration(
      shape: BoxShape.circle,
      gradient: LinearGradient(
        colors: look.avatar,
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
      ),
      border: Border.all(color: Colors.white, width: 2),
    ),
    child: PetStyle(
      hat: rewards.hat,
      stage: rewards.stage,
      child: ToothOutfit(
        look: look,
        asset: avatarAssetForIndex(HivService.getAvatarIndex()),
      ),
    ),
  );
}

class RoutinePage extends StatelessWidget {
  const RoutinePage({
    super.key,
    required this.palette,
    required this.title,
    required this.summary,
    required this.children,
    this.bottomNavigationBar,
  });
  final RoutinePalette palette;
  final String title;
  final Widget summary;
  final List<Widget> children;
  final Widget? bottomNavigationBar;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: palette.paper,
      bottomNavigationBar: bottomNavigationBar,
      body: SingleChildScrollView(
        child: Column(
          children: [
            Container(
              width: double.infinity,
              clipBehavior: Clip.antiAlias,
              decoration: BoxDecoration(
                gradient: palette.gradient,
                borderRadius: const BorderRadius.vertical(
                  bottom: Radius.circular(32),
                ),
              ),
              child: Stack(
                children: [
                  for (final offset in [
                    const Offset(-48, -76),
                    const Offset(-102, 26),
                  ])
                    Positioned(
                      top: offset.dy,
                      right: offset.dx,
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          border: Border.all(
                            width: 34,
                            color: Colors.white.withValues(alpha: .055),
                          ),
                        ),
                        child: const SizedBox.square(dimension: 206),
                      ),
                    ),
                  SafeArea(
                    bottom: false,
                    child: Center(
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 620),
                        child: Padding(
                          padding: const EdgeInsets.fromLTRB(12, 10, 12, 22),
                          child: Column(
                            children: [
                              Row(
                                children: [
                                  BackButton(
                                    color: Colors.white,
                                    style: IconButton.styleFrom(
                                      backgroundColor: Colors.white.withValues(
                                        alpha: .16,
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 12),
                                  Expanded(
                                    child: Text(
                                      title,
                                      style: const TextStyle(
                                        color: Colors.white,
                                        fontSize: 21,
                                        fontWeight: FontWeight.w800,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 16),
                              Padding(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 10,
                                ),
                                child: summary,
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            SafeArea(
              top: false,
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 620),
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: children,
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class RoutinePanel extends StatelessWidget {
  const RoutinePanel({super.key, required this.child});
  final Widget child;
  @override
  Widget build(BuildContext context) => Material(
    color: Colors.white,
    shadowColor: const Color(0x26183665),
    elevation: 3,
    borderRadius: BorderRadius.circular(22),
    clipBehavior: Clip.antiAlias,
    child: child,
  );
}

class RoutineIcon extends StatelessWidget {
  const RoutineIcon(this.icon, this.color, {super.key});
  final IconData icon;
  final Color color;
  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(9),
    decoration: BoxDecoration(
      color: color.withValues(alpha: .11),
      borderRadius: BorderRadius.circular(13),
    ),
    child: Icon(icon, color: color, size: 22),
  );
}

Future<T?> showRoutineSheet<T>({
  required BuildContext context,
  required RoutinePalette palette,
  required String title,
  required Widget leading,
  required WidgetBuilder builder,
}) => showModalBottomSheet<T>(
  context: context,
  backgroundColor: Colors.white,
  barrierColor: const Color(0x850b1836),
  showDragHandle: false,
  clipBehavior: Clip.antiAlias,
  shape: const RoundedRectangleBorder(
    borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
  ),
  constraints: const BoxConstraints(maxWidth: 520),
  sheetAnimationStyle:
      MediaQuery.disableAnimationsOf(context)
          ? AnimationStyle.noAnimation
          : null,
  useSafeArea: true,
  isScrollControlled: true,
  builder: (context) {
    return SafeArea(
      top: false,
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            DecoratedBox(
              decoration: BoxDecoration(gradient: palette.gradient),
              child: Padding(
                padding: const EdgeInsets.fromLTRB(18, 10, 12, 16),
                child: Column(
                  children: [
                    Container(
                      height: 4,
                      width: 38,
                      decoration: const ShapeDecoration(
                        shape: StadiumBorder(),
                        color: Colors.white54,
                      ),
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        ExcludeSemantics(child: leading),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Semantics(
                            header: true,
                            child: Text(
                              title,
                              style: const TextStyle(
                                fontWeight: FontWeight.w800,
                                color: Colors.white,
                                fontSize: 19,
                              ),
                            ),
                          ),
                        ),
                        CloseButton(
                          color: Colors.white,
                          style: IconButton.styleFrom(
                            backgroundColor: Colors.white.withValues(
                              alpha: .16,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
            builder(context),
          ],
        ),
      ),
    );
  },
);
