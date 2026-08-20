import 'dart:math';

import '../heart/audio.dart';
import '../heart/game_data.dart';

enum ObjKind {
  coin,
  clover,
  star,
  crystal,
  fruit,
  berry,
  rLetter,
  ring,
  magnet,
  shield,
  boost,
  rush,
  slow,
  obBarrier,
  obRotating,
  obLaser,
  obBlock,
}

extension ObjKindX on ObjKind {
  bool get isObstacle =>
      this == ObjKind.obBarrier ||
      this == ObjKind.obRotating ||
      this == ObjKind.obLaser ||
      this == ObjKind.obBlock;

  bool get isWeakObstacle =>
      this == ObjKind.obBarrier || this == ObjKind.obBlock;

  bool get isPowerUp =>
      this == ObjKind.magnet ||
      this == ObjKind.shield ||
      this == ObjKind.boost ||
      this == ObjKind.rush ||
      this == ObjKind.slow;
}

class GameObject {
  GameObject(this.kind, this.lane, this.z, this.variant);
  ObjKind kind;
  int lane;
  double laneOffset = 0; // magnet pull: animated horizontal shift toward player
  double z; // 0 far .. 1 at player
  int variant;
  bool resolved = false; // collision/collect already handled
  bool collected = false;
  double spin = 0;
  double popT = 0; // collect pop animation 0..1
}

/// Small floating text / particle used for feedback.
class FloatFx {
  FloatFx(this.text, this.x, this.y, this.color);
  final String text;
  double x;
  double y;
  final int color;
  double life = 1.0;
}

enum GamePhase { running, paused, over }

class GameEngine {
  GameEngine({required this.zone});

  final ZoneDef zone;
  final GameData data = GameData.instance;
  final Random _rng = Random();

  static const int laneCount = 3;

  // ---- Player ----
  double playerLane = 1; // animated
  int targetLane = 1;

  // ---- Run state ----
  GamePhase phase = GamePhase.running;
  double distance = 0; // meters
  double runCoins = 0; // collected coin value (currency)
  int rawCoins = 0; // number of coin objects grabbed (stat)
  int streak = 0;
  int bestStreakThisRun = 0;
  int burstsThisRun = 0;

  // ---- Lucky Charge / Burst ----
  double charge = 0; // 0..1
  bool bursting = false;
  double burstTimer = 0;

  // ---- Power-ups ----
  double magnetTimer = 0;
  double shieldTimer = 0;
  double boostTimer = 0;
  double rushTimer = 0;
  double slowTimer = 0;
  bool hasShield = false;

  bool get magnetActive => magnetTimer > 0 || bursting;
  bool get shieldActive => hasShield || shieldTimer > 0 || bursting;

  final List<GameObject> objects = [];
  final List<FloatFx> effects = [];

  // Screen-shake impulse.
  double shake = 0;

  double _spawnTimer = 0;
  double _elapsed = 0;
  double get time => _elapsed;

  // Callbacks
  void Function()? onGameOver;

  void start() {
    charge = data.startEnergyFraction.clamp(0, 0.9);
    streak = data.startStreak;
    bestStreakThisRun = streak;
    phase = GamePhase.running;
  }

  double get speed {
    final base = 0.45 + min(0.55, distance * 0.00022);
    final slow = slowTimer > 0 ? 0.7 : 1.0;
    return base * zone.speedScale * slow;
  }

  double get chargeGainMult {
    var m = 1 / data.chargeNeedMultiplier;
    if (boostTimer > 0) m *= 1.5;
    return m;
  }

  void moveLeft() {
    if (phase != GamePhase.running) return;
    if (targetLane > 0) {
      targetLane--;
      Sfx.instance.play(Sfx.buttonClick, volume: 0.35);
    }
  }

  void moveRight() {
    if (phase != GamePhase.running) return;
    if (targetLane < laneCount - 1) {
      targetLane++;
      Sfx.instance.play(Sfx.buttonClick, volume: 0.35);
    }
  }

