import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:cycle_sync_mvp_2/core/theme/app_colors.dart';
import 'package:cycle_sync_mvp_2/core/theme/app_typography.dart';
import 'package:cycle_sync_mvp_2/core/theme/app_spacing.dart';
import 'package:cycle_sync_mvp_2/presentation/widgets/month_selector.dart';
import 'package:cycle_sync_mvp_2/presentation/widgets/cycle_calendar_grid.dart';
import 'package:cycle_sync_mvp_2/presentation/widgets/planner_card.dart';
import 'package:cycle_sync_mvp_2/presentation/providers/phase_provider.dart' as phase_providers;
import 'package:cycle_sync_mvp_2/presentation/providers/fasting_logs_provider.dart';
import 'package:cycle_sync_mvp_2/presentation/providers/templates_provider.dart';
import 'package:cycle_sync_mvp_2/presentation/providers/cycle_provider.dart' as cycle_providers;

/// Fasting Screen
/// Log and track fasting periods
class FastingScreen extends ConsumerStatefulWidget {
  const FastingScreen({super.key});

  @override
  ConsumerState<FastingScreen> createState() => _FastingScreenState();
}

class _FastingScreenState extends ConsumerState<FastingScreen> {
  late DateTime _selectedDate;
  DateTime? _selectedDay;
  late DateTime _cachedToday;

  @override
  void initState() {
    super.initState();
    _selectedDate = DateTime.now();
    _cachedToday = DateTime.now();
  }

  void _previousMonth() {
    setState(() {
      _selectedDate = DateTime(_selectedDate.year, _selectedDate.month - 1);
    });
  }

  void _nextMonth() {
    setState(() {
      _selectedDate = DateTime(_selectedDate.year, _selectedDate.month + 1);
    });
  }

  void _onDayTapped(DateTime day) {
    setState(() {
      _selectedDay = day;
    });
  }

  /// Get the currently selected day (for dialog to use when adding fasting logs)
  DateTime? getSelectedDay() => _selectedDay;

