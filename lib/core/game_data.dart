import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// A single permanent upgrade definition.
class UpgradeDef {
  const UpgradeDef({
    required this.id,
    required this.title,
    required this.description,
    required this.maxLevel,
    required this.baseCost,
    required this.costGrowth,
    required this.perLevel,
    required this.suffix,
  });

  final String id;
  final String title;
  final String description;
  final int maxLevel;
  final int baseCost;
  final double costGrowth;
  final double perLevel; // shown increment per level
  final String suffix;
}

/// A cosmetic coin skin.
class CoinSkin {
  const CoinSkin(this.id, this.name, this.asset, this.price);
  final int id;
  final String name;
  final String asset;
  final int price;
}

/// A zone / location.
class ZoneDef {
  const ZoneDef({
    required this.id,
    required this.name,
    required this.background,
    required this.unlockDistance,
    required this.speedScale,
    required this.densityScale,
    required this.tint,
  });

  final int id;
  final String name;
  final String background;
  final int unlockDistance;
  final double speedScale;
  final double densityScale;
  final int tint; // ARGB
}

/// An achievement definition with a predicate evaluated on stats.
class AchievementDef {
  const AchievementDef(this.id, this.title, this.description, this.check);
  final String id;
  final String title;
  final String description;
  final bool Function(GameData d) check;
}

class GameData extends ChangeNotifier {
  GameData._();
  static final GameData instance = GameData._();

  late SharedPreferences _prefs;
  bool _loaded = false;
  bool get loaded => _loaded;

  // ---- Currency & progression ----
  int coins = 0;
  int highDistance = 0;

  // ---- Stats ----
  int totalRuns = 0;
  int totalCoinsCollected = 0;
  int totalDistanceTravelled = 0;
  int bestStreak = 0;
  int totalBursts = 0;

  // ---- Settings ----
  bool soundOn = true;
  bool musicOn = true;

  // ---- Profile ----
  String playerName = 'Player';
  String? avatarPath;

  // ---- Cosmetics ----
  int selectedSkin = 0;
  Set<int> unlockedSkins = {0};

  // ---- Upgrades ----
  Map<String, int> upgradeLevels = {};

  // ---- Achievements ----
  Set<String> unlockedAchievements = {};

  // ================= Definitions =================
  static const List<UpgradeDef> upgrades = [
    UpgradeDef(
      id: 'maxCharge',
      title: 'Lucky Capacity',
      description: 'Lower Lucky Charge needed for Lucky Burst.',
      maxLevel: 6,
      baseCost: 120,
      costGrowth: 1.55,
      perLevel: 6,
      suffix: '%',
    ),
    UpgradeDef(
      id: 'burstDuration',
      title: 'Burst Duration',
      description: 'Extend how long Lucky Burst lasts.',
      maxLevel: 6,
      baseCost: 150,
      costGrowth: 1.6,
      perLevel: 0.5,
      suffix: 's',
    ),
    UpgradeDef(
      id: 'magnetPower',
      title: 'Magnet Power',
      description: 'Increase coin attraction radius.',
      maxLevel: 6,
      baseCost: 100,
      costGrowth: 1.5,
      perLevel: 10,
      suffix: '%',
    ),
    UpgradeDef(
      id: 'startEnergy',
      title: 'Start Energy',
      description: 'Begin each run with more Lucky Charge.',
      maxLevel: 5,
      baseCost: 90,
      costGrowth: 1.5,
      perLevel: 8,
      suffix: '%',
    ),
    UpgradeDef(
      id: 'coinValue',
      title: 'Coin Value',
      description: 'Every collected coin is worth more.',
      maxLevel: 8,
      baseCost: 110,
      costGrowth: 1.5,
      perLevel: 8,
      suffix: '%',
    ),
    UpgradeDef(
      id: 'shieldPower',
      title: 'Shield Power',
      description: 'Extend the protective shield from the R symbol.',
      maxLevel: 5,
      baseCost: 130,
      costGrowth: 1.55,
      perLevel: 12,
      suffix: '%',
    ),
    UpgradeDef(
      id: 'startStreak',
      title: 'Head Start',
      description: 'Start each run with bonus Spark Streak.',
      maxLevel: 5,
      baseCost: 80,
      costGrowth: 1.5,
      perLevel: 1,
      suffix: '',
    ),
  ];

  static const List<CoinSkin> skins = [
    CoinSkin(0, 'Classic R', 'assets/Lucky_Spark_gameplay_assets/Main_Golden_Coin_asset.webp', 0),
    CoinSkin(1, 'Lucky Clover', 'assets/Lucky_Spark_gameplay_assets/Alternate_Golden_Coin_asset.webp', 400),
  ];