  void pause() {
    if (phase == GamePhase.running) phase = GamePhase.paused;
  }

  void resume() {
    if (phase == GamePhase.paused) phase = GamePhase.running;
  }

  void update(double dt) {
    if (phase != GamePhase.running) return;
    dt = dt.clamp(0, 0.05); // guard against big frame gaps
    _elapsed += dt;

    // Player lane smoothing.
    playerLane += (targetLane - playerLane) * min(1, dt * 14);

    // Distance & speed.
    final sp = speed;
    distance += sp * dt * 26;

    // Timers.
    if (magnetTimer > 0) magnetTimer -= dt;
    if (shieldTimer > 0) shieldTimer -= dt;
    if (boostTimer > 0) boostTimer -= dt;
    if (rushTimer > 0) rushTimer -= dt;
    if (slowTimer > 0) slowTimer -= dt;
    if (shake > 0) shake = max(0, shake - dt * 3);

    if (bursting) {
      burstTimer -= dt;
      if (burstTimer <= 0) {
        bursting = false;
        charge = 0;
      }
    }

    // Spawning.
    _spawnTimer -= dt;
    if (_spawnTimer <= 0) {
      _spawnRow();
      final spacing = 0.30 / max(0.3, sp);
      _spawnTimer = spacing;
    }

    // Move objects.
    final playerLaneInt = playerLane.round();
    for (final o in objects) {
      o.z += sp * dt;
      if (o.kind == ObjKind.obRotating) o.spin += dt * 3.0;
      if (o.collected) {
        o.popT += dt * 3.5;
        continue;
      }

      // Magnet pull: coins within reach drift toward the player's lane.
      if (magnetActive && o.kind == ObjKind.coin && !o.resolved) {
        final reach = 0.30 * data.magnetMultiplier + (bursting ? 0.25 : 0);
        if (o.z > 1 - reach && (o.lane - playerLaneInt).abs() <= 1) {
          final target = playerLane - o.lane;
          o.laneOffset += (target - o.laneOffset) * min(1, dt * 7);
        }
      }

      // Collision / collect window: resolved once, when the object reaches
      // the player plane.
      if (!o.resolved && o.z >= 0.98) {
        final effLane = o.lane + o.laneOffset;
        final sameLane = (effLane - playerLane).abs() < 0.55;
        if (sameLane) {
          if (o.kind.isObstacle) {
            _hitObstacle(o);
          } else {
            _collect(o);
          }
        } else {
          o.resolved = true;
          if (o.kind.isObstacle) _addStreak(1); // safely dodged
        }
        if (phase != GamePhase.running) break; // run ended on this collision
      }
    }

    objects.removeWhere((o) => o.z > 1.12 || (o.collected && o.popT >= 1));

    // Effects.
    for (final f in effects) {
      f.y -= dt * 40;
      f.life -= dt * 1.4;
    }
    effects.removeWhere((f) => f.life <= 0);
  }

  void _addStreak(int n) {
    streak += n;
    if (streak > bestStreakThisRun) bestStreakThisRun = streak;
  }

  void _hitObstacle(GameObject o) {
    o.resolved = true;
    if (bursting) {
      if (o.kind.isWeakObstacle) {
        o.collected = true;
        _spawnFx('+5', o.lane, 0xFFFFC629);
        runCoins += 5 * data.coinValueMultiplier;
        Sfx.instance.play(Sfx.collision, volume: 0.4);
      }
      return; // invincible during burst
    }
    if (hasShield) {
      hasShield = false;
      shake = 0.6;
      Sfx.instance.play(Sfx.shield, volume: 0.9);
      _spawnFx('SHIELD!', o.lane, 0xFF22D3EE);
      return;
    }
    if (shieldTimer > 0) {
      shieldTimer = 0;
      shake = 0.6;
      Sfx.instance.play(Sfx.shield, volume: 0.9);
      _spawnFx('SHIELD!', o.lane, 0xFF22D3EE);
      return;
    }
    // Game over.
    shake = 1.0;
    Sfx.instance.play(Sfx.collision, volume: 1.0);
    _gameOver();
  }

