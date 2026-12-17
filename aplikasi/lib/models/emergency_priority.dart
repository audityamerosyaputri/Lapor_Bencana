part of '../main.dart';

enum EmergencyWaterHeight { unknown, ankle, knee, waist, chest }

class EmergencyPriority {
  const EmergencyPriority({required this.score, required this.level});

  final int score;
  final String level;
}

/// A local suggestion only; emergency responders make the final decision.
EmergencyPriority calculateEmergencyPriority({
  required EmergencyWaterHeight waterHeight,
  required bool trappedOrInjured,
  required Iterable<String> needs,
  required int vulnerableGroupCount,
  required int affectedPeople,
}) {
  var score = switch (waterHeight) {
    EmergencyWaterHeight.unknown || EmergencyWaterHeight.ankle => 0,
    EmergencyWaterHeight.knee => 1,
    EmergencyWaterHeight.waist => 2,
    EmergencyWaterHeight.chest => 3,
  };

  if (trappedOrInjured) score += 3;
  if (needs.contains('Evakuasi')) score += 2;
  if (needs.contains('Medis')) score += 2;
  score += vulnerableGroupCount < 0
      ? 0
      : vulnerableGroupCount > 3
      ? 3
      : vulnerableGroupCount;
  if (affectedPeople >= 5) score++;

  final level = switch (score) {
    <= 2 => 'Rendah',
    <= 5 => 'Sedang',
    <= 8 => 'Tinggi',
    _ => 'Sangat Tinggi',
  };

  return EmergencyPriority(score: score, level: level);
}