  static const List<ZoneDef> zones = [
    ZoneDef(
      id: 0,
      name: 'Neon Garden',
      background: 'assets/Lucky_Spark_gameplay_assets/Neon_Garden_Background_asset.webp',
      unlockDistance: 0,
      speedScale: 1.0,
      densityScale: 1.0,
      tint: 0xFF39FF88,
    ),
    ZoneDef(
      id: 1,
      name: 'Ruby Circuit',
      background: 'assets/Lucky_Spark_gameplay_assets/Ruby_Circuit_Background_asset.webp',
      unlockDistance: 500,
      speedScale: 1.18,
      densityScale: 1.15,
      tint: 0xFFFF3DDA,
    ),
    ZoneDef(
      id: 2,
      name: 'Star District',
      background: 'assets/Lucky_Spark_gameplay_assets/Star_District_Background_asset.webp',
      unlockDistance: 1500,
      speedScale: 1.34,
      densityScale: 1.28,
      tint: 0xFF22D3EE,
    ),
    ZoneDef(
      id: 3,
      name: 'Golden Core',
      background: 'assets/Lucky_Spark_gameplay_assets/Golden_Core_Background_asset.webp',
      unlockDistance: 3000,
      speedScale: 1.55,
      densityScale: 1.45,
      tint: 0xFFFFC629,
    ),
  ];

  List<AchievementDef> get achievements => const [
        AchievementDef('first_run', 'First Spark', 'Finish your first run.',
            _achFirstRun),
        AchievementDef('dist_500', 'Getting Lucky', 'Reach 500m in a single run.',
            _achDist500),
        AchievementDef('dist_1500', 'Star Traveller', 'Reach 1500m in a single run.',
            _achDist1500),
        AchievementDef('coins_1000', 'Coin Hoarder', 'Collect 1000 coins in total.',
            _achCoins1000),
        AchievementDef('streak_25', 'On Fire', 'Reach a Spark Streak of 25.',
            _achStreak25),
        AchievementDef('bursts_10', 'Burst Master', 'Trigger Lucky Burst 10 times.',
            _achBursts10),
      ];

  static bool _achFirstRun(GameData d) => d.totalRuns >= 1;
  static bool _achDist500(GameData d) => d.highDistance >= 500;
  static bool _achDist1500(GameData d) => d.highDistance >= 1500;
  static bool _achCoins1000(GameData d) => d.totalCoinsCollected >= 1000;
  static bool _achStreak25(GameData d) => d.bestStreak >= 25;
  static bool _achBursts10(GameData d) => d.totalBursts >= 10;

  // ================= Load / Save =================
  Future<void> load() async {
    _prefs = await SharedPreferences.getInstance();
    coins = _prefs.getInt('coins') ?? 0;
    highDistance = _prefs.getInt('highDistance') ?? 0;
    totalRuns = _prefs.getInt('totalRuns') ?? 0;
    totalCoinsCollected = _prefs.getInt('totalCoinsCollected') ?? 0;
    totalDistanceTravelled = _prefs.getInt('totalDistanceTravelled') ?? 0;
    bestStreak = _prefs.getInt('bestStreak') ?? 0;
    totalBursts = _prefs.getInt('totalBursts') ?? 0;
    soundOn = _prefs.getBool('soundOn') ?? true;
    musicOn = _prefs.getBool('musicOn') ?? true;
    playerName = _prefs.getString('playerName') ?? 'Player';
    avatarPath = _prefs.getString('avatarPath');
    selectedSkin = _prefs.getInt('selectedSkin') ?? 0;
    unlockedSkins =
        (_prefs.getStringList('unlockedSkins') ?? ['0']).map(int.parse).toSet();
    unlockedAchievements =
        (_prefs.getStringList('achievements') ?? const <String>[]).toSet();
    for (final u in upgrades) {
      upgradeLevels[u.id] = _prefs.getInt('upg_${u.id}') ?? 0;
    }
    _loaded = true;
  }