  void _collect(GameObject o) {
    o.resolved = true;
    o.collected = true;
    _addStreak(1);
    switch (o.kind) {
      case ObjKind.coin:
        rawCoins++;
        var v = 1.0 * data.coinValueMultiplier;
        if (rushTimer > 0) v *= 2;
        if (bursting) v *= 2;
        runCoins += v;
        _addCharge(0.02);
        Sfx.instance.play(Sfx.coin, volume: 0.6);
        break;
      case ObjKind.fruit:
      case ObjKind.berry:
        runCoins += 2 * data.coinValueMultiplier;
        _addCharge(0.05);
        Sfx.instance.play(Sfx.coin, volume: 0.5);
        break;
      case ObjKind.clover:
        runCoins += 3 * data.coinValueMultiplier;
        _addCharge(0.12);
        _addStreak(2);
        Sfx.instance.play(Sfx.clover, volume: 0.8);
        _spawnFx('LUCKY', o.lane, 0xFF39FF88);
        break;
      case ObjKind.star:
        runCoins += 4 * data.coinValueMultiplier;
        _addCharge(0.16);
        Sfx.instance.play(Sfx.star, volume: 0.8);
        break;
      case ObjKind.crystal:
        runCoins += 6 * data.coinValueMultiplier;
        _addCharge(0.28);
        Sfx.instance.play(Sfx.luckyCharge, volume: 0.8);
        _spawnFx('+CHARGE', o.lane, 0xFF7C3AED);
        break;
      case ObjKind.rLetter:
        _grantShield();
        Sfx.instance.play(Sfx.shield, volume: 0.8);
        _spawnFx('SHIELD', o.lane, 0xFF22D3EE);
        break;
      case ObjKind.ring:
        _addStreak(3);
        _addCharge(0.06);
        runCoins += 2 * data.coinValueMultiplier;
        Sfx.instance.play(Sfx.portal, volume: 0.6);
        _spawnFx('+3 STREAK', o.lane, 0xFFFF3DDA);
        break;
      case ObjKind.magnet:
        magnetTimer = 8;
        Sfx.instance.play(Sfx.magnet, volume: 0.9);
        _spawnFx('MAGNET', o.lane, 0xFFFFC629);
        break;
      case ObjKind.shield:
        shieldTimer = 10 * data.shieldMultiplier;
        Sfx.instance.play(Sfx.shield, volume: 0.9);
        _spawnFx('SHIELD', o.lane, 0xFF22D3EE);
        break;
      case ObjKind.boost:
        boostTimer = 8;
        Sfx.instance.play(Sfx.reward, volume: 0.9);
        _spawnFx('SPARK BOOST', o.lane, 0xFF39FF88);
        break;
      case ObjKind.rush:
        rushTimer = 8;
        Sfx.instance.play(Sfx.reward, volume: 0.9);
        _spawnFx('GOLDEN RUSH', o.lane, 0xFFFFC629);
        break;
      case ObjKind.slow:
        slowTimer = 4;
        Sfx.instance.play(Sfx.reward, volume: 0.9);
        _spawnFx('SLOW PULSE', o.lane, 0xFF22D3EE);
        break;
      default:
        break;
    }
  }

  void _grantShield() {
    if (hasShield) {
      shieldTimer = max(shieldTimer, 6 * data.shieldMultiplier);
    } else {
      hasShield = true;
    }
  }

  void _addCharge(double amount) {
    if (bursting) return;
    charge += amount * chargeGainMult;
    if (charge >= 1) {
      charge = 1;
      _activateBurst();
    }
  }

  void _activateBurst() {
    bursting = true;
    burstsThisRun++;
    burstTimer = 5 + data.burstDurationBonus;
    Sfx.instance.play(Sfx.luckyBurst, volume: 1.0);
    _spawnFx('LUCKY BURST!', playerLane.round(), 0xFFFFC629);
  }