  @override
  Widget build(BuildContext context) {
    // Watch phase definitions from database
    final phaseDefsAsync = ref.watch(phase_providers.phaseDefinitionsProvider);

    return SingleChildScrollView(
      padding: const EdgeInsets.all(AppSpacing.screenPadding),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Month selector
          MonthSelector(
            selectedDate: _selectedDate,
            onPreviousMonth: _previousMonth,
            onNextMonth: _nextMonth,
          ),

          // Calendar grid - Watch all cycles for historical phase display
          phaseDefsAsync.when(
            data: (phaseDefs) {
              return ref.watch(cycle_providers.allUserCyclesProvider).when(
                data: (allCycles) {
                  return CycleCalendarGrid(
                    selectedDate: _selectedDate,
                    selectedDay: _selectedDay,
                    onDayTapped: _onDayTapped,
                    allCycles: allCycles.map((c) => (startDate: c.startDate, length: c.length ?? 28)).toList(),
                  );
                },
                loading: () => const Center(
                  child: CircularProgressIndicator(),
                ),
                error: (err, stack) => CycleCalendarGrid(
                  selectedDate: _selectedDate,
                  selectedDay: _selectedDay,
                  onDayTapped: _onDayTapped,
                ),
              );
            },
            loading: () => const Center(
              child: CircularProgressIndicator(),
            ),
            error: (err, stack) => CycleCalendarGrid(
              selectedDate: _selectedDate,
              selectedDay: _selectedDay,
              onDayTapped: _onDayTapped,
            ),
          ),

          // Fasting plan section - updates based on selected day
          phaseDefsAsync.when(
            data: (phaseDefs) {
              return ref.watch(cycle_providers.currentCycleProvider).when(
                data: (cycle) {
                  if (cycle == null) {
                    return PlannerCard(
                      title: 'Fasting Suggestion',
                      subtitle: 'Add your cycle to see recommendations',
                      headerIcon: Icons.hourglass_empty,
                      accentColor: AppColors.peach,
                      body: Text('No cycle data available',
                          style: AppTypography.body2),
                    );
                  }

                  // Use selected day or today
                  final displayDate = _selectedDay ?? _cachedToday;
                  final normalizedDate = DateTime(displayDate.year, displayDate.month, displayDate.day);
                  final normalizedStart = DateTime(cycle.startDate.year, cycle.startDate.month, cycle.startDate.day);
                  final daysSinceStart = normalizedDate.difference(normalizedStart).inDays;
                  final cycleDay = (daysSinceStart % (cycle.length ?? 28)) + 1;

                  // Get phase from database definitions
                  String displayPhase = 'Follicular';
                  for (final entry in phaseDefs.entries) {
                    final def = entry.value as Map<String, dynamic>;
                    if (cycleDay >= def['start'] && cycleDay <= def['end']) {
                      displayPhase = entry.key;
                      break;
                    }
                  }

                  // Pass selected cycle day to provider (single query for all types)
                  final fastingRec = ref.watch(
                    phase_providers.userPhaseRecommendationsByDayProvider(cycleDay),
                  );
                  return fastingRec.when(
                    data: (allRecommendations) {
                      // Filter for Fasting category
                      final recommendations = allRecommendations['Fasting'] ?? [];
                      final rec = recommendations.isNotEmpty
                          ? recommendations[0]
                          : null;

                      // Watch daily template from database
                      // Use normalized date (midnight) to avoid constant rebuilds
                      final templateDate = _selectedDay ?? _cachedToday;
                      final normalizedDate = DateTime(templateDate.year, templateDate.month, templateDate.day);
                      final templateAsync = ref.watch(
                        dailyTemplateProvider(('Fasting', normalizedDate)),
                      );

                      return templateAsync.when(
                        data: (template) {
                          final templateText = template != null && rec != null
                              ? template.fillTemplate(rec['fast_style'] ?? rec['fasting_beginner'] ?? 'fasting')
                              : 'No fasting recommendation';

                          return PlannerCard(
                            title: 'Day $cycleDay · $displayPhase phase',
                            headerIcon: Icons.hourglass_empty,
                            accentColor: AppColors.peach,
                            body: Text(
                              templateText,
                              style: AppTypography.body2.copyWith(
                                color: AppColors.textSecondary,
                              ),
                            ),
                          );
                        },
                        loading: () => PlannerCard(
                          title: 'Day $cycleDay · $displayPhase phase',
                          headerIcon: Icons.hourglass_empty,
                          accentColor: AppColors.peach,
                          body: const SizedBox(
                            height: 50,
                            child: Center(child: CircularProgressIndicator()),
                          ),
                        ),
                        error: (err, stack) => PlannerCard(
                          title: 'Fasting Suggestion',
                          headerIcon: Icons.hourglass_empty,
                          accentColor: AppColors.peach,
                          body: Text('Error loading template: $err',
                              style: AppTypography.body2),
                        ),
                      );
                    },
                    loading: () =>
                        const Center(child: CircularProgressIndicator()),
                    error: (err, stack) => PlannerCard(
                      title: 'Fasting Suggestion',
                      headerIcon: Icons.hourglass_empty,
                      accentColor: AppColors.peach,
                      body: Text('Error loading recommendations: $err',
                          style: AppTypography.body2),
                    ),
                  );
                },
                loading: () => const Center(child: CircularProgressIndicator()),
                error: (err, stack) => Text('Error: $err'),
              );
            },
            loading: () => const CircularProgressIndicator(),
            error: (err, stack) => Text('Error loading phases: $err'),
          ),

          // Fasting Plan Section
          SizedBox(height: AppSpacing.xl),
          Text('Fasting Plan', style: AppTypography.header2),
          SizedBox(height: AppSpacing.md),
          ref.watch(fastingLogsForDateProvider(_selectedDay)).when(
            data: (logs) {
              if (logs.isEmpty) {
                final dateStr = _selectedDay != null 
                    ? '${_selectedDay!.year}-${_selectedDay!.month.toString().padLeft(2, '0')}-${_selectedDay!.day.toString().padLeft(2, '0')}'
                    : 'today';
                return Container(
                  padding: const EdgeInsets.all(AppSpacing.lg),
                  decoration: BoxDecoration(
                    color: Colors.grey[100],
                    borderRadius: BorderRadius.circular(AppSpacing.radiusSmall),
                  ),
                  child: Center(
                    child: Text(
                      'No fasting logged for $dateStr. Tap + to add one!',
                      style: AppTypography.body2.copyWith(color: AppColors.textSecondary),
                    ),
                  ),
                );
              }

              return Column(
                children: logs.map((log) {
                  return Card(
                    margin: const EdgeInsets.only(bottom: AppSpacing.md),
                    child: Padding(
                      padding: const EdgeInsets.all(AppSpacing.md),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    const Icon(
                                      Icons.schedule,
                                      size: 16,
                                      color: AppColors.textSecondary,
                                    ),
                                    SizedBox(width: AppSpacing.xs),
                                    Expanded(
                                      child: Text(
                                        '${log.startTime.toString().split('.')[0].split(':').take(2).join(':')} - ${log.endTime.toString().split('.')[0].split(':').take(2).join(':')}',
                                        style: AppTypography.subtitle2,
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                    ),
                                  ],
                                ),
                                SizedBox(height: AppSpacing.xs),
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: AppSpacing.sm,
                                    vertical: 2,
                                  ),
                                  decoration: BoxDecoration(
                                    color: Colors.amber[100],
                                    borderRadius: BorderRadius.circular(4),
                                  ),
                                  child: Text(
                                    '${log.durationHours.toStringAsFixed(1)}h',
                                    style: AppTypography.caption.copyWith(
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ),
                                if (log.notes != null && log.notes!.isNotEmpty) ...[
                                  SizedBox(height: AppSpacing.xs),
                                  Text(
                                    log.notes!,
                                    style: AppTypography.caption,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ],
                              ],
                            ),
                          ),
                          Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              IconButton(
                                onPressed: () {
                                  // Mark as complete
                                },
                                icon: const Icon(Icons.check_circle_outline, size: 24, color: Colors.green),
                              ),
                              IconButton(
                                onPressed: () async {
                                  await ref.read(deleteFastingLogProvider(log.id).future);
                                  ref.invalidate(todaysFastingLogsProvider);
                                  ref.invalidate(fastingLogsForDateProvider);
                                },
                                icon: const Icon(Icons.delete, size: 20, color: Colors.red),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  );
                }).toList(),
              );
            },
            loading: () => const Center(child: CircularProgressIndicator()),
            error: (err, stack) => Text('Error: $err'),
          ),
        ],
      ),
    );
  }
}

