import 'package:flutter_test/flutter_test.dart';
import 'package:lapor_bencana_app/main.dart';

EmergencyPriority _score({
  EmergencyWaterHeight waterHeight = EmergencyWaterHeight.unknown,
  bool trappedOrInjured = false,
  List<String> needs = const [],
  int vulnerableGroupCount = 0,
  int affectedPeople = 0,
}) => calculateEmergencyPriority(
  waterHeight: waterHeight,
  trappedOrInjured: trappedOrInjured,
  needs: needs,
  vulnerableGroupCount: vulnerableGroupCount,
  affectedPeople: affectedPeople,
);

void main() {
  test('skor tiap ketinggian air sesuai aturan', () {
    expect(_score(waterHeight: EmergencyWaterHeight.ankle).score, 0);
    expect(_score(waterHeight: EmergencyWaterHeight.knee).score, 1);
    expect(_score(waterHeight: EmergencyWaterHeight.waist).score, 2);
    expect(_score(waterHeight: EmergencyWaterHeight.chest).score, 3);
    expect(_score(waterHeight: EmergencyWaterHeight.unknown).score, 0);
  });

  test('poin faktor bantuan, kelompok, dan jumlah terdampak tepat', () {
    expect(_score(trappedOrInjured: true).score, 3);
    expect(_score(needs: ['Evakuasi']).score, 2);
    expect(_score(needs: ['Medis']).score, 2);
    expect(_score(vulnerableGroupCount: 2).score, 2);
    expect(_score(vulnerableGroupCount: 8).score, 3);
    expect(_score(vulnerableGroupCount: -2).score, 0);
    expect(_score(affectedPeople: 4).score, 0);
    expect(_score(affectedPeople: 5).score, 1);
  });

  test('batas level prioritas tepat', () {
    expect(_score().level, 'Rendah');
    expect(_score(needs: ['Evakuasi']).level, 'Rendah'); // 2
    expect(
      _score(
        waterHeight: EmergencyWaterHeight.knee,
        vulnerableGroupCount: 2,
      ).level,
      'Sedang', // 3
    );
    expect(
      _score(
        waterHeight: EmergencyWaterHeight.chest,
        needs: ['Evakuasi'],
      ).level,
      'Sedang', // 5
    );
    expect(
      _score(
        waterHeight: EmergencyWaterHeight.chest,
        trappedOrInjured: true,
      ).level,
      'Tinggi', // 6
    );
    expect(
      _score(
        waterHeight: EmergencyWaterHeight.chest,
        trappedOrInjured: true,
        needs: ['Evakuasi'],
      ).level,
      'Tinggi', // 8
    );
    expect(
      _score(
        waterHeight: EmergencyWaterHeight.chest,
        trappedOrInjured: true,
        needs: ['Evakuasi'],
        vulnerableGroupCount: 1,
      ).level,
      'Sangat Tinggi', // 9
    );
  });
}