  void _spawnFx(String text, int lane, int color) {
    effects.add(FloatFx(text, lane.toDouble(), 0, color));
  }

  void _gameOver() {
    phase = GamePhase.over;
    Sfx.instance.play(Sfx.defeat, volume: 0.9);
    newBest = distance.floor() > data.highDistance;
    // Final reward: coins collected + distance + streak bonus.
    final total = runCoins.floor() +
        (distance ~/ 8) +
        (bestStreakThisRun * 2);
    _finalReward = total;
    data.applyRunResult(
      distance: distance.floor(),
      coinsCollected: total,
      streakBest: bestStreakThisRun,
      burstsUsed: burstsThisRun,
    );
    onGameOver?.call();
  }

  int _finalReward = 0;
  int get finalReward => _finalReward;

  /// True when the finished run beat the stored record.
  bool newBest = false;

  // ================= Spawning =================
  void _spawnRow() {
    // Occasional bonus ring in a lane.
    final roll = _rng.nextDouble();
    final difficulty = min(1.0, distance / 2500) * zone.densityScale;

    // Decide obstacle count: 0..2 (never all lanes blocked).
    int obstacles;
    if (_elapsed < 6) {
      obstacles = roll < 0.4 ? 1 : 0; // easy intro
    } else {
      final r = _rng.nextDouble();
      if (r < 0.28 - difficulty * 0.1) {
        obstacles = 0;
      } else if (r < 0.82) {
        obstacles = 1;
      } else {
        obstacles = 2;
      }
    }

    final lanes = [0, 1, 2]..shuffle(_rng);
    final blocked = <int>{};
    for (var i = 0; i < obstacles; i++) {
      final lane = lanes[i];
      blocked.add(lane);
      objects.add(_makeObstacle(lane));
    }

    // Fill some free lanes with collectibles.
    final free = [0, 1, 2].where((l) => !blocked.contains(l)).toList();
    for (final lane in free) {
      final r = _rng.nextDouble();
      if (r < 0.55) {
        objects.add(GameObject(ObjKind.coin, lane, 0, 0));
      } else if (r < 0.66) {
        objects.add(_makeSpecial(lane, difficulty));
      } else if (r < 0.72 && _elapsed > 8) {
        objects.add(_makePowerUp(lane));
      }
    }

    // Bonus energy ring straddling the center lane sometimes.
    if (roll > 0.9 && free.isNotEmpty) {
      objects.add(GameObject(ObjKind.ring, free[_rng.nextInt(free.length)], 0, 0));
    }
  }

  GameObject _makeObstacle(int lane) {
    final kinds = [
      ObjKind.obBarrier,
      ObjKind.obBlock,
      ObjKind.obRotating,
      ObjKind.obLaser,
    ];
    final k = kinds[_rng.nextInt(kinds.length)];
    return GameObject(k, lane, 0, _rng.nextInt(4));
  }

  GameObject _makeSpecial(int lane, double difficulty) {
    final r = _rng.nextDouble();
    ObjKind k;
    if (r < 0.34) {
      k = ObjKind.clover;
    } else if (r < 0.6) {
      k = ObjKind.star;
    } else if (r < 0.74) {
      k = ObjKind.crystal;
    } else if (r < 0.86) {
      k = ObjKind.fruit;
    } else if (r < 0.96) {
      k = ObjKind.berry;
    } else {
      k = ObjKind.rLetter;
    }
    return GameObject(k, lane, 0, _rng.nextInt(4));
  }

  GameObject _makePowerUp(int lane) {
    final kinds = [
      ObjKind.magnet,
      ObjKind.shield,
      ObjKind.boost,
      ObjKind.rush,
      ObjKind.slow,
    ];
    return GameObject(kinds[_rng.nextInt(kinds.length)], lane, 0, 0);
  }
}
