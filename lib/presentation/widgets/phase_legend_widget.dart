import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:cycle_sync_mvp_2/presentation/providers/phase_calculation_provider.dart';

/// Legend widget that displays all cycle phases with dynamic day ranges
/// Based on user's actual cycle settings (cycle_length, menstrual_length, luteal_phase_length)
class PhaseLegendWidget extends ConsumerWidget {
  final bool compact;

  const PhaseLegendWidget({
    super.key,
    this.compact = false,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final phasesAsync = ref.watch(phaseCalculationProvider);

    return phasesAsync.when(
      loading: () => Center(
        child: SizedBox(
          height: 100,
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              SizedBox(
                width: 24,
                height: 24,
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  valueColor: AlwaysStoppedAnimation<Color>(
                    Colors.grey[400]!,
                  ),
                ),
              ),
              SizedBox(height: 8),
              Text(
                'Loading cycle info...',
                style: TextStyle(color: Colors.grey[600]),
              ),
            ],
          ),
        ),
      ),
      error: (error, stack) => Center(
        child: Padding(
          padding: EdgeInsets.all(16),
          child: Text(
            'Could not load cycle phases',
            style: TextStyle(color: Colors.red[400]),
            textAlign: TextAlign.center,
          ),
        ),
      ),
      data: (phases) {
        if (compact) {
          // Compact horizontal view for calendar
          return SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: phases.map((phase) {
                return _buildCompactPhaseCard(phase, context);
              }).toList(),
            ),
          );
        } else {
          // Full vertical view for modal
          return Column(
            mainAxisSize: MainAxisSize.min,
            children: phases.map((phase) {
              return _buildPhaseCard(phase, context);
            }).toList(),
          );
        }
      },
    );
  }

  /// Build a full phase card for vertical layout
  Widget _buildPhaseCard(CyclePhase phase, BuildContext context) {
    final color = Color(int.parse('0xFF${phase.color.substring(1)}'));

    return Container(
      margin: EdgeInsets.symmetric(vertical: 8),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: color.withOpacity(0.3), width: 2),
        color: color.withOpacity(0.05),
      ),
      child: Padding(
        padding: EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Text(
                  phase.emoji,
                  style: TextStyle(fontSize: 24),
                ),
                SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        phase.name,
                        style: Theme.of(context).textTheme.titleMedium?.copyWith(
                              fontWeight: FontWeight.bold,
                              color: color,
                            ),
                      ),
                      Text(
                        'Days ${phase.startDay}–${phase.endDay} (${phase.length} days)',
                        style: TextStyle(
                          fontSize: 13,
                          color: Colors.grey[600],
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            SizedBox(height: 12),
            Text(
              phase.description,
              style: TextStyle(
                fontSize: 13,
                color: Colors.grey[700],
                height: 1.5,
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// Build a compact phase card for horizontal layout
  Widget _buildCompactPhaseCard(CyclePhase phase, BuildContext context) {
    final color = Color(int.parse('0xFF${phase.color.substring(1)}'));

    return Container(
      width: 120,
      margin: EdgeInsets.symmetric(horizontal: 4),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: color.withOpacity(0.3), width: 1.5),
        color: color.withOpacity(0.08),
      ),
      child: Padding(
        padding: EdgeInsets.all(10),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              phase.emoji,
              style: TextStyle(fontSize: 20),
            ),
            SizedBox(height: 6),
            Text(
              phase.name,
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.bold,
                color: color,
              ),
              textAlign: TextAlign.center,
            ),
            SizedBox(height: 4),
            Text(
              'Days ${phase.startDay}–${phase.endDay}',
              style: TextStyle(
                fontSize: 11,
                color: Colors.grey[600],
              ),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }
}