  Future<void> _save() async {
    await _prefs.setInt('coins', coins);
    await _prefs.setInt('highDistance', highDistance);
    await _prefs.setInt('totalRuns', totalRuns);
    await _prefs.setInt('totalCoinsCollected', totalCoinsCollected);
    await _prefs.setInt('totalDistanceTravelled', totalDistanceTravelled);
    await _prefs.setInt('bestStreak', bestStreak);
    await _prefs.setInt('totalBursts', totalBursts);
    await _prefs.setBool('soundOn', soundOn);
    await _prefs.setBool('musicOn', musicOn);
    await _prefs.setString('playerName', playerName);
    if (avatarPath != null) {
      await _prefs.setString('avatarPath', avatarPath!);
    } else {
      await _prefs.remove('avatarPath');
    }
    await _prefs.setInt('selectedSkin', selectedSkin);
    await _prefs.setStringList(
        'unlockedSkins', unlockedSkins.map((e) => e.toString()).toList());
    await _prefs.setStringList('achievements', unlockedAchievements.toList());
    for (final u in upgrades) {
      await _prefs.setInt('upg_${u.id}', upgradeLevels[u.id] ?? 0);
    }
  }

  // ================= Mutations =================
  int levelOf(String id) => upgradeLevels[id] ?? 0;

  int upgradeCost(UpgradeDef u) {
    final lvl = levelOf(u.id);
    if (lvl >= u.maxLevel) return -1;
    return (u.baseCost * _pow(u.costGrowth, lvl)).round();
  }

  double _pow(double base, int exp) {
    double r = 1;
    for (var i = 0; i < exp; i++) {
      r *= base;
    }
    return r;
  }

  bool buyUpgrade(UpgradeDef u) {
    final cost = upgradeCost(u);
    if (cost < 0 || coins < cost) return false;
    coins -= cost;
    upgradeLevels[u.id] = levelOf(u.id) + 1;
    _save();
    notifyListeners();
    return true;
  }

  bool buySkin(CoinSkin s) {
    if (unlockedSkins.contains(s.id)) return true;
    if (coins < s.price) return false;
    coins -= s.price;
    unlockedSkins.add(s.id);
    selectedSkin = s.id;
    _save();
    notifyListeners();
    return true;
  }

  void selectSkin(int id) {
    if (!unlockedSkins.contains(id)) return;
    selectedSkin = id;
    _save();
    notifyListeners();
  }

  void setSound(bool v) {
    soundOn = v;
    _save();
    notifyListeners();
  }

  void setMusic(bool v) {
    musicOn = v;
    _save();
    notifyListeners();
  }

  void setPlayerName(String v) {
    playerName = v.trim().isEmpty ? 'Player' : v.trim();
    _save();
    notifyListeners();
  }

  void setAvatar(String? path) {
    avatarPath = path;
    _save();
    notifyListeners();
  }

  bool isZoneUnlocked(ZoneDef z) => highDistance >= z.unlockDistance;

  /// Wipes all locally stored progression. Profile name/photo are kept.
  Future<void> resetProgress() async {
    coins = 0;
    highDistance = 0;
    totalRuns = 0;
    totalCoinsCollected = 0;
    totalDistanceTravelled = 0;
    bestStreak = 0;
    totalBursts = 0;
    selectedSkin = 0;
    unlockedSkins = {0};
    unlockedAchievements = {};
    for (final u in upgrades) {
      upgradeLevels[u.id] = 0;
    }
    await _save();
    notifyListeners();
  }

  /// Called when a run ends. Applies rewards and updates stats + achievements.
  void applyRunResult({
    required int distance,
    required int coinsCollected,
    required int streakBest,
    required int burstsUsed,
  }) {
    coins += coinsCollected;
    totalRuns += 1;
    totalCoinsCollected += coinsCollected;
    totalDistanceTravelled += distance;
    totalBursts += burstsUsed;
    if (distance > highDistance) highDistance = distance;
    if (streakBest > bestStreak) bestStreak = streakBest;
    _checkAchievements();
    _save();
    notifyListeners();
  }

  List<AchievementDef> _checkAchievements() {
    final newly = <AchievementDef>[];
    for (final a in achievements) {
      if (!unlockedAchievements.contains(a.id) && a.check(this)) {
        unlockedAchievements.add(a.id);
        newly.add(a);
      }
    }
    return newly;
  }

  // ---- Upgrade-derived gameplay values ----
  double get chargeNeedMultiplier => 1 - levelOf('maxCharge') * 0.06;
  double get burstDurationBonus => levelOf('burstDuration') * 0.5;
  double get magnetMultiplier => 1 + levelOf('magnetPower') * 0.10;
  double get startEnergyFraction => levelOf('startEnergy') * 0.08;
  double get coinValueMultiplier => 1 + levelOf('coinValue') * 0.08;
  double get shieldMultiplier => 1 + levelOf('shieldPower') * 0.12;
  int get startStreak => levelOf('startStreak');
}
