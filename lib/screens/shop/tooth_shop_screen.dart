import 'package:flutter/material.dart';
import '../../ads/family_banner.dart';
import '../../service/hive_service.dart';
import '../../service/tooth_rewards.dart';
import '../../color_theme/profile_look.dart';
import '../../color_theme/smile_palette.dart';
import '../../l10n/localization_service.dart';
import '../../custom_widgets/tooth_outfit.dart';
import '../register_screen/register_screen.dart';
import '../home_screen/widgets/tooth_shop_icon.dart';
import '../daily_strike_screen/daily_streak_builder.dart';

const _ink = Color(0xff20254b);
const _sub = Color(0xff656987);
String _title(Enum value) => localization.t('pet_${value.name}');
String _level(Growth stage) =>
    localization.format('pet_level', {'n': stage.index + 1});
Duration _motion(BuildContext c) =>
    MediaQuery.disableAnimationsOf(c)
        ? Duration.zero
        : const Duration(milliseconds: 280);

class ShopLink extends StatelessWidget {
  const ShopLink({super.key, required this.look});
  final ProfileLook look;
  @override
  Widget build(BuildContext context) {
    final state = ToothRewards.read();
    final color = state.theme.accent(look);
    return Material(
      elevation: 2,
      shadowColor: Colors.black26,
      color: Colors.white,
      shape: const StadiumBorder(),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        key: const ValueKey('open-shop'),
        onTap:
            () => Navigator.of(
              context,
            ).push(MaterialPageRoute(builder: (_) => const ToothShopScreen())),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
          child: Row(
            children: [
              Badge(
                isLabelVisible: state.hasGift,
                backgroundColor: const Color(0xffff485c),
                child: const SizedBox(
                  width: 42,
                  height: 34,
                  child: ToothShopIcon(),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Wrap(
                  alignment: WrapAlignment.spaceBetween,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  spacing: 8,
                  children: [
                    Text(
                      context.tr('pet_shop'),
                      style: TextStyle(
                        color: color,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    Text(
                      _level(state.stage),
                      style: const TextStyle(
                        color: _sub,
                        fontWeight: FontWeight.w600,
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 10),
              _Coins(state.coins),
              Icon(Icons.chevron_right_rounded, color: color, size: 20),
            ],
          ),
        ),
      ),
    );
  }
}

class _Coins extends StatelessWidget {
  const _Coins(this.count, {this.plus = false});
  final int count;
  final bool plus;
  @override
  Widget build(BuildContext context) => Semantics(
    label: '${context.tr("pet_coins")} $count',
    excludeSemantics: true,
    child: Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
      decoration: BoxDecoration(
        color: const Color(0xfffff2c8),
        borderRadius: BorderRadius.circular(24),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 19,
            height: 19,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              border: Border.all(color: const Color(0xfff89d11), width: 1.5),
              gradient: const LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [Color(0xffffe578), Color(0xffffab15)],
              ),
            ),
            child: const Icon(
              Icons.star_rounded,
              color: Color(0xffad5900),
              size: 15,
            ),
          ),
          const SizedBox(width: 4),
          AnimatedSwitcher(
            duration: _motion(context),
            child: Text(
              '${plus ? "+" : ""}$count',
              key: ValueKey(count),
              style: const TextStyle(
                color: Color(0xff753f00),
                fontSize: 14,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
        ],
      ),
    ),
  );
}

class ToothShopScreen extends StatefulWidget {
  const ToothShopScreen({super.key});
  @override
  State<ToothShopScreen> createState() => _ToothShopScreenState();
}

class _ToothShopScreenState extends State<ToothShopScreen> {
  int tab = 0;
  final _reward = AccessoryReward();
  late final _selection = SelectionAd(accessoryReward: _reward);
  bool busy = false;
  late final changes = HivService.profileChanges;
  ProfileLook get look => ProfileLook.from(HivService.getUser()?.gender);
  String get asset => avatarAssetForIndex(HivService.getAvatarIndex());

  @override
  void dispose() {
    _reward.dispose();
    super.dispose();
  }

  Future<void> _save(Future<bool> Function() write, String message) async {
    if (busy) return;
    final afterSave = _selection.onTap(context);
    setState(() => busy = true);
    try {
      if (!await write()) return;
      if (mounted) afterSave();
    } catch (_) {
      message = localization.t('save_failed');
    } finally {
      if (mounted) setState(() => busy = false);
    }
    if (mounted) {
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(
            content: Text(message),
            behavior: SnackBarBehavior.floating,
            duration: const Duration(milliseconds: 1500),
          ),
        );
    }
  }

  Widget _portrait(
    Headwear hat,
    Growth stage,
    double size, {
    bool showStars = true,
  }) => SizedBox.square(
    dimension: size,
    child: PetStyle(
      hat: hat,
      stage: stage,
      child: ToothOutfit(
        look: look,
        asset: asset,
        reserveHatSpace: true,
        showEvolutionStars: showStars,
      ),
    ),
  );

  Future<void> _preview(Enum item) async {
    final purchase = !ToothRewards.read().owns(item);
    if (purchase && item is Headwear) _reward.preload();
    String? feedback;
    final confirmed = await showModalBottomSheet<bool>(
      context: context,
      showDragHandle: true,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: Colors.white,
      constraints: const BoxConstraints(maxWidth: 480),
      builder:
          (ctx) => StatefulBuilder(
            builder: (ctx, refresh) {
              final state = ToothRewards.read();
              final hat = item is Headwear ? item : state.hat;
              final theme = item is SmileTheme ? item : state.theme;
              final price = state.owns(item) ? 0 : ToothRewards.price(item);
              final need = price - state.coins;
              final active = state.wearing(item);
              Future<void> earn() async {
                String result;
                try {
                  await ToothRewards.creditAccessoryAd();
                  result = localization.format('pet_ad_earned', {
                    'n': ToothRewards.accessoryAdCoins,
                  });
                } catch (_) {
                  result = localization.t('save_failed');
                }
                if (ctx.mounted) refresh(() => feedback = result);
              }

              return SafeArea(
                top: false,
                child: SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Center(
                        child: Text(
                          ctx.tr('pet_preview'),
                          style: const TextStyle(
                            color: _sub,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                      const SizedBox(height: 10),
                      DecoratedBox(
                        decoration: BoxDecoration(
                          gradient: theme.dashboard(look),
                          borderRadius: BorderRadius.circular(24),
                        ),
                        child: Center(
                          child: Padding(
                            padding: const EdgeInsets.all(12),
                            child: _portrait(
                              hat,
                              state.stage,
                              152,
                              showStars: item is! Headwear,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 14),
                      Wrap(
                        alignment: WrapAlignment.center,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        spacing: 12,
                        runSpacing: 6,
                        children: [
                          Text(
                            _title(item),
                            style: const TextStyle(
                              fontWeight: FontWeight.w800,
                              fontSize: 21,
                              color: _ink,
                            ),
                          ),
                          if (price > 0) _Coins(price),
                        ],
                      ),
                      if (item is SmileTheme)
                        Padding(
                          padding: const EdgeInsets.only(top: 8),
                          child: Text(
                            ctx.tr('pet_themeHint'),
                            textAlign: TextAlign.center,
                            style: const TextStyle(color: _sub),
                          ),
                        ),
                      if (need > 0 && item is Headwear) ...[
                        const SizedBox(height: 16),
                        Row(
                          children: [
                            const Icon(
                              Icons.monetization_on_rounded,
                              color: Color(0xffe7940d),
                              size: 20,
                            ),
                            const SizedBox(width: 7),
                            Expanded(
                              child: Text(
                                ctx.tr('pet_coins'),
                                style: const TextStyle(
                                  color: _ink,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                            Text(
                              '${state.coins} / $price',
                              style: const TextStyle(
                                color: _ink,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 6),
                        TweenAnimationBuilder<double>(
                          tween: Tween(
                            begin: 0,
                            end: (state.coins / price).clamp(0.0, 1.0),
                          ),
                          duration:
                              MediaQuery.disableAnimationsOf(ctx)
                                  ? Duration.zero
                                  : const Duration(milliseconds: 460),
                          curve: Curves.easeOutCubic,
                          builder:
                              (_, value, _) => LinearProgressIndicator(
                                key: const ValueKey('shop-savings'),
                                value: value,
                                color: theme.accent(look),
                                backgroundColor: theme
                                    .accent(look)
                                    .withValues(alpha: .12),
                                borderRadius: BorderRadius.circular(8),
                                minHeight: 8,
                              ),
                        ),
                        const SizedBox(height: 10),
                        Text(
                          ctx.tr('pet_hint'),
                          textAlign: TextAlign.center,
                          style: const TextStyle(fontSize: 13, color: _sub),
                        ),
                      ],
                      if (item is Headwear && price > 0)
                        ListenableBuilder(
                          listenable: _reward,
                          builder: (context, _) {
                            if (feedback != null) {
                              return Padding(
                                padding: const EdgeInsets.only(top: 12),
                                child: Text(
                                  feedback!,
                                  textAlign: TextAlign.center,
                                  style: const TextStyle(
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              );
                            }
                            if (!_reward.ready && !_reward.loading) {
                              return const SizedBox.shrink();
                            }
                            return Padding(
                              padding: const EdgeInsets.only(top: 10),
                              child: OutlinedButton.icon(
                                key: const ValueKey('shop-accessory-reward'),
                                style: OutlinedButton.styleFrom(
                                  foregroundColor: theme.accent(look),
                                  side: BorderSide(color: theme.accent(look)),
                                  minimumSize: const Size(0, 48),
                                ),
                                onPressed:
                                    _reward.ready
                                        ? () => _reward.show(ctx, earn)
                                        : null,
                                icon:
                                    _reward.loading
                                        ? const SizedBox.square(
                                          dimension: 18,
                                          child: CircularProgressIndicator(
                                            strokeWidth: 2,
                                          ),
                                        )
                                        : const Icon(
                                          Icons.ondemand_video_rounded,
                                        ),
                                label: Text(
                                  localization.format('pet_watch_ad', {
                                    'n': ToothRewards.accessoryAdCoins,
                                  }),
                                  textAlign: TextAlign.center,
                                ),
                              ),
                            );
                          },
                        ),
                      const SizedBox(height: 16),
                      FilledButton(
                        key: const ValueKey('shop-confirm'),
                        style: FilledButton.styleFrom(
                          backgroundColor: theme.accent(look),
                          minimumSize: const Size(0, 52),
                        ),
                        onPressed:
                            active || need > 0
                                ? null
                                : () => Navigator.pop(ctx, true),
                        child: SelectionLabel(
                          enabled: !active && need <= 0,
                          child: Text(
                            need > 0
                                ? localization.format('pet_need', {'n': need})
                                : ctx.tr(
                                  active
                                      ? 'pet_active'
                                      : price > 0
                                      ? 'pet_buy'
                                      : item is Headwear
                                      ? 'pet_wear'
                                      : 'pet_apply',
                                ),
                            textAlign: TextAlign.center,
                          ),
                        ),
                      ),
                      TextButton(
                        onPressed: () => Navigator.pop(ctx),
                        child: Text(ctx.tr('cancel')),
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
    );
    if (mounted && confirmed == true) {
      await _save(
        () => ToothRewards.equip(item, purchase: purchase),
        '${_title(item)} · ${context.tr("pet_active")}',
      );
    }
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: changes,
    builder: (context, _) {
      final state = ToothRewards.read();
      final color = state.theme.accent(look);
      final items = tab == 0 ? Headwear.values : SmileTheme.values;
      final next = state.stage.next;
      return Scaffold(
        backgroundColor: const Color(0xfff6f6fc),
        bottomNavigationBar: FamilyBanner(
          placement: AdPlacement.shop,
          selection: _selection,
        ),
        appBar: AppBar(
          title: Text(
            context.tr('pet_shop'),
            style: const TextStyle(fontSize: 19, fontWeight: FontWeight.w800),
          ),
          backgroundColor: state.theme.colors(look).first,
          foregroundColor: Colors.white,
          surfaceTintColor: Colors.transparent,
          actions: [
            Padding(
              padding: const EdgeInsets.only(right: 14),
              child: _Coins(state.coins),
            ),
          ],
        ),
        body: SafeArea(
          top: false,
          child: SingleChildScrollView(
            padding: const EdgeInsets.only(bottom: 30),
            child: Column(
              children: [
                AnimatedContainer(
                  duration: _motion(context),
                  width: double.infinity,
                  decoration: BoxDecoration(
                    gradient: state.theme.dashboard(look),
                    borderRadius: const BorderRadius.vertical(
                      bottom: Radius.circular(32),
                    ),
                  ),
                  child: Center(
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 540),
                      child: Padding(
                        padding: const EdgeInsets.fromLTRB(14, 10, 16, 24),
                        child: Row(
                          children: [
                            Flexible(
                              flex: 4,
                              child: AnimatedSwitcher(
                                duration: _motion(context),
                                transitionBuilder:
                                    (child, a) =>
                                        ScaleTransition(scale: a, child: child),
                                child: Container(
                                  key: ValueKey((state.hat, state.stage)),
                                  padding: const EdgeInsets.all(9),
                                  decoration: BoxDecoration(
                                    shape: BoxShape.circle,
                                    color: Colors.white24,
                                    border: Border.all(
                                      color: Colors.white54,
                                      width: 2,
                                    ),
                                  ),
                                  child: AspectRatio(
                                    aspectRatio: 1,
                                    child: _portrait(
                                      state.hat,
                                      state.stage,
                                      125,
                                    ),
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(width: 14),
                            Expanded(
                              flex: 6,
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    '${_level(state.stage)}  •  ${state.xp} XP',
                                    style: const TextStyle(
                                      color: Colors.white,
                                      fontSize: 13,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                  Text(
                                    _title(state.stage),
                                    style: const TextStyle(
                                      color: Colors.white,
                                      fontSize: 22,
                                      fontWeight: FontWeight.w800,
                                    ),
                                  ),
                                  const SizedBox(height: 10),
                                  ClipRRect(
                                    borderRadius: BorderRadius.circular(8),
                                    child: LinearProgressIndicator(
                                      minHeight: 8,
                                      color: const Color(0xffffdd66),
                                      backgroundColor: Colors.white30,
                                      value:
                                          next == null
                                              ? 1
                                              : (state.xp - state.stage.xp) /
                                                  (next.xp - state.stage.xp),
                                    ),
                                  ),
                                  const SizedBox(height: 8),
                                  Text(
                                    next == null
                                        ? context.tr('pet_max')
                                        : localization.format('pet_next', {
                                          'n': next.xp - state.xp,
                                          'stage': _title(next),
                                        }),
                                    style: const TextStyle(
                                      color: Colors.white,
                                      fontSize: 12,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
                ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 560),
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            for (final (i, key)
                                in [
                                  'pet_hats',
                                  'pet_themes',
                                  'pet_rewards',
                                ].indexed)
                              Expanded(
                                child: Semantics(
                                  selected: i == tab,
                                  child: TextButton(
                                    key: ValueKey(key),
                                    onPressed: () => setState(() => tab = i),
                                    style: TextButton.styleFrom(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 3,
                                        vertical: 12,
                                      ),
                                      foregroundColor:
                                          tab == i ? Colors.white : _sub,
                                      backgroundColor:
                                          tab == i ? color : Colors.transparent,
                                      shape: RoundedRectangleBorder(
                                        borderRadius: BorderRadius.circular(15),
                                      ),
                                    ),
                                    child: Column(
                                      children: [
                                        Badge(
                                          isLabelVisible:
                                              i == 2 && state.hasGift,
                                          child: Icon(
                                            [
                                              Icons.checkroom_rounded,
                                              Icons.palette_rounded,
                                              Icons.card_giftcard_rounded,
                                            ][i],
                                            size: 22,
                                          ),
                                        ),
                                        const SizedBox(height: 4),
                                        Text(
                                          context.tr(key),
                                          style: const TextStyle(
                                            fontSize: 12,
                                            fontWeight: FontWeight.w700,
                                          ),
                                          textAlign: TextAlign.center,
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              ),
                          ],
                        ),
                        const SizedBox(height: 14),
                        if (tab == 2)
                          ..._rewards(context, state, color)
                        else
                          LayoutBuilder(
                            builder: (context, c) {
                              final width = (c.maxWidth - 12) / 2;
                              return Wrap(
                                spacing: 12,
                                runSpacing: 12,
                                children: [
                                  for (final item in items)
                                    SizedBox(
                                      width: width,
                                      child: _tile(item, state, color),
                                    ),
                                ],
                              );
                            },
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
    },
  );
  Widget _tile(Enum item, ToothRewards state, Color color) {
    final active = state.wearing(item);
    final owned = state.owns(item);
    return Material(
      color: Colors.white,
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(22),
        side: BorderSide(
          width: 2,
          color: active ? color : const Color(0xffebebf4),
        ),
      ),
      child: InkWell(
        key: ValueKey('shop-${item.name}'),
        onTap: busy ? null : () => _preview(item),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(9, 9, 9, 12),
          child: Column(
            children: [
              Container(
                width: double.infinity,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(16),
                  color:
                      item is SmileTheme ? null : color.withValues(alpha: .08),
                  gradient: item is SmileTheme ? item.dashboard(look) : null,
                ),
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    Padding(
                      padding: const EdgeInsets.all(8),
                      child: _portrait(
                        item is Headwear ? item : state.hat,
                        state.stage,
                        84,
                        showStars: item is! Headwear,
                      ),
                    ),
                    if (active)
                      Positioned(
                        top: 6,
                        right: 6,
                        child: CircleAvatar(
                          radius: 10,
                          backgroundColor: color,
                          child: const Icon(
                            Icons.check,
                            color: Colors.white,
                            size: 16,
                          ),
                        ),
                      ),
                  ],
                ),
              ),
              const SizedBox(height: 10),
              Text(
                _title(item),
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontWeight: FontWeight.w700,
                  color: _ink,
                ),
              ),
              const SizedBox(height: 6),
              if (owned)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 5),
                  child: Text(
                    context.tr(active ? 'pet_active' : 'pet_unlocked'),
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 13,
                      color: active ? color : _sub,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                )
              else
                _Coins(ToothRewards.price(item)),
            ],
          ),
        ),
      ),
    );
  }

  List<Widget> _rewards(BuildContext context, ToothRewards state, Color color) {
    const heading = TextStyle(
      fontWeight: FontWeight.w800,
      color: _ink,
      fontSize: 17,
    );
    return [
      Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: const Color(0xfffff2cb),
          borderRadius: BorderRadius.circular(20),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Wrap(
              spacing: 10,
              runSpacing: 6,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                const Icon(Icons.redeem_rounded, color: Color(0xffb35e00)),
                Text(context.tr('pet_daily'), style: heading),
                DailyStreakBuilder(
                  builder:
                      (c, day, _) => Text(
                        localization.format('pet_today', {
                          'n': day.todayReward,
                        }),
                        style: const TextStyle(
                          color: Color(0xff904900),
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                ),
              ],
            ),
            const SizedBox(height: 6),
            Text(
              context.tr('pet_hint'),
              style: const TextStyle(fontSize: 13, color: _ink),
            ),
          ],
        ),
      ),
      const SizedBox(height: 20),
      Text(context.tr('pet_evolution'), style: heading),
      const SizedBox(height: 10),
      Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          for (final stage in Growth.values)
            Expanded(
              child: Container(
                padding: const EdgeInsets.symmetric(vertical: 9),
                decoration: BoxDecoration(
                  color:
                      state.stage == stage
                          ? color.withValues(alpha: .12)
                          : null,
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Column(
                  children: [
                    Opacity(
                      opacity: stage.xp > state.xp ? .53 : 1,
                      child: _portrait(state.hat, stage, 64),
                    ),
                    Text(
                      _title(stage),
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        color: _ink,
                        fontSize: 11,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    Text(
                      '${stage.xp} XP',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: color,
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
              ),
            ),
        ],
      ),
      const SizedBox(height: 20),
      Text(context.tr('achievements'), style: heading),
      for (final t in Trophy.values)
        Container(
          padding: const EdgeInsets.all(14),
          margin: const EdgeInsets.only(top: 10),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(20),
            color: Colors.white,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Icon(
                    Icons.emoji_events_rounded,
                    color:
                        t.progress(state) >= t.target
                            ? const Color(0xffec9311)
                            : _sub,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      _title(t),
                      style: const TextStyle(
                        color: _ink,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Wrap(
                spacing: 12,
                runSpacing: 6,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  _Coins(t.coins, plus: true),
                  if (state.ready(t))
                    FilledButton(
                      key: ValueKey('claim-${t.name}'),
                      style: FilledButton.styleFrom(backgroundColor: color),
                      onPressed:
                          busy
                              ? null
                              : () => _save(
                                () => ToothRewards.claim(t),
                                '${context.tr("pet_claimed")} · +${t.coins} ${context.tr("pet_coins")}',
                              ),
                      child: SelectionLabel(
                        child: Text(context.tr('pet_claim')),
                      ),
                    )
                  else if (state.claimed.contains(t.name))
                    Text(
                      '✓ ${context.tr("pet_claimed")}',
                      style: const TextStyle(
                        color: Color(0xff00765b),
                        fontWeight: FontWeight.bold,
                      ),
                    )
                  else
                    Text(
                      '${t.progress(state)} / ${t.target}',
                      style: const TextStyle(
                        color: _sub,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                ],
              ),
              if (t.progress(state) < t.target)
                Padding(
                  padding: const EdgeInsets.only(top: 10),
                  child: LinearProgressIndicator(
                    value: t.progress(state) / t.target,
                    color: color,
                    backgroundColor: color.withValues(alpha: .12),
                  ),
                ),
            ],
          ),
        ),
    ];
  }
}
