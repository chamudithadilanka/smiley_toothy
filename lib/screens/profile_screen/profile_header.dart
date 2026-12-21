part of 'profile_screen.dart';

class _Header extends StatefulWidget {
  const _Header({required this.user, required this.onAvatar});
  final UserModel? user;
  final VoidCallback onAvatar;

  @override
  State<_Header> createState() => _HeaderState();
}

class _HeaderState extends State<_Header> with SingleTickerProviderStateMixin {
  late final _clock = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 8),
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.disableAnimationsOf(context) ||
        !TickerMode.valuesOf(context).enabled) {
      _clock.reset();
    } else if (!_clock.isAnimating) {
      _clock.repeat();
    }
  }

  @override
  void dispose() {
    _clock.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final user = widget.user;
    final t = localization.t;
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light.copyWith(
        statusBarColor: Colors.transparent,
      ),
      child: Container(
        width: double.infinity,
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [Color(0xff114fc8), Color(0xff1775ed), Color(0xff1b93ee)],
          ),
          borderRadius: BorderRadius.vertical(bottom: Radius.circular(36)),
        ),
        child: SafeArea(
          bottom: false,
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(8, 6, 8, 4),
                child: Row(
                  children: [
                    SizedBox(
                      width: 48,
                      child:
                          ModalRoute.of(context)?.canPop == true
                              ? const BackButton(color: Colors.white)
                              : null,
                    ),
                    Expanded(
                      child: Semantics(
                        header: true,
                        child: Text(
                          t('my_profile'),
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            fontWeight: FontWeight.w700,
                            fontSize: 19,
                            color: Colors.white,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 48, height: 48),
                  ],
                ),
              ),
              if (user != null) ...[
                _avatar(context),
                const SizedBox(height: 10),
              ],
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 24),
                child: Text(
                  user?.fullName.trim() ?? t('no_profile'),
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontSize: 23,
                    fontWeight: FontWeight.w700,
                    color: Colors.white,
                  ),
                ),
              ),
              if (user != null) ...[
                const SizedBox(height: 5),
                Semantics(
                  label: t('account_status'),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: const Color(0x4410328a),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(
                          Icons.check_circle_rounded,
                          color: Color(0xff93ffdc),
                          size: 16,
                        ),
                        const SizedBox(width: 5),
                        Flexible(
                          child: Text(
                            t('active'),
                            style: const TextStyle(
                              fontSize: 13,
                              color: Colors.white,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
              const SizedBox(height: 20),
            ],
          ),
        ),
      ),
    );
  }

  Widget _avatar(BuildContext context) {
    final asset = avatarAssetForIndex(HivService.getAvatarIndex());
    final status =
        ToothStatus.values.where((s) => s.asset == asset).firstOrNull;
    return SizedBox(
      width: 256,
      height: 128,
      child: Stack(
        alignment: Alignment.center,
        children: [
          for (final (x, y, size) in const [
            (-1.0, -0.6, 19.0),
            (-0.68, 0.52, 11.0),
            (0.74, -0.72, 13.0),
            (0.98, 0.33, 23.0),
          ])
            Align(
              alignment: Alignment(x, y),
              child: AnimatedBuilder(
                animation: _clock,
                child: Icon(
                  Icons.auto_awesome_rounded,
                  size: size,
                  color: size > 15 ? const Color(0xffffe48a) : Colors.white70,
                ),
                builder:
                    (_, child) => Transform.scale(
                      scale:
                          1 +
                          0.23 * math.sin(_clock.value * 4 * math.pi + x * 5),
                      child: child,
                    ),
              ),
            ),
          Semantics(
            button: true,
            label: localization.t('choose_avatar'),
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: widget.onAvatar,
              child: Stack(
                children: [
                  Container(
                    width: 126,
                    height: 126,
                    padding: const EdgeInsets.all(9),
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      border: Border.all(color: Colors.white, width: 3),
                      gradient: const LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [Color(0xffd1f3ff), Color(0xff83bdff)],
                      ),
                      boxShadow: const [
                        BoxShadow(
                          color: Color(0x44103391),
                          blurRadius: 20,
                          offset: Offset(0, 8),
                        ),
                        BoxShadow(color: Color(0x38ffffff), spreadRadius: 5),
                      ],
                    ),
                    child: RepaintBoundary(
                      child: AnimatedBuilder(
                        animation: _clock,
                        builder:
                            (_, child) => Transform.translate(
                              offset: Offset(
                                0,
                                3.5 * math.sin(4 * math.pi * _clock.value),
                              ),
                              child: child,
                            ),
                        child: AnimatedSwitcher(
                          duration: _motion(context, 340),
                          transitionBuilder:
                              (child, animation) => FadeTransition(
                                opacity: animation,
                                child: ScaleTransition(
                                  scale: Tween(
                                    begin: 0.8,
                                    end: 1.0,
                                  ).animate(animation),
                                  child: child,
                                ),
                              ),
                          child: SizedBox.expand(
                            key: ValueKey(asset),
                            child:
                                status == null
                                    ? Image.asset(
                                      asset,
                                      fit: BoxFit.contain,
                                      excludeFromSemantics: true,
                                    )
                                    : Transform.scale(
                                      scale:
                                          status == ToothStatus.happy
                                              ? 1.28
                                              : 1,
                                      child: ToothFace(
                                        status: status,
                                        clock: _clock,
                                      ),
                                    ),
                          ),
                        ),
                      ),
                    ),
                  ),
                  Positioned(
                    right: 0,
                    bottom: 0,
                    child: Container(
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color: const Color(0xffffda5f),
                        shape: BoxShape.circle,
                        border: Border.all(color: Colors.white, width: 2),
                      ),
                      child: const Icon(
                        Icons.edit_rounded,
                        color: _ink,
                        size: 18,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
