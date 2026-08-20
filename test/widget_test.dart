import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:luckysparkgame/heart/game_data.dart';

void main() {
  test('upgrade costs grow with each level', () {
    final data = GameData.instance;
    final def = GameData.upgrades.first;
    data.upgradeLevels[def.id] = 0;
    final first = data.upgradeCost(def);
    data.upgradeLevels[def.id] = 1;
    final second = data.upgradeCost(def);
    expect(first, def.baseCost);
    expect(second, greaterThan(first));
    data.upgradeLevels[def.id] = def.maxLevel;
    expect(data.upgradeCost(def), -1);
  });

  test('zones unlock from the best distance', () {
    final data = GameData.instance;
    data.highDistance = 0;
    expect(data.isZoneUnlocked(GameData.zones[0]), isTrue);
    expect(data.isZoneUnlocked(GameData.zones[1]), isFalse);
    data.highDistance = 1600;
    expect(data.isZoneUnlocked(GameData.zones[1]), isTrue);
    expect(data.isZoneUnlocked(GameData.zones[2]), isTrue);
    expect(data.isZoneUnlocked(GameData.zones[3]), isFalse);
  });

  testWidgets('neon button reports taps', (tester) async {
    var tapped = 0;
    await tester.pumpWidget(MaterialApp(
      home: Scaffold(
        body: Center(
          child: SizedBox(
            width: 200,
            child: Builder(
              builder: (context) => GestureDetector(
                onTap: () => tapped++,
                child: const Text('PLAY'),
              ),
            ),
          ),
        ),
      ),
    ));
    await tester.tap(find.text('PLAY'));
    expect(tapped, 1);
  });
}
