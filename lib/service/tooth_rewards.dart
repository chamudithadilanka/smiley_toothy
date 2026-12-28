import 'package:flutter/foundation.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'daily_checkin_service.dart';
import 'player_store.dart';

enum Headwear {
  original(0),
  cap(0),
  bow(0),
  crown(10),
  flower(15),
  wizard(30),
  halo(50),
  kitten(80),
  berry(110),
  panda(150),
  headphones(210),
  bunny(280),
  pirate(360),
  dragon(500);

  const Headwear(this.price);
  final int price;
}

enum SmileTheme {
  original(0),
  lagoon(20),
  sunset(35),
  galaxy(60);

  const SmileTheme(this.price);
  final int price;
}

enum Growth {
  seed(0),
  sparkle(25),
  wings(70),
  radiant(160);

  const Growth(this.xp);
  final int xp;
  Growth? get next => this == values.last ? null : values[index + 1];
}

enum Trophy {
  welcome(1, 5),
  firstWash(1, 10),
  collector(3, 20),
  streak(7, 30),
  expert(10, 40);

  const Trophy(this.target, this.coins);
  final int target, coins;
  int progress(ToothRewards state) => switch (this) {
    welcome || streak => state.best,
    firstWash || expert => state.washes,
    collector => state.owned.length,
  };
}

/// Daily streak points remain a lifetime total. Spending never reduces XP.
/// All inventory, equipment and charges for a transaction share one Hive write.
class ToothRewards {
  ToothRewards._(this._data, this.washes, this.daily, this.best);
  static const washCoins = 5;
  static Box get _box => Hive.box('settingsBox');
  static String get _shop => playerKey('toothStore');
  static String get _washes => playerKey('toothWashes');
  static Listenable get changes => Listenable.merge([
    DailyCheckInService.changes,
    _box.listenable(keys: [_shop, _washes]),
  ]);

  static ToothRewards read() => ToothRewards._(
    Map<String, dynamic>.from(_box.get(_shop) as Map? ?? const {}),
    _box.get(_washes, defaultValue: 0) as int,
    DailyCheckInService.getTotalRewards(),
    DailyCheckInService.best,
  );

  final Map<String, dynamic> _data;
  final int washes, daily, best;
  late final Set<String> owned = Set.unmodifiable(
    (_data['owned'] as List? ?? const []).whereType<String>(),
  );
  late final Set<String> claimed = Set.unmodifiable(
    (_data['claimed'] as List? ?? const []).whereType<String>(),
  );
  // The old 'plain' (no hat) selection also falls back to Original.
  Headwear get hat =>
      Headwear.values
          .where((h) => h.name == _data['hat'] && owns(h))
          .firstOrNull ??
      Headwear.original;
  SmileTheme get theme =>
      SmileTheme.values
          .where((t) => t.name == _data['theme'] && owns(t))
          .firstOrNull ??
      SmileTheme.original;
  int get xp => daily + washes * washCoins;
  int get coins =>
      xp + (_data['bonus'] as int? ?? 0) - (_data['spent'] as int? ?? 0);
  Growth get stage => Growth.values.lastWhere((stage) => xp >= stage.xp);
  bool ready(Trophy t) =>
      !claimed.contains(t.name) && t.progress(this) >= t.target;
  bool get hasGift => Trophy.values.any(ready);

  static int price(Enum item) => switch (item) {
    Headwear h => h.price,
    SmileTheme t => t.price,
    _ => throw ArgumentError.value(item),
  };
  static String _id(Enum item) =>
      '${item is Headwear ? "hat" : "theme"}.${item.name}';
  bool owns(Enum item) => price(item) == 0 || owned.contains(_id(item));
  bool wearing(Enum item) => item == hat || item == theme;

  // Capture the latest state synchronously. Hive publishes the new values
  // before the first await, including for two taps in the same frame.
  static Future<bool> equip(Enum item, {bool purchase = false}) async {
    final state = read();
    if (state.wearing(item)) return false;
    final cost = state.owns(item) ? 0 : price(item);
    if (cost > state.coins || (cost > 0 && !purchase)) return false;
    await _box.put(_shop, {
      ...state._data,
      (item is Headwear ? 'hat' : 'theme'): item.name,
      if (cost > 0) 'spent': (state._data['spent'] as int? ?? 0) + cost,
      if (cost > 0) 'owned': [...state.owned, _id(item)],
    });
    return true;
  }

  static Future<bool> claim(Trophy trophy) async {
    final state = read();
    if (!state.ready(trophy)) return false;
    await _box.put(_shop, {
      ...state._data,
      'claimed': [...state.claimed, trophy.name],
      'bonus': (state._data['bonus'] as int? ?? 0) + trophy.coins,
    });
    return true;
  }

  /// Included in the same write as the existing routine's wash timestamp.
  static Map<String, int> get washCredit => {_washes: read().washes + 1};
}
