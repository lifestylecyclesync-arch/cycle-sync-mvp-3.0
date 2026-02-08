import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:cycle_sync_mvp_2/presentation/providers/onboarding_provider.dart';
import 'package:cycle_sync_mvp_2/core/logger.dart';

final _logger = AppLogger('PhaseCalculation');

/// Represents the menstrual cycle phase and its details
class CyclePhase {
  final String name;
  final int startDay;
  final int endDay;
  final String description;
  final String emoji;
  final String color; // Hex color for UI

  const CyclePhase({
    required this.name,
    required this.startDay,
    required this.endDay,
    required this.description,
    required this.emoji,
    required this.color,
  });

  int get length => endDay - startDay + 1;

  @override
  String toString() => '$emoji $name (Days $startDay-$endDay)';
}

/// Represents the current day's phase information
class CurrentPhaseInfo {
  final int dayOfCycle;
  final CyclePhase phase;
  final int daysUntilOvulation;
  final int daysUntilPeriod;

  const CurrentPhaseInfo({
    required this.dayOfCycle,
    required this.phase,
    required this.daysUntilOvulation,
    required this.daysUntilPeriod,
  });

  @override
  String toString() =>
      'Day $dayOfCycle of cycle: ${phase.name} ($daysUntilOvulation days to ovulation)';
}

/// Provider that calculates all 4 phases dynamically from user_profiles
/// Returns list of phases in order: Menstrual, Follicular, Ovulation, Luteal
final phaseCalculationProvider = FutureProvider<List<CyclePhase>>((ref) async {
  final userCycleData = await ref.watch(userCycleDataProvider.future);

  if (userCycleData == null) {
    throw Exception('User cycle data not available');
  }

  final cycleLength = userCycleData.cycleLength;
  final menstrualLength = userCycleData.menstrualLength;
  
  // Note: luteal_phase_length is not currently in userCycleDataProvider, using default
  const lutealPhaseLength = 14;

  _logger.d('📊 Calculating phases:');
  _logger.d('  Cycle length: $cycleLength');
  _logger.d('  Menstrual length: $menstrualLength');
  _logger.d('  Luteal phase length: $lutealPhaseLength');

  // Calculate day ranges
  final menstrualEnd = menstrualLength;
  final follicularEnd = cycleLength - lutealPhaseLength - 2;
  final ovulationStart = cycleLength - lutealPhaseLength - 1;
  final ovulationEnd = cycleLength - lutealPhaseLength + 1;
  final lutealStart = cycleLength - lutealPhaseLength + 2;

  _logger.d('  Day ranges:');
  _logger.d('    Menstrual: 1-$menstrualEnd');
  _logger.d('    Follicular: ${menstrualLength + 1}-$follicularEnd');
  _logger.d('    Ovulation: $ovulationStart-$ovulationEnd');
  _logger.d('    Luteal: $lutealStart-$cycleLength');

  return [
    CyclePhase(
      name: 'Menstrual',
      startDay: 1,
      endDay: menstrualEnd,
      description: 'Shedding of uterine lining. May experience cramps and mood changes.',
      emoji: '🔴',
      color: '#FF6B6B', // Red
    ),
    CyclePhase(
      name: 'Follicular',
      startDay: menstrualLength + 1,
      endDay: follicularEnd,
      description:
          'Rising estrogen levels. Energy and mood improve. Follicles develop.',
      emoji: '🌱',
      color: '#4ECDC4', // Teal
    ),
    CyclePhase(
      name: 'Ovulation',
      startDay: ovulationStart,
      endDay: ovulationEnd,
      description: 'Fertile window. Highest energy and confidence. Hormones peak.',
      emoji: '✨',
      color: '#FFD700', // Gold
    ),
    CyclePhase(
      name: 'Luteal',
      startDay: lutealStart,
      endDay: cycleLength,
      description:
          'Progesterone rises. Energy declines. Focus on self-care and rest.',
      emoji: '🌙',
      color: '#9B59B6', // Purple
    ),
  ];
});

/// Provider to get current phase info based on today's date
final currentPhaseProvider = FutureProvider<CurrentPhaseInfo>((ref) async {
  final phases = await ref.watch(phaseCalculationProvider.future);
  final userCycleData = await ref.watch(userCycleDataProvider.future);

  if (userCycleData == null || userCycleData.lastPeriodDate == null) {
    throw Exception('User cycle data not available');
  }

  final lastPeriodDate = userCycleData.lastPeriodDate!;
  final cycleLength = userCycleData.cycleLength;

  // Calculate day of cycle (1-based)
  final today = DateTime.now();
  int dayOfCycle = today.difference(lastPeriodDate).inDays % cycleLength + 1;
  if (dayOfCycle <= 0) dayOfCycle = cycleLength;

  _logger.d('📅 Current phase calculation:');
  _logger.d('  Last period: $lastPeriodDate');
  _logger.d('  Today: $today');
  _logger.d('  Day of cycle: $dayOfCycle of $cycleLength');

  // Find current phase
  final currentPhase = phases.firstWhere(
    (phase) => dayOfCycle >= phase.startDay && dayOfCycle <= phase.endDay,
    orElse: () => phases[0], // Default to menstrual
  );

  // Calculate days until ovulation
  final ovulationPhase =
      phases.firstWhere((p) => p.name == 'Ovulation');
  final daysUntilOvulation =
      (ovulationPhase.startDay - dayOfCycle) % cycleLength;

  // Calculate days until next period
  final daysUntilPeriod = (cycleLength - dayOfCycle + 1) % cycleLength;

  return CurrentPhaseInfo(
    dayOfCycle: dayOfCycle,
    phase: currentPhase,
    daysUntilOvulation: daysUntilOvulation,
    daysUntilPeriod: daysUntilPeriod,
  );
});

/// Provider to get phase info for a specific date
final phaseForDateProvider =
    FutureProvider.family<CyclePhase?, DateTime>((ref, date) async {
  final phases = await ref.watch(phaseCalculationProvider.future);
  final userCycleData = await ref.watch(userCycleDataProvider.future);

  if (userCycleData == null || userCycleData.lastPeriodDate == null) {
    return null;
  }

  final lastPeriodDate = userCycleData.lastPeriodDate!;
  final cycleLength = userCycleData.cycleLength;

  // Calculate day of cycle for the given date
  int dayOfCycle = date.difference(lastPeriodDate).inDays % cycleLength + 1;
  if (dayOfCycle <= 0) dayOfCycle = cycleLength;

  // Find phase for this day
  try {
    return phases.firstWhere(
      (phase) => dayOfCycle >= phase.startDay && dayOfCycle <= phase.endDay,
    );
  } catch (e) {
    _logger.e('❌ Error finding phase for date $date: $e');
    return null;
  }
});

/// Provider to check which date a period log entry falls into
/// Returns: 'before_period', 'menstrual', 'follicular', 'ovulation', 'luteal'
final cyclePhaseCategoryProvider =
    FutureProvider.family<String, DateTime>((ref, date) async {
  final userCycleData = await ref.watch(userCycleDataProvider.future);

  if (userCycleData == null || userCycleData.lastPeriodDate == null) {
    throw Exception('User cycle data not available');
  }

  final lastPeriodDate = userCycleData.lastPeriodDate!;

  // If date is before first period, return 'before_period'
  if (date.isBefore(lastPeriodDate)) {
    return 'before_period';
  }

  // Otherwise, get the phase
  final phase = await ref.watch(phaseForDateProvider(date).future);
  if (phase == null) {
    return 'unknown';
  }

  return phase.name.toLowerCase();
});
